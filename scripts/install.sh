#!/bin/sh
set -eu

if [ "$(id -u)" -ne 0 ] || [ "$#" -ne 1 ]; then
    echo "Usage: sudo scripts/install.sh /path/to/private-config.plist" >&2
    exit 1
fi

config_source=$1
case "$config_source" in
    /*) ;;
    *) config_source="$(pwd)/$config_source" ;;
esac
cd "$(dirname "$0")/.."
binary=.build/release/big-ip-vpn-splitdns
label=org.splitdns.bigip
plist=/Library/LaunchDaemons/$label.plist
destination='/Library/Application Support/BigIPSplitDNS'

if [ ! -f "$config_source" ] || [ -L "$config_source" ] || [ ! -x "$binary" ]; then
    echo "Build first and provide a regular, private configuration file." >&2
    exit 1
fi
"$binary" --config "$config_source" --check-config

if launchctl print "system/$label" >/dev/null 2>&1; then
    launchctl bootout "system/$label"
fi
install -d -o root -g wheel -m 700 "$destination"
install -o root -g wheel -m 600 "$config_source" "$destination/config.plist"
install -d -o root -g wheel -m 755 /usr/local/libexec
install -o root -g wheel -m 755 "$binary" /usr/local/libexec/big-ip-vpn-splitdns
install -o root -g wheel -m 644 "launchd/$label.plist" "$plist"
launchctl bootstrap system "$plist"
launchctl print "system/$label"
