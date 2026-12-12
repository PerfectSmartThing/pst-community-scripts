# Roadmap

## Bootstrap 0.1
- [x] Repository structure
- [x] One-command launcher
- [x] Shared logging and OS helper functions
- [x] Basic system diagnostic
- [ ] OpenThai 2.1 ASR Edge + Wyoming installer
- [ ] Fresh Debian VM end-to-end test
- [ ] Service health check and uninstall flow

## Release requirements for each installer
1. Supported OS and version are declared.
2. Existing data/configuration is backed up before modification.
3. Re-running the installer is safe (idempotent where practical).
4. Failures produce actionable logs and do not silently continue.
5. Secrets are requested interactively or read from a protected file; never embedded in source.
6. Install, update, status, and uninstall behavior is documented.
