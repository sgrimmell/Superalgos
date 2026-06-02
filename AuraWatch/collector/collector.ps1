<#
  Aura-Watch collector
  ====================
  Background loop that gathers system metrics and writes snapshot.json in the
  EXACT shape the dashboard (dashboard/index.html) reads. Field names here are
  the contract — if you rename one, rename it in the dashboard too.

  Writes (under %LOCALAPPDATA%\AuraWatch by default):
    snapshot.json   - current state, overwritten atomically each cycle
    events.jsonl    - one JSON event per line (throttle/governor/etc.)
    config.json     - read for thresholds (created with defaults if missing)

  Run:   powershell -ExecutionPolicy Bypass -File collector.ps1
  Stop:  Ctrl+C (or kill the process)

  Notes
  -----
  * Thermal data and full per-process control need Administrator. Without it,
    tempC falls back to the clock-throttle proxy or null (dashboard shows N/A).
  * GPU section requires nvidia-smi on PATH; if absent, gpu is emitted as $null
    and the dashboard hides the GPU panel automatically.
#>

[CmdletBinding()]
param(
    [string]$DataDir = (Join-Path $env:LOCALAPPDATA 'AuraWatch')
)

$ErrorActionPreference = 'Stop'
$SchemaVersion = 1

# ---------------------------------------------------------------------------
# Paths & defaults
# ---------------------------------------------------------------------------
if (-not (Test-Path $DataDir)) { New-Item -ItemType Directory -Path $DataDir -Force | Out-Null }
$SnapshotPath = Join-Path $DataDir 'snapshot.json'
$TempPath     = Join-Path $DataDir 'snapshot.tmp'
$ConfigPath   = Join-Path $DataDir 'config.json'
$EventsPath   = Join-Path $DataDir 'events.jsonl'

$DefaultConfig = [ordered]@{
    pollingIntervalMs    = 3000
    cpuYellow            = 10;   cpuRed    = 25
    ramYellowMB          = 500;  ramRedMB  = 1024
    governorCpuTrigger   = 15
    governorMemTriggerMB = 2048; governorMemEnabled = $false
    thermalWarnC         = 85
    gpuThermalC          = 83;   gpuVramWarnPercent = 85
    gpuUtilYellow        = 80;   gpuUtilRed = 95
    diskBusyQueue        = 4
    defaultView          = 'scoped'
    governorWhitelist    = @()
    governorEnabled      = $false
    notificationsEnabled = $true
}
if (-not (Test-Path $ConfigPath)) {
    ($DefaultConfig | ConvertTo-Json -Depth 5) | Set-Content -Path $ConfigPath -Encoding UTF8
}

function Get-Config {
    try { return (Get-Content $ConfigPath -Raw | ConvertFrom-Json) }
    catch { return ($DefaultConfig | ConvertTo-Json | ConvertFrom-Json) }
}

# ---------------------------------------------------------------------------
# One-time host facts
# ---------------------------------------------------------------------------
$IsAdmin = ([Security.Principal.WindowsPrincipal] `
            [Security.Principal.WindowsIdentity]::GetCurrent()
           ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

$LogicalCpus = (Get-CimInstance Win32_ComputerSystem).NumberOfLogicalProcessors
$OsCaption   = (Get-CimInstance Win32_OperatingSystem).Caption
$HostObj = [ordered]@{ name = $env:COMPUTERNAME; os = $OsCaption; admin = [bool]$IsAdmin }

$HasNvidiaSmi = [bool](Get-Command nvidia-smi -ErrorAction SilentlyContinue)

# ---------------------------------------------------------------------------
# Event logging (append-only, lightweight)
# ---------------------------------------------------------------------------
function Write-Event($type, $idOrMetric, $details) {
    $obj = [ordered]@{ ts = (Get-Date).ToString('o'); type = $type; key = "$idOrMetric"; details = "$details" }
    try { ($obj | ConvertTo-Json -Compress) | Add-Content -Path $EventsPath -Encoding UTF8 } catch {}
}

# ---------------------------------------------------------------------------
# Browser process triage (command-line role detection)
# ---------------------------------------------------------------------------
function Get-ProcessType($name, $cmdline) {
    $n = $name.ToLower()
    if ($n -in @('chrome','msedge','brave','opera')) {
        if ($cmdline -match '--type=renderer')     { return 'Tab' }
        elseif ($cmdline -match '--type=gpu-process') { return 'GPU' }
        elseif ($cmdline -match '--type=extension') { return 'Extension' }
        elseif ($cmdline -match '--type=utility')   { return 'Utility' }
        elseif ($cmdline -match '--type=')          { return 'Helper' }
        else                                        { return 'Browser Main' }
    }
    if ($n -in @('csrss','services','svchost','dwm','lsass','smss','wininit','system','registry','fontdrvhost','searchindexer','msmpeng')) {
        return 'System'
    }
    return 'Other'
}

# ---------------------------------------------------------------------------
# CPU temperature fallback chain  -> @{ tempC; source }
# ---------------------------------------------------------------------------
function Get-CpuTemp {
    # 1) MsAcpi_ThermalZoneTemperature (root/wmi) — needs admin on many systems
    try {
        $z = Get-CimInstance -Namespace 'root/wmi' -ClassName MsAcpi_ThermalZoneTemperature -ErrorAction Stop |
             Select-Object -First 1
        if ($z -and $z.CurrentTemperature) {
            $c = [math]::Round(($z.CurrentTemperature / 10) - 273.15, 1)
            if ($c -gt 0 -and $c -lt 120) { return @{ tempC = $c; source = 'MsAcpi' } }
        }
    } catch {}
    # 2) Performance-counter thermal zone (tertiary in spec; cheap to try here)
    try {
        $s = (Get-Counter '\Thermal Zone Information(*)\Temperature' -ErrorAction Stop).CounterSamples |
             Where-Object { $_.CookedValue -gt 200 } | Select-Object -First 1
        if ($s) {
            $c = [math]::Round($s.CookedValue - 273.15, 1)
            if ($c -gt 0 -and $c -lt 120) { return @{ tempC = $c; source = 'PerfCounter' } }
        }
    } catch {}
    # 3) No usable sensor — dashboard renders "N/A"
    return @{ tempC = $null; source = $null }
}

# ---------------------------------------------------------------------------
# GPU via nvidia-smi  -> hashtable or $null
# ---------------------------------------------------------------------------
function Get-Gpu {
    if (-not $HasNvidiaSmi) { return $null }
    try {
        $q = 'utilization.gpu,utilization.memory,memory.used,memory.total,temperature.gpu,power.draw,power.limit,clocks.current.sm,clocks.max.sm'
        $line = (& nvidia-smi --query-gpu=$q --format=csv,noheader,nounits 2>$null | Select-Object -First 1)
        if (-not $line) { return $null }
        $p = $line -split ',' | ForEach-Object { $_.Trim() }
        $used = [double]$p[2]; $total = [double]$p[3]
        $pct  = if ($total -gt 0) { [math]::Round($used / $total * 100, 1) } else { 0 }
        $smCur = [double]$p[7]; $smMax = [double]$p[8]
        $draw  = [double]$p[5]; $limit = [double]$p[6]
        $temp  = [double]$p[4]
        $throttle = ($smCur -lt $smMax) -and (($temp -ge 83) -or ($draw -ge $limit))
        return [ordered]@{
            utilPercent   = [double]$p[0]
            memUtilPercent= [double]$p[1]
            vramUsedMB    = [int]$used
            vramTotalMB   = [int]$total
            vramPercent   = $pct
            tempC         = $temp
            powerDrawW    = $draw
            powerLimitW   = $limit
            smClockMhz    = [int]$smCur
            smClockMaxMhz = [int]$smMax
            throttling    = [bool]$throttle
        }
    } catch { return $null }
}

# ---------------------------------------------------------------------------
# Per-process CPU% via a single perf-counter sweep (normalised to total CPU)
# ---------------------------------------------------------------------------
function Get-CpuPercentMap {
    $map = @{}
    try {
        $samples = (Get-Counter '\Process(*)\% Processor Time' -ErrorAction Stop).CounterSamples
        foreach ($s in $samples) {
            # instance name is the process base name; '_total' / 'idle' excluded
            $inst = $s.InstanceName
            if ($inst -in @('_total','idle')) { continue }
            $pct = [math]::Round($s.CookedValue / $LogicalCpus, 1)
            # Multiple instances share a base name; accumulate by name then split by PID below.
            if ($map.ContainsKey($inst)) { $map[$inst] += $pct } else { $map[$inst] = $pct }
        }
    } catch {}
    return $map
}

# ---------------------------------------------------------------------------
# Disk status
# ---------------------------------------------------------------------------
function Get-Disk($busyQueue) {
    try {
        $q  = (Get-Counter '\PhysicalDisk(_Total)\Current Disk Queue Length' -ErrorAction Stop).CounterSamples[0].CookedValue
        $bw = (Get-Counter '\PhysicalDisk(_Total)\Disk Bytes/sec' -ErrorAction Stop).CounterSamples[0].CookedValue
        $q = [math]::Round($q, 1)
        $status =
            if     ($q -ge ($busyQueue * 2)) { 'Thrashing' }
            elseif ($q -ge $busyQueue)        { 'Busy' }
            elseif ($q -ge 1)                 { 'Active' }
            else                              { 'Idle' }
        return [ordered]@{ queueLength = $q; bytesPerSec = [int64]$bw; status = $status }
    } catch {
        return [ordered]@{ queueLength = $null; bytesPerSec = $null; status = 'Idle' }
    }
}

# ---------------------------------------------------------------------------
# Main loop
# ---------------------------------------------------------------------------
$selfPid = $PID
Write-Host "Aura-Watch collector started (PID $selfPid). Writing to $SnapshotPath"
Write-Host "Admin: $IsAdmin | nvidia-smi: $HasNvidiaSmi | logical CPUs: $LogicalCpus"
Write-Event 'COLLECTOR_START' $selfPid "admin=$IsAdmin gpu=$HasNvidiaSmi"

while ($true) {
    $cycleStart = Get-Date
    $cfg = Get-Config
    try {
        # ---- processes ----
        $cpuMap   = Get-CpuPercentMap
        $cimProcs = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue
        $cmdById  = @{}
        foreach ($cp in $cimProcs) { $cmdById[[int]$cp.ProcessId] = $cp.CommandLine }

        $procList = New-Object System.Collections.Generic.List[object]
        $chromeRamMB = 0.0
        foreach ($p in (Get-Process -ErrorAction SilentlyContinue)) {
            $name    = $p.ProcessName
            $cmdline = $cmdById[[int]$p.Id]
            $type    = Get-ProcessType $name $cmdline
            $ramMB   = [math]::Round($p.WorkingSet64 / 1MB, 0)
            $privMB  = [math]::Round($p.PrivateMemorySize64 / 1MB, 0)
            # CPU% — perf counter is keyed by base name; if multiple PIDs share it,
            # this attributes the name's total to each (best-effort without admin ETW).
            $cpuPct  = if ($cpuMap.ContainsKey($name.ToLower())) { $cpuMap[$name.ToLower()] }
                       elseif ($cpuMap.ContainsKey($name))       { $cpuMap[$name] } else { 0 }
            if ($name -eq 'chrome') { $chromeRamMB += $ramMB }
            $procList.Add([ordered]@{
                pid       = [int]$p.Id
                name      = $name
                type      = $type
                cpuPercent= [double]$cpuPct
                ramMB     = [int]$ramMB
                privateMB = [int]$privMB
                status    = 'Running'      # suspend-state detection is a host/P-Invoke concern
                governed  = $false
            })
        }

        # ---- cpu / clocks / temp ----
        $proc0   = Get-CimInstance Win32_Processor | Select-Object -First 1
        $curClk  = [int]$proc0.CurrentClockSpeed
        $maxClk  = [int]$proc0.MaxClockSpeed
        $cpuLoad = [double]$proc0.LoadPercentage
        $temp    = Get-CpuTemp
        $cpuThrottle = ($curClk -lt $maxClk) -and ($temp.tempC -ne $null) -and ($temp.tempC -ge $cfg.thermalWarnC)

        # ---- memory ----
        $os = Get-CimInstance Win32_OperatingSystem
        $totalMB = [math]::Round($os.TotalVisibleMemorySize / 1KB, 0)   # KB -> MB
        $freeMB  = [math]::Round($os.FreePhysicalMemory / 1KB, 0)
        $usedMB  = $totalMB - $freeMB

        # ---- gpu / disk ----
        $gpu  = Get-Gpu
        $disk = Get-Disk $cfg.diskBusyQueue

        $cycleMs = [int]((Get-Date) - $cycleStart).TotalMilliseconds

        $snapshot = [ordered]@{
            schemaVersion    = $SchemaVersion
            timestamp        = (Get-Date).ToString('o')
            collectorPid     = $selfPid
            collectorCycleMs = $cycleMs
            host             = $HostObj
            cpu = [ordered]@{
                usagePercent    = $cpuLoad
                tempC           = $temp.tempC
                tempSource      = $temp.source
                currentClockMhz = $curClk
                maxClockMhz     = $maxClk
                throttling      = [bool]$cpuThrottle
            }
            memory = [ordered]@{
                totalMB          = [int]$totalMB
                usedMB           = [int]$usedMB
                availableMB      = [int]$freeMB
                usedPercent      = if ($totalMB) { [math]::Round($usedMB / $totalMB * 100, 1) } else { 0 }
                commitCurrentMB  = [int]([math]::Round(($os.TotalVirtualMemorySize - $os.FreeVirtualMemory) / 1KB, 0))
                commitLimitMB    = [int]([math]::Round($os.TotalVirtualMemorySize / 1KB, 0))
                chromeAggregateMB= [int]$chromeRamMB
            }
            gpu       = $gpu
            disk      = $disk
            processes = $procList
        }

        # ---- events (loud failures) ----
        if ($cpuThrottle) { Write-Event 'THROTTLE_DETECTED' "$($temp.tempC)C" "clk $curClk/$maxClk" }
        if ($gpu -and $gpu.throttling) { Write-Event 'GPU_THROTTLE_DETECTED' "$($gpu.tempC)C" "sm $($gpu.smClockMhz)/$($gpu.smClockMaxMhz)" }
        if ($gpu -and $gpu.vramPercent -ge $cfg.gpuVramWarnPercent) { Write-Event 'GPU_VRAM_WARNING' "$($gpu.vramPercent)%" "$($gpu.vramUsedMB)/$($gpu.vramTotalMB)MB" }
        if ($disk.status -eq 'Thrashing') { Write-Event 'THRESHOLD_EXCEEDED' "disk" "queue $($disk.queueLength)" }
        if ($cycleMs -gt 1500) { Write-Event 'COLLECTOR_ERROR' 'slow-cycle' "${cycleMs}ms (collector becoming a load source)" }

        # ---- atomic write ----
        ($snapshot | ConvertTo-Json -Depth 6 -Compress) | Set-Content -Path $TempPath -Encoding UTF8
        Move-Item -Path $TempPath -Destination $SnapshotPath -Force
    }
    catch {
        Write-Event 'COLLECTOR_ERROR' 'cycle' $_.Exception.Message
        Write-Warning "Collector cycle error: $($_.Exception.Message)"
    }

    $sleep = [math]::Max(2000, [int]$cfg.pollingIntervalMs)
    Start-Sleep -Milliseconds $sleep
}
