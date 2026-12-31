#!/usr/bin/env python3
"""D7: one OGG with version A, then version B, of every piece that has two, and the times of each.

    python3 tools/audio/compare_ab.py OUT.ogg      # writes OUT.ogg and OUT.txt beside it

A piece in two layers starts with the first alone (walking, the boss above half its health) and goes
on with both, as in the game.
"""
import subprocess
import sys
from pathlib import Path

import numpy as np

from score import RATE, limit, save_ogg

MUSIC = Path(__file__).resolve().parents[2] / "the-last-hearth/assets/audio/music"
# name in Vietnamese, first layer, second layer, share of the piece before the second comes in
PIECES = [
    ("Quán ban ngày", "mus_tavern_day", None, 0), ("Quán buổi tối", "mus_tavern_night", None, 0),
    ("Mỏ (đi đường, rồi đánh nhau)", "mus_mine_calm", "mus_mine_fight", 0.5),
    ("Quản Đốc Rỗng", "story/mus_boss_foreman_low", "story/mus_boss_foreman_high", 0.25),
    ("Lão Gạc Tro", "story/mus_boss_antler_low", "story/mus_boss_antler_high", 0.17),
    ("Chủ Lễ Rỗng", "story/mus_boss_celebrant_low", "story/mus_boss_celebrant_high", 0.2),
    ("Hơi Thở, pha 1", "story/mus_breath_1", None, 0),
]
GAP = 1.5
FADE = 1.2


def read(path: Path) -> np.ndarray:
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", str(path), "-f", "s16le", "-ar", str(RATE), "-ac", "2", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.int16).reshape(-1, 2).astype(np.float32) / 32768.0


def heard(first: Path, second: Path | None, share: float) -> tuple[np.ndarray, float]:
    data = read(first)
    if second is None:
        return data, 0.0
    over = read(second)[:len(data)]
    start = int(len(data) * share)
    over[:start] = 0.0
    over[start:start + RATE] *= np.linspace(0.0, 1.0, RATE)[:, None]
    return data[:len(over)] + over, start / RATE


def main() -> None:
    out = Path(sys.argv[1])
    whole, table, now = [], [], 0.0
    clock = lambda seconds: f"{int(seconds) // 60:02d}:{int(seconds) % 60:02d}"
    for name, first, second, share in PIECES:
        for version in "AB":
            path = lambda stem: MUSIC / (f"{stem}.ogg" if version == "A" else f"version_b/{stem.split('/')[-1]}_b.ogg")
            data, joins = heard(path(first), path(second) if second else None, share)
            edge = int(FADE * RATE)
            data = data.copy()
            data[:RATE // 20] *= np.linspace(0, 1, RATE // 20)[:, None]
            data[-edge:] *= np.linspace(1, 0, edge)[:, None]
            table.append(f"{clock(now)}  {version}  {name}" + (f"  (lớp hai vào ở {clock(now + joins)})" if second else ""))
            whole += [data, np.zeros((int(GAP * RATE), 2), dtype=np.float32)]
            now += len(data) / RATE + GAP
    save_ogg(limit(np.concatenate(whole), 0.8), out, 3.0)
    out.with_suffix(".txt").write_text("\n".join(table) + "\n", encoding="utf-8")
    print("\n".join(table), f"\n{clock(now)}  hết, {out.stat().st_size / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
