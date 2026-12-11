#!/usr/bin/env bash
# 段階 3：画面を出して、キーボードで G1 を歩かせる（ヘッドセットは要らない）。
#
# 使い方：
#   bash scripts/sim/03_drive.sh            （公式のシーン。AGILE の歩行）
#   bash scripts/sim/03_drive.sh arena      （Arena のシーン。評価と同じ組み立て）
#
# 公式のシーンでは、後ろに続けて locomotion_with_agile.py の引数を渡せる（例：--hip_height 0.7）。
# 操作：画面を一度クリックしてから、上下キーで前後、左右キーで旋回、A と D で横歩き。
#       キーを離すと止まってバランスを取る。終わるときは端末で Ctrl+C。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

require_e2e
if [[ -z "${DISPLAY:-}" && -z "${WAYLAND_DISPLAY:-}" ]]
then
  warn "画面が見つかりません。モニターかリモートデスクトップのデスクトップから実行してください。"
fi
confirm_isaac_eula
cd "$E2E_DIR"

mode="${1:-native}"
case "$mode" in
  native)
    shift || true
    exec uv run scripts/locomotion_with_agile.py --device cuda:0 --viz kit "$@"
    ;;
  arena)
    exec ./tools/launch_arena_locomotion.sh --viz kit
    ;;
  *)
    die "native か arena を指定してください。"
    ;;
esac
