#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN="${INPUT_LEAP_BIN:-$SCRIPT_DIR/build/bin/input-leapc}"
SERVER_ADDRESS="${1:-${INPUT_LEAP_SERVER:-10.0.0.18}}"
SCREEN_NAME="${2:-${INPUT_LEAP_SCREEN_NAME:-$(hostname)}}"
DISPLAY_NAME="${INPUT_LEAP_DISPLAY:-${DISPLAY:-:0}}"
LOG_PATH="${INPUT_LEAP_LOG:-$HOME/.local/state/input-leap/client.log}"
DAEMON_MODE="${INPUT_LEAP_DAEMON_MODE:---daemon}"

usage() {
    cat <<EOF
Usage: $(basename "$0") [server-address] [screen-name]

Defaults:
  server-address: $SERVER_ADDRESS
  screen-name:    $SCREEN_NAME

Environment overrides:
  INPUT_LEAP_SERVER       Server address (default: $SERVER_ADDRESS)
  INPUT_LEAP_SCREEN_NAME  Screen name (default: $SCREEN_NAME)
  INPUT_LEAP_DISPLAY      X11 display (default: $DISPLAY_NAME)
  INPUT_LEAP_LOG          Log path (default: $LOG_PATH)
  INPUT_LEAP_BIN          input-leapc binary (default: $BIN)
  INPUT_LEAP_DAEMON_MODE  --daemon or --no-daemon (default: $DAEMON_MODE)
EOF
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
    usage
    exit 0
fi

if [[ ! -x "$BIN" ]]; then
    echo "Binary not found or not executable: $BIN" >&2
    exit 1
fi

mkdir -p "$(dirname "$LOG_PATH")"

exec env -i \
    HOME="$HOME" \
    USER="${USER:-$(id -un)}" \
    LOGNAME="${LOGNAME:-${USER:-$(id -un)}}" \
    SHELL="${SHELL:-/bin/bash}" \
    PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin" \
    DISPLAY="$DISPLAY_NAME" \
    XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}" \
    XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" \
    QT_QPA_PLATFORM=xcb \
    "$BIN" \
    --name "$SCREEN_NAME" \
    --use-x11 \
    --display "$DISPLAY_NAME" \
    --no-tray \
    --log "$LOG_PATH" \
    --restart \
    "$DAEMON_MODE" \
    "$SERVER_ADDRESS"
