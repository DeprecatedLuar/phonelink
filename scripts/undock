#!/usr/bin/env bash
# Undock Android device (unmount sshfs)
# Usage: phonelink run undock

MOUNT_POINT="/tmp/dock/phonelink"
SYMLINK="$HOME/phonelink"

if ! mountpoint -q "$MOUNT_POINT" 2>/dev/null; then
    echo "phonelink not docked"
    exit 0
fi

echo "Undocking phonelink..."
fusermount -uz "$MOUNT_POINT"

# Remove symlink
if [ -L "$SYMLINK" ]; then
    rm "$SYMLINK"
fi

# Clean up mount point
rmdir "$MOUNT_POINT" 2>/dev/null

# Remove port forwarding if exists (safe to fail)
adb forward --remove tcp:2222 2>/dev/null || true

echo "phonelink undocked"
