#!/bin/sh
# tailscale-cgnat-keeper installer for OpenWrt
# Usage: sh install.sh

set -e

REPO_RAW="https://raw.githubusercontent.com/hyseason82/tailscale-cgnat-keeper/main"

echo "Installing tailscale-cgnat-keeper..."

# Download main script
echo "  -> /usr/bin/ts-keeper.sh"
wget -qO /usr/bin/ts-keeper.sh "$REPO_RAW/scripts/ts-keeper.sh" || {
    echo "Failed to download ts-keeper.sh" >&2
    exit 1
}
chmod +x /usr/bin/ts-keeper.sh

# Download init.d service
echo "  -> /etc/init.d/ts-keeper"
wget -qO /etc/init.d/ts-keeper "$REPO_RAW/scripts/init.d-ts-keeper" || {
    echo "Failed to download init.d-ts-keeper" >&2
    exit 1
}
chmod +x /etc/init.d/ts-keeper

# Create config if not exists
if [ ! -f /etc/tailscale-cgnat-keeper.conf ]; then
    echo "  -> /etc/tailscale-cgnat-keeper.conf (example)"
    wget -qO /etc/tailscale-cgnat-keeper.conf "$REPO_RAW/scripts/tailscale-cgnat-keeper.conf.example" || {
        echo "Failed to download config example" >&2
        exit 1
    }
    echo ""
    echo "================================================================"
    echo "  IMPORTANT: Edit /etc/tailscale-cgnat-keeper.conf and set"
    echo "  the TARGETS variable to your Tailscale device hostnames."
    echo "================================================================"
fi

# Enable and start
/etc/init.d/ts-keeper enable
echo ""
echo "Installation complete."
echo ""
echo "Next steps:"
echo "  1. vi /etc/tailscale-cgnat-keeper.conf  # set TARGETS"
echo "  2. /etc/init.d/ts-keeper start"
echo "  3. tail -f /tmp/ts-keeper.log           # watch logs"
