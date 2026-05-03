#!/usr/bin/env bash
# Router for phonelink commands

# Find lib directory
SCRIPT_DIR="$(dirname "$(readlink -f "$0")")"
LIB_DIR="$SCRIPT_DIR"

# TODO: Bootstrap from ~/.local/share/phonelink/lib when installed system-wide

if [[ ! -d "$LIB_DIR/commands" ]]; then
    echo "Error: phonelink lib directory not found at $LIB_DIR"
    exit 1
fi

# Route to command (default: connect)
# Check if $1 is a valid command, otherwise default to connect
command="${1:-connect}"

if [[ -x "$LIB_DIR/commands/${command}.sh" ]]; then
    shift || true
    exec "$LIB_DIR/commands/${command}.sh" "$@"
else
    # Not a valid command, default to connect with all args
    exec "$LIB_DIR/commands/connect.sh" "$@"
fi
