#!/usr/bin/env bash
set -Eeuo pipefail

REPO="PerfectSmartThing/pst-community-scripts"
BRANCH="main"

# --------------------------------------------------
# MAIN APPLICATION
# --------------------------------------------------

if [[ "${PST_BOOTSTRAPPED:-}" == "1" ]]; then

  PST_ROOT="${PST_ROOT:?PST_ROOT is not set}"

  if [[ ! -f "${PST_ROOT}/lib/common.sh" ]]; then
    echo "ERROR: Cannot find lib/common.sh"
    exit 1
  fi

  source "${PST_ROOT}/lib/common.sh"

  PST_VERSION="0.1.1"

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
    printf 'Version: %s\n\n' "$PST_VERSION"
  }

  main_menu() {
    while true; do
      show_banner

      cat <<'MENU'
  1) System information (diagnostic)
  2) OpenThai STT + Wyoming
  Q) Quit

MENU

      read -r -p "Select an option: " choice

      case "${choice,,}" in
        1)
          bash "${PST_ROOT}/scripts/system-info.sh"
          read -r -p "Press Enter to continue..." _
          ;;
        2)
          if [[ "${EUID}" -ne 0 ]]; then
            log_warn "Please run PST Community Scripts as root to install OpenThai."
          else
            "${PST_ROOT}/scripts/install-openthai.sh" || log_warn "OpenThai installer exited with an error."
          fi
          read -r -p "Press Enter to return to Main Menu..." _ ;;
        q)
          exit 0
          ;;
        *)
          log_warn "Invalid selection."
          sleep 1
          ;;
      esac

      clear || true
    done
  }

  main_menu
  exit 0
fi

# --------------------------------------------------
# BOOTSTRAP
# --------------------------------------------------

echo
echo "========================================"
echo " PERFECT SMART THING"
echo " Community Scripts"
echo "========================================"
echo

for cmd in curl tar mktemp; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "ERROR: Required command not found: $cmd"
    exit 1
  fi
done

TMP_DIR="$(mktemp -d)"

cleanup() {
  rm -rf "$TMP_DIR"
}

trap cleanup EXIT

ARCHIVE="${TMP_DIR}/repository.tar.gz"

echo "[1/3] Downloading repository..."

curl -fL --retry 3 \
  "https://codeload.github.com/${REPO}/tar.gz/refs/heads/${BRANCH}" \
  -o "$ARCHIVE"

echo
echo "[2/3] Extracting repository..."

tar -xzf "$ARCHIVE" -C "$TMP_DIR"

REPO_DIR="$(find "$TMP_DIR" \
  -mindepth 1 \
  -maxdepth 1 \
  -type d \
  -name 'pst-community-scripts-*' \
  -print -quit)"

if [[ -z "$REPO_DIR" ]]; then
  echo "ERROR: Repository extraction failed."
  exit 1
fi

if [[ ! -f "${REPO_DIR}/lib/common.sh" ]]; then
  echo "ERROR: Repository structure is incomplete."
  exit 1
fi

echo
echo "[3/3] Starting PST Community Scripts..."
echo

PST_ROOT="$REPO_DIR" \
PST_BOOTSTRAPPED=1 \
bash "${REPO_DIR}/install.sh"
