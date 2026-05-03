#!/usr/bin/env bash
# Show phonelink status
# Usage: phonelink status

SCRIPT_DIR="$(dirname "$(readlink -f "$0")")"
LIB_DIR="$(dirname "$SCRIPT_DIR")"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/phonelink"
CONFIG_FILE="$CONFIG_DIR/config"
MOUNT_POINT="/tmp/dock/phonelink"

# Device detection
device=$("$LIB_DIR/internal/device-detect.sh" 2>/dev/null)
if [[ -n "$device" ]]; then
    type="${device%%:*}"
    address="${device#*:}"
    echo "Device: $type ($address)"
else
    echo "Device: none"
fi

# Dock state
if mountpoint -q "$MOUNT_POINT" 2>/dev/null; then
    echo "Dock: mounted at ~/phonelink"
else
    echo "Dock: not mounted"
fi

# Saved IPs
if [[ -f "$CONFIG_FILE" ]]; then
    echo ""
    echo "Saved IPs:"
    vpn_ip=$(grep -E "^VPN_IP=" "$CONFIG_FILE" 2>/dev/null | cut -d'=' -f2)
    wifi_ip=$(grep -E "^WIFI_IP=" "$CONFIG_FILE" 2>/dev/null | cut -d'=' -f2)
    device_ip=$(grep -E "^DEVICE_IP=" "$CONFIG_FILE" 2>/dev/null | cut -d'=' -f2)

    [[ -n "$vpn_ip" ]] && echo "  VPN: $vpn_ip"
    [[ -n "$wifi_ip" ]] && echo "  WiFi: $wifi_ip"
    [[ -n "$device_ip" ]] && echo "  Legacy: $device_ip"

    # If no IPs found, say so
    if [[ -z "$vpn_ip" && -z "$wifi_ip" && -z "$device_ip" ]]; then
        echo "  (none configured)"
    fi
fi
