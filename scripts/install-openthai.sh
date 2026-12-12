#!/usr/bin/env bash
set -Eeuo pipefail

# PST Community Scripts - OpenThai STT + Wyoming installer
# Run from the Proxmox VE host. Creates a dedicated Debian 12 LXC.

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PST_ROOT="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
SERVER_FILE="${PST_ROOT}/payload/server.py"

RED=$'\033[0;31m'; GREEN=$'\033[0;32m'; YELLOW=$'\033[0;33m'; BLUE=$'\033[0;34m'; RESET=$'\033[0m'
info(){ printf '%s[INFO]%s %s\n' "$BLUE" "$RESET" "$*"; }
ok(){ printf '%s[ OK ]%s %s\n' "$GREEN" "$RESET" "$*"; }
warn(){ printf '%s[WARN]%s %s\n' "$YELLOW" "$RESET" "$*" >&2; }
die(){ printf '%s[FAIL]%s %s\n' "$RED" "$RESET" "$*" >&2; exit 1; }

[[ "${EUID}" -eq 0 ]] || die "Run this installer as root on the Proxmox VE host."
command -v pct >/dev/null 2>&1 || die "This installer must run on a Proxmox VE host (pct not found)."
command -v pveam >/dev/null 2>&1 || die "pveam was not found."
[[ -f "${SERVER_FILE}" ]] || die "Missing payload/server.py. Re-run from the complete PST Community Scripts repository."

echo
echo "PST OpenThai STT + Wyoming"
echo "=========================="
echo "This will create a new Debian 12 LXC on this Proxmox node."
echo "The existing Proxmox host and existing containers will not be modified."
echo

NEXT_ID="$(pvesh get /cluster/nextid 2>/dev/null | tr -d '[:space:]')"
[[ "${NEXT_ID}" =~ ^[0-9]+$ ]] || die "Could not determine the next available CT ID."
read -r -p "Container ID [${NEXT_ID}]: " CTID
CTID="${CTID:-$NEXT_ID}"
[[ "${CTID}" =~ ^[0-9]+$ ]] || die "Container ID must be numeric."
pct status "${CTID}" >/dev/null 2>&1 && die "CT ${CTID} already exists."

read -r -p "Hostname [openthai-stt]: " HOSTNAME
HOSTNAME="${HOSTNAME:-openthai-stt}"
[[ "${HOSTNAME}" =~ ^[a-zA-Z0-9][a-zA-Z0-9.-]*$ ]] || die "Invalid hostname."

read -r -p "CPU cores [2]: " CORES; CORES="${CORES:-2}"
read -r -p "Memory MB [2048]: " MEMORY; MEMORY="${MEMORY:-2048}"
read -r -p "Swap MB [512]: " SWAP; SWAP="${SWAP:-512}"
read -r -p "Root disk size GB [8]: " DISK; DISK="${DISK:-8}"
for value in "$CORES" "$MEMORY" "$SWAP" "$DISK"; do [[ "$value" =~ ^[0-9]+$ ]] || die "CPU, memory, swap and disk values must be numeric."; done
(( CORES >= 1 && MEMORY >= 1024 && DISK >= 4 )) || die "Use at least 1 CPU, 1024 MB RAM and 4 GB disk."

ROOT_STORAGE="$(pvesm status --content rootdir 2>/dev/null | awk 'NR>1 && $3=="active" {print $1; exit}')"
[[ -n "${ROOT_STORAGE}" ]] || die "No active Proxmox storage supports rootdir content."
TEMPLATE_STORAGE="$(pvesm status --content vztmpl 2>/dev/null | awk 'NR>1 && $3=="active" {print $1; exit}')"
[[ -n "${TEMPLATE_STORAGE}" ]] || die "No active Proxmox storage supports vztmpl content."

BRIDGE="$(ip -o link show 2>/dev/null | awk -F': ' '$2 ~ /^vmbr[0-9]+/ {print $2; exit}')"
BRIDGE="${BRIDGE:-vmbr0}"
read -r -p "Network bridge [${BRIDGE}]: " INPUT_BRIDGE
BRIDGE="${INPUT_BRIDGE:-$BRIDGE}"
ip link show "${BRIDGE}" >/dev/null 2>&1 || die "Network bridge ${BRIDGE} does not exist."

info "Updating Proxmox appliance template catalog..."
pveam update
TEMPLATE="$(pveam available --section system | awk '$2 ~ /^debian-12-standard_/ {print $2}' | sort -V | tail -n1)"
[[ -n "${TEMPLATE}" ]] || die "Could not find a Debian 12 standard LXC template."
if ! pveam list "${TEMPLATE_STORAGE}" 2>/dev/null | grep -Fq "${TEMPLATE}"; then
  info "Downloading ${TEMPLATE}..."
  pveam download "${TEMPLATE_STORAGE}" "${TEMPLATE}"
fi

echo
info "Configuration summary:"
printf '  CT ID:       %s\n  Hostname:    %s\n  OS:          Debian 12\n  CPU/RAM:     %s cores / %s MB\n  Disk:        %s GB on %s\n  Bridge:      %s (DHCP)\n  Template:    %s\n' \
  "$CTID" "$HOSTNAME" "$CORES" "$MEMORY" "$DISK" "$ROOT_STORAGE" "$BRIDGE" "$TEMPLATE"
read -r -p "Create this container and install OpenThai? [y/N]: " CONFIRM
[[ "${CONFIRM,,}" == "y" || "${CONFIRM,,}" == "yes" ]] || { info "Cancelled."; exit 0; }

info "Creating LXC ${CTID}..."
pct create "${CTID}" "${TEMPLATE_STORAGE}:vztmpl/${TEMPLATE}" \
  --hostname "${HOSTNAME}" \
  --ostype debian \
  --arch amd64 \
  --cores "${CORES}" \
  --memory "${MEMORY}" \
  --swap "${SWAP}" \
  --rootfs "${ROOT_STORAGE}:${DISK}" \
  --net0 "name=eth0,bridge=${BRIDGE},ip=dhcp" \
  --unprivileged 1 \
  --features "nesting=1,keyctl=1" \
  --onboot 1 \
  --start 1

cleanup_on_failure() {
  local rc=$?
  if (( rc != 0 )); then
    warn "Installation failed. LXC ${CTID} has been left in place for troubleshooting; it was not automatically deleted."
    warn "Inspect with: pct status ${CTID}; pct enter ${CTID}"
  fi
}
trap cleanup_on_failure EXIT

info "Waiting for the container to boot..."
for _ in $(seq 1 30); do
  pct exec "${CTID}" -- true >/dev/null 2>&1 && break
  sleep 2
done
pct exec "${CTID}" -- true >/dev/null 2>&1 || die "Container did not become ready."

info "Installing Debian system dependencies..."
pct exec "${CTID}" -- bash -lc '
set -Eeuo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y --no-install-recommends \
  ca-certificates curl ffmpeg libgomp1 libsndfile1 \
  python3 python3-venv python3-dev build-essential
'

info "Preparing Python environment and downloading OpenThai 2.1 ASR Edge..."
pct exec "${CTID}" -- bash -lc '
set -Eeuo pipefail
install -d -o root -g root /opt/openthai
python3 -m venv /opt/openthai/venv
/opt/openthai/venv/bin/python -m pip install --upgrade pip wheel
/opt/openthai/venv/bin/python -m pip install \
  "fastapi" "uvicorn[standard]" "python-multipart" \
  "numpy" "soundfile" "librosa" \
  "onnxruntime==1.32.0" "sentencepiece" \
  "huggingface_hub" "wyoming==1.12.0"
/opt/openthai/venv/bin/hf download \
  iapp/OpenThai2.1-ASR-Edge-20261205 \
  --include "onnx/*" \
  --local-dir /opt/openthai/OpenThai2.1-ASR-Edge
'

info "Deploying the tested PST Wyoming/FastAPI server..."
pct exec "${CTID}" -- install -d -o root -g root /opt/openthai
pct push "${CTID}" "${SERVER_FILE}" /opt/openthai/server.py
pct exec "${CTID}" -- bash -lc '
set -Eeuo pipefail
id openthai >/dev/null 2>&1 || useradd --system --home-dir /opt/openthai --shell /usr/sbin/nologin openthai
chown -R openthai:openthai /opt/openthai
cat >/etc/openthai-stt.env <<EOF
STT_THREADS=2
STT_HEAD=tdt
STT_MAX_AUDIO_SECONDS=300
API_HOST=0.0.0.0
API_PORT=8000
WYOMING_URI=tcp://0.0.0.0:10300
LOG_LEVEL=INFO
EOF
chmod 640 /etc/openthai-stt.env
cat >/etc/systemd/system/openthai-stt.service <<EOF
[Unit]
Description=OpenThai 2.1 ASR Edge with Wyoming and FastAPI
Wants=network-online.target
After=network-online.target

[Service]
Type=simple
User=openthai
Group=openthai
WorkingDirectory=/opt/openthai
EnvironmentFile=/etc/openthai-stt.env
ExecStart=/opt/openthai/venv/bin/uvicorn server:app --host 0.0.0.0 --port 8000
Restart=always
RestartSec=5
TimeoutStartSec=300

[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload
systemctl enable --now openthai-stt
'

info "Waiting for service startup and model load..."
READY=0
for _ in $(seq 1 60); do
  if pct exec "${CTID}" -- systemctl is-active --quiet openthai-stt && \
     pct exec "${CTID}" -- curl -fsS http://127.0.0.1:8000/health >/dev/null 2>&1; then
    READY=1
    break
  fi
  sleep 3
done

if (( READY == 0 )); then
  warn "The service did not pass the health check yet."
  warn "Check logs: pct exec ${CTID} -- journalctl -u openthai-stt -n 100 --no-pager"
else
  ok "OpenThai STT + Wyoming service is running."
fi

IP="$(pct exec "${CTID}" -- hostname -I 2>/dev/null | awk '{print $1}')"
echo
echo "Installation summary"
echo "===================="
printf 'Container ID:  %s\nHostname:      %s\nIP address:    %s\n' "$CTID" "$HOSTNAME" "${IP:-pending DHCP}"
echo "FastAPI:       http://${IP:-<LXC-IP>}:8000"
echo "Health:        http://${IP:-<LXC-IP>}:8000/health"
echo "API docs:      http://${IP:-<LXC-IP>}:8000/docs"
echo "Wyoming:       ${IP:-<LXC-IP>}:10300"
echo
echo "Home Assistant:"
echo "  Settings > Devices & services > Add integration > Wyoming Protocol"
echo "  Host: ${IP:-<LXC-IP>}   Port: 10300"
echo
echo "Useful commands:"
echo "  pct enter ${CTID}"
echo "  pct exec ${CTID} -- systemctl status openthai-stt"
echo "  pct exec ${CTID} -- journalctl -u openthai-stt -f"
echo
ok "Installer finished."
trap - EXIT
