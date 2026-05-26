#!/usr/bin/env bash

set -euo pipefail

detect_default_address() {
    ip -o -4 route get 1.1.1.1 2>/dev/null | awk '{for (i = 1; i <= NF; ++i) if ($i == "src") { print $(i + 1); exit }}'
}

local_ipv4_addresses() {
    ip -o -4 addr show | awk '{print $4}' | cut -d/ -f1
}

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN="${INPUT_LEAP_BIN:-$SCRIPT_DIR/build/bin/input-leaps}"
DEFAULT_ADDRESS="$(detect_default_address || true)"
SERVER_ADDRESS="${INPUT_LEAP_ADDRESS:-${DEFAULT_ADDRESS:-0.0.0.0}}"
SCREEN_NAME="${INPUT_LEAP_SCREEN_NAME:-$(hostname)}"
DISPLAY_NAME="${INPUT_LEAP_DISPLAY:-${DISPLAY:-:0}}"
CONFIG_PATH="${INPUT_LEAP_CONFIG:-$HOME/.config/InputLeap/headless-server.conf}"
LOG_PATH="${INPUT_LEAP_LOG:-$HOME/.local/state/input-leap/headless-server.log}"

usage() {
    cat <<EOF
Usage: $(basename "$0") [start|stop|restart|status|foreground]

Environment overrides:
  INPUT_LEAP_ADDRESS      Server bind address (default: $SERVER_ADDRESS)
  INPUT_LEAP_SCREEN_NAME  Screen name in config (default: $SCREEN_NAME)
  INPUT_LEAP_DISPLAY      X11 display (default: $DISPLAY_NAME)
  INPUT_LEAP_CONFIG       Config path (default: $CONFIG_PATH)
  INPUT_LEAP_LOG          Log path (default: $LOG_PATH)
  INPUT_LEAP_BIN          input-leaps binary (default: $BIN)
EOF
}

ensure_paths() {
    mkdir -p "$(dirname "$CONFIG_PATH")" "$(dirname "$LOG_PATH")"
}

ensure_config() {
    ensure_paths

    if [[ -f "$CONFIG_PATH" ]]; then
        return
    fi

    cat >"$CONFIG_PATH" <<EOF
section: screens
	$SCREEN_NAME:
end

section: aliases
end

section: links
	$SCREEN_NAME:
end

section: options
	address = $SERVER_ADDRESS
	clipboardSharing = true
end
EOF

    echo "Created default config at $CONFIG_PATH"
    echo "Add client screens and links there before expecting cursor switching."
}

validate_bind_address() {
    local address_found

    if [[ "$SERVER_ADDRESS" == "0.0.0.0" ]]; then
        return
    fi

    address_found="$(local_ipv4_addresses | grep -Fx -- "$SERVER_ADDRESS" || true)"
    if [[ -n "$address_found" ]]; then
        return
    fi

    echo "Requested bind address is not configured on this machine: $SERVER_ADDRESS" >&2
    echo "Local IPv4 addresses:" >&2
    local_ipv4_addresses | sed 's/^/  - /' >&2
    echo "Set INPUT_LEAP_ADDRESS to one of those addresses, or to 0.0.0.0 to listen on all interfaces." >&2
    exit 1
}

build_env() {
    env -i \
        HOME="$HOME" \
        USER="${USER:-$(id -un)}" \
        LOGNAME="${LOGNAME:-${USER:-$(id -un)}}" \
        SHELL="${SHELL:-/bin/bash}" \
        PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin" \
        DISPLAY="$DISPLAY_NAME" \
        XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}" \
    XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" \
    "$@"
}

is_running() {
    ps -eo pid=,args= | grep -F -- "$BIN --address $SERVER_ADDRESS --config $CONFIG_PATH" | grep -Fv grep >/dev/null
}

print_status() {
    if is_running; then
        ps -eo pid=,args= | grep -F -- "$BIN --address $SERVER_ADDRESS --config $CONFIG_PATH" | grep -Fv grep
    else
        echo "input-leaps is not running"
    fi
}

start_server() {
    if [[ ! -x "$BIN" ]]; then
        echo "Binary not found or not executable: $BIN" >&2
        exit 1
    fi

    validate_bind_address
    ensure_config

    if is_running; then
        echo "input-leaps is already running"
        print_status
        return
    fi

    build_env "$BIN" \
        --address "$SERVER_ADDRESS" \
        --config "$CONFIG_PATH" \
        --name "$SCREEN_NAME" \
        --use-x11 \
        --display "$DISPLAY_NAME" \
        --no-tray \
        --log "$LOG_PATH" \
        --daemon

    echo "Started input-leaps"
    print_status
    echo "Log: $LOG_PATH"
    echo "Config: $CONFIG_PATH"
}

stop_server() {
    local pids

    pids="$(ps -eo pid=,args= | grep -F -- "$BIN --address $SERVER_ADDRESS --config $CONFIG_PATH" | grep -Fv grep | awk '{print $1}')"

    if [[ -z "$pids" ]]; then
        echo "input-leaps is not running"
        return
    fi

    echo "$pids" | xargs -r kill
    echo "Stopped input-leaps"
}

foreground_server() {
    if [[ ! -x "$BIN" ]]; then
        echo "Binary not found or not executable: $BIN" >&2
        exit 1
    fi

    validate_bind_address
    ensure_config

    build_env "$BIN" \
        --address "$SERVER_ADDRESS" \
        --config "$CONFIG_PATH" \
        --name "$SCREEN_NAME" \
        --use-x11 \
        --display "$DISPLAY_NAME" \
        --no-tray \
        --log "$LOG_PATH" \
        --no-daemon
}

main() {
    case "${1:-start}" in
        start)
            start_server
            ;;
        stop)
            stop_server
            ;;
        restart)
            stop_server || true
            start_server
            ;;
        status)
            print_status
            ;;
        foreground)
            foreground_server
            ;;
        -h|--help|help)
            usage
            ;;
        *)
            usage >&2
            exit 1
            ;;
    esac
}

main "$@"