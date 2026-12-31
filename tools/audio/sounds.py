#!/usr/bin/env python3
"""D5: the sounds of THE LAST HEARTH, made from noise, struck bodies and single FluidR3 notes.

    python3 tools/audio/sounds.py                # all of them, then writes data/audio/sfx_library.tres
    python3 tools/audio/sounds.py step coin      # only ids that contain a word (+ the library)

Every recipe gets a random generator and the number of the variant, so the 3-4 takes of one sound
differ the way two real blows do. Loudness is set by kind (GOALS), measured, never guessed; the older
placeholder sounds that are still in use get their level from the same table (volume_db).
Needs fluidsynth + FluidR3 (MIT, docs/AUDIO_CREDITS.md) for a few struck bodies.
"""
from __future__ import annotations

import re
import subprocess
import sys
import tempfile
import wave
from functools import lru_cache
from pathlib import Path

import numpy as np

from score import RATE, SOUND_FONT, Piece, Part, _midi, limit

ROOT = Path(__file__).resolve().parents[2] / "the-last-hearth"
OUT = ROOT / "assets/audio/sfx"
LIBRARY = ROOT / "data/audio/sfx_library.tres"
Rng = np.random.Generator


# --- building blocks ----------------------------------------------------------------------------------------

def clock(seconds: float) -> np.ndarray:
    return np.arange(int(seconds * RATE)) / RATE


def band(data: np.ndarray, low: float, high: float, steep: int = 2) -> np.ndarray:
    f = np.fft.rfftfreq(len(data), 1.0 / RATE)
    shape = 1.0 / np.sqrt(1.0 + (low / np.maximum(f, 1.0)) ** (2 * steep)) / np.sqrt(1.0 + (f / high) ** (2 * steep))
    return np.fft.irfft(np.fft.rfft(data) * shape, len(data))


def noise(r: Rng, seconds: float, low: float = 40.0, high: float = 12000.0) -> np.ndarray:
    data = band(r.standard_normal(int(seconds * RATE)), low, high)
    return data / np.abs(data).max()


def fall(seconds: float, decay: float, attack: float = 0.001) -> np.ndarray:
    t = clock(seconds)
    return np.minimum(t / attack, 1.0) * np.exp(-t / decay)


def hump(seconds: float, top: float = 0.4, sharp: float = 1.6) -> np.ndarray:
    """Rises to `top` (share of the length) and goes again: a whoosh."""
    x = np.linspace(0.0, 1.0, int(seconds * RATE))
    return np.where(x < top, x / top, (1.0 - x) / (1.0 - top)) ** sharp


def body(r: Rng, seconds: float, tones: list, detune: float = 0.015) -> np.ndarray:
    """A struck thing: (frequency, decay, strength) of its modes."""
    t = clock(seconds)
    out = np.zeros(len(t))
    for frequency, decay, strength in tones:
        out += strength * np.sin(2 * np.pi * frequency * (1.0 + r.uniform(-detune, detune)) * t + r.uniform(0, 0.6)) * np.exp(-t / (decay * r.uniform(0.85, 1.15)))
    return out * np.minimum(t / 0.0008, 1.0)


def drop(seconds: float, start: float, end: float, glide: float, decay: float) -> np.ndarray:
    """A thump: a low tone that falls."""
    t = clock(seconds)
    f = end + (start - end) * np.exp(-t / glide)
    return np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t / decay) * np.minimum(t / 0.002, 1.0)


def sweep_noise(r: Rng, seconds: float, path: list, width: float = 0.5) -> np.ndarray:
    """Noise whose colour moves along `path` (Hz), in 16 crossfaded bands: air, cloth, breath."""
    source = r.standard_normal(int(seconds * RATE))
    x = np.linspace(0.0, 1.0, len(source))
    center = np.exp(np.interp(x, np.linspace(0, 1, len(path)), np.log(path)))
    out = np.zeros(len(source))
    for middle in np.geomspace(120, 11000, 16):
        share = np.exp(-0.5 * (np.log(middle / center) / width) ** 2)
        out += band(source, middle / 1.2, middle * 1.2) * share
    return out / np.abs(out).max()


def grains(r: Rng, seconds: float, count: int, low: float, high: float, top: float = 0.2, size: float = 0.006) -> np.ndarray:
    """Many small knocks: gravel, embers, ash, leaves."""
    out = np.zeros(int(seconds * RATE))
    for _ in range(count):
        at = int(min(r.exponential(top), 0.95) * seconds * RATE)
        bit = noise(r, size * r.uniform(0.5, 2.0), low, high) * r.uniform(0.2, 1.0) ** 2
        bit *= np.exp(-np.linspace(0, 5, len(bit)))
        end = min(at + len(bit), len(out))
        out[at:end] += bit[:end - at]
    return out


def add(*layers: tuple) -> np.ndarray:
    """(sound, strength[, seconds later]) -> one sound."""
    size = max(len(layer[0]) + int((layer[2] if len(layer) > 2 else 0.0) * RATE) for layer in layers)
    out = np.zeros(size)
    for layer in layers:
        start = int((layer[2] if len(layer) > 2 else 0.0) * RATE)
        out[start:start + len(layer[0])] += layer[0] * layer[1]
    return out


def warm(data: np.ndarray, drive: float = 1.5) -> np.ndarray:
    return np.tanh(data / max(np.abs(data).max(), 1e-9) * drive) / np.tanh(drive)


def space(r: Rng, data: np.ndarray, seconds: float, wet: float, dark: float = 2500.0) -> np.ndarray:
    tail = noise(r, seconds, 150, dark) * np.exp(-np.linspace(0, 6.5, int(seconds * RATE)))
    tail /= np.sqrt(np.sum(tail ** 2))
    size = len(data) + len(tail)
    return np.pad(data, (0, len(tail))) + wet * np.fft.irfft(np.fft.rfft(data, size) * np.fft.rfft(tail, size), size)


@lru_cache(maxsize=None)
def _struck(program: int, tone: int, force: float, seconds: float) -> bytes:
    piece = Piece("one", 60, seconds)
    piece.parts = [Part(program, 0.9).note(0, seconds, tone, force)]
    with tempfile.TemporaryDirectory() as folder:
        midi, sound = Path(folder) / "a.mid", Path(folder) / "a.wav"
        midi.write_bytes(_midi(piece, 1))
        subprocess.run(["fluidsynth", "-ni", "-q", "-g", "1.0", "-R", "0", "-C", "0", "-r", str(RATE), "-O", "s16", "-T", "wav", "-F", str(sound), SOUND_FONT, str(midi)], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        with wave.open(str(sound)) as reader:
            data = np.frombuffer(reader.readframes(reader.getnframes()), dtype=np.int16).reshape(-1, 2).mean(axis=1)
    data = data[:int(seconds * RATE)]
    start = int(np.argmax(np.abs(data) > np.abs(data).max() * 0.05))
    data = data[max(start - 20, 0):]
    data = data / np.abs(data).max()
    return data.astype(np.float64).tobytes()


def struck(program: int, tone: int, seconds: float = 0.6, speed: float = 1.0, force: float = 0.95) -> np.ndarray:
    """One note of the sound font (program -1 = the drum kit), played faster or slower."""
    data = np.frombuffer(_struck(program, tone, force, seconds), dtype=np.float64)
    if speed != 1.0:
        data = np.interp(np.arange(0, len(data) - 1, speed), np.arange(len(data)), data)
    return data * np.exp(-np.linspace(0, 3.0, len(data)) ** 3 / 9)


STICK, SNARE, KICK, COWBELL, WOOD_HIGH, WOOD_LOW, TRIANGLE, SHAKER, CABASA, CRASH = 37, 38, 36, 56, 76, 77, 81, 82, 69, 49
KIT = -1


# --- blows -----------------------------------------------------------------------------------------------------

def whoosh(r, seconds, path, top=0.5, width=0.45):
    return sweep_noise(r, seconds, path, width) * hump(seconds, top)


def swing(r, v):
    return whoosh(r, r.uniform(0.17, 0.2), [500, 1900 + 200 * v, 700], 0.55)


def swing_heavy(r, v):
    return add((whoosh(r, 0.32, [220, 900 + 80 * v, 260], 0.6), 1.0), (drop(0.3, 120, 60, 0.1, 0.12), 0.25, 0.08))


def axe_combo(r, v):
    return add((whoosh(r, 0.26, [300, 1300, 420], 0.55), 1.0), (body(r, 0.3, [(610, 0.09, 0.3), (1480, 0.05, 0.2)]), 0.16, 0.1))


def flesh(r, weight):
    """What every blow lands on: cloth, ash, something that was a person."""
    return add((drop(0.18, 210 - 60 * weight, 62, 0.03, 0.05 + 0.03 * weight), 0.9), (noise(r, 0.07, 200, 2400) * fall(0.07, 0.016), 0.7), (grains(r, 0.22, 26, 900, 6000), 0.35, 0.01))


def iron(r, base, ring, strength=1.0):
    return body(r, max(ring * 5, 0.12), [(base, ring, strength), (base * 2.32, ring * 0.7, 0.6 * strength), (base * 3.86, ring * 0.45, 0.45 * strength), (base * 5.9, ring * 0.25, 0.3 * strength)], 0.02)


def hit_pickaxe(r, v):
    return warm(add((flesh(r, 0.3), 1.0), (iron(r, 760, 0.045), 0.34), (noise(r, 0.02, 2500, 9000) * fall(0.02, 0.004), 0.7)), 1.8)


def hit_cleaver(r, v):
    return warm(add((noise(r, 0.05, 1500, 9000) * fall(0.05, 0.011), 1.0), (flesh(r, 0.0), 0.7), (iron(r, 1650, 0.05), 0.22), (whoosh(r, 0.1, [4000, 1500], 0.2), 0.3, 0.01)), 1.6)


def hit_hammer(r, v):
    return warm(add((drop(0.34, 150, 42, 0.04, 0.11), 1.2), (struck(KIT, KICK, 0.4, 0.8), 0.7), (flesh(r, 1.0), 0.8), (grains(r, 0.4, 40, 500, 4000), 0.4, 0.03)), 2.2)


def hit_axe(r, v):
    return warm(add((flesh(r, 0.6), 1.0), (struck(KIT, WOOD_LOW, 0.2, 0.62 + 0.03 * v), 0.5), (noise(r, 0.06, 700, 5000) * fall(0.06, 0.013), 0.8), (iron(r, 980, 0.03), 0.18)), 1.9)


def armored(blow, base, ring):
    def make(r, v):
        return warm(add((blow(r, v), 0.55), (iron(r, base * r.uniform(0.96, 1.05), ring), 0.62), (noise(r, 0.025, 3000, 11000) * fall(0.025, 0.005), 0.6)), 1.5)
    return make


def crit_hit(r, v):
    return warm(add((hit_hammer(r, v), 0.7), (whoosh(r, 0.22, [900, 5200, 1800], 0.2), 0.6), (body(r, 0.5, [(1320, 0.13, 0.5), (1980, 0.1, 0.35), (2650, 0.07, 0.2)]), 0.4)), 1.5)


def enemy_ash(r, v):
    """No scream: somebody turns to ash, and a little warmth goes up."""
    return add((sweep_noise(r, 0.75, [1800, 900, 3200], 0.7) * hump(0.75, 0.18, 1.4), 0.8), (grains(r, 0.8, 70, 1500, 8000, 0.35), 0.5), (body(r, 0.9, [(523 * r.choice([1, 1.122, 1.335]), 0.25, 0.4)]), 0.14, 0.15))


# --- Maren --------------------------------------------------------------------------------------------------------

def dodge(r, v):
    return add((whoosh(r, 0.3, [500, 1500, 420], 0.35, 0.6), 0.9), (noise(r, 0.12, 120, 900) * fall(0.12, 0.04, 0.01), 0.5, 0.13), (grains(r, 0.2, 12, 700, 3500), 0.3, 0.14))


def player_hurt(r, v):
    return warm(add((drop(0.24, 190, 70, 0.05, 0.07), 1.0), (noise(r, 0.09, 250, 3000) * fall(0.09, 0.02), 0.8), (body(r, 0.3, [(311, 0.08, 0.5), (330, 0.08, 0.5)]), 0.5), (sweep_noise(r, 0.2, [1400, 600], 0.4) * hump(0.2, 0.25), 0.35, 0.03)), 2.0)


def guard_block(r, v):
    return warm(add((iron(r, 520 + 25 * v, 0.07), 0.7), (struck(KIT, STICK, 0.15, 0.7), 0.6), (drop(0.16, 170, 80, 0.03, 0.045), 0.8), (noise(r, 0.03, 1800, 9000) * fall(0.03, 0.006), 0.7)), 1.7)


def parry(r, v):
    """The guard goes up: cloth and a click, quiet."""
    return add((whoosh(r, 0.12, [900, 2600], 0.6), 0.6), (struck(KIT, STICK, 0.1, 1.2), 0.3, 0.05))


def parry_success(r, v):
    base = 1174.7 * [1.0, 1.122, 1.0][v % 3]
    return add((iron(r, 690, 0.12), 0.5), (body(r, 1.1, [(base, 0.32, 1.0), (base * 1.5, 0.26, 0.6), (base * 2.76, 0.12, 0.3)], 0.003), 0.55), (noise(r, 0.03, 3000, 12000) * fall(0.03, 0.006), 0.7), (drop(0.2, 140, 60, 0.03, 0.06), 0.6))


def perfect_dodge(r, v):
    return add((whoosh(r, 0.4, [700, 4200], 0.75), 0.6), (body(r, 0.9, [(987.8, 0.25, 0.5), (1480, 0.2, 0.4)], 0.003), 0.5, 0.18))


def heartbeat(r, v):
    beat = band(drop(0.2, 80, 44, 0.03, 0.06), 30, 200)
    return add((beat, 1.0), (beat, 0.7, 0.2))


def step(low, high, thump, scrape, count, knock=None):
    def make(r, v):
        layers = [(drop(0.09, 130, 75, 0.02, 0.022), thump * r.uniform(0.85, 1.1)), (noise(r, 0.05, low, high) * fall(0.05, 0.011, 0.002), 0.5), (grains(r, 0.13, count, low * 1.6, high * 1.3, 0.3, 0.004), scrape)]
        if knock is not None:
            layers.append((struck(KIT, knock[0], 0.12, knock[1] * r.uniform(0.94, 1.06)), knock[2]))
        return add(*layers)
    return make


# --- fire, kitchen, house ------------------------------------------------------------------------------------------

def crackles(r, seconds, count, strength=1.0):
    out = np.zeros(int(seconds * RATE))
    for _ in range(count):
        at = int(r.uniform(0, seconds - 0.05) * RATE)
        snap = noise(r, r.uniform(0.004, 0.02), 900, 9000)
        snap *= np.exp(-np.linspace(0, 6, len(snap))) * r.uniform(0.15, 1.0) ** 2 * strength
        out[at:at + len(snap)] += snap
    return out


def hearth_kindle(r, v):
    return add((sweep_noise(r, 0.95, [180, 700, 260], 0.8) * hump(0.95, 0.22, 1.5), 0.9), (crackles(r, 1.1, 26), 0.7, 0.08), (drop(0.5, 95, 50, 0.1, 0.16), 0.5))


def relight(r, v):
    """Thắp Lại: a breath, a flame that takes, and the first call of the theme (A D' C' A) as warm glass."""
    layers = [(sweep_noise(r, 1.3, [160, 900, 320], 0.8) * hump(1.3, 0.25, 1.4), 0.7), (crackles(r, 1.6, 34), 0.45, 0.15), (drop(0.6, 100, 52, 0.12, 0.2), 0.5)]
    for index, frequency in enumerate((440.0, 587.3, 523.3, 440.0)[:4]):
        layers.append((body(r, 1.6, [(frequency, 0.5, 0.6), (frequency * 2, 0.3, 0.3), (frequency * 3.01, 0.12, 0.12)], 0.002) * np.minimum(clock(1.6) / 0.02, 1.0), 0.3, 0.22 + 0.2 * index))
    return space(r, add(*layers), 0.9, 0.25)


def relight_breath(r, v):
    """E goes down: she blows on the ember."""
    return add((sweep_noise(r, 0.5, [900, 2400, 1300], 0.6) * hump(0.5, 0.5, 1.4), 0.8), (crackles(r, 0.5, 10), 0.4))


def warm_crackle(r, v):
    return add((crackles(r, 0.5, 12), 1.0), (noise(r, 0.5, 100, 500) * hump(0.5, 0.3), 0.15))


def lantern_relight(r, v):
    return add((struck(KIT, STICK, 0.1, 1.5), 0.3), (sweep_noise(r, 0.5, [500, 1600, 600], 0.7) * hump(0.5, 0.2), 0.8, 0.05), (body(r, 0.9, [(1318, 0.2, 0.4), (1760, 0.16, 0.3)], 0.003), 0.25, 0.1))


def lantern_snuff(r, v):
    return add((sweep_noise(r, 0.45, [2600, 700, 300], 0.6) * hump(0.45, 0.1, 1.5), 0.9), (body(r, 0.5, [(392, 0.12, 0.4), (370, 0.12, 0.4)]), 0.2))


def cook_start(r, v):
    """Something wet goes into a hot pot; the lid."""
    return add((noise(r, 1.0, 2500, 10000) * fall(1.0, 0.28, 0.02), 0.55), (iron(r, 430, 0.09), 0.35), (body(r, 0.4, [(210, 0.05, 1.0)]), 0.4), (struck(KIT, STICK, 0.1, 0.6), 0.4, 0.42), (iron(r, 610, 0.05), 0.2, 0.42))


def cook_done(r, v):
    return add((iron(r, 830, 0.2), 0.45), (iron(r, 1245, 0.24), 0.4, 0.14), (noise(r, 0.7, 2500, 9000) * hump(0.7, 0.3), 0.12), (body(r, 0.4, [(180, 0.04, 1.0)]), 0.3))


def coin(r, v):
    """Two or three coins on wood, never the same handful."""
    layers = [(struck(KIT, STICK, 0.08, 0.8), 0.25)]
    at = 0.0
    for _ in range(2 + v % 2):
        base = r.uniform(2500, 3600)
        layers.append((body(r, 0.5, [(base, 0.075, 0.7), (base * 1.52, 0.06, 0.5), (base * 2.31, 0.035, 0.35)], 0.01), r.uniform(0.5, 0.9), at))
        at += r.uniform(0.045, 0.085)
    return add(*layers)


def ui_click(r, v):
    return add((struck(KIT, WOOD_HIGH, 0.1, 0.9 + 0.05 * v), 0.6), (noise(r, 0.012, 1500, 7000) * fall(0.012, 0.003), 0.4))


def door_open(r, v):
    t = clock(0.5)
    creak = np.sign(np.sin(2 * np.pi * np.cumsum(np.interp(t, [0, 0.2, 0.5], [70, 115 + 10 * v, 60])) / RATE)) * r.uniform(0.7, 1.0, len(t))
    return add((struck(KIT, WOOD_LOW, 0.2, 0.5), 0.8), (iron(r, 1150, 0.03), 0.2, 0.02), (band(creak, 350, 2600) * hump(0.5, 0.5), 0.16, 0.1), (drop(0.2, 100, 60, 0.04, 0.06), 0.8, 0.55), (struck(KIT, WOOD_LOW, 0.2, 0.42), 0.5, 0.55))


def gate_open(r, v):
    return space(r, add((iron(r, 180, 0.16), 0.5), (grains(r, 0.7, 60, 300, 3500, 0.5, 0.012), 0.8), (drop(0.4, 90, 42, 0.05, 0.13), 1.0, 0.5), (iron(r, 262, 0.1), 0.4, 0.5)), 0.7, 0.3)


def chest_open(r, v):
    return add((iron(r, 900, 0.04), 0.4), (struck(KIT, WOOD_LOW, 0.2, 0.55), 0.7, 0.06), (body(r, 1.0, [(784, 0.22, 0.5), (1175, 0.2, 0.35)], 0.003), 0.3, 0.22))


def lever(r, v):
    return add((iron(r, 340, 0.05), 0.6), (struck(KIT, STICK, 0.12, 0.55), 0.6, 0.09), (iron(r, 240, 0.09), 0.6, 0.17), (drop(0.2, 110, 60, 0.03, 0.06), 0.7, 0.17))


def pickup(r, v):
    return add((noise(r, 0.05, 600, 4000) * fall(0.05, 0.014), 0.4), (body(r, 0.4, [(587 * [1, 1.122, 1.26][v % 3], 0.07, 0.6), (1174, 0.05, 0.25)], 0.004), 0.5, 0.01))


def pickup_soft(r, v):
    return add((noise(r, 0.09, 300, 2200) * fall(0.09, 0.025, 0.004), 0.8), (drop(0.08, 240, 150, 0.02, 0.02), 0.5))


def pickup_ore(r, v):
    return add((iron(r, 1300 * r.uniform(0.9, 1.1), 0.035), 0.45), (struck(KIT, STICK, 0.08, 1.1), 0.5), (grains(r, 0.12, 8, 1500, 7000), 0.4))


def pickup_wood(r, v):
    return add((struck(KIT, WOOD_LOW, 0.15, 0.7 + 0.05 * v), 0.8), (struck(KIT, WOOD_LOW, 0.12, 0.85), 0.5, 0.06))


def ore_hit(r, v):
    return warm(add((iron(r, 1050 + 60 * v, 0.06), 0.55), (noise(r, 0.03, 1500, 9000) * fall(0.03, 0.007), 0.9), (grains(r, 0.25, 18, 1200, 7000), 0.5, 0.01), (drop(0.1, 200, 90, 0.02, 0.03), 0.6)), 1.6)


def ore_break(r, v):
    return warm(add((ore_hit(r, v), 0.7), (grains(r, 0.6, 90, 500, 6000, 0.25, 0.012), 1.0, 0.02), (drop(0.3, 130, 50, 0.04, 0.09), 1.0)), 1.6)


def wood_chop(r, v):
    return warm(add((struck(KIT, WOOD_LOW, 0.2, 0.48 + 0.03 * v), 0.9), (noise(r, 0.05, 500, 5000) * fall(0.05, 0.012), 0.8), (drop(0.14, 160, 80, 0.03, 0.04), 0.8)), 1.7)


def wood_break(r, v):
    snaps = add(*[(noise(r, 0.05, 600, 6000) * fall(0.05, 0.008), r.uniform(0.4, 1.0), 0.03 + i * r.uniform(0.02, 0.05)) for i in range(6)])
    return warm(add((snaps, 1.0), (wood_chop(r, v), 0.7), (grains(r, 0.5, 40, 800, 6000), 0.4, 0.05)), 1.6)


# --- heavy things and warnings --------------------------------------------------------------------------------------

def slam(depth, stones):
    def make(r, v):
        return space(r, warm(add((drop(0.7, 130, depth, 0.05, 0.2), 1.3), (struck(116, 41, 0.9, 0.75), 0.7), (noise(r, 0.12, 80, 1800) * fall(0.12, 0.035), 0.9), (grains(r, 0.9, stones, 300, 4500, 0.25, 0.012), 0.8, 0.03)), 2.2), 0.8, 0.22, 1600)
    return make


def impact_heavy_low(r, v):
    return warm(add((drop(0.45, 105, 38, 0.05, 0.13), 1.0), (struck(KIT, KICK, 0.4, 0.6), 0.6)), 1.8)


def impact_heavy_high(r, v):
    return add((noise(r, 0.08, 2200, 12000) * fall(0.08, 0.014), 0.9), (iron(r, 1480, 0.05), 0.3))


def boss_sweep(r, v):
    return add((whoosh(r, 0.42, [180, 1100, 240], 0.45, 0.55), 1.0), (drop(0.35, 110, 48, 0.08, 0.12), 0.5, 0.1))


def armor_break(r, v):
    return space(r, warm(add((iron(r, 420, 0.14), 0.7), (iron(r, 655, 0.1), 0.5, 0.02), (grains(r, 0.7, 40, 1500, 9000, 0.3, 0.02), 0.8, 0.02), (drop(0.3, 150, 55, 0.04, 0.09), 1.0)), 1.6), 0.5, 0.2)


def blast(r, v):
    return space(r, warm(add((noise(r, 0.9, 40, 1500) * fall(0.9, 0.2, 0.004), 1.0), (drop(0.8, 120, 34, 0.06, 0.24), 1.3), (crackles(r, 1.0, 40), 0.5, 0.1), (noise(r, 0.05, 1500, 9000) * fall(0.05, 0.01), 0.7)), 2.4), 0.8, 0.2, 1800)


def rock_fall(r, v):
    knocks = [(struck(KIT, WOOD_LOW, 0.2, r.uniform(0.22, 0.4)), r.uniform(0.3, 0.8), i * 0.07 + r.uniform(0, 0.04)) for i in range(5)]
    return space(r, warm(add((grains(r, 0.9, 110, 250, 4000, 0.4, 0.014), 1.0), (drop(0.5, 90, 40, 0.08, 0.16), 0.9, 0.2), *knocks), 1.6), 0.7, 0.25)


def warning(tones, seconds, rise, growl, breath):
    """An attack that is coming. All of them live between 700 and 3200 Hz, where nothing else in a fight
    stays for long, and swell instead of striking: that is how they are told from a blow."""
    def make(r, v):
        t = clock(seconds)
        swell = np.interp(t, [0, 0.04, seconds * 0.75, seconds], [0, 0.45, 1.0, 0])
        out = np.zeros(len(t))
        for frequency, strength in tones:
            f = frequency * (1.0 + rise * (t / seconds) ** 1.5) * r.uniform(0.985, 1.015)
            phase = 2 * np.pi * np.cumsum(f) / RATE
            out += strength * (np.sin(phase) + 0.45 * np.sin(2 * phase + 0.4) + 0.25 * np.sin(3 * phase))
        if growl > 0:
            out *= 1.0 + growl * np.sin(2 * np.pi * r.uniform(27, 33) * t)
        out = out / np.abs(out).max() * swell
        return warm(add((out, 0.8), (sweep_noise(r, seconds, [900, 1700, 3000], 0.5) * swell, breath)), 1.3)
    return make


def boss_ding(r, v):
    """The glint of a real blow: a struck triangle, short, always the same height."""
    return add((struck(KIT, TRIANGLE, 0.7, 1.0), 0.7), (body(r, 0.6, [(2349, 0.16, 0.8), (3520, 0.1, 0.4)], 0.001), 0.5), (noise(r, 0.012, 4000, 12000) * fall(0.012, 0.003), 0.4))


def roar(base, seconds):
    def make(r, v):
        t = clock(seconds)
        f = np.interp(t, [0, seconds * 0.3, seconds], [base * 0.8, base * 1.25, base * 0.6]) * (1 + 0.03 * np.sin(2 * np.pi * 6 * t))
        phase = 2 * np.pi * np.cumsum(f) / RATE
        voice = sum(np.sin(phase * k + k) / k ** 0.8 for k in range(1, 14)) * (1 + 0.6 * np.sin(2 * np.pi * r.uniform(34, 42) * t))
        voice = band(voice, 90, 700) + 0.7 * band(voice, 900, 2400)
        swell = np.interp(t, [0, 0.08, seconds * 0.5, seconds], [0, 1, 0.8, 0])
        return space(r, warm(add((voice / np.abs(voice).max() * swell, 1.0), (noise(r, seconds, 200, 2600) * swell, 0.35)), 2.2), 1.0, 0.25, 1800)
    return make


def summon(r, v):
    return space(r, add((body(r, 1.2, [(466, 0.35, 0.6), (494, 0.35, 0.6), (932, 0.2, 0.3)], 0.004), 0.6), (sweep_noise(r, 0.9, [400, 1600], 0.6) * hump(0.9, 0.8), 0.5)), 0.9, 0.3)


def name_whisper(r, v):
    """A name said on the far side of a wall: breath in the shape of two syllables."""
    layers = []
    for index, (center, seconds) in enumerate(((1500 + 200 * v, 0.24), (900 + 150 * v, 0.34))):
        breath = sweep_noise(r, seconds, [center * 1.3, center, center * 0.7], 0.25) + 0.6 * sweep_noise(r, seconds, [2900, 2500], 0.18)
        layers.append((breath * hump(seconds, 0.35, 1.3), 0.8, index * 0.27))
    layers.append((body(r, 1.4, [(440, 0.4, 0.4), (659, 0.3, 0.2)], 0.002) * np.minimum(clock(1.4) / 0.15, 1.0), 0.16, 0.1))
    return space(r, add(*layers), 1.1, 0.5, 3500)


# --- D7: a hall full of people (soft: they come often) ---------------------------------------------------------

def guest_door(r, v):
    """The latch, and a small bell on a spring."""
    bell = body(r, 1.1, [(1568 + 12 * v, 0.28, 0.5), (2637, 0.2, 0.3), (3951, 0.1, 0.18)], 0.004)
    return add((struck(KIT, WOOD_LOW, 0.2, 0.35), 0.5), (bell, 0.3, 0.09), (bell[: int(0.7 * RATE)], 0.17, 0.27), (drop(0.2, 95, 60, 0.04, 0.06), 0.4, 0.55))


def chair_scrape(r, v):
    t = clock(0.26)
    rub = np.sign(np.sin(2 * np.pi * np.cumsum(np.interp(t, [0, 0.26], [150 + 12 * v, 105])) / RATE)) * r.uniform(0.5, 1.0, len(t))
    return add((band(rub, 250, 1900) * hump(0.26, 0.3), 0.35), (struck(KIT, WOOD_LOW, 0.15, 0.3), 0.4, 0.2))


def plate_set(r, v):
    return add((body(r, 0.5, [(1320 + 40 * v, 0.07, 0.5), (2210, 0.05, 0.4), (3480, 0.03, 0.2)], 0.01), 0.5), (struck(KIT, WOOD_LOW, 0.15, 0.35), 0.5, 0.01), (body(r, 0.3, [(1840, 0.03, 0.3)], 0.01), 0.2, 0.09))


def cloth_wipe(r, v):
    return add(*[(sweep_noise(r, 0.34, [1100 + 90 * v, 1700, 1000], 0.9) * hump(0.34, 0.45, 1.8), 0.5, k * 0.42) for k in range(4)])


def pot_bubble(r, v):
    pops = [(body(r, 0.1, [(r.uniform(170, 420), 0.022, 1.0)], 0.02), r.uniform(0.25, 0.7), r.uniform(0.0, 1.35)) for _ in range(17)]
    return add((noise(r, 1.5, 2500, 9000) * hump(1.5, 0.5, 0.8), 0.07), *pops)


# id: (recipe, takes). The rest of the library is in sounds_more.py (D6).
SOUNDS = {
    "swing": (swing, 4), "swing_heavy": (swing_heavy, 3), "axe_combo": (axe_combo, 3),
    "hit": (hit_pickaxe, 3), "hit_pickaxe": (hit_pickaxe, 4), "hit_cleaver": (hit_cleaver, 4), "hit_hammer": (hit_hammer, 4), "hit_axe": (hit_axe, 4),
    "hit_pickaxe_armored": (armored(hit_pickaxe, 640, 0.09), 4), "hit_cleaver_armored": (armored(hit_cleaver, 1180, 0.08), 4),
    "hit_hammer_armored": (armored(hit_hammer, 330, 0.13), 4), "hit_axe_armored": (armored(hit_axe, 510, 0.1), 4),
    "crit_hit": (crit_hit, 3), "enemy_ash": (enemy_ash, 4),
    "dodge": (dodge, 4), "player_hurt": (player_hurt, 4), "guard_block": (guard_block, 4), "parry": (parry, 3), "parry_success": (parry_success, 3), "perfect_dodge": (perfect_dodge, 3), "heartbeat": (heartbeat, 1),
    "step_wood": (step(250, 2200, 0.9, 0.12, 4, (WOOD_LOW, 0.42, 0.35)), 4), "step_stone": (step(900, 5000, 0.5, 0.5, 9, (STICK, 0.8, 0.16)), 4),
    "step_leaves": (step(1400, 8000, 0.35, 1.0, 26), 4), "step_marble": (step(700, 4200, 0.55, 0.2, 4, (STICK, 0.62, 0.4)), 4), "step_earth": (step(180, 1500, 0.9, 0.3, 8), 4),
    "hearth_kindle": (hearth_kindle, 3), "relight": (relight, 3), "relight_breath": (relight_breath, 3), "warm_crackle": (warm_crackle, 4), "lantern_relight": (lantern_relight, 3), "lantern_snuff": (lantern_snuff, 3),
    "cook_start": (cook_start, 3), "cook_done": (cook_done, 3), "coin": (coin, 4), "ui_click": (ui_click, 3), "door_open": (door_open, 3), "gate_open": (gate_open, 3), "chest_open": (chest_open, 3), "lever": (lever, 3),
    "guest_door": (guest_door, 3), "chair_scrape": (chair_scrape, 4), "plate_set": (plate_set, 3), "cloth_wipe": (cloth_wipe, 2), "pot_bubble": (pot_bubble, 3),
    "pickup": (pickup, 3), "pickup_soft": (pickup_soft, 4), "pickup_ore": (pickup_ore, 4), "pickup_wood": (pickup_wood, 3),
    "ore_hit": (ore_hit, 4), "ore_break": (ore_break, 3), "wood_chop": (wood_chop, 4), "wood_break": (wood_break, 3),
    "boss_slam": (slam(36, 60), 3), "ground_slam": (slam(44, 40), 3), "antler_stomp": (slam(40, 30), 3), "beetle_crash": (slam(58, 30), 3), "impact_heavy_low": (impact_heavy_low, 3), "impact_heavy_high": (impact_heavy_high, 3),
    "boss_sweep": (boss_sweep, 3), "antler_sweep": (boss_sweep, 3), "armor_break": (armor_break, 3), "coal_blast": (blast, 3), "barrel_blast": (blast, 3), "rock_fall": (rock_fall, 3),
    "enemy_windup": (warning([(740, 1.0)], 0.48, 0.3, 0.0, 0.5), 3), "beetle_windup": (warning([(620, 1.0), (930, 0.4)], 0.4, 0.2, 0.7, 0.4), 3), "thrower_aim": (warning([(1050, 1.0)], 0.48, 0.25, 0.0, 0.7), 3),
    "whip_windup": (warning([(880, 0.6)], 0.42, 0.7, 0.0, 1.0), 3),
    "boss_slam_windup": (warning([(466, 1.0), (699, 0.6)], 0.62, 0.45, 0.5, 0.45), 3), "boss_charge_windup": (warning([(392, 1.0), (784, 0.7)], 0.7, 0.8, 0.8, 0.5), 3),
    "boss_sweep_windup": (warning([(587, 1.0), (880, 0.5)], 0.55, 0.3, 0.2, 0.7), 3), "boss_bash_windup": (warning([(523, 1.0), (740, 0.6)], 0.5, 0.2, 0.6, 0.4), 3),
    "antler_charge_windup": (warning([(349, 1.0), (698, 0.8)], 0.7, 0.9, 0.9, 0.5), 3), "antler_sweep_windup": (warning([(494, 1.0), (988, 0.5)], 0.55, 0.35, 0.4, 0.7), 3),
    "armor_break_windup": (warning([(660, 0.8)], 0.4, 0.4, 0.0, 0.6), 2), "ground_slam_windup": (warning([(440, 0.8)], 0.45, 0.5, 0.0, 0.5), 2),
    "boss_ding": (boss_ding, 1), "boss_roar": (roar(92, 1.3), 2), "antler_roar": (roar(118, 1.4), 2), "alpha_howl": (roar(190, 1.2), 2), "boss_summon": (summon, 2), "antler_call": (roar(150, 0.9), 2),
    "name_whisper": (name_whisper, 4),
}

# Their pitch means something: never played higher or lower.
EXACT = ("rite_note_", "charge_lv", "rhythm_tick", "puzzle_")

# Loudness by kind: the loudest tenth of a second, K-weighted (LUFS). Warnings lie over blows.
GOALS = {"step": -36.0, "ui": -31.0, "house": -26.0, "hall": -33.0, "pickup": -28.0, "swing": -28.0, "hit": -21.0, "maren": -20.0, "warning": -21.0, "heavy": -15.5, "fire": -23.0, "other": -23.0}
KINDS = {
    "step": ["step_"], "ui": ["ui_", "rhythm_tick", "skill_fail"], "pickup": ["pickup", "berry_pick", "memory_mote", "warm_crackle"],
    "warning": ["_windup", "boss_ding", "boss_warning", "enemy_windup", "thrower_aim", "boss_summon", "furnace_alarm", "fuse_burn", "wolf_growl", "bat_screech", "root_creak", "wisp_hiss", "alpha_snarl", "antler_call"],
    "swing": ["swing", "axe_combo", "axe_spin", "parry", "dodge", "knife_", "relight_breath", "enemy_ash", "charge_"],
    "hit": ["hit", "ore_", "wood_", "whip_snap", "chain_hook", "wisp_", "rope_snap", "root_"],
    "maren": ["player_hurt", "guard_block", "parry_success", "perfect_dodge", "heartbeat"],
    "heavy": ["boss_slam", "ground_slam", "boss_sweep", "antler_sweep", "antler_stomp", "_crash", "_blast", "rock_fall", "armor_break", "_roar", "_howl", "boss_phase", "boss_bash", "boss_anvil", "furnace_smash", "tree_fall", "impact_heavy_low"],
    "fire": ["hearth_kindle", "relight", "lantern_", "fire_", "warm_spread", "root_torch", "ember_mark", "burner_torch", "coal_"],
    "hall": ["guest_door", "chair_scrape", "plate_set", "cloth_wipe", "pot_bubble"],
    "house": ["cook_", "coin", "door_", "gate_", "chest_", "lever", "puzzle_", "statue_", "name_whisper", "rite_"],
}


def kind_of(sound: str) -> str:
    if sound.endswith("_windup"):
        return "warning"
    best, size = "other", 0
    for kind, words in KINDS.items():
        for word in words:
            if (sound == word or word in sound) and (len(word) > size or sound == word):
                best, size = kind, 99 if sound == word else len(word)
    return best


def burst(data: np.ndarray) -> float:
    """K-weighted level of the loudest 100 ms (LUFS)."""
    data = np.pad(data, (RATE // 10, RATE // 10))
    f = np.fft.rfftfreq(len(data), 1.0 / RATE)
    shape = f ** 2 / (f ** 2 + 60.0 ** 2) * 10 ** (4.0 / 20 * (f ** 2 / (f ** 2 + 1500.0 ** 2)))
    power = np.concatenate([[0.0], np.cumsum(np.fft.irfft(np.fft.rfft(data) * shape, len(data)) ** 2)])
    width = RATE // 10
    return float(-0.691 + 10 * np.log10(max((power[width:] - power[:-width]).max() / width, 1e-12)))


def save(sound: str, take: int) -> str:
    recipe, _takes = SOUNDS[sound]
    seed = sum(ord(c) * 31 ** (i % 5) for i, c in enumerate(sound)) + take * 7919
    data = np.asarray(recipe(np.random.default_rng(seed), take), dtype=np.float64)
    edge = min(int(0.012 * RATE), len(data) // 4)
    data[-edge:] *= np.linspace(1, 0, edge)
    data = band(data, 28, 14000)
    data *= 10 ** ((GOALS[kind_of(sound)] - burst(data)) / 20)
    data = limit(data[:, None], 10 ** (-2.0 / 20))[:, 0]
    path = OUT / f"sfx_{sound}_{take + 1}.wav"
    with wave.open(str(path), "wb") as writer:
        writer.setnchannels(1)
        writer.setsampwidth(2)
        writer.setframerate(RATE)
        writer.writeframes((np.clip(data, -1, 1) * 32767).astype("<i2").tobytes())
    return f"{sound}_{take + 1}: {burst(data):.1f} LUFS, peak {20 * np.log10(np.abs(data).max()):.1f} dB, {len(data) / RATE:.2f} s"


def read(path: Path) -> np.ndarray:
    with wave.open(str(path)) as reader:
        data = np.frombuffer(reader.readframes(reader.getnframes()), dtype=np.int16).astype(np.float64) / 32768.0
        rate = reader.getframerate()
    return np.interp(np.arange(0, len(data) / rate, 1.0 / RATE), np.arange(len(data)) / rate, data) if rate != RATE else data


def write_library() -> None:
    """data/audio/sfx_library.tres: takes as AudioStreamRandomizer, older sounds with their level."""
    old = sorted(p.name[4:-len("_placeholder.wav")] for p in OUT.glob("sfx_*_placeholder.wav"))
    ids = sorted(set(old) | set(SOUNDS))
    head, subs, rows, levels = [], [], [], []
    number = 1
    for sound in ids:
        if sound in SOUNDS:
            takes = SOUNDS[sound][1]
            names = []
            for take in range(takes):
                number += 1
                names.append(f"{number}_{sound}")
                head.append(f'[ext_resource type="AudioStream" path="res://assets/audio/sfx/sfx_{sound}_{take + 1}.wav" id="{names[-1]}"]')
            spread = 1.0 if kind_of(sound) == "warning" or sound.startswith(EXACT) else 1.06
            lines = [f'[sub_resource type="AudioStreamRandomizer" id="{sound}"]', f"random_pitch = {spread}"]
            if kind_of(sound) in ("step", "hit", "swing"):
                lines.append("random_volume_offset_db = 1.0")
            lines.append(f"streams_count = {takes}")
            lines += [f'stream_{i}/stream = ExtResource("{name}")' for i, name in enumerate(names)]
            subs.append("\n".join(lines))
            rows.append(f'&"{sound}": SubResource("{sound}")')
        else:
            number += 1
            head.append(f'[ext_resource type="AudioStream" path="res://assets/audio/sfx/sfx_{sound}_placeholder.wav" id="{number}_{sound}"]')
            rows.append(f'&"{sound}": ExtResource("{number}_{sound}")')
            levels.append(f'&"{sound}": {np.clip(GOALS[kind_of(sound)] - burst(read(OUT / f"sfx_{sound}_placeholder.wav")), -24, 12):.1f}')
    warnings = ", ".join(f'&"{sound}"' for sound in ids if kind_of(sound) == "warning")
    text = '[gd_resource type="Resource" script_class="SfxLibrary" format=3]\n\n[ext_resource type="Script" path="res://scripts/audio/sfx_library.gd" id="1_script"]\n'
    text += "\n".join(head) + "\n\n" + "\n\n".join(subs) + '\n\n[resource]\nscript = ExtResource("1_script")\nsounds = Dictionary[StringName, AudioStream]({\n'
    text += ",\n".join(rows) + "\n})\nvolume_db = Dictionary[StringName, float]({\n" + ",\n".join(levels) + f"\n}})\nwarnings = Array[StringName]([{warnings}])\n"
    LIBRARY.write_text(text)
    print(f"library: {len(ids)} ids, {len(SOUNDS)} made here, {sum(t for _, t in SOUNDS.values())} takes, {len(levels)} older sounds")


if __name__ == "__main__":
    from sounds_more import MORE  # here, not above: it builds on this file

    SOUNDS.update(MORE)
    words = sys.argv[1:]
    for sound_id, (_make, count) in SOUNDS.items():
        if words and not any(word in sound_id for word in words):
            continue
        for number_of in range(count):
            line = save(sound_id, number_of)
            if number_of == 0:
                print(line)
    write_library()
