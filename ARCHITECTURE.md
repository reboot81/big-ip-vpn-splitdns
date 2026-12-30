# Architecture

`SplitDNSCore` validates a local property list and transforms a single DNS dictionary. It requires the configured server list and match domains before removing only empty strings. Domain values are compared exactly and preserved. The transformation returns a result that distinguishes missing, unexpected, unchanged, and updated entries.

`SplitDNSDaemon` subscribes to the exact configured Dynamic Store key with SystemConfiguration, reconciles once at startup, and handles subsequent notifications on its run loop. It writes only an updated dictionary. A resulting self-notification finds no change and performs no write. A rolling 60-second counter suspends corrections after repeated conflicts; disappearance of the entry resets the counter.

The LaunchDaemon runs as root because changing Dynamic Store DNS state requires privilege. Launchd restarts it after an unexpected exit, with a 60-second throttle. The installer stores configuration readable only by root. The program does not interact with routing or other services.
