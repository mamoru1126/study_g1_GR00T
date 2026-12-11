#!/usr/bin/env bash
# 段階 2：ヘッドセットなし、画面なしで、シミュが正しく動くかを自動で確かめる。
#
# 使い方：
#   bash scripts/sim/02_validate.sh            （全部を順に）
#   bash scripts/sim/02_validate.sh agile      （1 つだけ）
#
# 確認の名前：
#   preflight         版、CUDA、Pink IK の依存の確認
#   agile             公式のシーンで、手首と手を止めたまま、AGILE が落ち着く、後ろに歩く、止まる、
#                     その場で回るを自動で行い、倒れずに指令どおり動くかを確かめる
#   arena-locomotion  Arena のシーンで同じ確認（脚は WBC-AGILE の ONNX。初回は Arena を自動で取得する）
#   arena-recording   Arena の 2 つの G1 で短く記録し、行動、関節の目標、頭のカメラがそろうかを確かめる
#   wrist             Arena の G1（腕は Pink IK、脚は WBC-AGILE）で手首を小さく自動で動かしながら
#                     300 ステップ記録し、頭のカメラの動画と、骨盤の動きの集計を出す
#
# 公式の確認の結果は、E2E のリポジトリの test-results/ の下にも残る。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

require_e2e
confirm_isaac_eula
cd "$E2E_DIR"

stamp="$(date +%Y%m%d_%H%M%S)"
declare -a summary=()

run_check() {
  local name="$1"
  shift
  step "$name"
  if run_logged "$LOG_DIR/02-$name-$stamp.log" "$@"
  then
    summary+=("OK    $name")
  else
    summary+=("失敗  $name（$LOG_DIR/02-$name-$stamp.log）")
  fi
}

check_preflight() {
  run_check preflight uv run --no-sync ./tools/validate_repository.sh runtime-preflight
}

check_agile() {
  run_check agile uv run ./tools/validate_repository.sh sim-agile-locomotion
}

check_arena_locomotion() {
  run_check arena-locomotion uv run --no-sync ./tools/validate_repository.sh sim-arena-locomotion
}

check_arena_recording() {
  run_check arena-recording uv run --no-sync ./tools/validate_repository.sh sim-arena-recording
}

check_wrist() {
  local out_dir="$E2E_DIR/outputs/g1/smoke-$stamp"
  local hdf5="$out_dir/wrist-sine.hdf5"
  mkdir -p "$out_dir"
  run_check wrist ./tools/launch_recorder.sh --arena \
    --headless --enable_cameras \
    --sample_steps 300 --sample_action wrist_sine --sample_export \
    --dataset_file "$hdf5"
  if [[ -f "$hdf5" ]]
  then
    run_check wrist-video uv run --extra converter scripts/hdf5_to_mp4.py \
      --input_file "$hdf5" \
      --output_dir "$out_dir/videos"
    info "頭のカメラの動画：$out_dir/videos"
    run_check wrist-body uv run --extra converter python "$SCRIPT_DIR/body_motion.py" \
      "$hdf5" --csv "$out_dir/body-motion.csv"
    info "腕を小さく動かしただけのときの骨盤の動き。XR で記録したときの比べる基準にする。"
  fi
}

target="${1:-all}"
case "$target" in
  all)
    check_preflight
    check_agile
    check_arena_locomotion
    check_arena_recording
    check_wrist
    ;;
  preflight)
    check_preflight
    ;;
  agile)
    check_agile
    ;;
  arena-locomotion)
    check_arena_locomotion
    ;;
  arena-recording)
    check_arena_recording
    ;;
  wrist)
    check_wrist
    ;;
  *)
    die "知らない確認の名前です：$target（all、preflight、agile、arena-locomotion、arena-recording、wrist）"
    ;;
esac

step "まとめ"
for line in "${summary[@]}"
do
  echo "  $line"
done
if printf '%s\n' "${summary[@]}" | grep -q '^失敗'
then
  exit 1
fi
