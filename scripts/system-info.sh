#!/usr/bin/env bash
set -Eeuo pipefail
HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=lib/common.sh
source "${HERE}/lib/common.sh"

printf '\nPST System Diagnostic\n=====================\n'
printf 'OS: '; detect_os
printf 'Kernel: '; uname -srmo
printf 'Hostname: %s\n' "$(hostname)"
printf 'Architecture: %s\n' "$(dpkg --print-architecture 2>/dev/null || uname -m)"
printf 'CPU: %s\n' "$(grep -m1 'model name' /proc/cpuinfo 2>/dev/null | cut -d: -f2- | xargs || echo Unknown)"
printf '\nMemory:\n'; free -h 2>/dev/null || true
printf '\nDisk:\n'; df -hT / 2>/dev/null || true
printf '\nVirtualization:\n'
if command -v systemd-detect-virt >/dev/null 2>&1; then
  systemd-detect-virt || true
else
  echo "systemd-detect-virt not installed"
fi
printf '\nNetwork addresses:\n'
hostname -I 2>/dev/null || true
printf '\n'
