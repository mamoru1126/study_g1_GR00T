#!/usr/bin/env bash
# 段階 6（任意）の準備：LeRobot の G1（MuJoCo のシミュ）を入れる。手は Dex1 が既定。
# 手順は LeRobot の文書「Unitree G1」による。conda の環境（既定 lerobot-g1、Python 3.12）に入れる。
#
# 使い方：
#   bash scripts/sim/10_lerobot_setup.sh
#
# 置き場所は既定で ~/robot-workflows/lerobot と ~/robot-workflows/unitree_sdk2_python。
# LeRobot の版は既定で main（G1 の連携は新しいので）。固定するなら LEROBOT_REF にタグかコミットを設定する。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

require_cmd git "sudo apt install git で入れてください。"
require_cmd conda "Miniconda か Miniforge を入れてから、もう一度実行してください。"

# conda の有効化の処理は未設定の変数を参照することがあるので、その間だけ -u を外す。
set +u
eval "$(conda shell.bash hook)"
set -u

step "conda の環境（$LEROBOT_ENV、Python 3.12）"
if conda env list | awk '{print $1}' | grep -qx "$LEROBOT_ENV"
then
  info "$LEROBOT_ENV はすでにある。"
else
  conda create -y -n "$LEROBOT_ENV" python=3.12
fi
set +u
conda activate "$LEROBOT_ENV"
set -u

step "unitree_sdk2_python"
mkdir -p "$WORKSPACE"
if [[ ! -d "$UNITREE_SDK2_PY_DIR/.git" ]]
then
  git clone https://github.com/unitreerobotics/unitree_sdk2_python.git "$UNITREE_SDK2_PY_DIR"
fi
if ! pip install -e "$UNITREE_SDK2_PY_DIR"
then
  warn "unitree_sdk2_python が入りませんでした。cyclonedds が見つからないというエラーなら、"
  warn "unitree_sdk2_python の README の手順で CycloneDDS を入れてから、もう一度実行してください。"
  exit 1
fi

step "ffmpeg と pinocchio（conda-forge から。pinocchio は pip ではなく conda で入れる）"
conda install -y -c conda-forge ffmpeg
conda install -y -c conda-forge "pinocchio>=3.0.0,<4.0.0"

step "LeRobot（unitree_g1 の追加分つき）"
if [[ ! -d "$LEROBOT_DIR/.git" ]]
then
  git clone https://github.com/huggingface/lerobot.git "$LEROBOT_DIR"
fi
git -C "$LEROBOT_DIR" fetch origin
if [[ "$LEROBOT_REF" == "main" ]]
then
  git -C "$LEROBOT_DIR" checkout main
  git -C "$LEROBOT_DIR" pull --ff-only origin main
else
  git -C "$LEROBOT_DIR" checkout --detach "$LEROBOT_REF"
fi
pip install -e "${LEROBOT_DIR}[unitree_g1]"

step "MuJoCo のシミュの依存"
pip install mujoco loguru msgpack msgpack-numpy

info "LeRobot の版：$(git -C "$LEROBOT_DIR" rev-parse HEAD)"
info "準備ができました。11_lerobot_sim.sh で起動します。"
