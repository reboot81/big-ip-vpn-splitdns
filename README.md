# BIG-IP VPN split DNS for macOS

A small LaunchDaemon watches one configured F5 BIG-IP Dynamic Store DNS entry. When the expected VPN DNS servers and match domains are present, it removes empty strings from `SupplementalMatchDomains`. Other keys and nonempty domains are preserved. It does not change routes, DNS server addresses, or `/etc/resolver` files.

This changes VPN supplied DNS state. Obtain authorization under your organization's VPN and security policies before deployment. Install and activation are explicit; building does not install anything.

## Requirements

- macOS 13 or later
- Swift toolchain and Apple SystemConfiguration framework
- An F5 BIG-IP connection with the described empty match domain behavior
- Local DNS configured separately for public names and any local resolver files

## Configure

Copy `config.example.plist` to `config.plist` and edit the three values for your environment. `config.plist` is ignored by Git. Never commit a configuration containing private network details. `storeKey` must identify exactly one `State:/Network/Service/<service>/DNS` entry. `expectedServers` must match its `ServerAddresses` array in order. Every `expectedDomains` value must appear in `SupplementalMatchDomains` exactly, including whitespace. These are entry validation values; the daemon preserves them rather than assigning new DNS routing.

Inspect your VPN entry with `scutil` before setting these values. The example uses documentation-only names and addresses.

## Build and test

```sh
scripts/build.sh
swift test
.build/release/big-ip-vpn-splitdns --config config.plist --check-config
.build/release/big-ip-vpn-splitdns --config config.plist --dry-run --once
```

The final command reads the current Dynamic Store entry once without writing. For an event-driven dry run, omit `--once`; stop it with Ctrl-C. The unit tests run without a VPN.

## Install and remove

```sh
sudo scripts/install.sh "$PWD/config.plist"
sudo launchctl print system/org.splitdns.bigip
sudo scripts/uninstall.sh
```

Installation copies the validated configuration with root-only permissions, the executable to `/usr/local/libexec`, and the plist to `/Library/LaunchDaemons`, then runs `launchctl bootstrap`. Reinstallation first uses `launchctl bootout` for this label. Uninstallation uses `bootout` and removes only these installed files. It does not undo DNS state already written to the Dynamic Store; BIG-IP or a VPN reconnection will refresh that state.

## Verify on an authorized VPN

After connecting and reconnecting, inspect `scutil --dns`, resolve a local host and an internal host if your VPN uses one, and inspect a public lookup with `dscacheutil -q host -a name example.com`. Compare `route -n get 1.1.1.1` before and after. Use a packet capture and your local DNS server's query log to confirm where public and local DNS traffic goes. Unified Logging entries use subsystem `org.splitdns.bigip`:

```sh
log stream --level info --predicate 'subsystem == "org.splitdns.bigip"'
log show --info --last 15m --predicate 'subsystem == "org.splitdns.bigip"'
```

The daemon does not itself configure local DNS. Correct public and local name resolution depends on the existing macOS DNS setup and VPN policy. Do not rely on `dscacheutil` alone to establish which server answered; inspect DNS traffic.

## Limitations

Unexpected entry types, server lists, or missing configured match domains are left untouched. After three successful corrections within 60 seconds, another conflict suspends further writes until the entry disappears, typically on VPN disconnect. This prevents a persistent write fight; restart the daemon only after investigating the conflict. The daemon does not poll. Live VPN reconnect, routing, and packet capture acceptance checks require an authorized environment and are not covered by unit tests.
