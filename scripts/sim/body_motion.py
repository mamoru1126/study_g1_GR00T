#!/usr/bin/env python3
"""記録した HDF5 から、エピソードごとに骨盤（G1 の根元のリンク）の動きを集計する。

腕をテレオペしているあいだに、脚の WBC（AGILE）がどれだけ傾いたり踏み出したりしたかを、
数字で見るためのもの。06_review.sh から呼ばれる。単体でも動く。

  uv run --extra converter python body_motion.py FILE.hdf5 [--csv OUT.csv] [--wxyz]

（GR00T-E2E-Reference-Workflow の場所で実行する。h5py と numpy はその環境にある）

見るもの：
  高さ       states/articulation/robot/root_pose の z。環境の原点からの高さ
  傾き       骨盤の上向きの軸と、鉛直の軸のなす角
  水平の移動 最初の位置からの水平の距離の最大
  向きの変化 ヨー角の、最初からの変化の最大
  歩く指令   Arena の G1 の行動の末尾 7 つ（[vx, vy, wz]、腰の高さ、胴体の roll pitch yaw）か、
             公式のシーンの記録にある navigate_cmd

公式の自動の確認（sim-agile-locomotion と sim-arena-locomotion）の目安は、
骨盤の高さ 0.60〜0.90 m、傾き 0.45 rad 未満（tools/simulation/agile_validation.py）。
Isaac Lab 3.0 の姿勢の四元数は x, y, z, w の順（E2E のコードによる）。違う順の記録には --wxyz を使う。
"""

from __future__ import annotations

import argparse
import csv
import math
import re
import sys

import h5py
import numpy as np

MIN_PELVIS_HEIGHT_M = 0.60
MAX_PELVIS_HEIGHT_M = 0.90
MAX_PELVIS_TILT_RAD = 0.45
ARENA_G1_ACTION_DIMS = (23, 50)
LOCOMOTION_TAIL = 7
WALK_EPS = 0.05


def find_dataset(group, suffix: str, skip: str | None = None):
    """Return the first dataset under ``group`` whose path ends with ``suffix``."""
    hits: list[str] = []

    def visit(name, obj):
        if not isinstance(obj, h5py.Dataset):
            return
        if not name.endswith(suffix):
            return
        if skip is not None and skip in name:
            return
        hits.append(name)

    group.visititems(visit)
    if not hits:
        return None
    hits.sort(key=lambda name: (not name.startswith("states/"), name))
    return np.asarray(group[hits[0]][()], dtype=np.float64)


def pose_metrics(root_pose: np.ndarray, scalar_first: bool) -> dict[str, float]:
    if root_pose.ndim != 2 or root_pose.shape[1] < 7:
        raise ValueError(f"root_pose の形が想定外です：{root_pose.shape}")
    xyz = root_pose[:, 0:3]
    quat = root_pose[:, 3:7]
    if scalar_first:
        quat = quat[:, [1, 2, 3, 0]]
    norm = np.linalg.norm(quat, axis=1, keepdims=True)
    norm[norm == 0.0] = 1.0
    qx, qy, qz, qw = (quat / norm).T
    up_z = np.clip(1.0 - 2.0 * (qx * qx + qy * qy), -1.0, 1.0)
    tilt = np.arccos(up_z)
    yaw = np.unwrap(np.arctan2(2.0 * (qw * qz + qx * qy), 1.0 - 2.0 * (qy * qy + qz * qz)))
    planar = np.linalg.norm(xyz[:, 0:2] - xyz[0, 0:2], axis=1)
    return {
        "steps": int(root_pose.shape[0]),
        "height_min_m": float(xyz[:, 2].min()),
        "height_max_m": float(xyz[:, 2].max()),
        "tilt_max_rad": float(tilt.max()),
        "tilt_first_rad": float(tilt[0]),
        "planar_max_m": float(planar.max()),
        "planar_end_m": float(planar[-1]),
        "yaw_change_max_deg": float(np.degrees(np.abs(yaw - yaw[0]).max())),
    }


def command_metrics(group) -> dict[str, float] | None:
    navigate = find_dataset(group, "navigate_cmd")
    source = "navigate_cmd"
    if navigate is None:
        if "actions" not in group:
            return None
        actions = np.asarray(group["actions"][()], dtype=np.float64)
        if actions.ndim != 2 or actions.shape[1] not in ARENA_G1_ACTION_DIMS:
            return None
        navigate = actions[:, -LOCOMOTION_TAIL:-LOCOMOTION_TAIL + 3]
        source = f"actions の末尾（{actions.shape[1]} 次元）"
    if navigate.ndim != 2 or navigate.shape[1] < 3 or navigate.shape[0] == 0:
        return None
    magnitude = np.abs(navigate[:, 0:3]).max(axis=1)
    return {
        "source": source,
        "walk_fraction": float((magnitude > WALK_EPS).mean()),
        "vx_max": float(np.abs(navigate[:, 0]).max()),
        "vy_max": float(np.abs(navigate[:, 1]).max()),
        "wz_max": float(np.abs(navigate[:, 2]).max()),
    }


def episode_names(data) -> list[str]:
    def key(name: str):
        match = re.search(r"(\d+)$", name)
        return (int(match.group(1)) if match else math.inf, name)

    return sorted((name for name in data.keys() if isinstance(data[name], h5py.Group)), key=key)


def main() -> int:
    parser = argparse.ArgumentParser(description="記録した HDF5 の骨盤の動きを、エピソードごとに集計する。")
    parser.add_argument("file", help="記録したファイル（.hdf5）")
    parser.add_argument("--csv", help="結果を CSV にも書き出す")
    parser.add_argument("--wxyz", action="store_true", help="四元数を w, x, y, z の順として読む")
    args = parser.parse_args()

    rows: list[dict[str, object]] = []
    with h5py.File(args.file, "r") as handle:
        data = handle["data"] if "data" in handle else handle
        names = episode_names(data)
        if not names:
            print("エピソードが見つかりません。", file=sys.stderr)
            return 1
        for name in names:
            group = data[name]
            root_pose = find_dataset(group, "articulation/robot/root_pose", skip="initial_state")
            if root_pose is None:
                print(f"{name}：states の root_pose がないので飛ばします。", file=sys.stderr)
                continue
            row: dict[str, object] = {"episode": name}
            success = group.attrs.get("success")
            row["success"] = "" if success is None else bool(np.asarray(success).item())
            row.update(pose_metrics(root_pose, scalar_first=args.wxyz))
            command = command_metrics(group)
            if command is not None:
                row.update(command)
            rows.append(row)

    if not rows:
        print("集計できるエピソードがありませんでした。", file=sys.stderr)
        return 1

    print(f"ファイル：{args.file}")
    print(f"公式の目安：高さ {MIN_PELVIS_HEIGHT_M:.2f}〜{MAX_PELVIS_HEIGHT_M:.2f} m、傾き {MAX_PELVIS_TILT_RAD:.2f} rad 未満")
    print()
    header = "エピソード  成功   ステップ  高さ（m）    傾きの最大       水平の移動（最大／最後）  向きの変化  歩く指令の割合"
    print(header)
    suspicious_order = False
    for row in rows:
        tilt = float(row["tilt_max_rad"])
        flags = []
        if float(row["height_min_m"]) < MIN_PELVIS_HEIGHT_M or float(row["height_max_m"]) > MAX_PELVIS_HEIGHT_M:
            flags.append("高さが目安の外")
        if tilt >= MAX_PELVIS_TILT_RAD:
            flags.append("傾きが目安を超えた")
        if float(row["tilt_first_rad"]) > 0.5:
            suspicious_order = True
        walk = row.get("walk_fraction")
        walk_text = "記録なし" if walk is None else f"{float(walk) * 100:5.1f} %"
        success = row["success"]
        success_text = "不明" if success == "" else ("成功" if success else "失敗")
        print(
            f"{row['episode']:<11} {success_text:<4} {int(row['steps']):>8}  "
            f"{float(row['height_min_m']):.3f}〜{float(row['height_max_m']):.3f}  "
            f"{tilt:.3f} rad（{math.degrees(tilt):4.1f}°）  "
            f"{float(row['planar_max_m']):.3f}／{float(row['planar_end_m']):.3f} m      "
            f"{float(row['yaw_change_max_deg']):5.1f}°     {walk_text}"
            + (f"  ← {'、'.join(flags)}" if flags else "")
        )
    print()
    print("読み方：歩く指令の割合がほぼ 0 % なのに水平の移動が大きいエピソードは、")
    print("腕の動きに脚の WBC が反応して踏み出したか、足が滑った可能性がある。リプレイで確かめる。")
    if any("source" in row for row in rows):
        sources = sorted({str(row["source"]) for row in rows if "source" in row})
        print(f"歩く指令の出どころ：{'、'.join(sources)}（[vx, vy, wz] のどれかが {WALK_EPS} を超えた割合）")
    if suspicious_order:
        print("注意：最初のフレームから傾きが大きい。四元数の順番が違う可能性があるので、--wxyz でも見てみる。")

    if args.csv:
        fields = sorted({key for row in rows for key in row}, key=lambda k: (k != "episode", k))
        with open(args.csv, "w", newline="", encoding="utf-8") as out:
            writer = csv.DictWriter(out, fieldnames=fields)
            writer.writeheader()
            writer.writerows(rows)
        print(f"CSV：{args.csv}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
