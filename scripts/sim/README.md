# G1 の WBC＋腕テレオペのシミュ環境のスクリプト

脚は学習済みの WBC（WBC-AGILE）に任せ、腕だけを PICO 4 Ultra で動かす Unitree G1 のシミュを、GR00T E2E Reference Workflow の部品で作るためのスクリプト。

できるかの検討、ネットワークと画面の置き方、各段階の合格の目安は、次のページにまとめた。

https://mamoru1126.github.io/study_g1_GR00T/sim-setup/

## 段階とスクリプト

| 段階 | スクリプト | やること | ヘッドセット | 画面 |
| --- | --- | --- | --- | --- |
| 0 | `00_check_host.sh` | PC が条件を満たすかを確かめる（何も変えない） | 不要 | 不要 |
| 1 | `01_install.sh` | E2E を取得し、環境を作り、確認のスクリプトを通す | 不要 | 不要 |
| 2 | `02_validate.sh` | 公式の自動の確認と、手首を動かす記録（動画と骨盤の集計） | 不要 | 不要 |
| 3 | `03_drive.sh` | キーボードで G1 を歩かせる | 不要 | 要る |
| 4 | `04_cloudxr.sh`、`05_record.sh --test` | PICO 4 Ultra をつないで 1 件だけ記録する | 要る | 要る |
| 5 | `05_record.sh`、`06_review.sh` | お手本を記録し、中身と骨盤の動きを確かめる | 要る | 要る |
| 6（任意） | `10_lerobot_setup.sh`、`11_lerobot_sim.sh` | LeRobot の MuJoCo で、手が Dex1 の G1 を動かす | 不要（ゲームパッド） | 要る |

`body_motion.py` は、記録した HDF5 から骨盤の高さ、傾き、水平の移動をエピソードごとに出す。`02_validate.sh` と `06_review.sh` から呼ばれる。

## 使い方

このリポジトリを RTX 6000 Ada の PC に取得し、その一番上で 1 行ずつ実行する。

```bash
git clone https://github.com/mamoru1126/study_g1_GR00T.git
cd study_g1_GR00T
bash scripts/sim/00_check_host.sh
bash scripts/sim/01_install.sh
bash scripts/sim/02_validate.sh
bash scripts/sim/03_drive.sh
```

ヘッドセットを使う段階は、端末を 2 つ開く。

```bash
# 端末 1（記録が終わるまで開けたまま）
bash scripts/sim/04_cloudxr.sh local
# 端末 2
bash scripts/sim/05_record.sh --test
bash scripts/sim/05_record.sh -n 10 --hand left
```

記録が終わると、`06_review.sh` に渡すファイルの場所が端末に出る。

## 設定できること

| 環境変数 | 既定 | 意味 |
| --- | --- | --- |
| `G1_SIM_WORKSPACE` | `~/robot-workflows` | 取得と出力の置き場所 |
| `E2E_REF` | `eb48c11…`（2026-11-17 の main） | E2E の版。`main` で最新に追従する |
| `ISAAC_EULA_ACCEPTED` | なし | Isaac Sim のライセンスに同意したうえで `yes` にすると、毎回の確認を省く |
| `LEROBOT_REF` | `main` | 段階 6 の LeRobot の版 |

ログは `~/robot-workflows/g1-sim-logs/` に残る。

## 注意

- sudo は使わない。足りない道具は、入れ方を示して止まる。
- Isaac Sim と CloudXR のライセンスは、同意を聞いてから先に進む。
- 2026-12-12 の時点で、GPU のある PC ではまだ動かしていない。`bash -n` で文法を、公式の道具を偽物に置き換えて引数と順番を確かめた。
