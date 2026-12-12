# PST Community Scripts

One-command deployment utilities maintained by Perfect Smart Thing.

> **Status: bootstrap scaffold / pre-release.** Review and test scripts before running them on production systems.
>
> The first release establishes the installer framework. The OpenThai STT + Wyoming deployment is intentionally marked as a pending integration until its exact, tested service configuration is incorporated.

## Quick start

After publishing this repository as `PerfectSmartThing/pst-community-scripts` on GitHub:

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/PerfectSmartThing/pst-community-scripts/main/install.sh)"
```

Or run locally:

```bash
chmod +x install.sh
sudo ./install.sh
```

## Repository layout

- `install.sh` — interactive launcher
- `scripts/` — individual installers and utilities
- `lib/` — shared checks, logging, and helper functions
- `docs/` — deployment notes

## Safety

These scripts may install packages and create system services. Read the source before execution. Run as root only when required. Never put API keys, passwords, or tokens in this repository.

## Planned first application

**OpenThai 2.1 ASR Edge + Wyoming for Home Assistant**

The official model download and runtime instructions are documented by iApp:
https://iapp.co.th/en/docs/speech/speech-to-text/edge

The Wyoming adapter will be released only after a clean-install test on a fresh Debian VM and verification against Home Assistant's Wyoming integration.

## Contributing

Issues and pull requests are welcome. Please include OS version, hardware/VM type, logs with secrets removed, and reproduction steps.
