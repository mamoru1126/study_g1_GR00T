# study_g1_GR00T

Unitree G1 に、NVIDIA の GR00T N1.7 で作業を覚えさせるための勉強の資料を置くリポジトリ。NVIDIA の GR00T E2E Reference Workflow（G1 に「リンゴを皿に置く」を、テレオペ、学習、評価、実機まで通す公式の手順）を軸にしている。

公開ページ：https://mamoru1126.github.io/study_g1_GR00T/

## 資料

| 日付 | 資料 |
| --- | --- |
| 2026-12-11 | [Unitree G1 と GR00T N1.7 の学習ロードマップ｜何ができるか、どの順で進めるか](https://mamoru1126.github.io/study_g1_GR00T/roadmap/) |
| 2026-12-11 | [Unitree G1 と GR00T のソフトウェア構成｜シミュレーション、実機、手元の機材での配置](https://mamoru1126.github.io/study_g1_GR00T/software/) |

## 想定している機材

| 機材 | 状態 |
| --- | --- |
| Unitree G1 | あり（手とカメラの構成は未確認） |
| PICO 4 Ultra | あり |
| RTX 6000 | あり（Ada、48GB と想定。未確認） |
| Jetson AGX Thor | なし |

## 何ができるか（要約）

- シミュレーションの中なら、今の機材で最後まで通せる。PICO 4 Ultra でお手本を録り、RTX 6000 で GR00T N1.7 を追加学習し、Isaac Lab-Arena で成功率を測る。
- 実機は、公式の手順のままだと Jetson AGX Thor が要る。公式の手順の部品のうち、x86 の PC で実機まで検証済みと書かれているのは、テレオペのパッケージだけ。
- Thor がない場合の候補は、SONIC を使う経路と、Isaac ROS の構成を x86 の PC で組む経路。詳しくはソフトウェア構成の 4 章。

## 確認の状況

資料の記述は、2026-12-11 に公式の文書と照合した。資料のコマンドは、まだどれも手元の機材で実行していない。

## メモ

GitHub Pages の公開元は、master ブランチの `/docs`。資料の本体は `docs/` の下にある。
