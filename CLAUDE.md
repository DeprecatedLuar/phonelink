# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**phonelink** is a modular Android device control tool built around scrcpy (screen mirroring) and ADB automation. It provides intelligent device detection, network setup automation, and a plugin-style script system.

## Architecture

### Core Components

**`phonelink` (main executable)**
- Entry point that handles both direct scrcpy connections and script delegation
- Implements modular flag system for display modes, audio, and cursor control
- Device-agnostic: automatically detects and connects via USB or IP (delegated to lib)
- Two modes:
  - Default: Direct scrcpy connection with auto-detected device
  - `phonelink run <script>`: Delegates to scripts in `scripts/` directory

**`lib/device-detect`**
- Single-responsibility library for ADB device detection
- Returns tagged output: `"usb:SERIAL"` or `"ip:ADDRESS"`
- Priority logic: USB devices preferred over IP-based connections
- Main script does zero parsing—all detection logic lives here

**`scripts/` directory**
- Executable automation scripts invoked via `phonelink run <name>`
- Currently contains `network-up` for automated VPN/SSH setup
- New scripts can be added without modifying main executable

### Data Flow

```
User invokes phonelink
    ↓
lib/device-detect runs → returns "usb:SERIAL" or "ip:ADDRESS"
    ↓
Main script splits on ':' to get type + device
    ↓
If USB: scrcpy -s <device>
If IP:  adb connect <ip> && scrcpy
```

## Usage Patterns

### Main Script Flags

```bash
phonelink              # Default: full resolution, audio enabled
phonelink -d           # Desktop mode (720x1280 virtual display)
phonelink -m           # Mute audio
phonelink -c           # Enable cursor/mouse mode (UHID)
phonelink -dm          # Combined flags work
```

**Important flag behavior:**
- Default is full resolution (no virtual display)
- `--desktop/-d` creates a 720x1280 virtual display
- Flags use combined short syntax (`-dm` = desktop + mute)

### Script System

```bash
phonelink run network-up    # Launch network automation
phonelink run <script-name> # Any script in scripts/ directory
```

Scripts are executed directly (`exec`), so they inherit environment and can be written in any language with shebang.

### Device Detection Priority

1. **USB devices** (serial numbers) are always preferred
2. **IP devices** (format: `xxx.xxx.xxx.xxx:port`) used as fallback
3. Returns first match in each category
4. Devices must be in `device` state (filters out offline/unauthorized)

## Key Implementation Details

### ADB Automation Patterns

**Screen tap coordinates** (`scripts/network-up`):
- Uses device-specific pixel coordinates for UI automation
- Tailscale toggle: `adb shell input tap 540 1765`
- ZeroTier switch: `adb shell input tap 999 386`
- Coordinates obtained from `ui.xml` (Android UI hierarchy dump)

**Text input via ADB:**
```bash
adb shell input text "command && exit"  # Spaces work in quoted strings
adb shell input keyevent KEYCODE_ENTER  # Simulate key presses
```

**App launching methods:**
```bash
# Method 1: monkey (for activities)
adb shell monkey -p <package> -c android.intent.category.LAUNCHER 1

# Method 2: am start (for specific activities)
adb shell am start -n <package>/<activity>
```

### Modular Design Principles

When adding functionality:
1. **Single responsibility**: Each lib script should do one thing
2. **Tagged output**: Return `"type:value"` for caller to parse simply
3. **No duplication**: Parsing/detection logic lives in lib, never in main script
4. **Composability**: New scripts in `scripts/` work without touching main executable

### UI Automation Reference

`ui.xml` contains Android UI hierarchy dump from ZeroTier app. Use this pattern to find tap coordinates:

```bash
# Dump current UI hierarchy
adb exec-out uiautomator dump /dev/tty > ui.xml

# Find element bounds in XML
grep "text=\"Button Name\"" ui.xml
# bounds="[x1,y1][x2,y2]" → tap at center: ((x1+x2)/2, (y1+y2)/2)
```

## Development Commands

### Testing Device Detection

```bash
# See what lib/device-detect returns
./lib/device-detect

# Check raw ADB devices
adb devices
```

### Adding New Automation Scripts

1. Create executable in `scripts/`
2. Name without extension: `scripts/my-script`
3. Add shebang: `#!/usr/bin/env bash`
4. Make executable: `chmod +x scripts/my-script`
5. Use: `phonelink run my-script`

### Debugging Scrcpy Connection

```bash
# Test USB connection manually
scrcpy -s <serial>

# Test IP connection manually
adb connect <ip>:5555
scrcpy

# Check scrcpy args being used
# Edit phonelink and add: echo $scrcpy_args before exec
```
