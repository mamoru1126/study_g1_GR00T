#!/usr/bin/env bash
# 段階 0：この PC が、GR00T E2E Reference Workflow の G1 のシミュの条件を満たすかを確かめる。
# 情報を読むだけで、何も入れず、何も変えない。
#
# 使い方：
#   bash scripts/sim/00_check_host.sh
#
# 判定の基準は公式の Installation の表（2026-11-17 の main）による。
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

PASS=0
WARN=0
FAIL=0

result() {
  local level="$1"
  local item="$2"
  local detail="$3"
  case "$level" in
    ok)
      PASS=$((PASS + 1))
      printf '  \033[1;32m[OK]\033[0m   %s：%s\n' "$item" "$detail"
      ;;
    warn)
      WARN=$((WARN + 1))
      printf '  \033[1;33m[注意]\033[0m %s：%s\n' "$item" "$detail"
      ;;
    *)
      FAIL=$((FAIL + 1))
      printf '  \033[1;31m[不足]\033[0m %s：%s\n' "$item" "$detail"
      ;;
  esac
}

step "OS とアーキテクチャ"
os_id="unknown"
os_ver="unknown"
if [[ -r /etc/os-release ]]
then
  # shellcheck disable=SC1091
  source /etc/os-release
  os_id="${ID:-unknown}"
  os_ver="${VERSION_ID:-unknown}"
fi
if [[ "$os_id" == "ubuntu" && "$os_ver" == "24.04" ]]
then
  result ok "OS" "Ubuntu 24.04（公式の推奨）。xr_teleoperate の動作確認は 20.04 と 22.04 なので、実機の段階で別の PC か環境を考える"
elif [[ "$os_id" == "ubuntu" && "$os_ver" == "22.04" ]]
then
  result ok "OS" "Ubuntu 22.04（公式の条件に入る。xr_teleoperate の確認済みの版とも重なる）"
else
  result fail "OS" "$os_id $os_ver（公式の条件は Ubuntu 22.04 か 24.04）"
fi

arch="$(uname -m)"
if [[ "$arch" == "x86_64" ]]
then
  result ok "アーキテクチャ" "x86_64"
else
  result fail "アーキテクチャ" "$arch（公式の条件は x86_64）"
fi

step "CPU、メモリ、ディスク"
cores="$(nproc)"
if (( cores >= 8 ))
then
  result ok "CPU" "${cores} コア（推奨 8 以上）"
elif (( cores >= 4 ))
then
  result warn "CPU" "${cores} コア（最低 4 は満たす。推奨は 8 以上）"
else
  result fail "CPU" "${cores} コア（最低 4）"
fi

mem_kb="$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)"
mem_gb=$(( mem_kb / 1024 / 1024 ))
if (( mem_gb >= 120 ))
then
  result ok "メモリ" "${mem_gb} GB（学習の推奨 128GB 前後まである）"
elif (( mem_gb >= 60 ))
then
  result ok "メモリ" "${mem_gb} GB（シミュの推奨 64GB を満たす。学習の推奨は 128GB 以上）"
elif (( mem_gb >= 30 ))
then
  result warn "メモリ" "${mem_gb} GB（シミュの最低 32GB は満たす。推奨は 64GB）"
else
  result fail "メモリ" "${mem_gb} GB（シミュの最低は 32GB）"
fi

disk_target="$WORKSPACE"
while [[ ! -d "$disk_target" ]]
do
  disk_target="$(dirname "$disk_target")"
done
free_kb="$(df -Pk "$disk_target" | awk 'NR==2 {print $4}')"
free_gb=$(( free_kb / 1024 / 1024 ))
if (( free_gb >= 500 ))
then
  result ok "ディスク" "${disk_target} の空き ${free_gb} GB（推奨 500GB 以上）"
elif (( free_gb >= 50 ))
then
  result warn "ディスク" "${disk_target} の空き ${free_gb} GB（最低 50GB は満たす。データと学習まで含めると推奨は 500GB）"
else
  result fail "ディスク" "${disk_target} の空き ${free_gb} GB（最低 50GB）"
fi

step "GPU とドライバ"
if command -v nvidia-smi >/dev/null 2>&1
then
  gpu_line="$(nvidia-smi --query-gpu=name,memory.total,driver_version --format=csv,noheader,nounits | head -n 1)"
  gpu_name="$(echo "$gpu_line" | awk -F', ' '{print $1}')"
  gpu_mem="$(echo "$gpu_line" | awk -F', ' '{print $2}')"
  driver="$(echo "$gpu_line" | awk -F', ' '{print $3}')"
  if [[ "$gpu_name" == *A100* || "$gpu_name" == *H100* ]]
  then
    result fail "GPU" "$gpu_name（RT コアがないのでシミュは動かない）"
  elif (( gpu_mem >= 45000 ))
  then
    result ok "GPU" "$gpu_name、${gpu_mem} MiB（シミュも、公式の学習の構成の 48GB も満たす）"
  elif (( gpu_mem >= 15500 ))
  then
    result warn "GPU" "$gpu_name、${gpu_mem} MiB（シミュは満たす。公式の学習は 48GB が前提）"
  else
    result fail "GPU" "$gpu_name、${gpu_mem} MiB（シミュの最低は 16GB）"
  fi
  driver_major="${driver%%.*}"
  if [[ "$driver_major" =~ ^[0-9]+$ ]] && (( driver_major >= 580 ))
  then
    result ok "ドライバ" "$driver（Isaac Sim 6.0 の検証の基準は 580.95.05）"
  else
    result warn "ドライバ" "$driver（Isaac Sim 6.0 の検証の基準は 580.95.05。上げることを検討）"
  fi
else
  result fail "GPU" "nvidia-smi が見つからない（NVIDIA のドライバが入っていない可能性）"
fi

step "道具"
if command -v git >/dev/null 2>&1
then
  result ok "git" "$(git --version)"
else
  result fail "git" "見つからない（sudo apt install git で入れる）"
fi
if command -v uv >/dev/null 2>&1
then
  result ok "uv" "$(uv --version)"
else
  result warn "uv" "見つからない（01_install.sh が入れ方を案内する）"
fi
if command -v curl >/dev/null 2>&1
then
  result ok "curl" "あり"
else
  result warn "curl" "見つからない（ネットワークの確認と、クライアントの取得に使う）"
fi
if command -v conda >/dev/null 2>&1
then
  result ok "conda" "あり（任意の段階 6 の LeRobot で使う）"
else
  result warn "conda" "見つからない（任意の段階 6 の LeRobot でだけ使う。なくても段階 1〜5 は進められる）"
fi

step "画面"
if [[ -n "${DISPLAY:-}" || -n "${WAYLAND_DISPLAY:-}" ]]
then
  result ok "画面" "デスクトップの画面がある（--viz kit で Isaac Sim の画面を出せる）"
else
  result warn "画面" "画面が見つからない（SSH だけで入っている可能性。段階 3 以降は、モニターかリモートデスクトップで操作する）"
fi

step "ネットワーク（PC から）"
if command -v curl >/dev/null 2>&1
then
  for host in github.com pypi.org pypi.nvidia.com download.pytorch.org omniverse-content-production.s3-us-west-2.amazonaws.com huggingface.co nvidia.github.io
  do
    if curl -sS -o /dev/null --max-time 10 -I "https://$host" 2>/dev/null
    then
      result ok "接続" "$host"
    else
      result fail "接続" "$host に届かない（導入やシミュの素材の取得に要る）"
    fi
  done
else
  result warn "接続" "curl がないので確かめていない"
fi

step "ファイアウォール"
if command -v ufw >/dev/null 2>&1 && systemctl is-active --quiet ufw 2>/dev/null
then
  result warn "ufw" "有効。XR を使う前に、次の 3 行で TCP 49100、48322 と UDP 47998 を開ける"
  echo "    sudo ufw allow 49100/tcp"
  echo "    sudo ufw allow 48322/tcp"
  echo "    sudo ufw allow 47998/udp"
else
  result ok "ufw" "有効になっていない（別のファイアウォールを使っているなら、同じポートを開ける）"
fi

step "ヘッドセットから入力するこの PC の IP"
print_lan_ips
echo "  PICO 4 Ultra は、このうち同じ LAN にあるアドレスで PC につなぐ。"

step "まとめ"
printf '  OK %d、注意 %d、不足 %d\n' "$PASS" "$WARN" "$FAIL"
echo "  PICO 4 Ultra の側は、このスクリプトでは確かめられない。設定のバージョン情報で OS の版を見て、PC と同じ LAN に入れておく。"
if (( FAIL > 0 ))
then
  echo "  [不足] を解消してから 01_install.sh に進んでください。"
  exit 1
fi
echo "  01_install.sh に進めます。"
