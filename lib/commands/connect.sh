#!/usr/bin/env bash
# Connect to Android device via scrcpy
# Usage: phonelink connect [OPTIONS] [IP]

# Find lib directory
SCRIPT_DIR="$(dirname "$(readlink -f "$0")")"
LIB_DIR="$(dirname "$SCRIPT_DIR")"
PROJECT_ROOT="$(dirname "$LIB_DIR")"

# Parse flags and IP argument
desktop=false
mute=false
cursor=false
device_ip=""

for arg in "$@"; do
    case "$arg" in
        --desktop) desktop=true ;;
        --mute) mute=true ;;
        --cursor|--mouse) cursor=true ;;
        --help)
            cat <<EOF
Usage: phonelink connect [OPTIONS] [IP]

Connect to Android device via scrcpy.

Options:
  -d, --desktop     Virtual display mode (720x1280)
  -m, --mute        Mute audio
  -c, --mouse       Enable cursor/mouse (UHID)
  -h, --help        Show this help
EOF
            exit 0
            ;;
        -*)
            # Parse combined short flags char-by-char (-dm, -dmc, etc.)
            flags="${arg#-}"
            for (( i=0; i<${#flags}; i++ )); do
                c="${flags:$i:1}"
                case "$c" in
                    d) desktop=true ;;
                    m) mute=true ;;
                    c) cursor=true ;;
                    h)
                        cat <<EOF
Usage: phonelink connect [OPTIONS] [IP]

Connect to Android device via scrcpy.

Options:
  -d, --desktop     Virtual display mode (720x1280)
  -m, --mute        Mute audio
  -c, --mouse       Enable cursor/mouse (UHID)
  -h, --help        Show this help
EOF
                        exit 0
                        ;;
                    *) echo "Error: Unknown flag -$c"; exit 1 ;;
                esac
            done
            ;;
        *)
            if [[ "$arg" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
                device_ip="$arg"
            else
                echo "Error: Unknown argument '$arg'"; exit 1
            fi
            ;;
    esac
done

# Save IP to config if provided (supports IP or IP:PORT)
if [[ -n "$device_ip" ]]; then
    CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/phonelink"
    CONFIG_FILE="$CONFIG_DIR/config"

    # Add default port if not specified
    if [[ ! "$device_ip" =~ :[0-9]+$ ]]; then
        device_ip="$device_ip:5555"
    fi

    mkdir -p "$CONFIG_DIR"
    echo "DEVICE_IP=$device_ip" > "$CONFIG_FILE"
    echo "Saved $device_ip to config"
fi

# Detect device (returns "usb:SERIAL" or "ip:ADDRESS")
device_info=$("$LIB_DIR/internal/device-detect.sh")
if [[ -z "$device_info" ]]; then
    echo "Error: No ADB devices found. Connect via USB or ensure device is on network."
    exit 1
fi

# Parse type and device from lib output
IFS=':' read -r device_type device <<< "$device_info"

# Build scrcpy command
scrcpy_args="--render-driver=opengl --max-fps=60 --video-bit-rate=8M"

# Add audio unless muted
[[ "$mute" == false ]] && scrcpy_args="$scrcpy_args --audio-dup"

# Add desktop display if requested
[[ "$desktop" == true ]] && scrcpy_args="$scrcpy_args --new-display=720x1280"

# Add cursor/mouse mode if requested
[[ "$cursor" == true ]] && scrcpy_args="$scrcpy_args --mouse=uhid"

# Connect and launch based on device type
if [[ "$device_type" == "ip" ]]; then
    echo "Connecting to $device..."
    adb connect "$device" && scrcpy $scrcpy_args
else
    echo "Using USB device: $device"
    scrcpy -s "$device" $scrcpy_args
fi
