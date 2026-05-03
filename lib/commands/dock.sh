#!/usr/bin/env bash
# Dock Android device via sshfs (USB or IP)
# Usage: phonelink dock

set -e

# Find lib directory (go up from lib/commands/ to project root)
SCRIPT_DIR="$(dirname "$(readlink -f "$0")")"
LIB_DIR="$(dirname "$SCRIPT_DIR")"

# Configuration
DOCK_DIR="/tmp/dock"
MOUNT_POINT="$DOCK_DIR/phonelink"
SYMLINK="$HOME/phonelink"

# SSH/Termux settings
TERMUX_SSH_PORT=8022
USB_FORWARD_PORT=2222
SSH_TIMEOUT=5

# SSHFS mount options
SSHFS_OPTS="-o reconnect,ServerAliveInterval=15,ServerAliveCountMax=3"
SSHFS_OPTS="$SSHFS_OPTS -o follow_symlinks,auto_cache,idmap=user"
SSHFS_OPTS="$SSHFS_OPTS -o StrictHostKeyChecking=no"

# Detect device
device=$("$LIB_DIR/internal/device-detect.sh")
if [ -z "$device" ]; then
    echo "Error: No device detected"
    exit 1
fi

type="${device%%:*}"
address="${device#*:}"

echo "Detected $type device: $address"

# Check if already mounted
if mountpoint -q "$MOUNT_POINT" 2>/dev/null; then
    echo "phonelink already docked at ~/phonelink"
    exit 0
fi

# Clean up stale symlink
if [ -L "$SYMLINK" ] && [ ! -e "$SYMLINK" ]; then
    rm "$SYMLINK"
fi

# Check for conflicts
if [ -e "$SYMLINK" ] && [ ! -L "$SYMLINK" ]; then
    echo "Error: ~/phonelink exists and is not a symlink"
    exit 1
fi

mkdir -p "$DOCK_DIR" "$MOUNT_POINT"

# Try SSH connection, start sshd if needed
get_termux_user() {
    local ssh_port="$1"
    local ssh_host="$2"
    ssh -p "$ssh_port" -o ConnectTimeout="$SSH_TIMEOUT" -o StrictHostKeyChecking=no "$ssh_host" "whoami" 2>/dev/null
}

# Handle USB vs IP connection
if [[ "$type" == "usb" ]]; then
    # Setup port forwarding
    echo "Setting up port forwarding..."
    adb -s "$address" forward tcp:$USB_FORWARD_PORT tcp:$TERMUX_SSH_PORT

    # Try SSH connection
    termux_user=$(get_termux_user $USB_FORWARD_PORT localhost)
    if [ -z "$termux_user" ]; then
        echo "Error: Cannot connect to Termux SSH (port $TERMUX_SSH_PORT)"
        echo "Required: Termux app installed with 'sshd' running"
        adb -s "$address" forward --remove tcp:$USB_FORWARD_PORT
        exit 1
    fi

    # Mount via sshfs
    echo "Mounting Termux filesystem..."
    sshfs "$termux_user@localhost:/data/data/com.termux/files/home" "$MOUNT_POINT" \
        -p $USB_FORWARD_PORT \
        $SSHFS_OPTS

elif [[ "$type" == "ip" ]]; then
    # Strip ADB port from address (SSH uses TERMUX_SSH_PORT, not ADB port)
    ssh_host="${address%%:*}"

    # Try SSH connection
    termux_user=$(get_termux_user $TERMUX_SSH_PORT "$ssh_host")
    if [ -z "$termux_user" ]; then
        echo "Error: Cannot connect to Termux SSH (port $TERMUX_SSH_PORT)"
        echo "Required: Termux app installed with 'sshd' running"
        exit 1
    fi

    # Mount via sshfs
    echo "Mounting Termux filesystem..."
    sshfs "$termux_user@$ssh_host:/data/data/com.termux/files/home" "$MOUNT_POINT" \
        -p $TERMUX_SSH_PORT \
        $SSHFS_OPTS
else
    echo "Error: Unknown device type: $type"
    exit 1
fi

# Create symlink
if mountpoint -q "$MOUNT_POINT"; then
    ln -sfn "$MOUNT_POINT" "$SYMLINK"
    echo "phonelink docked at ~/phonelink"
else
    echo "Error: Mount failed"
    rmdir "$MOUNT_POINT" 2>/dev/null
    exit 1
fi
