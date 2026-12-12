#!/usr/bin/env bash
set -Eeuo pipefail

RED=$'\033[0;31m'
GREEN=$'\033[0;32m'
YELLOW=$'\033[0;33m'
BLUE=$'\033[0;34m'
RESET=$'\033[0m'

log_info()  { printf '%s[INFO]%s %s\n' "$BLUE" "$RESET" "$*"; }
log_ok()    { printf '%s[ OK ]%s %s\n' "$GREEN" "$RESET" "$*"; }
log_warn()  { printf '%s[WARN]%s %s\n' "$YELLOW" "$RESET" "$*" >&2; }
log_error() { printf '%s[FAIL]%s %s\n' "$RED" "$RESET" "$*" >&2; }

die() { log_error "$*"; exit 1; }

require_command() {
  command -v "$1" >/dev/null 2>&1 || die "Required command not found: $1"
}

detect_os() {
  [[ -r /etc/os-release ]] || die "Cannot identify Linux distribution (/etc/os-release missing)."
  # shellcheck disable=SC1091
  source /etc/os-release
  printf '%s %s (%s)\n' "${PRETTY_NAME:-Unknown}" "${VERSION_ID:-}" "${ID:-unknown}"
}

confirm() {
  local prompt="${1:-Continue?}"
  local answer
  read -r -p "${prompt} [y/N]: " answer
  [[ "${answer,,}" == "y" || "${answer,,}" == "yes" ]]
}
