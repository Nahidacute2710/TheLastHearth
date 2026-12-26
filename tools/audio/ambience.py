#!/usr/bin/env python3
"""D5: what a place sounds like when nobody does anything. Seamless loops (everything is laid out on a
circle), saved as OGG next to the music; data/audio/music/ambience_*.tres says where they play.

    python3 tools/audio/ambience.py [word]
"""
from __future__ import annotations

import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np

from score import RATE, limit, loudness, room, save_ogg
from sounds import KIT, STICK, WOOD_LOW, body, drop, fall, grains, hump, iron, noise, struck, sweep_noise

OUT = Path(__file__).resolve().parents[2] / "the-last-hearth/assets/audio/ambience"


class Place:
    def __init__(self, seconds: float, seed: int) -> None:
        self.size = int(seconds * RATE)
        self.seconds = seconds
        self.r = np.random.default_rng(seed)
        self.data = np.zeros((self.size, 2))

    def wave(self, turns: list) -> np.ndarray:
        """A slow curve 0..1 that closes on itself."""
        x = np.linspace(0, 2 * np.pi, self.size, endpoint=False)
        out = sum(np.sin(x * k + self.r.uniform(0, 6.28)) / (i + 1) ** 0.5 for i, k in enumerate(turns))
        return (out - out.min()) / (out.max() - out.min())

    def air(self, low: float, high: float, strength: float, turns: list, depth: float = 0.6, steep: int = 2) -> None:
        """Noise made in the frequency domain: periodic by itself."""
        f = np.fft.rfftfreq(self.size, 1.0 / RATE)
        shape = 1.0 / np.sqrt(1 + (low / np.maximum(f, 1)) ** (2 * steep)) / np.sqrt(1 + (f / high) ** (2 * steep))
        swell = 1.0 - depth + depth * self.wave(turns)
        for side in range(2):
            source = np.fft.irfft(np.fft.rfft(self.r.standard_normal(self.size)) * shape, self.size)
            self.data[:, side] += source / np.sqrt(np.mean(source ** 2)) * strength * swell

    def put(self, sound: np.ndarray, at: float, strength: float, pan: float = 0.0) -> None:
        index = (int(at * RATE) + np.arange(len(sound))) % self.size
        for side, share in enumerate((np.sqrt((1 - pan) / 2), np.sqrt((1 + pan) / 2))):
            np.add.at(self.data[:, side], index, sound * strength * share)

    def crackle(self, count: int, strength: float) -> None:
        for _ in range(count):
            snap = noise(self.r, self.r.uniform(0.003, 0.018), 700, 8000)
            snap *= np.exp(-np.linspace(0, 6, len(snap)))
            self.put(snap, self.r.uniform(0, self.seconds), strength * self.r.uniform(0.1, 1.0) ** 2.5, self.r.uniform(-0.4, 0.4))


def fire(p: Place, strength: float) -> None:
    p.air(60, 420, 0.05 * strength, [2, 5, 9, 17], 0.5)
    p.crackle(int(p.seconds * 7), 0.5 * strength)


def creak(r: np.random.Generator, seconds: float, low: float) -> np.ndarray:
    t = np.arange(int(seconds * RATE)) / RATE
    pulse = np.sin(2 * np.pi * np.cumsum(np.interp(t, [0, seconds * 0.4, seconds], [low, low * 1.7, low * 0.9])) / RATE)
    teeth = np.maximum(pulse, 0.92) - 0.92
    wood = body(r, 0.06, [(420, 0.012, 1.0), (910, 0.008, 0.6), (1700, 0.004, 0.3)])
    out = np.convolve(teeth / teeth.max(), wood)[:len(t)]
    return out / np.abs(out).max() * hump(seconds, 0.4)


def tavern_day() -> Place:
    p = Place(32, 1)
    fire(p, 1.0)
    p.air(180, 700, 0.008, [1, 3], 0.4)
    for at in (4.2, 13.7, 21.4, 27.9):  # a cup put down, a bowl
        p.put(struck(KIT, STICK, 0.12, p.r.uniform(0.5, 0.75)), at, 0.12, p.r.uniform(-0.7, 0.7))
        p.put(iron(p.r, p.r.uniform(1100, 1900), 0.05), at + 0.01, 0.04, 0.3)
    p.put(creak(p.r, 0.7, 24), 9.5, 0.06, -0.6)
    p.put(creak(p.r, 0.9, 19), 24.6, 0.05, 0.5)
    return p


def tavern_night() -> Place:
    p = Place(36, 2)
    fire(p, 0.62)
    p.air(130, 520, 0.03, [1, 2, 5], 0.85)  # wind outside, behind the wall
    for at, low in ((6.3, 15), (18.8, 21), (29.5, 13)):
        p.put(creak(p.r, 1.3, low), at, 0.06, p.r.uniform(-0.8, 0.8))
    return p


def mine() -> Place:
    p = Place(34, 3)
    p.air(35, 130, 0.05, [1, 2, 3], 0.5)
    p.air(300, 1100, 0.006, [1, 3], 0.8)
    for _ in range(15):  # drops into standing water
        high = p.r.uniform(900, 2100)
        t = np.arange(int(0.16 * RATE)) / RATE
        blip = np.sin(2 * np.pi * np.cumsum(high * (1 + 1.2 * t / 0.16)) / RATE) * np.exp(-t / 0.022)
        p.put(blip, p.r.uniform(0, 34), p.r.uniform(0.02, 0.09), p.r.uniform(-0.9, 0.9))
    for at in (7.4, 22.1):
        p.put(grains(p.r, 0.9, 30, 400, 3500, 0.4, 0.01), at, 0.14, p.r.uniform(-0.8, 0.8))
    p.put(iron(p.r, 210, 0.5), 15.3, 0.05, 0.7)
    p.put(iron(p.r, 236, 0.4), 16.1, 0.03, 0.7)
    p.put(creak(p.r, 1.4, 12), 28.6, 0.08, -0.5)
    return p


def forest() -> Place:
    p = Place(38, 4)
    p.air(220, 1500, 0.035, [1, 2, 5, 7], 0.8)
    p.air(2500, 8000, 0.007, [2, 3, 7], 0.85)
    p.air(50, 180, 0.02, [1, 3], 0.7)
    for at, low in ((5.0, 11), (17.2, 17), (31.0, 13)):
        p.put(creak(p.r, 1.6, low), at, 0.1, p.r.uniform(-0.9, 0.9))
    for at in (11.4, 26.0):
        p.put(grains(p.r, 0.5, 26, 1500, 7000, 0.3), at, 0.12, p.r.uniform(-0.9, 0.9))
    return p


def ruins() -> Place:
    p = Place(40, 5)
    p.air(160, 700, 0.03, [1, 2, 3], 0.8)
    p.air(620, 780, 0.012, [1, 3, 4], 0.95, 4)  # the wind finds a window
    p.air(980, 1150, 0.006, [2, 3, 5], 0.95, 4)
    p.air(3500, 9000, 0.004, [2, 5], 0.8)
    for at, strength in ((9.0, 0.04), (31.5, 0.03)):
        p.put(body(p.r, 4.0, [(233, 1.2, 0.8), (281, 0.9, 0.5), (466, 0.7, 0.5), (700, 0.4, 0.3)]) * np.minimum(np.arange(4 * RATE) / RATE / 0.05, 1), at, strength, -0.6)
    p.put(grains(p.r, 1.2, 40, 500, 4500, 0.5, 0.008), 20.0, 0.1, 0.7)
    return p


def cellar() -> Place:
    p = Place(32, 6)
    p.air(30, 110, 0.05, [1, 2], 0.4)
    # Something breathes: in 3 s, out 5 s.
    for turn in range(4):
        p.put(sweep_noise(p.r, 3.0, [260, 520], 0.5) * hump(3.0, 0.7, 1.4), turn * 8.0, 0.05, -0.1)
        p.put(sweep_noise(p.r, 4.4, [460, 180], 0.5) * hump(4.4, 0.25, 1.4), turn * 8.0 + 3.3, 0.07, 0.1)
    for at in (6.1, 19.4):
        p.put(drop(0.5, 70, 38, 0.06, 0.14), at, 0.16)
    p.put(struck(KIT, WOOD_LOW, 0.2, 0.3), 26.7, 0.05, 0.6)
    return p


# name: (recipe, loudness, room, heard after the demo)
PLACES = {
    "tavern_day": (tavern_day, -34.0, (0.8, 0.2, 3000), False), "tavern_night": (tavern_night, -36.0, (0.8, 0.2, 2600), False),
    "mine": (mine, -36.0, (3.0, 0.6, 1800), False), "forest": (forest, -35.0, (1.8, 0.25, 2500), True),
    "ruins": (ruins, -35.0, (3.0, 0.4, 2300), True), "cellar": (cellar, -34.0, (2.2, 0.4, 1500), True),
}


def render(name: str) -> str:
    make, level, (seconds, wet, dark), story = PLACES[name]
    data = room(make().data.astype(np.float32), seconds, wet, dark, True)
    data *= 10 ** ((level - loudness(data)) / 20)
    data = limit(data, 10 ** (-6.0 / 20))
    path = OUT / ("story" if story else "") / f"amb_{name}.ogg"
    save_ogg(data, path, 3.0)
    return f"{name:14s} {len(data) / RATE:5.1f} s {loudness(data):6.1f} LUFS  peak {20 * np.log10(np.abs(data).max()):5.1f} dB  {path.stat().st_size // 1024} KB"


if __name__ == "__main__":
    with ThreadPoolExecutor(2) as pool:
        for line in pool.map(render, [n for n in PLACES if len(sys.argv) < 2 or sys.argv[1] in n]):
            print(line, flush=True)
