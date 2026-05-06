#!/bin/sh
# tailscale-cgnat-keeper uninstaller

echo "Uninstalling tailscale-cgnat-keeper..."

if [ -f /etc/init.d/ts-keeper ]; then
    /etc/init.d/ts-keeper stop 2>/dev/null
    /etc/init.d/ts-keeper disable 2>/dev/null
    rm -f /etc/init.d/ts-keeper
fi

rm -f /usr/bin/ts-keeper.sh
rm -f /tmp/ts-keeper.log

echo "Removed:"
echo "  /etc/init.d/ts-keeper"
echo "  /usr/bin/ts-keeper.sh"
echo "  /tmp/ts-keeper.log"
echo ""
echo "Config file kept at /etc/tailscale-cgnat-keeper.conf"
echo "Remove it manually if no longer needed."
