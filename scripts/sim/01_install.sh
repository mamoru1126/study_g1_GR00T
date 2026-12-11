#!/usr/bin/env bash
# 段階 1：GR00T E2E Reference Workflow を取得し、シミュの環境（.venv）を作り、確認のスクリプトを通す。
#
# 使い方：
#   bash scripts/sim/01_install.sh
#
# 置き場所は既定で ~/robot-workflows/GR00T-E2E-Reference-Workflow。
# 変えるときは G1_SIM_WORKSPACE か E2E_DIR を設定する。
# 取り出す版は既定でこの資料が確かめたコミット。最新にするなら E2E_REF=main を設定する。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

step "道具の確認"
require_cmd git "sudo apt install git で入れてください。"
if ! command -v uv >/dev/null 2>&1
then
  echo "uv が見つかりません。公式の手順（https://docs.astral.sh/uv/getting-started/installation/）で入れてください。"
  echo "たとえば次の 1 行で入り、新しい端末を開くと使えるようになります。"
  echo
  echo "  curl -LsSf https://astral.sh/uv/install.sh | sh"
  echo
  die "uv を入れてから、もう一度このスクリプトを実行してください。"
fi
info "$(git --version)"
info "$(uv --version)"

step "リポジトリの取得"
mkdir -p "$WORKSPACE"
if [[ -d "$E2E_DIR/.git" ]]
then
  info "$E2E_DIR はすでにある。取得は飛ばす。"
  git -C "$E2E_DIR" fetch origin
else
  git clone --branch main "$E2E_REMOTE" "$E2E_DIR"
fi
if [[ -n "$(git -C "$E2E_DIR" status --porcelain)" ]]
then
  warn "$E2E_DIR に変更があります。版を切り替えずに続けます。"
else
  if [[ "$E2E_REF" == "main" ]]
  then
    git -C "$E2E_DIR" checkout main
    git -C "$E2E_DIR" pull --ff-only origin main
  else
    git -C "$E2E_DIR" checkout --detach "$E2E_REF"
  fi
fi
commit="$(git -C "$E2E_DIR" rev-parse HEAD)"
info "使う版：$commit（結果と一緒に控えておく）"

step "環境の作成（uv sync --frozen）"
cd "$E2E_DIR"
run_logged "$LOG_DIR/01-uv-sync.log" uv sync --frozen

step "確認のスクリプト（runtime-preflight）"
confirm_isaac_eula
run_logged "$LOG_DIR/01-runtime-preflight.log" uv run --no-sync ./tools/validate_repository.sh runtime-preflight
if grep -q '"status": "ok"' "$LOG_DIR/01-runtime-preflight.log"
then
  info "\"status\": \"ok\" を確認しました。02_validate.sh に進めます。"
  info "\"arena\": \"skipped\" と出ていても問題ありません（Arena は使うときに自動で取得されます）。"
else
  die "\"status\": \"ok\" が見つかりません。$LOG_DIR/01-runtime-preflight.log を確認してください。"
fi
