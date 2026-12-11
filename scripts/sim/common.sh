#!/usr/bin/env bash
# Shared settings and helpers for the scripts in scripts/sim/.
# The other scripts source this file. It does nothing when run on its own.

# ---------------------------------------------------------------------------
# Where things go. Override any of these with environment variables.
# ---------------------------------------------------------------------------
WORKSPACE="${G1_SIM_WORKSPACE:-$HOME/robot-workflows}"
E2E_DIR="${E2E_DIR:-$WORKSPACE/GR00T-E2E-Reference-Workflow}"
E2E_REMOTE="${E2E_REMOTE:-https://github.com/nvidia-isaac/GR00T-E2E-Reference-Workflow.git}"
# The commit this repository's documents were checked against (main, 2026-11-17).
# Set E2E_REF=main to follow the latest version instead.
E2E_REF="${E2E_REF:-eb48c112abbf712b8fc6046e750effe24361528e}"
LOG_DIR="${G1_SIM_LOG_DIR:-$WORKSPACE/g1-sim-logs}"

# Isaac Capture web client served to the headset (pinned by the workflow docs).
CLIENT_VERSION="${CLIENT_VERSION:-1.3.131}"
CLIENT_URL_BASE="https://nvidia.github.io/IsaacCapture/client/v${CLIENT_VERSION}"
CLIENT_DIR="${TELEOP_WEB_CLIENT_STATIC_DIR:-$HOME/.cache/e2e-reference-app/cloudxr-client/$CLIENT_VERSION}"
CLOUDXR_ENV_FILE="$HOME/.cloudxr/run/cloudxr.env"
CLOUDXR_LICENSE_URL="https://github.com/NVIDIA/IsaacCapture/blob/release/1.3.x/deps/cloudxr/CLOUDXR_LICENSE"

# Optional LeRobot MuJoCo check (Dex1 G1).
LEROBOT_ENV="${LEROBOT_ENV:-lerobot-g1}"
LEROBOT_DIR="${LEROBOT_DIR:-$WORKSPACE/lerobot}"
LEROBOT_REF="${LEROBOT_REF:-main}"
UNITREE_SDK2_PY_DIR="${UNITREE_SDK2_PY_DIR:-$WORKSPACE/unitree_sdk2_python}"

# ---------------------------------------------------------------------------
# Messages
# ---------------------------------------------------------------------------
info() {
  printf '\033[1;34m[情報]\033[0m %s\n' "$*"
}

warn() {
  printf '\033[1;33m[注意]\033[0m %s\n' "$*" >&2
}

die() {
  printf '\033[1;31m[停止]\033[0m %s\n' "$*" >&2
  exit 1
}

step() {
  printf '\n\033[1m=== %s ===\033[0m\n' "$*"
}

# ---------------------------------------------------------------------------
# Checks
# ---------------------------------------------------------------------------
require_cmd() {
  local name="$1"
  local hint="${2:-}"
  if ! command -v "$name" >/dev/null 2>&1
  then
    die "$name が見つかりません。$hint"
  fi
}

require_e2e() {
  if [[ ! -d "$E2E_DIR/.git" ]]
  then
    die "$E2E_DIR がありません。先に 01_install.sh を実行してください。"
  fi
  if [[ ! -d "$E2E_DIR/.venv" ]]
  then
    die "$E2E_DIR/.venv がありません。01_install.sh を最後まで通してください。"
  fi
}

# Isaac Sim asks for its license acceptance. The variables are exported only
# after the person running the script says they accept the terms.
confirm_isaac_eula() {
  if [[ "${ISAAC_EULA_ACCEPTED:-}" == "yes" ]]
  then
    export ACCEPT_EULA=Y
    export OMNI_KIT_ACCEPT_EULA=YES
    return 0
  fi
  echo
  echo "Isaac Sim を起動します。NVIDIA Isaac Sim のライセンス条項を読み、同意する場合だけ y を入力してください。"
  echo "（毎回の確認を省くには、同意したうえで ISAAC_EULA_ACCEPTED=yes を設定します）"
  local answer
  read -r -p "同意しますか？ [y/N] " answer
  if [[ "$answer" != "y" && "$answer" != "Y" ]]
  then
    die "同意がないので止めました。"
  fi
  export ACCEPT_EULA=Y
  export OMNI_KIT_ACCEPT_EULA=YES
}

confirm_cloudxr_eula() {
  echo
  echo "CloudXR のライセンスに --accept-eula で同意して起動します。"
  echo "ライセンス：$CLOUDXR_LICENSE_URL"
  local answer
  read -r -p "読んだうえで同意しますか？ [y/N] " answer
  if [[ "$answer" != "y" && "$answer" != "Y" ]]
  then
    die "同意がないので止めました。"
  fi
}

# IPv4 addresses the headset can use to reach this PC, one per line.
lan_ip_list() {
  if command -v ip >/dev/null 2>&1
  then
    ip -4 -o addr show scope global | awk '{print $4}' | cut -d/ -f1
  else
    hostname -I 2>/dev/null | tr ' ' '\n' | sed '/^$/d'
  fi
}

# Same addresses, with the interface name when it is known.
print_lan_ips() {
  if command -v ip >/dev/null 2>&1
  then
    ip -4 -o addr show scope global | awk '{print "  " $2 ": " $4}'
  else
    lan_ip_list | sed 's/^/  /'
  fi
}

# Run a command, keep its output in a log file, and return its exit status.
run_logged() {
  local log_file="$1"
  shift
  mkdir -p "$(dirname "$log_file")"
  info "実行：$*"
  info "記録：$log_file"
  set +e
  "$@" 2>&1 | tee "$log_file"
  local status=${PIPESTATUS[0]}
  set -e
  return "$status"
}
