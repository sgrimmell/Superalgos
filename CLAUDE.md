# CLAUDE.md - AI Assistant Guide for Superalgos

**Last Updated:** 2026-01-08
**Version:** Beta 11
**Purpose:** Comprehensive guide for AI assistants working with the Superalgos codebase

---

## Table of Contents

1. [Project Overview](#project-overview)
2. [Architecture](#architecture)
3. [Directory Structure](#directory-structure)
4. [Development Setup](#development-setup)
5. [Code Organization](#code-organization)
6. [Key Technologies](#key-technologies)
7. [Coding Conventions](#coding-conventions)
8. [Development Workflows](#development-workflows)
9. [Key Subsystems](#key-subsystems)
10. [Configuration](#configuration)
11. [Testing Approach](#testing-approach)
12. [Deployment](#deployment)
13. [Common Tasks](#common-tasks)
14. [Important Notes for AI Assistants](#important-notes-for-ai-assistants)

---

## Project Overview

**Superalgos** is an open-source platform for algorithmic crypto trading built as a Node.js client with a web-based UI. It's a community-driven project incentivized by the Superalgos (SA) Token.

### Core Capabilities
- Visual strategy design and debugging
- Data mining from crypto exchanges
- Backtesting and live trading
- TensorFlow ML integration
- P2P trading intelligence network (under development)
- Community-built strategies and indicators

### Philosophy
- 100% free and open-source (Apache License 2.0)
- User-centric (no ads, no tracking, no data collection)
- Permissionless innovation
- Community-driven development

---

## Architecture

### Multi-Application Architecture

Superalgos consists of three main applications:

1. **Platform** (`platform.js`) - Core algorithmic trading platform
2. **Network** (`network.js`) - P2P network for social trading (under development)
3. **Desktop** (`desktop.js`) - Desktop app for crypto users (under development)

### Core Components

```
┌─────────────────────────────────────────────────────────────┐
│                      User Interface (Browser)                │
│                  Canvas-based UI, WebSocket Client           │
└────────────────────────┬────────────────────────────────────┘
                         │ WebSocket (Port 18041)
                         │ HTTP (Port 34248)
┌────────────────────────▼────────────────────────────────────┐
│                    Platform Client (Node.js)                 │
│  ┌──────────────────────────────────────────────────────┐   │
│  │ Event Server (Message Bus)                           │   │
│  └──────────────────────────────────────────────────────┘   │
│  ┌──────────────────────────────────────────────────────┐   │
│  │ Multiple Servers:                                    │   │
│  │ - Task Manager, CCXT, Web3, GitHub, Data File, etc. │   │
│  └──────────────────────────────────────────────────────┘   │
└────────────────────────┬────────────────────────────────────┘
                         │ Fork Child Process
┌────────────────────────▼────────────────────────────────────┐
│                  TaskServer (Isolated Process)               │
│  ┌──────────────────────────────────────────────────────┐   │
│  │ Bot Modules: Sensor, Indicator, Trading, Learning    │   │
│  └──────────────────────────────────────────────────────┘   │
│  ┌──────────────────────────────────────────────────────┐   │
│  │ Process Modules: Status, Dependencies, Output        │   │
│  └──────────────────────────────────────────────────────┘   │
└────────────────────────┬────────────────────────────────────┘
                         │
┌────────────────────────▼────────────────────────────────────┐
│              File System (Data-Storage, Logs)                │
│  Market Data, Indicators, Trading Records, Status Files      │
└─────────────────────────────────────────────────────────────┘
```

### Project-Based Modular System

The codebase uses a **schema-driven modular architecture** where functionality is organized into Projects:

- **Foundations** - Core functionality (essential)
- **TensorFlow** - Machine learning integration
- **Ethereum** - Blockchain features
- **Education** - Tutorials and documentation
- **Governance** - Token governance system
- **Social-Trading** - Social trading features
- **Network** - P2P network implementation

Each project contributes modules across different contexts (UI, TS, SA, CL, NT, DK).

---

## Directory Structure

```
Superalgos/
├── platform.js                    # Main entry point for Platform
├── network.js                     # Entry point for Network node
├── desktop.js                     # Entry point for Desktop app
├── setup.js                       # Dependency installation script
├── Environment.js                 # Production environment config
├── EnvironmentForDebug.js         # Debug environment config
│
├── Platform/                      # Platform application
│   ├── PlatformApp.js            # Platform bootstrap
│   ├── Client/                   # Backend servers
│   │   ├── eventServer.js        # Event distribution (message bus)
│   │   ├── taskManagerServer.js  # Bot/task process management
│   │   ├── ccxtServer.js         # Exchange integration
│   │   ├── web3Server.js         # Ethereum interaction
│   │   ├── githubServer.js       # GitHub operations
│   │   ├── dataFileServer.js     # Data file serving
│   │   └── ...
│   ├── WebServer/                # Static files (HTML, CSS, images)
│   └── UI/                       # Frontend JavaScript modules
│       ├── Canvas.js
│       ├── EventHandler.js
│       └── Spaces/               # UI spaces (Design, Charting, etc.)
│
├── TaskServer/                    # Background task execution engine
│   ├── TaskServer.js             # Main TaskServer bootstrap
│   └── ...
│
├── Projects/                      # Modular project system
│   ├── ProjectsSchema.json       # Schema defining all projects
│   │
│   ├── Foundations/              # Core project (essential)
│   │   ├── UI/                   # User Interface modules
│   │   │   ├── Globals/
│   │   │   ├── Function-Libraries/
│   │   │   ├── Utilities/
│   │   │   └── Spaces/
│   │   ├── TS/                   # Task Server modules
│   │   │   ├── Bot-Modules/      # Bot implementations
│   │   │   │   ├── Sensor-Bot/
│   │   │   │   ├── Indicator-Bot/
│   │   │   │   ├── Trading-Bot/
│   │   │   │   └── Learning-Bot/
│   │   │   ├── Task-Modules/
│   │   │   ├── Process-Modules/
│   │   │   └── Function-Libraries/
│   │   ├── SA/                   # Superalgos general modules (shared)
│   │   │   ├── Globals/
│   │   │   ├── Function-Libraries/
│   │   │   └── Utilities/
│   │   ├── CL/                   # Client modules
│   │   ├── Schemas/              # JSON schema definitions
│   │   │   ├── App-Schema/       # Node type definitions
│   │   │   └── Docs-Books/       # Documentation schemas
│   │   └── Plugins/              # Extensible plugins
│   │       ├── Data-Mines/       # Indicator definitions
│   │       ├── Trading-Systems/  # Trading strategies
│   │       ├── Trading-Engines/  # Trading engine configs
│   │       └── Workspaces/       # Workspace templates
│   │
│   ├── TensorFlow/               # ML/AI integration
│   ├── Ethereum/                 # Blockchain features
│   ├── Education/                # Tutorials
│   ├── Governance/               # Token governance
│   ├── Social-Trading/           # Social trading
│   └── Network/                  # P2P network
│
├── Desktop/                       # Desktop application (under dev)
├── Network/                       # Network node (under dev)
├── Docker/                        # Docker containerization
│   └── Dockerfile
├── Launch-Scripts/                # Platform launchers
├── Data-Storage/                  # Runtime data (market data, indicators)
├── Log-Files/                     # Application logs
└── My-Workspaces/                 # User workspaces
```

### Key Directories Explained

| Directory | Purpose |
|-----------|---------|
| `Platform/Client/` | Backend Node.js servers for exchange integration, event management, etc. |
| `Platform/UI/` | Frontend browser-based UI components |
| `TaskServer/` | Isolated process execution engine for bots and tasks |
| `Projects/*/UI/` | UI modules contributed by each project |
| `Projects/*/TS/` | TaskServer modules (bots, process modules) |
| `Projects/*/SA/` | Shared modules used across contexts |
| `Projects/*/Schemas/` | JSON schemas defining node types and documentation |
| `Projects/*/Plugins/` | User-extensible plugins (indicators, strategies, workspaces) |
| `Data-Storage/` | Runtime data organized by Project → Bot → Market → Timeframe |

---

## Development Setup

### Prerequisites

1. **Node.js** v12+ (v16+ recommended)
2. **npm** v5+
3. **Git** (latest version)
4. **Chrome or Safari** (for UI development)

### Installation

```bash
# 1. Fork the repository on GitHub
# 2. Clone your fork
git clone https://github.com/YOUR_USERNAME/Superalgos
cd Superalgos

# 3. Install dependencies
node setup                    # Basic installation
node setup tensorflow         # With TensorFlow
node setup noShortcuts        # Headless (no desktop shortcuts)

# 4. Run the platform
node platform                 # Full UI
node platform noBrowser       # Headless (no browser)
node platform minMemo         # Low memory mode (<8GB RAM)
```

### Memory Management

- Platform automatically allocates 85% of total RAM
- Use `minMemo` flag for systems with <8GB RAM
- RAM allocation set via `--max-old-space-size` flag

### First Run

1. Platform launches on `http://localhost:34248`
2. WebSocket interface on port `18041`
3. Welcome Tutorial pops up automatically (highly recommended)
4. Complete tutorials before diving into development

---

## Code Organization

### Module Pattern

**Standard Module Factory Pattern:**

```javascript
exports.newModuleName = function (params) {
    const MODULE_NAME = 'Module Name'

    let thisObject = {
        initialize: initialize,
        finalize: finalize,
        methodName: methodName
    }

    return thisObject

    function initialize() {
        // Setup code
    }

    function finalize() {
        // Cleanup code
    }

    function methodName() {
        // Implementation
    }
}
```

### Global Namespaces

The multi-project system creates global namespaces:

- **`UI`** - User Interface (browser context)
- **`TS`** - Task Server (isolated process context)
- **`SA`** - Superalgos (shared across all contexts)
- **`CL`** - Client (Platform Client context)
- **`NT`** - Network (Network node context)
- **`DK`** - Desktop (Desktop app context)

### Module Access Pattern

```javascript
// Access pattern: NAMESPACE.projects.projectName.category.moduleName
UI.projects.foundations.utilities.branches
TS.projects.foundations.botModules.tradingEngine
SA.projects.foundations.globals.standardResponses
CL.projects.foundations.functionLibraries.taskFunctions
```

### Project Schema Structure

Each project defines modules in `ProjectsSchema.json`:

```json
{
    "name": "Foundations",
    "dir": "Foundations",
    "UI": {
        "utilities": [
            {"name": "Branches", "file": "Branches.js"}
        ],
        "globals": [...],
        "functionLibraries": [...]
    },
    "TS": {
        "botModules": [...],
        "processModules": [...]
    }
}
```

---

## Key Technologies

### Backend

| Technology | Version | Purpose |
|------------|---------|---------|
| **Node.js** | 16+ | Runtime environment |
| **ccxt** | 1.51.98 | Cryptocurrency exchange integration |
| **web3** | 1.5.2 | Ethereum blockchain interaction |
| **ws** | 8.2.1 | WebSocket server/client |
| **node-fetch** | 2.6.1 | HTTP requests |
| **simple-git** | 2.42.0 | Git operations |
| **@octokit/rest** | - | GitHub API integration |

### Frontend

| Technology | Purpose |
|------------|---------|
| **Vanilla JavaScript** | No frameworks (React/Vue) |
| **HTML5 Canvas** | Rendering engine for UI |
| **RequireJS** | Module loading |
| **WebSockets** | Real-time client-server communication |

### Other

- **TensorFlow.js** - Machine learning (optional)
- **Python 3** - TensorFlow bot modules
- **Docker** - Containerized deployment

---

## Coding Conventions

### Naming Conventions

| Type | Convention | Example |
|------|------------|---------|
| **Folders** | kebab-case | `Bot-Modules`, `Function-Libraries` |
| **JavaScript Files** | PascalCase | `TradingEngine.js`, `Canvas.js` |
| **JSON Schema Files** | kebab-case | `backtesting-session.json` |
| **Module Factory Functions** | newProjectNameContextModuleName | `newFoundationsBotModulesTradingEngine` |
| **Variables** | camelCase | `thisObject`, `maxOldSpaceSize` |
| **Constants** | UPPER_SNAKE_CASE | `MODULE_NAME`, `INFO_LOG` |

### File Naming Examples

```
Projects/Foundations/TS/Bot-Modules/Trading-Bot/TradingEngine.js
Projects/Foundations/Schemas/App-Schema/backtesting-session.json
Platform/UI/Spaces/Charting-Space/ChartingSpace.js
```

### Response Objects

Always use global response objects:

```javascript
// Standard responses
global.DEFAULT_OK_RESPONSE
global.DEFAULT_FAIL_RESPONSE
global.DEFAULT_RETRY_RESPONSE
global.CUSTOM_OK_RESPONSE
global.CUSTOM_FAIL_RESPONSE
```

**Response Pattern:**

```javascript
function doSomething(callBackFunction) {
    try {
        // Do work
        callBackFunction(global.DEFAULT_OK_RESPONSE)
    } catch (err) {
        console.log('[ERROR] Module -> Function -> ' + err.stack)
        callBackFunction(global.DEFAULT_FAIL_RESPONSE)
    }
}
```

### Logging Conventions

```javascript
// Error logging (always include module name and stack)
console.log('[ERROR] TradingEngine -> initialize -> ' + err.stack)

// Info logging (use INFO_LOG flag)
const INFO_LOG = false  // Set to true for verbose logging
if (INFO_LOG) {
    console.log('[INFO] Processing candle at ' + candle.begin)
}

// Warn logging
console.log('[WARN] Module -> Function -> Warning message')
```

### Async Patterns

**Callback Pattern:**

```javascript
function asyncOperation(callBackFunction) {
    try {
        // Async work
        callBackFunction(global.DEFAULT_OK_RESPONSE, result)
    } catch (err) {
        callBackFunction(global.DEFAULT_FAIL_RESPONSE)
    }
}
```

**No Promises/Async-Await:** The codebase primarily uses callbacks, not promises.

### Schema-Driven Development

All UI nodes are defined in JSON schemas:

```json
{
    "type": "Trading System",
    "menuItems": [...],
    "initialValues": {},
    "editors": {
        "config": true,
        "code": false
    },
    "childrenNodesProperties": [
        {
            "name": "strategies",
            "type": "array",
            "childType": "Trading Strategy"
        }
    ]
}
```

When adding new node types:
1. Define schema in `Projects/*/Schemas/App-Schema/`
2. Implement node behavior in UI/TS modules
3. Update `ProjectsSchema.json` if adding new modules

---

## Development Workflows

### Git Workflow

**Branches:**
- `master` - Stable production releases
- `develop` - Active development (most contributors work here)
- `claude/*` - Feature branches (AI assistant branches follow pattern: `claude/feature-name-<session-id>`)

**Standard Workflow:**

```bash
# 1. Always work on the develop branch or feature branches
git checkout develop
git pull origin develop

# 2. Create feature branch (AI assistants use claude/* pattern)
git checkout -b claude/add-feature-ABC123

# 3. Make changes, commit frequently
git add .
git commit -m "Add feature: brief description"

# 4. Push to your fork
git push -u origin claude/add-feature-ABC123

# 5. Create Pull Request to Superalgos/Superalgos develop branch
```

**Commit Messages:**
- Use descriptive, concise messages
- Focus on "why" not "what"
- Examples:
  - ✅ `Fix race condition in event handler`
  - ✅ `Add support for Binance US exchange`
  - ❌ `Update code`
  - ❌ `Fixed bug`

**Pull Requests:**
- Target `develop` branch (not `master`)
- Include clear description of changes
- Reference related issues
- Ensure code follows conventions

### CI/CD

**GitHub Actions:**
- **Docker Build** (`.github/workflows/docker.yml`)
  - Triggers: Push to master/develop, releases
  - Builds multi-arch images (amd64, arm64, arm/v7)
  - Publishes to GitHub Container Registry
  - Tags: `latest`, `master`, `develop`, `<sha>`, `<release>`

### In-App Updates

Superalgos has built-in self-update functionality:
- Users can switch branches from within the app
- Updates are on-demand (not automatic)
- Use `node setup` periodically to update dependencies

---

## Key Subsystems

### 1. Multi-Project System (`MultiProject.js`)

**Purpose:** Dynamically loads modules from all projects based on `ProjectsSchema.json`

**Key Points:**
- Creates global namespaces: `UI`, `TS`, `SA`, `CL`, `NT`, `DK`
- Loads modules at startup
- Each project contributes: utilities, globals, functionLibraries, modules

**When to modify:**
- Adding a new project
- Adding new module types
- Changing module loading logic

### 2. Event System

**Architecture:**
- **Event Server** - Central message bus (WebSocket-based)
- **Event Server Client** - Connects to Event Server
- **Event Handler** - UI-side event management

**Message Format:**
```
Origin|*|Nonce|*|MessageContent
```

**Key Points:**
- Nonce-based ordering prevents race conditions
- Events can be raised/listened across all components
- UI ↔ Backend communication happens through events

**Common Events:**
- `Task Status Changed`
- `Run Task`
- `Stop Task`
- `Data File Received`

### 3. Task Execution System

**Flow:**
```
UI sends "Run Task" event
    ↓
Task Manager Server receives event
    ↓
Forks Node.js child process (TaskServer instance)
    ↓
TaskServer loads bot module
    ↓
Bot executes: initialize() → run() → finalize()
    ↓
Results saved to Data-Storage
    ↓
Status reports sent back to UI
```

**Key Components:**
- **Task Manager Server** - Manages task lifecycle
- **TaskServer** - Isolated process for each task
- **Process Modules** - Handle status, dependencies, datasets, output
- **Bot Modules** - Actual bot logic (Sensor, Indicator, Trading, Learning)

**Bot Lifecycle:**

```javascript
function newBot() {
    let thisObject = {
        initialize: initialize,
        run: run,
        finalize: finalize
    }

    async function initialize(callBackFunction) {
        // Setup: load dependencies, validate config
    }

    async function run(callBackFunction) {
        // Main execution loop
    }

    function finalize() {
        // Cleanup: close connections, save state
    }
}
```

### 4. Data Storage System

**Organization:**
```
Data-Storage/
    Project-Name/              # e.g., Foundations
        Data-Mine-Name/        # e.g., Masters
            Bot-Name/          # e.g., Candles-Volumes
                Exchange/      # e.g., Binance
                    Market/    # e.g., BTC-USDT
                        Output/
                            Candles/
                                Multi-Time-Frame-Daily/
                                Multi-Time-Frame-Market/
                            Volumes/
```

**File Formats:**
- **Market Data:** JSON files (candlesticks, volumes)
- **Indicators:** JSON files with calculated values
- **Status Files:** Track execution state
- **Trading Records:** Trade executions, orders, positions

**Key Points:**
- File-based (no database)
- Organized by project → bot → market → timeframe
- Multi-time-frame support
- Incremental updates (append-only for time series)

### 5. Schema System

**Purpose:** Define all node types, UI behavior, and documentation

**Schema Files:**
- `Projects/*/Schemas/App-Schema/*.json` - Node definitions
- `Projects/*/Schemas/Docs-Books/*.json` - Documentation
- `Projects/ProjectsSchema.json` - Project module definitions

**Node Schema Example:**

```json
{
    "type": "Trading System",
    "definition": {
        "text": "A trading system definition..."
    },
    "menuItems": [
        {
            "action": "Add Missing Items",
            "label": "Add All Strategies"
        }
    ],
    "addLeftIcons": true,
    "level": 3,
    "childrenNodesProperties": [
        {
            "name": "strategies",
            "type": "array",
            "childType": "Trading Strategy",
            "autoAdd": true
        }
    ]
}
```

**When modifying schemas:**
1. Edit JSON schema file
2. Restart platform to load changes
3. Test in UI (nodes should reflect schema changes)

### 6. CCXT Exchange Integration

**Purpose:** Unified interface to 100+ cryptocurrency exchanges

**Key Files:**
- `Platform/Client/ccxtServer.js` - CCXT server (placeholder in current version)
- Bot modules use CCXT library directly
- Sensor bots fetch market data via CCXT

**Supported Operations:**
- Fetch OHLCV (candlestick) data
- Fetch order book
- Place orders (market, limit)
- Cancel orders
- Query account balance
- Query order status

**Adding Exchange Support:**
1. Check if supported by CCXT
2. Add exchange configuration in workspace
3. Test with Exchange-Keys-Tests workspace
4. Add market in workspace hierarchy

### 7. Web3 Ethereum Integration

**Purpose:** Interact with Ethereum blockchain

**Key Files:**
- `Platform/Client/web3Server.js` - Web3 server
- `Projects/Ethereum/` - Ethereum-specific modules

**Capabilities:**
- Read blockchain data
- Query smart contracts
- Send transactions (future)

---

## Configuration

### Environment Variables (`Environment.js`)

```javascript
{
    WEB_SERVER_URL: 'localhost',
    CLIENT_WEB_SOCKETS_INTERFACE_PORT: 18041,
    CLIENT_HTTP_INTERFACE_PORT: 34248,
    PATH_TO_TASK_SERVER: './TaskServer',
    PATH_TO_DATA_STORAGE: './Data-Storage',
    PATH_TO_PROJECTS: './Projects',
    PATH_TO_LOG_FILES: './Log-Files',
    PATH_TO_DEFAULT_WORKSPACE: './Projects/Foundations/Plugins/Workspaces',
    PATH_TO_MY_WORKSPACES: './My-Workspaces',
    PATH_TO_FONTS: './Platform/WebServer/Fonts'
}
```

### Debug Configuration (`EnvironmentForDebug.js`)

Same structure as `Environment.js`, used when debugging.

### Runtime Options

**Command-line flags:**

```bash
node platform                    # Full UI
node platform noBrowser          # Headless (no browser launch)
node platform minMemo            # Low memory mode
node platform help               # Show help
```

**Combining flags:**

```bash
node platform minMemo noBrowser  # Low memory + headless
```

### Workspace Configuration

Workspaces define:
- Task network (sensors, indicators, bots)
- Exchange connections
- Market configurations
- Trading strategies
- UI layout

Located in:
- `Projects/*/Plugins/Workspaces/` - Template workspaces
- `My-Workspaces/` - User workspaces

---

## Testing Approach

### Current Testing Strategy

**No formal unit tests** - The project uses:

1. **Interactive Tutorials** - Serve as integration tests
2. **Manual Testing** - Through UI and live trading
3. **Debug Mode** - Verbose logging for troubleshooting
4. **Community Testing** - Real-world usage by community

### Testing Best Practices

When making changes:

1. **Run Platform:** `node platform`
2. **Check Console:** Look for errors in terminal
3. **Check Browser Console:** Look for JS errors
4. **Test Relevant Tutorial:** Run tutorial that covers your changes
5. **Test Workspace:** Load relevant workspace and test functionality

### Debug Mode

Enable verbose logging:

```javascript
const INFO_LOG = true  // In module you're debugging
```

### TaskServer Debug

Run TaskServer in debug mode:

```bash
# Set DEBUG flag in TaskServer.js or bot module
const DEBUG_MODULE = true
```

---

## Deployment

### Docker Deployment

**Dockerfile:** `Docker/Dockerfile`

**Base Image:** `python:3-slim` (for TensorFlow support)

**Ports:**
- `34248` - HTTP interface
- `18041` - WebSocket interface

**Volumes:**
- `/app/Data-Storage` - Market data, indicators
- `/app/Log-Files` - Application logs
- `/app/My-Workspaces` - User workspaces

**Run Locally:**

```bash
docker run \
  -d \
  --rm \
  --name superalgos \
  -p 18041:18041 \
  -p 34248:34248 \
  -v $(pwd)/Data-Storage:/app/Data-Storage \
  -v $(pwd)/Log-Files:/app/Log-Files \
  -v $(pwd)/My-Workspaces:/app/My-Workspaces \
  ghcr.io/superalgos/superalgos:latest
```

**Docker Compose:**

```bash
docker-compose -f Docker/docker-compose.yml up
```

**Environment Variables:**
- `PUID` - User ID (default: 1000)
- `GUID` - Group ID (default: 1000)

### Available Docker Tags

- `latest` - Latest build
- `master` - Latest master branch
- `develop` - Latest develop branch
- `<sha>` - Specific commit hash
- `<release>` - Git tag (e.g., `beta-10`)

### Systemd Service (Linux)

For headless servers:

```ini
[Unit]
Description=Superalgos client

[Service]
Type=simple
User=<user>
WorkingDirectory=/path/to/Superalgos
ExecStart=/usr/bin/node platform minMemo noBrowser

[Install]
WantedBy=multi-user.target
```

**Install:**

```bash
sudo cp superalgos.service /etc/systemd/system/
sudo systemctl enable superalgos
sudo systemctl start superalgos
```

---

## Common Tasks

### Adding a New Indicator

1. **Choose Project:** Usually `Foundations`
2. **Create Indicator Bot:**
   - Add to `Projects/Foundations/TS/Bot-Modules/`
   - Follow Indicator-Bot pattern
3. **Define Data Mine:**
   - Add to `Projects/Foundations/Plugins/Data-Mines/`
4. **Create Plotter:**
   - Define visualization in plotter schema
5. **Update Workspace:**
   - Add indicator to data mining task
6. **Test:**
   - Run data mining task
   - Verify output in `Data-Storage`
   - Visualize on chart

### Adding Exchange Support

1. **Check CCXT Support:** Verify exchange is supported by CCXT
2. **Add Exchange Node:** In workspace, add exchange to Crypto Ecosystem
3. **Configure Markets:** Add market nodes
4. **Test Connection:** Use Exchange-Keys-Tests workspace
5. **Add API Keys:** (for trading) Configure in exchange node

### Creating a Trading Strategy

1. **Open Workspace:** Trading-System-Design-Tutorials
2. **Design Strategy:**
   - Define trading system
   - Add strategies
   - Configure triggers, open/close stages
   - Write conditions (formula system)
3. **Backtest:**
   - Configure backtesting session
   - Run backtest
   - Analyze results on charts
4. **Debug:**
   - Use visual debugger
   - Hover over candles to see state
5. **Optimize:**
   - Tune parameters
   - Test on different markets/timeframes
6. **Live Trade:**
   - Configure live trading session
   - Add API keys
   - Start with small capital
   - Monitor execution

### Modifying the UI

1. **Locate UI Module:**
   - Check `Platform/UI/` or `Projects/*/UI/`
2. **Edit JavaScript:**
   - Follow module factory pattern
   - Use `thisObject` for public API
3. **Canvas Rendering:**
   - Most UI uses Canvas, not DOM
   - Drawing functions in individual space modules
4. **Test:**
   - Refresh browser (Ctrl+F5)
   - Check browser console for errors
5. **Update Schema (if needed):**
   - Modify `Projects/*/Schemas/App-Schema/` if adding nodes

### Adding a New Project

1. **Create Directory:**
   ```bash
   mkdir Projects/MyProject
   mkdir Projects/MyProject/{UI,TS,SA,CL,Schemas,Plugins}
   ```

2. **Update ProjectsSchema.json:**
   ```json
   {
       "name": "MyProject",
       "dir": "MyProject",
       "UI": {
           "utilities": [],
           "globals": []
       },
       "TS": {
           "botModules": []
       }
   }
   ```

3. **Add Modules:**
   - Create modules following naming conventions
   - Add to schema

4. **Test:**
   - Restart platform
   - Verify modules loaded: `console.log(UI.projects.myProject)`

### Debugging Issues

**Backend Issues:**

```bash
# Check logs
tail -f Log-Files/Platform-Client.log

# Run with verbose output
node platform
# Watch terminal for errors
```

**Frontend Issues:**

```javascript
// Browser console
console.log(UI)  // Check if modules loaded
console.log(UI.projects.foundations)

// Check event flow
// Look for WebSocket connection errors
```

**Task Execution Issues:**

```bash
# Check TaskServer logs
tail -f Log-Files/Task-Server-*.log

# Check data storage
ls -la Data-Storage/Project/Bot/Exchange/Market/
```

**Performance Issues:**

```bash
# Use minMemo on low-RAM systems
node platform minMemo

# Check RAM usage
# Platform uses 85% of total RAM by default
```

---

## Important Notes for AI Assistants

### 🔴 Critical Guidelines

1. **Never Modify Core Architecture Without Understanding:**
   - The multi-project system is foundational
   - Event system is central to all communication
   - TaskServer isolation is critical for stability

2. **Always Follow Module Pattern:**
   - Use factory functions: `exports.newModuleName`
   - Return `thisObject` with public API
   - Use `initialize()` and `finalize()` lifecycle

3. **Schema-First Development:**
   - All UI nodes must have schemas
   - Update schemas before implementing features
   - Schemas drive UI behavior automatically

4. **Respect Project Boundaries:**
   - Foundations = core functionality
   - Other projects = optional features
   - Don't mix concerns across projects unnecessarily

5. **File Organization Matters:**
   - Follow strict naming conventions
   - Place files in correct project/context directory
   - Update `ProjectsSchema.json` when adding modules

### ⚠️ Common Pitfalls

1. **Don't Use Modern JS Patterns Inconsistently:**
   - Codebase primarily uses callbacks (not async/await)
   - No JSX/React patterns
   - RequireJS for module loading (not ES6 imports in browser)

2. **Don't Skip Error Handling:**
   - Always use try/catch
   - Always call callbacks with response objects
   - Always log errors with module name and stack trace

3. **Don't Hardcode Paths:**
   - Use `Environment.js` constants
   - Paths are relative to root directory

4. **Don't Break Backward Compatibility:**
   - Users have workspaces and data
   - Schema changes must be backward compatible
   - Provide migration paths when necessary

5. **Don't Assume Database:**
   - Everything is file-based
   - No SQL/NoSQL database
   - Data organized in directory hierarchy

### 🟢 Best Practices

1. **Read Existing Code First:**
   - Study similar modules before creating new ones
   - Follow existing patterns
   - Don't reinvent the wheel

2. **Test Thoroughly:**
   - Run platform after changes
   - Test relevant tutorials
   - Check browser and terminal consoles

3. **Document Changes:**
   - Update schemas with clear definitions
   - Add comments for complex logic
   - Update CLAUDE.md if architecture changes

4. **Keep It Simple:**
   - Avoid over-engineering
   - Don't add dependencies unnecessarily
   - Minimize complexity

5. **Community Focus:**
   - Remember this is community-driven
   - Changes should benefit users
   - Consider backward compatibility

### 🔍 When You're Stuck

1. **Search for Similar Implementations:**
   ```bash
   grep -r "similar pattern" Projects/
   ```

2. **Check Schemas:**
   - Look at `Projects/*/Schemas/App-Schema/`
   - Understand node relationships

3. **Trace Event Flow:**
   - Follow events from UI → Event Server → Backend
   - Check WebSocket messages

4. **Examine Data Files:**
   - Look at `Data-Storage/` to understand formats
   - JSON files are human-readable

5. **Ask in Community:**
   - Telegram: @superalgossupport
   - Discord: https://discord.gg/CGeKC6WQQb
   - GitHub Issues: https://github.com/Superalgos/Superalgos/issues

### 📚 Reference Resources

- **Website:** https://superalgos.org
- **Documentation:** https://docs.superalgos.org
- **GitHub:** https://github.com/Superalgos/Superalgos
- **YouTube:** https://www.youtube.com/channel/UCmYSGbB151xFQPNxj7KfKBg
- **Contributing:** https://docs.superalgos.org/contributing-to-superalgos.html

### 🎯 Quick Reference

**Start Platform:**
```bash
node platform                    # Full UI
node platform noBrowser          # Headless
node platform minMemo            # Low RAM
```

**Key Ports:**
- `34248` - HTTP Interface
- `18041` - WebSocket Interface

**Key Globals:**
```javascript
UI.projects.foundations          # UI modules
TS.projects.foundations          # TaskServer modules
SA.projects.foundations          # Shared modules
global.DEFAULT_OK_RESPONSE       # Standard responses
```

**Key Directories:**
```
Platform/Client/                 # Backend servers
Projects/Foundations/            # Core functionality
Data-Storage/                    # Runtime data
Log-Files/                       # Logs
```

**Key Files:**
```
platform.js                      # Entry point
Environment.js                   # Configuration
Projects/ProjectsSchema.json     # Module definitions
```

---

## Changelog

| Date | Version | Changes |
|------|---------|---------|
| 2026-01-08 | 1.0 | Initial creation - Comprehensive guide for AI assistants |

---

## Contributing to This Document

This document should be updated when:
- Architecture changes
- New subsystems are added
- Conventions change
- Common pitfalls are discovered
- New best practices emerge

**To update:**
1. Edit `CLAUDE.md`
2. Update "Last Updated" date
3. Add entry to Changelog
4. Commit with message: `Update CLAUDE.md: <brief description>`

---

**Remember:** Superalgos is a community project. Code with care, test thoroughly, and help make it better for everyone! 🚀
