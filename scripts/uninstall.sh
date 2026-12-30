#!/bin/sh
set -eu

if [ "$(id -u)" -ne 0 ] || [ "$#" -ne 0 ]; then
    echo "Usage: sudo scripts/uninstall.sh" >&2
    exit 1
fi

label=org.splitdns.bigip
if launchctl print "system/$label" >/dev/null 2>&1; then
    launchctl bootout "system/$label"
fi
rm -f "/Library/LaunchDaemons/$label.plist"
rm -f /usr/local/libexec/big-ip-vpn-splitdns
rm -f '/Library/Application Support/BigIPSplitDNS/config.plist'
rmdir '/Library/Application Support/BigIPSplitDNS' 2>/dev/null || true
