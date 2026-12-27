"""D6: the rest of the library, the 66 sounds that were still the first placeholders.

Same rules as sounds.py, which runs these with its own: made from noise, struck bodies and single
FluidR3 notes; takes differ like two real blows do; loudness comes from the kind of the sound.
"""
from __future__ import annotations

import numpy as np

from score import RATE
from sounds import (KIT, STICK, WOOD_HIGH, WOOD_LOW, add, band, body, clock, crackles, drop, fall, grains,
                    hump, iron, noise, slam, space, struck, sweep_noise, warm, warning, whoosh)


# --- helpers ---------------------------------------------------------------------------------------------------

def voice(r, seconds, path, rough=0.0, breath=0.3, low=200, high=3200):
    """A throat: many overtones of a pitch that moves along `path` (Hz)."""
    t = clock(seconds)
    f = np.interp(t, np.linspace(0, seconds, len(path)), path) * r.uniform(0.96, 1.04)
    phase = 2 * np.pi * np.cumsum(f) / RATE
    out = sum(np.sin(phase * k + 0.7 * k) / k ** 0.9 for k in range(1, 12))
    out *= 1.0 + rough * np.sin(2 * np.pi * r.uniform(26, 38) * t)
    out = band(out, low, high)
    return out / np.abs(out).max() + breath * noise(r, seconds, 600, 5000)


def bell(r, frequency, ring, bright=0.35):
    return body(r, ring * 5, [(frequency, ring, 1.0), (frequency * 2.76, ring * 0.45, bright), (frequency * 5.4, ring * 0.2, bright * 0.5)], 0.001)


def flame(r, seconds, path, top=0.25, sparks=20, wide=0.8):
    return add((sweep_noise(r, seconds, path, wide) * hump(seconds, top, 1.4), 1.0), (crackles(r, seconds, sparks), 0.5))


def creak(r, seconds, path, low=300, high=2600):
    """Wood or iron that gives way in small jerks."""
    t = clock(seconds)
    f = np.interp(t, np.linspace(0, seconds, len(path)), path)
    jerks = np.sin(2 * np.pi * np.cumsum(f * (1 + 0.25 * band(r.standard_normal(len(t)), 1, 9) * 8)) / RATE)
    pulse = np.maximum(jerks, 0) ** 12
    return band(pulse * r.uniform(0.6, 1.0, len(t)), low, high) * hump(seconds, 0.5, 0.8) * 4.0


# --- weapons and skills ----------------------------------------------------------------------------------------

def charge_up(r, v):
    t = clock(0.4)
    hum = np.sin(2 * np.pi * np.cumsum(np.interp(t, [0, 0.4], [92, 185])) / RATE) * np.linspace(0.1, 1, len(t))
    return add((hum, 0.5), (sweep_noise(r, 0.4, [300, 1500], 0.6) * hump(0.4, 0.9), 0.7))


def charge_level(frequency, bite):
    def make(r, v):
        return add((iron(r, frequency, 0.07), 0.6), (struck(KIT, STICK, 0.08, 1.0 + bite), 0.4), (drop(0.12, 150, 90, 0.03, 0.03), 0.4 + bite))
    return make


def charge_ready(r, v):
    return add((iron(r, 1175, 0.12), 0.6), (crackles(r, 0.25, 9), 0.5))


def knife_throw(r, v):
    return add((whoosh(r, 0.2, [1300, 4200, 2200], 0.35, 0.35), 1.0), (body(r, 0.2, [(3100 + 120 * v, 0.03, 0.4)]), 0.15, 0.02))


def knife_return(r, v):
    return add((whoosh(r, 0.22, [2200, 4300, 1300], 0.7, 0.35), 0.8), (iron(r, 1900, 0.03), 0.3, 0.17), (struck(KIT, STICK, 0.08, 0.9), 0.3, 0.17))


def axe_spin(r, v):
    turn = whoosh(r, 0.19, [280, 1250 + 80 * v, 360], 0.5)
    return add((turn, 1.0), (turn, 0.6, 0.13))


def chain_hook(r, v):
    links = [(iron(r, r.uniform(1500, 2500), 0.018), r.uniform(0.3, 0.7), 0.028 * i + r.uniform(0, 0.01)) for i in range(9)]
    return add(*links, (whoosh(r, 0.28, [500, 1700], 0.6), 0.5), (iron(r, 720, 0.05), 0.7, 0.26))


def coal_bridge(r, v):
    stones = [(add((iron(r, 540 + 60 * i, 0.02), 0.3), (drop(0.12, 150, 80, 0.02, 0.035), 1.0), (grains(r, 0.12, 9, 900, 5000), 0.6)), 0.8, 0.1 * i) for i in range(4)]
    return add(*stones, (flame(r, 0.6, [200, 800, 400], 0.6, 18), 0.4))


def ember_mark(r, v):
    return add((noise(r, 0.3, 2500, 9000) * fall(0.3, 0.07, 0.004), 0.6), (body(r, 0.5, [(660 + 40 * v, 0.1, 0.6), (990, 0.07, 0.3)]), 0.35), (crackles(r, 0.35, 8), 0.5))


def fire_ring(r, v):
    return warm(add((flame(r, 0.9, [160, 1100, 350], 0.2, 34), 1.0), (drop(0.4, 115, 48, 0.06, 0.13), 0.9)), 1.5)


def root_torch(r, v):
    return add((flame(r, 0.7, [250, 900, 400], 0.2, 22), 0.9), (struck(KIT, WOOD_LOW, 0.18, 0.55), 0.6), (creak(r, 0.3, [30, 60]), 0.15, 0.05))


def warm_spread(r, v):
    return add((sweep_noise(r, 0.9, [180, 520, 240], 0.8) * hump(0.9, 0.35, 1.3), 0.7), (body(r, 1.1, [(440, 0.3, 0.5), (659, 0.24, 0.3)], 0.002) * np.minimum(clock(1.1) / 0.06, 1), 0.3), (crackles(r, 0.8, 9), 0.3))


def ash_step(r, v):
    return add((sweep_noise(r, 0.3, [3200, 900, 2400], 0.6) * hump(0.3, 0.3), 0.8), (grains(r, 0.3, 24, 1500, 8000, 0.3), 0.5))


def fire_eye(r, v):
    return add((bell(r, 587, 0.16, 0.2), 0.35), (sweep_noise(r, 0.6, [500, 2600, 900], 0.6) * hump(0.6, 0.45), 0.6), (crackles(r, 0.5, 8), 0.3))


def rhythm_tick(r, v):
    return struck(KIT, WOOD_HIGH, 0.09, 1.05)


def skill_fail(r, v):
    """An ember that does not take: a dry click and a little smoke."""
    return add((struck(KIT, STICK, 0.08, 0.6), 0.6), (noise(r, 0.16, 700, 3200) * fall(0.16, 0.04, 0.006), 0.4, 0.02), (drop(0.12, 160, 110, 0.04, 0.03), 0.4))


# --- the mine --------------------------------------------------------------------------------------------------

def burner_torch(r, v):
    return warm(add((flame(r, 0.7, [220, 1000, 500], 0.15, 26), 1.0), (drop(0.2, 130, 70, 0.04, 0.05), 0.5)), 1.3)


def rock_throw(r, v):
    return add((whoosh(r, 0.22, [350, 1200, 500], 0.4), 0.8), (grains(r, 0.12, 9, 600, 3500), 0.5), (drop(0.1, 170, 110, 0.03, 0.03), 0.4))


def bat_screech(r, v):
    chirps = []
    for index in range(3):
        t = clock(0.09)
        f = np.interp(t, [0, 0.09], [r.uniform(3000, 3300), r.uniform(2100, 2400)])
        chirp = np.sin(2 * np.pi * np.cumsum(f) / RATE) * (1 + 0.6 * np.sin(2 * np.pi * 95 * t)) * hump(0.09, 0.3)
        chirps.append((chirp, 0.5 + 0.2 * index, 0.1 * index))
    return add(*chirps, (noise(r, 0.35, 2500, 8000) * hump(0.35, 0.6), 0.12))


def beetle_flip(r, v):
    return warm(add((struck(KIT, WOOD_LOW, 0.2, 0.7), 0.7), (iron(r, 480, 0.04), 0.4), (grains(r, 0.35, 16, 1200, 6000, 0.4), 0.6, 0.06), (drop(0.14, 150, 75, 0.03, 0.04), 0.7)), 1.4)


def egg_lay(r, v):
    return add((sweep_noise(r, 0.14, [500, 1500, 400], 0.4) * hump(0.14, 0.4), 0.7), (drop(0.14, 260, 110, 0.03, 0.035), 0.9))


def egg_hatch(r, v):
    cracks = [(noise(r, 0.02, 1500, 8000) * fall(0.02, 0.004), r.uniform(0.5, 1.0), 0.045 * i) for i in range(4)]
    return add(*cracks, (sweep_noise(r, 0.2, [600, 2000], 0.4) * hump(0.2, 0.5), 0.5, 0.1), (crackles(r, 0.3, 8), 0.4, 0.05))


def fuse_burn(r, v):
    return add((noise(r, 0.6, 3000, 11000) * hump(0.6, 0.3, 0.6), 0.6), (crackles(r, 0.6, 34), 0.8))


def rope_snap(r, v):
    return add((noise(r, 0.04, 1200, 8000) * fall(0.04, 0.007), 1.0), (body(r, 0.3, [(190, 0.05, 1.0), (415, 0.03, 0.5)]), 0.6), (whoosh(r, 0.2, [2400, 700], 0.2), 0.4, 0.02))


def whip_snap(r, v):
    return add((whoosh(r, 0.1, [900, 5000], 0.85, 0.3), 0.6), (noise(r, 0.03, 1800, 12000) * fall(0.03, 0.005), 1.0, 0.085), (noise(r, 0.16, 500, 3500) * fall(0.16, 0.035), 0.3, 0.09))


def boss_anvil(r, v):
    """The Foreman's bell for the shift: iron on iron."""
    return space(r, add((iron(r, 523, 0.22), 0.8), (struck(KIT, STICK, 0.1, 0.7), 0.4), (bell(r, 1046, 0.18, 0.3), 0.25)), 0.7, 0.2)


def boss_bash(r, v):
    return warm(add((slam(48, 24)(r, v), 0.9), (iron(r, 310, 0.1), 0.35)), 1.6)


def boss_phase(r, v):
    """Something in him gives: a long low breath in, then the floor answers."""
    return space(r, add((sweep_noise(r, 0.7, [180, 900], 0.6) * hump(0.7, 0.92), 0.6), (slam(38, 40)(r, v), 1.0, 0.62), (body(r, 1.4, [(116.5, 0.5, 0.7), (174.6, 0.4, 0.5)]), 0.5, 0.62)), 1.2, 0.25, 1800)


def boss_red_hot(r, v):
    return add((noise(r, 0.7, 2200, 9000) * fall(0.7, 0.2, 0.02), 0.6), (iron(r, 392, 0.13), 0.4), (crackles(r, 0.7, 20), 0.6))


def boss_warning(r, v):
    """Something big is on its way: two swells, a third apart. Sits where every warning sits."""
    one = warning([(622, 1.0), (932, 0.5)], 0.5, 0.05, 0.25, 0.4)(r, v)
    two = warning([(740, 1.0), (1109, 0.5)], 0.6, 0.05, 0.25, 0.4)(r, v)
    return add((one, 0.8), (two, 1.0, 0.44))


def furnace_load(r, v):
    return add((grains(r, 0.4, 60, 400, 4000, 0.4, 0.014), 0.9), (iron(r, 260, 0.08), 0.35, 0.3), (flame(r, 0.6, [160, 600, 260], 0.4, 16), 0.6, 0.2))


def furnace_fed(r, v):
    return warm(add((drop(0.4, 110, 50, 0.07, 0.12), 0.9), (flame(r, 0.6, [200, 1200, 400], 0.15, 24), 0.9)), 1.4)


def furnace_hit(r, v):
    return warm(add((iron(r, 230 + 14 * v, 0.14), 0.9), (noise(r, 0.04, 900, 6000) * fall(0.04, 0.008), 0.6), (drop(0.18, 130, 70, 0.03, 0.05), 0.7)), 1.5)


def furnace_smash(r, v):
    return space(r, warm(add((furnace_hit(r, v), 0.9), (grains(r, 0.7, 50, 900, 8000, 0.25, 0.018), 0.9, 0.02), (flame(r, 0.6, [300, 1400, 300], 0.1, 24), 0.6, 0.04), (drop(0.4, 110, 42, 0.05, 0.13), 1.0)), 1.9), 0.6, 0.2)


def furnace_alarm(r, v):
    """Steam that wants out."""
    t = clock(0.65)
    whistle = np.sin(2 * np.pi * np.cumsum(np.interp(t, [0, 0.15, 0.65], [780, 1175, 1245])) / RATE) * hump(0.65, 0.6, 0.8)
    return add((whistle, 0.5), (noise(r, 0.65, 1500, 7000) * hump(0.65, 0.7, 0.8), 0.5))


# --- the forest --------------------------------------------------------------------------------------------------

def berry_pick(r, v):
    return add((noise(r, 0.05, 900, 5000) * fall(0.05, 0.01), 0.6), (grains(r, 0.2, 12, 1800, 8000, 0.3), 0.6), (body(r, 0.2, [(700 + 60 * v, 0.02, 0.6)]), 0.4, 0.03))


def wolf_growl(r, v):
    return voice(r, 0.55, [92, 118, 105], 0.9, 0.35, 120, 2200) * hump(0.55, 0.55, 0.9)


def alpha_snarl(r, v):
    return warm(voice(r, 0.5, [120, 190, 140], 0.8, 0.5, 150, 3400) * hump(0.5, 0.35, 0.9), 1.6)


def alpha_whimper(r, v):
    return add((voice(r, 0.26, [720, 520], 0.1, 0.12, 400, 3000) * hump(0.26, 0.3), 0.8), (voice(r, 0.32, [640, 400], 0.1, 0.12, 300, 2600) * hump(0.32, 0.25), 0.7, 0.24))


def root_burst(r, v):
    return warm(add((grains(r, 0.4, 60, 250, 3500, 0.15, 0.014), 1.0), (drop(0.2, 140, 60, 0.03, 0.06), 0.9), (creak(r, 0.25, [60, 130]), 0.3)), 1.6)


def root_creak(r, v):
    return add((creak(r, 0.8, [16, 34 + 4 * v, 22]), 0.9), (creak(r, 0.6, [30, 55], 700, 4000), 0.4, 0.15), (noise(r, 0.7, 500, 2500) * hump(0.7, 0.6), 0.08))


def root_retreat(r, v):
    return add((grains(r, 0.45, 50, 300, 3000, 0.5, 0.012), 0.9), (sweep_noise(r, 0.4, [1400, 350], 0.6) * hump(0.4, 0.2), 0.5), (creak(r, 0.3, [70, 25]), 0.25))


def heart_glow(r, v):
    """A heart in the wood: one warm beat with light on it."""
    return add((band(drop(0.24, 95, 52, 0.04, 0.07), 30, 260), 1.0), (body(r, 0.9, [(784, 0.2, 0.6), (1175, 0.16, 0.4)], 0.002) * np.minimum(clock(0.9) / 0.03, 1), 0.4, 0.05))


def wisp(r, seconds, path, glass=0.3):
    t = clock(seconds)
    tone = np.sin(2 * np.pi * np.cumsum(np.interp(t, np.linspace(0, seconds, len(path)), path) * r.uniform(0.97, 1.03)) / RATE)
    return add((tone * hump(seconds, 0.3), glass), (sweep_noise(r, seconds, [p * 1.6 for p in path], 0.5) * hump(seconds, 0.3), 0.8))


def wisp_hiss(r, v):
    return add((sweep_noise(r, 0.8, [1500, 3600, 2600], 0.4) * hump(0.8, 0.7, 0.9), 0.9), (crackles(r, 0.8, 16), 0.3))


def wisp_burst(r, v):
    return add((flame(r, 0.45, [700, 2200, 500], 0.1, 20, 0.6), 1.0), (drop(0.18, 220, 90, 0.03, 0.05), 0.7), (bell(r, 1318, 0.06, 0.3), 0.2))


def wisp_dim(r, v):
    return add((wisp(r, 0.6, [1200, 520], 0.35), 0.9), (noise(r, 0.4, 600, 2200) * fall(0.4, 0.12, 0.05), 0.2, 0.2))


def wisp_merge(r, v):
    return add((wisp(r, 0.4, [520, 1040], 0.35), 0.8), (bell(r, 1046, 0.1, 0.2), 0.3, 0.28), (crackles(r, 0.4, 8), 0.3))


def wisp_puff(r, v):
    return sweep_noise(r, 0.18, [900, 1900, 700], 0.5) * hump(0.18, 0.25)


def wisp_recall(r, v):
    return add((wisp(r, 0.65, [620, 930, 1240], 0.4), 0.8), (body(r, 0.6, [(1240, 0.12, 0.5)], 0.002), 0.2, 0.42))


def wisp_spit(r, v):
    return add((wisp(r, 0.14, [1500, 800], 0.25), 1.0), (drop(0.08, 300, 170, 0.02, 0.02), 0.5))


def wisp_split(r, v):
    return add((wisp(r, 0.22, [900, 1500], 0.35), 0.7), (wisp(r, 0.22, [900, 600], 0.35), 0.7, 0.05), (noise(r, 0.03, 2000, 9000) * fall(0.03, 0.006), 0.5))


def tree_fall(r, v):
    return space(r, warm(add((creak(r, 0.6, [40, 90, 150]), 0.5), (sweep_noise(r, 0.6, [2500, 700], 0.7) * hump(0.6, 0.8), 0.5, 0.15), (slam(42, 50)(r, v), 1.0, 0.6), (grains(r, 0.6, 50, 1500, 8000, 0.3), 0.4, 0.62)), 1.6), 0.6, 0.18)


def antler_ring(r, v):
    """Horn struck: hollow, a little sour."""
    return space(r, add((bell(r, 311, 0.3, 0.5), 0.7), (bell(r, 466, 0.22, 0.3), 0.4), (struck(KIT, WOOD_LOW, 0.2, 0.6), 0.5)), 0.8, 0.25)


def antler_dim(r, v):
    return add((sweep_noise(r, 0.7, [1800, 500, 220], 0.6) * hump(0.7, 0.12), 0.8), (body(r, 0.8, [(311, 0.2, 0.6), (293, 0.2, 0.6)]), 0.35))


def antler_blaze(r, v):
    return warm(add((flame(r, 1.0, [200, 1400, 600], 0.3, 44), 1.0), (body(r, 1.0, [(233, 0.25, 0.6), (466, 0.2, 0.4)]) * np.minimum(clock(1.0) / 0.2, 1), 0.35)), 1.4)


# --- doors, riddles, keepsakes ------------------------------------------------------------------------------------

def puzzle_solved(r, v):
    layers = [(bell(r, f, 0.24, 0.2), 0.6, 0.14 * i) for i, f in enumerate((440.0, 587.3, 880.0))]
    return space(r, add((struck(KIT, WOOD_LOW, 0.15, 0.6), 0.5), *layers), 0.8, 0.25)


def puzzle_fail(r, v):
    return add((struck(KIT, WOOD_LOW, 0.2, 0.42), 0.8), (body(r, 0.5, [(220, 0.12, 0.6), (233, 0.12, 0.6)]), 0.5, 0.05), (grains(r, 0.3, 12, 400, 2500), 0.4, 0.05))


def statue_scrape(r, v):
    rub = noise(r, 0.75, 250, 2600) * (0.55 + 0.45 * band(r.standard_normal(int(0.75 * RATE)), 8, 40) * 6)
    return add((rub * hump(0.75, 0.5, 0.7), 0.8), (drop(0.25, 95, 55, 0.05, 0.08), 0.8, 0.6), (grains(r, 0.6, 20, 500, 3000, 0.4), 0.4))


def pickup_quest(r, v):
    return add((noise(r, 0.12, 900, 5000) * hump(0.12, 0.4), 0.5), (body(r, 0.6, [(587, 0.12, 0.6), (880, 0.1, 0.3)], 0.002), 0.4, 0.05), (body(r, 0.6, [(880, 0.14, 0.6), (1318, 0.1, 0.3)], 0.002), 0.4, 0.17))


def memory_mote(r, v):
    """What they remembered goes up: glass, far off, two notes of the hearth theme."""
    layers = [(body(r, 1.4, [(f, 0.4, 0.7), (f * 2, 0.22, 0.25)], 0.002) * np.minimum(clock(1.4) / 0.05, 1), 0.35, 0.3 * i) for i, f in enumerate((880.0, 1174.7))]
    return space(r, add((sweep_noise(r, 1.3, [900, 2800], 0.5) * hump(1.3, 0.5), 0.25), *layers), 1.2, 0.45, 4500)


def rite_note(frequency):
    """One note of the counting rhyme: a struck stone bell. The four pitches are the riddle: never change them."""
    def make(r, v):
        return space(r, add((bell(r, frequency, 0.26, 0.3), 0.8), (struck(KIT, STICK, 0.08, 0.6), 0.25)), 0.7, 0.18)
    return make


MORE = {
    "charge_up": (charge_up, 2), "charge_lv1": (charge_level(740, 0.0), 1), "charge_lv2": (charge_level(988, 0.15), 1), "charge_lv3": (charge_level(1480, 0.3), 1), "charge_ready": (charge_ready, 1),
    "knife_throw": (knife_throw, 3), "knife_return": (knife_return, 3), "axe_spin": (axe_spin, 3), "chain_hook": (chain_hook, 3), "coal_bridge": (coal_bridge, 2), "ember_mark": (ember_mark, 3),
    "fire_ring": (fire_ring, 3), "root_torch": (root_torch, 2), "warm_spread": (warm_spread, 2), "ash_step": (ash_step, 3), "fire_eye": (fire_eye, 2), "rhythm_tick": (rhythm_tick, 1), "skill_fail": (skill_fail, 2),
    "burner_torch": (burner_torch, 3), "rock_throw": (rock_throw, 3), "bat_screech": (bat_screech, 4), "beetle_flip": (beetle_flip, 3), "egg_lay": (egg_lay, 2), "egg_hatch": (egg_hatch, 3), "fuse_burn": (fuse_burn, 3),
    "rope_snap": (rope_snap, 2), "whip_snap": (whip_snap, 3), "boss_anvil": (boss_anvil, 2), "boss_bash": (boss_bash, 3), "boss_phase": (boss_phase, 2), "boss_red_hot": (boss_red_hot, 2), "boss_warning": (boss_warning, 2),
    "furnace_load": (furnace_load, 2), "furnace_fed": (furnace_fed, 3), "furnace_hit": (furnace_hit, 3), "furnace_smash": (furnace_smash, 2), "furnace_alarm": (furnace_alarm, 2),
    "berry_pick": (berry_pick, 3), "wolf_growl": (wolf_growl, 3), "alpha_snarl": (alpha_snarl, 3), "alpha_whimper": (alpha_whimper, 2), "root_burst": (root_burst, 4), "root_creak": (root_creak, 3), "root_retreat": (root_retreat, 2),
    "heart_glow": (heart_glow, 2), "wisp_hiss": (wisp_hiss, 3), "wisp_burst": (wisp_burst, 3), "wisp_dim": (wisp_dim, 2), "wisp_merge": (wisp_merge, 2), "wisp_puff": (wisp_puff, 3), "wisp_recall": (wisp_recall, 2),
    "wisp_spit": (wisp_spit, 3), "wisp_split": (wisp_split, 3), "tree_fall": (tree_fall, 2), "antler_ring": (antler_ring, 2), "antler_dim": (antler_dim, 2), "antler_blaze": (antler_blaze, 2),
    "puzzle_solved": (puzzle_solved, 1), "puzzle_fail": (puzzle_fail, 1), "statue_scrape": (statue_scrape, 3), "pickup_quest": (pickup_quest, 1), "memory_mote": (memory_mote, 2),
    "rite_note_coal": (rite_note(262), 1), "rite_note_leaf": (rite_note(330), 1), "rite_note_sap": (rite_note(440), 1), "rite_note_flame": (rite_note(587), 1),
}
