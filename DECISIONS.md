# Decisions

## External configuration

The service key, expected DNS server array, and required corporate match domains are supplied through a private property list. The public example uses documentation-only values. This keeps site details out of source, scripts, and tracked configuration.

## Exact server matching

The configured DNS server array must match in order. A changed VPN configuration therefore fails closed until an operator reviews and updates the private configuration.

## Conflict suspension

The daemon permits three successful corrections per rolling 60 seconds, then suspends writes on the next attempted correction until the VPN DNS entry disappears. It stays running to observe the reset without polling or launchd restart loops.
