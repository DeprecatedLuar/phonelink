#!/usr/bin/env bash
# Show phonelink help
# Usage: phonelink help

cat <<'EOF'
phonelink - Android device control via scrcpy and ADB

Usage: phonelink [COMMAND] [OPTIONS]

Commands:
  connect [OPTIONS] [IP]  Connect to device via scrcpy (default)
  dock                    Mount device filesystem via sshfs to ~/phonelink
  undock                  Unmount device filesystem
  status                  Show current device and dock state
  help                    Show this help message

Connect Options:
  -d, --desktop           Virtual display mode (720x1280)
  -m, --mute              Mute audio
  -c, --mouse             Enable cursor/mouse mode (UHID)
  -h, --help              Show connect command help

Examples:
  phonelink               Connect to device (auto-detect USB/IP)
  phonelink -dm           Connect with desktop mode and muted audio
  phonelink connect 192.168.1.100
                          Save IP and connect to specific device
  phonelink dock          Mount device filesystem to ~/phonelink
  phonelink status        Show connection and dock state

Device Detection:
  - USB devices (via serial) are preferred
  - Falls back to IP devices (network ADB)
  - Uses saved IPs from config if no active devices
  - Config stored at ~/.config/phonelink/config

Requirements:
  - adb (Android Debug Bridge)
  - scrcpy (for screen mirroring)
  - sshfs + Termux with sshd (for dock/undock)
EOF
