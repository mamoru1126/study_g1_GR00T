#!/usr/bin/env bash
# 段階 6（任意）：LeRobot の G1 を MuJoCo で動かし、学習済みの脚の制御器（WBC）の踏ん張りを見る。手は Dex1。
# 先に 10_lerobot_setup.sh を通しておく。PC にゲームパッドをつないでから起動する。
#
# 使い方：
#   bash scripts/sim/11_lerobot_sim.sh            （GR00T の脚の制御器）
#   bash scripts/sim/11_lerobot_sim.sh holosoma   （Holosoma の脚の制御器）
#   bash scripts/sim/11_lerobot_sim.sh sonic      （SONIC の全身の制御器。この資料では試していない）
#
# ゲームパッド：9 で吊りを外す、7 と 8 で腰の高さを上げ下げ、スティックで歩く（LeRobot の文書による）。
# 腕を PICO で動かす仕組みはない。腕の操作は外骨格（Homunculus）向けに作られている。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

require_cmd conda "先に 10_lerobot_setup.sh を通してください。"
# conda の有効化の処理は未設定の変数を参照することがあるので、その間だけ -u を外す。
set +u
eval "$(conda shell.bash hook)"
conda activate "$LEROBOT_ENV"
set -u
require_cmd lerobot-teleoperate "先に 10_lerobot_setup.sh を通してください。"

choice="${1:-groot}"
case "$choice" in
  groot) controller="GrootLocomotionController" ;;
  holosoma) controller="HolosomaLocomotionController" ;;
  sonic) controller="SonicWholeBodyController" ;;
  *) die "groot、holosoma、sonic のどれかを指定してください。" ;;
esac

info "脚の制御器：$controller　手：dex1"
exec lerobot-teleoperate \
  --robot.type=unitree_g1 \
  --robot.is_simulation=true \
  --robot.end_effector=dex1 \
  --teleop.type=unitree_g1 \
  --teleop.id=wbc_unitree \
  --robot.cameras='{"global_view": {"type": "zmq", "server_address": "localhost", "port": 5555, "camera_name": "head_camera", "width": 640, "height": 480, "fps": 30, "warmup_s": 5}}' \
  --display_data=true \
  --robot.controller="$controller"
