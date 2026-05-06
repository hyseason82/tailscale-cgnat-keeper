#!/bin/sh
# tailscale-cgnat-keeper
# Keep Tailscale direct connections alive behind CGNAT
# https://github.com/hyseason82/tailscale-cgnat-keeper

CONFIG_FILE="${CONFIG_FILE:-/etc/tailscale-cgnat-keeper.conf}"
LOG_FILE="${LOG_FILE:-/tmp/ts-keeper.log}"
LOG_MAX_LINES="${LOG_MAX_LINES:-200}"
INTERVAL="${INTERVAL:-30}"
PING_TIMEOUT="${PING_TIMEOUT:-5}"
TAILSCALE_BIN="${TAILSCALE_BIN:-/usr/sbin/tailscale}"

# Load config if exists
[ -f "$CONFIG_FILE" ] && . "$CONFIG_FILE"

if [ -z "$TARGETS" ]; then
    echo "Error: TARGETS not set. Edit $CONFIG_FILE or set TARGETS env var." >&2
    exit 1
fi

if [ ! -x "$TAILSCALE_BIN" ]; then
    echo "Error: tailscale binary not found at $TAILSCALE_BIN" >&2
    exit 1
fi

log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') $*" >> "$LOG_FILE"
}

rotate_log() {
    if [ -f "$LOG_FILE" ]; then
        tail -n "$LOG_MAX_LINES" "$LOG_FILE" > "${LOG_FILE}.tmp" 2>/dev/null && \
            mv "${LOG_FILE}.tmp" "$LOG_FILE"
    fi
}

ping_one() {
    peer="$1"
    result=$(timeout "$PING_TIMEOUT" "$TAILSCALE_BIN" ping -c 1 "$peer" 2>&1 | head -1)
    [ -z "$result" ] && result="offline or timeout"
    log "$peer: $result"
}

log "=== keeper started ==="

while true; do
    for target in $TARGETS; do
        ping_one "$target" &
    done
    wait
    rotate_log
    sleep "$INTERVAL"
done
