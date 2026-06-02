# Aura-Watch — Display Component Refactor (handoff)

This folder contains a refactored **dashboard display component** and a matching
**collector** for the Aura-Watch browser & thermal governor (per design v2.1).

> **Why this is here and not on your C: drive:** it was produced in a Claude Code
> *web* session, which is sandboxed to the `Superalgos` repo clone and cannot reach
> `C:\Users\<you>\...`. Copy these files into your local AuraWatch folder, or use
> them as a reference while editing your real files with **local Claude Code**
> (see "Working with local Claude Code" below).

## Files

| File | Role |
|------|------|
| `dashboard/index.html` | Self-contained HTML/CSS/JS dashboard. Reads `snapshot.json`, renders all metrics, working settings panel. Falls back to a built-in **demo data generator** if no collector/bridge is present — double-click it to see it run. |
| `collector/collector.ps1` | PowerShell loop that writes `snapshot.json` in the exact shape the dashboard reads. Emits `gpu: null` if `nvidia-smi` is absent. |

## The contract (this is what fixes "some metrics don't work")

The dashboard and collector agree on **field names**. If your existing collector
emits different names (e.g. `cpu_percent` vs `cpuPercent`, or `gpu.vram_used`),
the dashboard reads `undefined` and the metric appears broken. The canonical
`snapshot.json` shape is documented at the top of both `index.html` and
`collector.ps1`. Summary:

```jsonc
{
  "schemaVersion": 1,
  "timestamp": "2026-06-02T22:00:00.0000000Z",   // ISO-8601; drives "data age"
  "collectorPid": 1234,
  "collectorCycleMs": 180,
  "host": { "name": "...", "os": "...", "admin": true },
  "cpu":  { "usagePercent": 0, "tempC": 56|null, "tempSource": "MsAcpi"|null,
            "currentClockMhz": 3800, "maxClockMhz": 3900, "throttling": false },
  "memory": { "totalMB": 0, "usedMB": 0, "availableMB": 0, "usedPercent": 0,
              "commitCurrentMB": 0, "commitLimitMB": 0, "chromeAggregateMB": 0 },
  "gpu":  null | { "utilPercent":0,"memUtilPercent":0,"vramUsedMB":0,"vramTotalMB":0,
            "vramPercent":0,"tempC":0,"powerDrawW":0,"powerLimitW":0,
            "smClockMhz":0,"smClockMaxMhz":0,"throttling":false },
  "disk": { "queueLength": 0, "bytesPerSec": 0, "status": "Idle|Active|Busy|Thrashing" },
  "processes": [ { "pid":0,"name":"chrome","type":"Tab|GPU|Extension|Browser Main|System|Other",
                   "cpuPercent":0,"ramMB":0,"privateMB":0,"status":"Running|Suspended",
                   "governed":false } ]
}
```

### Bridge contract (the C# WebView2 host injects `window.auraBridge`)

The dashboard calls these; any missing method is shimmed, and if the whole
bridge is absent it reads files via `fetch()` and finally falls back to demo data:

| Method | Returns | Used for |
|--------|---------|----------|
| `getSnapshot()` | JSON string | live metrics |
| `getConfig()` | JSON string | load settings |
| `saveConfig(json)` | `"OK"` / error | **save settings** |
| `runAction(verb, pid)` | `{ok, message}` JSON | kill / suspend / resume / lower / restore |
| `notify(title, body)` | — | native toast fallback |

If your settings panel "doesn't work," check that the host exposes `getConfig`
and `saveConfig` and that config field names match `CONFIG_DEFAULTS` in the
dashboard. In demo/browser mode the dashboard persists config to `localStorage`,
so the panel is still fully testable without the host.

## Run it

```powershell
# 1. start the collector (Administrator for thermal + process control)
powershell -ExecutionPolicy Bypass -File collector\collector.ps1
# 2a. with the C# WebView2 host -> it loads dashboard/index.html and injects auraBridge
# 2b. OR just open dashboard/index.html in a browser to preview on demo data
```

By default the collector writes to `%LOCALAPPDATA%\AuraWatch\`. To preview the
dashboard against real data over `fetch()` (no host), serve that folder and the
dashboard from the same origin, or have the host load the HTML from disk.

## What changed vs a typical first build

- **Every metric renders, nulls handled** — GPU panel auto-hides when `gpu` is
  null; CPU temp shows `N/A` instead of blank; collector heartbeat drives a
  live "data age" + stale/dead banner.
- **Settings actually load → validate (clamped to min/max) → save** and apply
  live (thresholds, polling interval, governor, whitelist) with no restart.
- **Graceful degradation** — auto-detects bridge → `fetch` → demo. The old
  display likely went blank when the bridge wasn't ready; this one never does.
- **UX** — sortable columns, debounced search, scoped/all toggle, sparkline,
  rate-limited notifications, 30s undo on priority changes, keyboard shortcuts
  (`/` search · `s` settings · `a` all · `g` governor · `Esc` close).

## Working with local Claude Code (your chosen workflow)

This web session can't edit your C: files. To refactor your *actual* files in
place, run Claude Code locally pointed at your AuraWatch folder:

```bat
:: open a terminal in your project folder, e.g.
cd C:\Users\<you>\...\AuraWatch
claude
```

Or use the **VS Code / JetBrains extension** or the **desktop app** opened on
that folder. Then ask it to:

1. Diff your existing `index.html` against `dashboard/index.html` here and port
   the rendering + settings logic (or replace it outright).
2. Align your `collector.ps1` output field names to the contract above — this is
   usually the single fix that makes the "broken" metrics light up.

You can copy these two files into that folder first (download from this session),
so local Claude Code has both your originals and the reference side by side.
