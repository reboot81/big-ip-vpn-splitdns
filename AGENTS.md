# Repository instructions

- Keep code and documentation in English.
- Preserve the small Swift Package structure and keep DNS transformation separate from SystemConfiguration integration.
- Keep site-specific store keys, addresses, and domains out of tracked files. Use `config.plist` locally.
- Do not install or activate the LaunchDaemon during development.
- Build and run tests before committing. Do not push without an explicitly specified remote.
