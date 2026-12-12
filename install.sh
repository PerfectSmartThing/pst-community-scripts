#!/usr/bin/env bash
set -Eeuo pipefail

PST_VERSION="0.1.0-bootstrap"
PST_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${PST_ROOT}/lib/common.sh"

show_banner() {
  cat <<'BANNER'
 ____  ____ _____
|  _ \\/ ___|_   _|
| |_) \\___ \\ | |
|  __/ ___) || |
|_|   |____/ |_|

 PERFECT SMART THING
 Community Scripts
BANNER
  printf 'Version: %s\\n\\n' "$PST_VERSION"
}

main_menu() {
  while true; do
    show_banner
    cat <<'MENU'
  1) System information (diagnostic)
  2) OpenThai STT + Wyoming (not released yet)
  Q) Quit

MENU
    read -r -p "Select an option: " choice
    case "${choice,,}" in
      1) "${PST_ROOT}/scripts/system-info.sh"; read -r -p "Press Enter to continue..." _ ;;
      2) log_warn "OpenThai STT + Wyoming installer is not included in this bootstrap release."
         log_info "It will be added after a clean Debian install test of the complete Wyoming service."
         read -r -p "Press Enter to continue..." _ ;;
      q) exit 0 ;;
      *) log_warn "Invalid selection."; sleep 1 ;;
    esac
    clear || true
  done
}

require_root_for_install() {
  if [[ "${EUID}" -ne 0 ]]; then
    log_warn "Some deployment actions require root. The diagnostic option can run without root."
  fi
}

require_root_for_install
main_menu
