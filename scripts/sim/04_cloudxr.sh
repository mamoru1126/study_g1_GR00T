#!/usr/bin/env bash
# 段階 4：CloudXR を起動して、PICO 4 Ultra をつなげる状態にする。記録の間、この端末は開けたままにする。
#
# 使い方：
#   bash scripts/sim/04_cloudxr.sh local    （PC が Web クライアントも配る。ヘッドセットはネットに出なくてよい）
#   bash scripts/sim/04_cloudxr.sh online   （G1 の公式の手順どおり。ヘッドセットが GitHub 上のクライアントを開く）
#
# local は、公式の手順のうち H2 の記録の手順にある方法（--host-client）を G1 に使うもの。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

require_e2e
cd "$E2E_DIR"

mode="${1:-local}"
case "$mode" in
  local)
    require_cmd curl "sudo apt install curl で入れてください。"
    if [[ ! -f "$CLIENT_DIR/index.html" || ! -f "$CLIENT_DIR/bundle.js" ]]
    then
      step "Isaac Capture の Web クライアント（v$CLIENT_VERSION）を取得"
      curl --fail --location --create-dirs "$CLIENT_URL_BASE/index.html" --output "$CLIENT_DIR/index.html"
      curl --fail --location "$CLIENT_URL_BASE/bundle.js" --output "$CLIENT_DIR/bundle.js"
    fi
    export TELEOP_WEB_CLIENT_STATIC_DIR="$CLIENT_DIR"
    confirm_cloudxr_eula
    step "この後の順番"
    echo "  1. この端末は開けたまま、別の端末で 05_record.sh を起動する。"
    echo "  2. Isaac Sim の画面で XR → Start XR を押す。"
    echo "  3. PICO 4 Ultra を、この PC と同じ LAN に入れる。"
    echo "  4. PICO のブラウザで次のどれかを開く（ヘッドセットから届くアドレスを選ぶ）。"
    for ip_addr in $(lan_ip_list)
    do
      echo "       https://$ip_addr:48322/client/"
    done
    echo "  5. 証明書の確認が出たら受け入れる。"
    echo "  6. Pico 4 Ultra の設定を選び、映像のコーデックを H.264 にしてから CONNECT。"
    echo "     重いときの目安：72 FPS、最大 100 Mbps、片目 1792 × 1536、深度の再投影の格子 64 × 64。"
    echo "  7. 記録のパネルの Play で、最初のエピソードを始める。"
    step "CloudXR を起動（止めるときは Ctrl+C）"
    exec uv run --frozen --no-sync python -m isaacteleop.cloudxr --accept-eula --host-client
    ;;
  online)
    step "この後の順番"
    echo "  1. この端末は開けたまま、別の端末で 05_record.sh を起動する。"
    echo "  2. Isaac Sim の画面で XR → Start XR を押す。"
    echo "  3. PICO 4 Ultra を、この PC と同じ LAN で、ネットにも出られる Wi-Fi に入れる。"
    echo "  4. PICO のブラウザで $CLIENT_URL_BASE/ を開く。"
    echo "  5. この PC の IP を入力し、証明書を受け入れて接続する。候補："
    print_lan_ips
    echo "  6. 記録のパネルの Play で、最初のエピソードを始める。"
    step "CloudXR を起動（初回は CloudXR のライセンスへの同意を聞かれる。止めるときは Ctrl+C）"
    exec uv run python -m isaacteleop.cloudxr
    ;;
  *)
    die "local か online を指定してください。"
    ;;
esac
