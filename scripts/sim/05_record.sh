#!/usr/bin/env bash
# 段階 5：PICO 4 Ultra で、Arena の G1（腕は Pink IK、脚は AGILE）を操作して、お手本を記録する。
# 先に別の端末で 04_cloudxr.sh を動かしておく。
#
# 使い方：
#   bash scripts/sim/05_record.sh --test                （接続の試し。1 件だけ、失敗も保存する）
#   bash scripts/sim/05_record.sh                       （10 件、左手、コントローラ）
#   bash scripts/sim/05_record.sh -n 20 --hand right    （20 件、右手）
#   bash scripts/sim/05_record.sh --input hands         （コントローラの代わりに手の追跡）
#
# 選べるもの：
#   -n, --demos N        保存するお手本の数（既定 10。既定では成功だけを数える）
#   --hand left|right    リンゴをつかむ手（既定 left。学習に一緒に使うお手本は、すべて同じ手にする）
#   --input controllers|hands
#                        コントローラ（既定）か、手の追跡。公式の G1 の例は手の追跡だが、
#                        ここではスティックで歩けて、実機の xr_teleoperate と同じ持ち方になるコントローラを既定にした
#   -o, --out FILE       保存先（既定 outputs/g1/recording-arena-日時.hdf5）
#   --test               1 件だけ、失敗も保存する（つながるかの確認）
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

demos=10
hand="left"
input="controllers"
out=""
export_mode="succeeded"
test_run=false

while [[ $# -gt 0 ]]
do
  case "$1" in
    -n|--demos)
      demos="$2"
      shift 2
      ;;
    --hand)
      hand="$2"
      shift 2
      ;;
    --input)
      input="$2"
      shift 2
      ;;
    -o|--out)
      out="$2"
      shift 2
      ;;
    --test)
      test_run=true
      shift
      ;;
    *)
      die "知らない引数です：$1"
      ;;
  esac
done

case "$hand" in
  left|right) ;;
  *) die "--hand は left か right です。" ;;
esac
case "$input" in
  controllers) teleop_device="motion_controllers" ;;
  hands) teleop_device="handtracking" ;;
  *) die "--input は controllers か hands です。" ;;
esac
if [[ "$hand" == "left" ]]
then
  hand_ja="左手"
else
  hand_ja="右手"
fi
if [[ "$test_run" == true ]]
then
  demos=1
  export_mode="all"
fi

require_e2e
if [[ ! -f "$CLOUDXR_ENV_FILE" ]]
then
  die "$CLOUDXR_ENV_FILE がありません。先に別の端末で 04_cloudxr.sh を起動してください。"
fi
confirm_isaac_eula
cd "$E2E_DIR"

stamp="$(date +%Y%m%d_%H%M%S)"
if [[ -z "$out" ]]
then
  if [[ "$test_run" == true ]]
  then
    out="outputs/g1/recording-arena-test-$stamp.hdf5"
  else
    out="outputs/g1/recording-arena-$stamp.hdf5"
  fi
fi
mkdir -p "$(dirname "$out")"

# CloudXR の設定を読み込む（公式の手順の source ~/.cloudxr/run/cloudxr.env と同じ）。
# 中で未設定の変数を参照していても止まらないように、読み込みの間だけ -u を外す。
set +u
# shellcheck disable=SC1090
source "$CLOUDXR_ENV_FILE"
set -u

step "記録の設定"
echo "  保存先：$E2E_DIR/$out"
echo "  お手本の数：$demos（数え方：$export_mode）"
echo "  手：${hand_ja}　入力：$input"
step "この後の順番"
echo "  1. Isaac Sim の画面で XR → Start XR を押す。"
echo "  2. ヘッドセットで Web クライアントから接続する（04_cloudxr.sh が出した手順）。"
echo "  3. 記録のパネルの Play で始め、${hand_ja}でリンゴをつかんで皿に置く。"
if [[ "$input" == "controllers" ]]
then
  echo "     コントローラの位置と向きが手首の目標になり、トリガー、グリップ、ボタンで指が動く。"
  echo "     スティックで歩く、曲がる、腰の高さを変える（脚は AGILE が動かす）。"
else
  echo "     手の位置と向きが手首の目標になり、指の曲げ伸ばしで指が動く。"
  echo "     スティックがないので歩かない。脚の AGILE はその場で姿勢を保つ。"
fi
echo "  4. 成功すると自動で保存されて場面が戻る。Scene reset. Ready for the next take. を待って次へ。"
echo "     キーボードでは M で保存、R で捨ててやり直し、P と O で一時停止と再開。"

step "記録を起動"
run_logged "$LOG_DIR/05-record-$stamp.log" ./tools/launch_recorder.sh \
  --recording-lane arena --arena_embodiment g1_wbc_agile_pink \
  --manipulation-hand "$hand" \
  --teleop_device "$teleop_device" \
  --device cuda:0 --viz kit --enable_cameras \
  --dataset_export_mode "$export_mode" \
  --dataset_file "$out" \
  --num_demos "$demos"

info "終わったら、次の 1 行で中身を確かめる。"
echo "  bash $SCRIPT_DIR/06_review.sh $E2E_DIR/$out"
