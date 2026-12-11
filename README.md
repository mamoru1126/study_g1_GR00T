# study_g1_GR00T

Unitree G1 に、NVIDIA の GR00T N1.7 で作業を覚えさせるための勉強の資料を置くリポジトリ。NVIDIA の GR00T E2E Reference Workflow（G1 に「リンゴを皿に置く」を、テレオペ、学習、評価、実機まで通す公式の手順）で GR00T の使い方を学び、手元の G1（Dex1-1 のグリッパー）では Unitree の公式の道具で同じ流れを通す。

公開ページ：https://mamoru1126.github.io/study_g1_GR00T/

## 資料

| 日付 | 資料 |
| --- | --- |
| 2026-12-11 | [Unitree G1 と GR00T N1.7 の学習ロードマップ｜何ができるか、どの順で進めるか](https://mamoru1126.github.io/study_g1_GR00T/roadmap/) |
| 2026-12-11 | [Unitree G1 と GR00T のソフトウェア構成｜シミュレーション、実機、手元の機材での配置](https://mamoru1126.github.io/study_g1_GR00T/software/) |
| 2026-12-12 | [G1 の WBC＋腕テレオペのシミュ環境を作る｜できるかの検討と、段階ごとの手順](https://mamoru1126.github.io/study_g1_GR00T/sim-setup/) |

## スクリプト

| 場所 | 中身 |
| --- | --- |
| [`scripts/sim/`](scripts/sim/) | 脚は WBC-AGILE、腕は PICO 4 Ultra で動かす G1 のシミュを、段階ごとに作って確かめるスクリプト（確認、導入、自動の確認、歩行、CloudXR、記録、記録の確認、骨盤の動きの集計、任意の LeRobot）。使い方は [scripts/sim/README.md](scripts/sim/README.md) |

## 手元の機材

| 機材 | 状態 |
| --- | --- |
| Unitree G1 | あり。手は Dex1-1（2 本指のグリッパー）、頭に普通の RGB カメラ |
| PICO 4 Ultra | あり |
| RTX 6000 Ada（48GB） | あり |
| Jetson AGX Thor | なし |

## 何ができるか（要約）

- 公式のシミュの手順は、今の機材でそのまま最後まで通せる。公式が学習の構成として書いているのが RTX 6000 Ada 1 枚。
- 公式の実機の手順は、Thor に加えて Dex3-1 の手と RealSense が前提なので、手元の G1 では使えない。
- 手元の G1 は、Unitree の公式の道具（xr_teleoperate、unitree_IL_lerobot、unitree_sim_isaaclab）で、テレオペ、記録、学習、実機での実行まで通す。どれも Dex1 に対応している。学習する方策には GR00T も選べる。

## 確認の状況

資料の記述は、2026-12-11 と 2026-12-12 に各リポジトリと公式の文書を読んで照合した。資料のコマンドとスクリプトは、まだどれも手元の機材で実行していない（スクリプトは文法と、公式の道具を偽物に置き換えた流れだけを確かめた）。

## メモ

GitHub Pages の公開元は、master ブランチの `/docs`。資料の本体は `docs/` の下にある。
