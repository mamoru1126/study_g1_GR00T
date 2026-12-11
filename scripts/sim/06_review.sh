#!/usr/bin/env bash
# 段階 5 の続き：記録したファイルの中身を確かめる。
#
# 使い方：
#   bash scripts/sim/06_review.sh FILE.hdf5             （項目の確認、骨盤の動きの集計、頭のカメラの動画の書き出し）
#   bash scripts/sim/06_review.sh FILE.hdf5 --replay    （上に加えて、Isaac Sim で状態を再生する）
#
# 項目の確認は、変換に要る状態、行動、カメラの項目がそろっているかを見る（学習の設定との相性までは見ない）。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

if [[ $# -lt 1 ]]
then
  die "記録したファイル（.hdf5）を指定してください。"
fi
file="$(realpath "$1")"
replay=false
if [[ "${2:-}" == "--replay" ]]
then
  replay=true
fi
if [[ ! -f "$file" ]]
then
  die "$file がありません。"
fi

require_e2e
cd "$E2E_DIR"

name="$(basename "$file" .hdf5)"
stamp="$(date +%Y%m%d_%H%M%S)"

step "項目の確認（変換はしない）"
run_logged "$LOG_DIR/06-inspect-$name-$stamp.log" uv run --extra converter python scripts/convert_hdf5_to_lerobot.py \
  --inspect --strict --input "$file"

step "骨盤の動き（腕を動かしたときの、脚の WBC の踏ん張り）を数字で見る"
run_logged "$LOG_DIR/06-body-$name-$stamp.log" uv run --extra converter python "$SCRIPT_DIR/body_motion.py" \
  "$file" --csv "$(dirname "$file")/body-motion-$name.csv"

step "頭のカメラの動画を書き出す"
video_dir="$(dirname "$file")/videos-$name"
run_logged "$LOG_DIR/06-video-$name-$stamp.log" uv run --extra converter scripts/hdf5_to_mp4.py \
  --input_file "$file" \
  --output_dir "$video_dir"
info "動画：$video_dir"

if [[ "$replay" == true ]]
then
  step "Isaac Sim で状態を再生（ヘッドセットは要らない）"
  confirm_isaac_eula
  ./tools/launch_replay.sh --lane arena --replay-mode state --viz kit \
    --dataset_file "$file"
fi
