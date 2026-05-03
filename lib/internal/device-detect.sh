#!/usr/bin/env bash
# Detects ADB devices with priority: USB first, then IP-based, then config fallback
# Returns: "usb:SERIAL" or "ip:ADDRESS" or exits with error

CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/phonelink"
CONFIG_FILE="$CONFIG_DIR/config"

# Query and save phone's IPs for wireless fallback
save_wireless_config() {
    echo "Configuring wireless debugging..." >&2

    # Enable wireless debugging on port 5555 first
    adb tcpip 5555 >&2
    sleep 1  # Wait for it to process

    # Query IPs from phone
    vpn_ip=$(adb shell "ip addr show tun0 2>/dev/null | grep 'inet ' | awk '{print \$2}' | cut -d'/' -f1")
    wifi_ip=$(adb shell "ip addr show wlan0 2>/dev/null | grep 'inet ' | awk '{print \$2}' | cut -d'/' -f1")

    # Save to config
    mkdir -p "$CONFIG_DIR"
    > "$CONFIG_FILE"
    if [[ -n "$vpn_ip" ]]; then
        echo "VPN_IP=$vpn_ip:5555" >> "$CONFIG_FILE"
        echo "  VPN: $vpn_ip:5555" >&2
    fi
    if [[ -n "$wifi_ip" ]]; then
        echo "WIFI_IP=$wifi_ip:5555" >> "$CONFIG_FILE"
        echo "  WiFi: $wifi_ip:5555" >&2
    fi
}

# Get devices, skip header line, filter out offline/unauthorized
devices=$(adb devices | tail -n +2 | grep -E "device$" | awk '{print $1}')

# Separate USB and IP devices
usb_device=""
ip_device=""

if [[ -n "$devices" ]]; then
    while IFS= read -r device; do
        if [[ "$device" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+:[0-9]+$ ]]; then
            # IP-based device (format: xxx.xxx.xxx.xxx:port)
            [[ -z "$ip_device" ]] && ip_device="$device"
        else
            # USB device (serial number)
            [[ -z "$usb_device" ]] && usb_device="$device"
        fi
    done <<< "$devices"
fi

# Priority: USB > IP - return with type prefix
if [[ -n "$usb_device" ]]; then
    # USB detected - save wireless IPs for future use
    save_wireless_config
    echo "usb:$usb_device"
    exit 0
elif [[ -n "$ip_device" ]]; then
    echo "ip:$ip_device"
    exit 0
fi

# Fallback: Try saved IPs from config (VPN first, then WiFi)
if [[ -f "$CONFIG_FILE" ]]; then
    # Try VPN IP first (if exists)
    vpn_ip=$(grep -E "^VPN_IP=" "$CONFIG_FILE" | cut -d'=' -f2)
    if [[ -n "$vpn_ip" ]]; then
        if adb connect "$vpn_ip" >/dev/null 2>&1; then
            echo "ip:$vpn_ip"
            exit 0
        fi
    fi

    # Fallback to WiFi IP
    wifi_ip=$(grep -E "^WIFI_IP=" "$CONFIG_FILE" | cut -d'=' -f2)
    if [[ -n "$wifi_ip" ]]; then
        if adb connect "$wifi_ip" >/dev/null 2>&1; then
            echo "ip:$wifi_ip"
            exit 0
        fi
    fi

    # Legacy support: try old DEVICE_IP format
    device_ip=$(grep -E "^DEVICE_IP=" "$CONFIG_FILE" | cut -d'=' -f2)
    if [[ -n "$device_ip" ]]; then
        if adb connect "$device_ip" >/dev/null 2>&1; then
            echo "ip:$device_ip"
            exit 0
        fi
    fi
fi

exit 1
