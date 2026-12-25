"""Generates the placeholder sound effects for The Last Hearth (VS-A).

Usage (from the repo root):  python tools/gen_placeholder_sfx.py
Writes 16-bit mono WAV files to the-last-hearth/assets/audio/sfx/sfx_<id>_placeholder.wav.
Only the Python standard library is used. Output is deterministic (fixed random seed).
These are placeholders: replace them with licensed sounds by pointing data/audio/sfx_library.tres
at the new files (no code change needed).
"""
import math
import os
import random
import struct
import sys
import wave

RATE = 22050
OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "the-last-hearth", "assets", "audio", "sfx")


def envelope(t, length, attack=0.005, release=None):
    release = release if release is not None else length * 0.6
    if t < attack:
        return t / attack
    if t > length - release:
        return max(0.0, (length - t) / release)
    return 1.0


def render(length, sample):
    return [sample(i / RATE) for i in range(int(length * RATE))]


def noise(rng):
    return rng.uniform(-1.0, 1.0)


def lowpass(samples, amount):
    out, last = [], 0.0
    for s in samples:
        last += amount * (s - last)
        out.append(last)
    return out


def swing(rng):
    length = 0.14
    raw = render(length, lambda t: noise(rng))
    # Sweeping low-pass: the whoosh gets brighter, then fades.
    out, last = [], 0.0
    for i, s in enumerate(raw):
        t = i / RATE
        amount = 0.05 + 0.5 * (t / length)
        last += amount * (s - last)
        out.append(last * envelope(t, length, 0.02, 0.08) * 0.9)
    return out


def hit(rng):
    length = 0.11
    return [
        (0.8 * math.sin(2 * math.pi * (140 - 500 * t) * t) + 0.5 * noise(rng) * math.exp(-t * 60))
        * envelope(t, length, 0.002, 0.08) * 0.8
        for t in (i / RATE for i in range(int(length * RATE)))
    ]


def enemy_windup(rng):
    # Low, growling square wave rising in pitch with a fast tremolo: nothing else sounds like it.
    length = 0.5
    out, phase = [], 0.0
    for i in range(int(length * RATE)):
        t = i / RATE
        freq = 70 + 160 * (t / length) ** 1.5
        phase += freq / RATE
        square = 1.0 if (phase % 1.0) < 0.5 else -1.0
        tremolo = 0.6 + 0.4 * math.sin(2 * math.pi * 18 * t)
        out.append(square * tremolo * envelope(t, length, 0.03, 0.06) * 0.45)
    return lowpass(out, 0.35)


def dodge(rng):
    length = 0.16
    raw = render(length, lambda t: noise(rng))
    out, last = [], 0.0
    for i, s in enumerate(raw):
        t = i / RATE
        amount = 0.45 - 0.4 * (t / length)
        last += amount * (s - last)
        out.append(last * envelope(t, length, 0.01, 0.1) * 0.7)
    return out


def tone(freq, t, kind="sine"):
    if kind == "square":
        return 1.0 if math.sin(2 * math.pi * freq * t) >= 0 else -1.0
    return math.sin(2 * math.pi * freq * t)


def notes(seq, kind="sine", volume=0.5, decay=8.0):
    out = []
    for freq, length in seq:
        for i in range(int(length * RATE)):
            t = i / RATE
            out.append(tone(freq, t, kind) * math.exp(-t * decay) * envelope(t, length, 0.003, 0.02) * volume)
    return out


def pickup(rng):
    return notes([(660, 0.06), (990, 0.08)], kind="square", volume=0.25, decay=12.0)


def cook_done(rng):
    return notes([(523, 0.14), (659, 0.14), (784, 0.3)], volume=0.55, decay=5.0)


def coin(rng):
    return notes([(1319, 0.06), (1760, 0.16)], kind="square", volume=0.22, decay=10.0)


def ui_click(rng):
    length = 0.03
    return [tone(1800, t) * math.exp(-t * 200) * 0.4 for t in (i / RATE for i in range(int(length * RATE)))]


def ore_hit(rng):
    # Pickaxe on rock: bright metallic clink (two inharmonic partials) over a short gritty burst.
    length = 0.18
    out = []
    for i in range(int(length * RATE)):
        t = i / RATE
        clink = 0.5 * math.sin(2 * math.pi * 2350 * t) + 0.35 * math.sin(2 * math.pi * 3710 * t)
        grit = noise(rng) * math.exp(-t * 90)
        out.append((clink * math.exp(-t * 28) + 0.6 * grit) * envelope(t, length, 0.001, 0.1) * 0.55)
    return out


def ore_break(rng):
    # Rock crumbling: low thump plus a longer rumble of filtered noise.
    length = 0.45
    raw = render(length, lambda t: noise(rng))
    rumble = lowpass(raw, 0.12)
    out = []
    for i, s in enumerate(rumble):
        t = i / RATE
        thump = math.sin(2 * math.pi * (90 - 60 * t) * t) * math.exp(-t * 14)
        out.append((0.7 * thump + 1.6 * s * math.exp(-t * 6)) * envelope(t, length, 0.002, 0.2) * 0.6)
    return out


def hearth_kindle(rng):
    # Fire catching: rising filtered whoosh, then a warm major chord that swells.
    length = 1.1
    out, last = [], 0.0
    for i in range(int(length * RATE)):
        t = i / RATE
        amount = 0.02 + 0.25 * min(t / 0.5, 1.0)
        last += amount * (noise(rng) - last)
        whoosh = last * min(t / 0.4, 1.0) * math.exp(-max(t - 0.4, 0.0) * 4)
        chord_env = min(max(t - 0.25, 0.0) / 0.25, 1.0) * math.exp(-max(t - 0.5, 0.0) * 3)
        chord = sum(math.sin(2 * math.pi * f * t) for f in (262, 330, 392, 523)) / 4
        out.append((1.4 * whoosh + 0.6 * chord * chord_env) * envelope(t, length, 0.01, 0.3) * 0.6)
    return out


def bat_screech(rng):
    # L2: high, wavering chirps that climb: the Ash Bat is about to dash.
    length = 0.4
    out = []
    for i in range(int(length * RATE)):
        t = i / RATE
        freq = 1800 + 1400 * (t / length) + 300 * math.sin(2 * math.pi * 30 * t)
        chirp = 1.0 if (t * 12) % 1.0 < 0.7 else 0.2
        out.append(math.sin(2 * math.pi * freq * t) * chirp * envelope(t, length, 0.01, 0.05) * 0.35)
    return out


def thrower_aim(rng):
    # L2: a creaking string pulled tight, rising: the Hollow Thrower is aiming.
    length = 0.7
    out, phase = [], 0.0
    for i in range(int(length * RATE)):
        t = i / RATE
        freq = 220 + 260 * (t / length) ** 2
        phase += freq / RATE
        saw = 2.0 * (phase % 1.0) - 1.0
        creak = 0.7 + 0.3 * math.sin(2 * math.pi * 9 * t)
        out.append(saw * creak * envelope(t, length, 0.05, 0.05) * 0.3)
    return lowpass(out, 0.25)


def burner_torch(rng):
    # D2: a torch torn up through the air, flame flapping: the Hollow Burner swings.
    length = 0.55
    out = []
    for i in range(int(length * RATE)):
        t = i / RATE
        flap = 0.45 + 0.55 * abs(math.sin(2 * math.pi * (7 + 9 * t / length) * t))
        out.append((noise(rng) * 0.7 + 0.3 * math.sin(2 * math.pi * 95 * t)) * flap * envelope(t, length, 0.12, 0.12) * 0.75)
    return lowpass(out, 0.16)


def rock_throw(rng):
    # L2: short low whoosh of a thrown stone.
    length = 0.18
    return lowpass([noise(rng) * envelope(i / RATE, length, 0.01, 0.12) * 0.8 for i in range(int(length * RATE))], 0.12)


def beetle_windup(rng):
    # L2: grinding, stamping rumble getting louder: the Coal Beetle is about to charge.
    length = 0.8
    out = []
    for i in range(int(length * RATE)):
        t = i / RATE
        stamp = 1.0 if (t * 6) % 1.0 < 0.35 else 0.35
        grind = 0.6 * math.sin(2 * math.pi * 55 * t) + 0.4 * noise(rng)
        out.append(grind * stamp * (0.4 + 0.6 * t / length) * envelope(t, length, 0.02, 0.05) * 0.7)
    return lowpass(out, 0.2)


def beetle_crash(rng):
    # L2: heavy thud and rattle when the Coal Beetle hits a wall and is stunned.
    length = 0.45
    return [
        (0.9 * math.sin(2 * math.pi * (90 - 60 * t) * t) * math.exp(-t * 9) + 0.4 * noise(rng) * math.exp(-t * 14))
        * envelope(t, length, 0.002, 0.2)
        for t in (i / RATE for i in range(int(length * RATE)))
    ]


def charge_up(rng):
    # L3: soft rising hum while the attack charges.
    length = 0.35
    out, phase = [], 0.0
    for i in range(int(length * RATE)):
        t = i / RATE
        phase += (220 + 260 * t / length) / RATE
        out.append(math.sin(2 * math.pi * phase) * (0.2 + 0.8 * t / length) * envelope(t, length, 0.02, 0.06) * 0.3)
    return out


def charge_ready(rng):
    # L3: bright double ping: the charged swing is ready.
    return notes([(1175, 0.05), (1568, 0.12)], volume=0.35, decay=14.0)


def swing_heavy(rng):
    # L3: longer, lower whoosh with a thump for the charged swing.
    length = 0.24
    raw = render(length, lambda t: noise(rng))
    out, last = [], 0.0
    for i, s in enumerate(raw):
        t = i / RATE
        last += (0.03 + 0.25 * (t / length)) * (s - last)
        thump = 0.6 * math.sin(2 * math.pi * 70 * t) * math.exp(-t * 18)
        out.append((last * 1.4 + thump) * envelope(t, length, 0.03, 0.12) * 0.9)
    return out


def boss_slam_windup(rng):
    # L4: deep rising groan, the Foreman lifts its fists.
    length = 0.85
    out, phase = [], 0.0
    for i in range(int(length * RATE)):
        t = i / RATE
        phase += (45 + 70 * (t / length) ** 2) / RATE
        saw = 2.0 * (phase % 1.0) - 1.0
        out.append(saw * (0.3 + 0.7 * t / length) * envelope(t, length, 0.05, 0.05) * 0.55)
    return lowpass(out, 0.15)


def boss_slam(rng):
    # L4: ground-shaking boom.
    length = 0.6
    return [
        (math.sin(2 * math.pi * (60 - 35 * t) * t) * math.exp(-t * 6) + 0.5 * noise(rng) * math.exp(-t * 10))
        * envelope(t, length, 0.002, 0.3) * 0.95
        for t in (i / RATE for i in range(int(length * RATE)))
    ]


def boss_charge_windup(rng):
    # L4: scraping boots and a snort, rising: the Foreman is about to charge.
    length = 0.75
    out = []
    for i in range(int(length * RATE)):
        t = i / RATE
        scrape = noise(rng) * (0.5 + 0.5 * math.sin(2 * math.pi * 9 * t))
        out.append((0.7 * scrape + 0.4 * math.sin(2 * math.pi * (80 + 120 * t) * t)) * (t / length) * envelope(t, length, 0.02, 0.05) * 0.7)
    return lowpass(out, 0.3)


def boss_summon(rng):
    # L4: hollow knocking from below (three knocks, lower each time).
    out = []
    for freq in (150, 120, 95):
        length = 0.16
        out += [math.sin(2 * math.pi * freq * t) * math.exp(-t * 25) * 0.8 for t in (i / RATE for i in range(int(length * RATE)))]
    return out


def boss_roar(rng):
    # L4: phase 2 roar, growl with noise.
    length = 0.9
    out, phase = [], 0.0
    for i in range(int(length * RATE)):
        t = i / RATE
        phase += (90 + 30 * math.sin(2 * math.pi * 7 * t)) / RATE
        square = 1.0 if (phase % 1.0) < 0.5 else -1.0
        out.append((0.6 * square + 0.4 * noise(rng)) * envelope(t, length, 0.08, 0.4) * 0.6)
    return lowpass(out, 0.25)


def boss_warning(rng):
    # L4: distant low horn at the boss door.
    length = 1.1
    return [
        (math.sin(2 * math.pi * 73 * t) + 0.5 * math.sin(2 * math.pi * 110 * t)) * envelope(t, length, 0.25, 0.5) * 0.45
        for t in (i / RATE for i in range(int(length * RATE)))
    ]


def crit_hit(rng):
    # B0: Kitchen Cleaver critical: a bright metallic ping over a short crack.
    length = 0.22
    return [
        (0.55 * math.sin(2 * math.pi * 2093 * t) + 0.35 * math.sin(2 * math.pi * 3136 * t)) * math.exp(-t * 14)
        * envelope(t, length, 0.002, 0.08) + 0.6 * noise(rng) * math.exp(-t * 90)
        for t in (i / RATE for i in range(int(length * RATE)))
    ]


def wolf_growl(rng):
    # R2: low rough growl that rises at the end: an Ash Wolf is about to pounce.
    length = 0.5
    out, phase = [], 0.0
    for i in range(int(length * RATE)):
        t = i / RATE
        freq = 85 + 70 * (t / length) ** 3
        phase += freq / RATE
        saw = 2.0 * (phase % 1.0) - 1.0
        rough = 0.7 + 0.3 * noise(rng)
        out.append(saw * rough * envelope(t, length, 0.04, 0.06) * 0.6)
    return lowpass(out, 0.18)


def root_creak(rng):
    # R2: slow wooden creak and soil rumble: a Hollow Root marks the ground.
    length = 0.8
    out = []
    for i in range(int(length * RATE)):
        t = i / RATE
        creak = math.sin(2 * math.pi * (140 + 40 * math.sin(2 * math.pi * 3 * t)) * t)
        crackle = noise(rng) if (t * 23) % 1.0 < 0.15 else 0.0
        out.append((0.5 * creak + 0.4 * crackle) * (0.3 + 0.7 * t / length) * envelope(t, length, 0.05, 0.05) * 0.6)
    return lowpass(out, 0.3)


def root_burst(rng):
    # R2: sharp crack and dirt thud as the roots burst up.
    length = 0.3
    return [
        (0.7 * noise(rng) * math.exp(-t * 25) + 0.6 * math.sin(2 * math.pi * (110 - 80 * t) * t) * math.exp(-t * 10))
        * envelope(t, length, 0.002, 0.15)
        for t in (i / RATE for i in range(int(length * RATE)))
    ]


def wisp_hiss(rng):
    # R2: hiss that swells and rises: an Ash Wisp is about to burst.
    length = 0.9
    out = []
    for i in range(int(length * RATE)):
        t = i / RATE
        tone_part = math.sin(2 * math.pi * (600 + 900 * (t / length) ** 2) * t)
        out.append((0.5 * noise(rng) + 0.3 * tone_part) * (t / length) ** 1.5 * envelope(t, length, 0.01, 0.03) * 0.6)
    return out


def wisp_burst(rng):
    # R2: soft airy pop with crackling embers.
    length = 0.4
    return [
        (0.8 * noise(rng) * math.exp(-t * 12) + 0.3 * math.sin(2 * math.pi * 70 * t) * math.exp(-t * 8))
        * envelope(t, length, 0.002, 0.2)
        for t in (i / RATE for i in range(int(length * RATE)))
    ]


def wood_chop(rng):
    # R3: dull hollow thock of an axe in wood (lower and softer than the ore clink).
    length = 0.18
    return [
        (0.6 * math.sin(2 * math.pi * 180 * t) * math.exp(-t * 30) + 0.4 * noise(rng) * math.exp(-t * 45))
        * envelope(t, length, 0.001, 0.08)
        for t in (i / RATE for i in range(int(length * RATE)))
    ]


def wood_break(rng):
    # R3: creaking crack and a thud as the trunk splits.
    length = 0.45
    return [
        (0.5 * noise(rng) * math.exp(-t * 9) * (0.5 + 0.5 * math.sin(2 * math.pi * 30 * t))
         + 0.5 * math.sin(2 * math.pi * 75 * t) * math.exp(-t * 7))
        * envelope(t, length, 0.002, 0.2)
        for t in (i / RATE for i in range(int(length * RATE)))
    ]


def axe_combo(rng):
    # R3: the third axe swing in a chain: a heavier whoosh with a rising ring.
    length = 0.28
    return [
        (0.45 * noise(rng) * math.exp(-t * 10) + 0.4 * math.sin(2 * math.pi * (300 + 900 * t) * t) * math.exp(-t * 9))
        * envelope(t, length, 0.004, 0.12)
        for t in (i / RATE for i in range(int(length * RATE)))
    ]


def berry_pick(rng):
    # R3: leafy rustle and a soft pop.
    length = 0.22
    return [
        (0.35 * noise(rng) * math.exp(-t * 14) + 0.3 * math.sin(2 * math.pi * 620 * t) * math.exp(-t * 40))
        * envelope(t, length, 0.003, 0.1)
        for t in (i / RATE for i in range(int(length * RATE)))
    ]


def antler_charge_windup(rng):
    # R4: hooves scraping and a snort building up before the charge.
    length = 0.8
    return [
        (0.4 * noise(rng) * (0.5 + 0.5 * math.sin(2 * math.pi * 9 * t)) + 0.3 * math.sin(2 * math.pi * (60 + 40 * t) * t))
        * envelope(t, length, 0.05, 0.15)
        for t in (i / RATE for i in range(int(length * RATE)))
    ]


def antler_sweep_windup(rng):
    # R4: crackling fire rising as the antlers swing back.
    length = 0.8
    return [
        (0.35 * noise(rng) * (t / length) + 0.25 * math.sin(2 * math.pi * (200 + 300 * t) * t) * (t / length))
        * envelope(t, length, 0.02, 0.1)
        for t in (i / RATE for i in range(int(length * RATE)))
    ]


def antler_sweep(rng):
    # R4: heavy whoosh of burning antlers.
    length = 0.35
    return [
        (0.6 * noise(rng) * math.exp(-t * 7) + 0.3 * math.sin(2 * math.pi * 110 * t) * math.exp(-t * 9))
        * envelope(t, length, 0.01, 0.15)
        for t in (i / RATE for i in range(int(length * RATE)))
    ]


def antler_call(rng):
    # R4: long low bellow calling the wolves.
    length = 0.9
    return [
        (0.5 * math.sin(2 * math.pi * (95 - 20 * t) * t) + 0.2 * math.sin(2 * math.pi * 190 * t) + 0.1 * noise(rng))
        * envelope(t, length, 0.08, 0.3)
        for t in (i / RATE for i in range(int(length * RATE)))
    ]


def antler_roar(rng):
    # R4: phase 2 roar, rough and higher than the call, with fire crackle.
    length = 1.0
    return [
        (0.45 * math.sin(2 * math.pi * (140 + 60 * math.sin(6 * t)) * t) + 0.35 * noise(rng) * math.exp(-t * 2))
        * envelope(t, length, 0.05, 0.4)
        for t in (i / RATE for i in range(int(length * RATE)))
    ]


# --- C1 combat core -------------------------------------------------------------------------


def armor_break_windup(rng):
    # C1: pickaxe raised overhead, a scraping metal rasp rising in pitch.
    length = 0.33
    out, phase = [], 0.0
    for i in range(int(length * RATE)):
        t = i / RATE
        phase += (900 + 1400 * t / length) / RATE
        rasp = math.sin(2 * math.pi * phase) * (0.5 + 0.5 * noise(rng))
        out.append(rasp * envelope(t, length, 0.03, 0.05) * 0.3)
    return out


def armor_break(rng):
    # C1: armor cracks: a hard "clack" plus a short crumble.
    length = 0.22
    out = []
    for i in range(int(length * RATE)):
        t = i / RATE
        clack = (0.7 * math.sin(2 * math.pi * 1250 * t) + 0.4 * math.sin(2 * math.pi * 2930 * t)) * math.exp(-t * 55)
        crumble = noise(rng) * math.exp(-t * 14) * 0.45
        out.append((clack + crumble) * envelope(t, length, 0.001, 0.08) * 0.8)
    return out


def charge_lv1(rng):
    # C1 hammer charge levels: "keng" rising per level.
    return notes([(880, 0.12)], volume=0.4, decay=16.0)


def charge_lv2(rng):
    return notes([(1175, 0.12)], volume=0.42, decay=16.0)


def charge_lv3(rng):
    return notes([(1568, 0.06), (1760, 0.14)], kind="square", volume=0.3, decay=12.0)


def knife_throw(rng):
    # C1: short spinning whistle.
    length = 0.18
    out = []
    for i in range(int(length * RATE)):
        t = i / RATE
        wobble = 1 + 0.5 * math.sin(2 * math.pi * 30 * t)
        out.append(math.sin(2 * math.pi * 1900 * t) * wobble * envelope(t, length, 0.01, 0.1) * 0.25)
    return out


def knife_return(rng):
    # C1: the knife flies back: falling whistle and a catch tick.
    length = 0.2
    out, phase = [], 0.0
    for i in range(int(length * RATE)):
        t = i / RATE
        phase += (2300 - 1200 * t / length) / RATE
        tick = math.sin(2 * math.pi * 3000 * t) * math.exp(-(t - 0.17) ** 2 * 40000) * 0.6
        out.append((math.sin(2 * math.pi * phase) * 0.25 * envelope(t, length, 0.01, 0.05)) + tick)
    return out


def ground_slam_windup(rng):
    # C1: hammer raised: low rising groan.
    length = 0.48
    out, phase = [], 0.0
    for i in range(int(length * RATE)):
        t = i / RATE
        phase += (60 + 90 * t / length) / RATE
        out.append(math.sin(2 * math.pi * phase) * (0.3 + 0.7 * t / length) * envelope(t, length, 0.05, 0.05) * 0.6)
    return out


def ground_slam(rng):
    # C1: heavy boom with a gravel tail.
    length = 0.45
    out = []
    for i in range(int(length * RATE)):
        t = i / RATE
        boom = math.sin(2 * math.pi * (55 - 20 * t) * t) * math.exp(-t * 7)
        gravel = noise(rng) * math.exp(-t * 9) * 0.35
        out.append((boom + gravel) * envelope(t, length, 0.002, 0.2) * 0.9)
    return out


def axe_spin(rng):
    # C1: one revolution of the spinning axe: whoosh with a pulsing filter.
    length = 0.25
    raw = render(length, lambda t: noise(rng))
    out, last = [], 0.0
    for i, s in enumerate(raw):
        t = i / RATE
        last += (0.08 + 0.3 * abs(math.sin(math.pi * t / length))) * (s - last)
        out.append(last * envelope(t, length, 0.02, 0.06) * 0.8)
    return out


def rhythm_tick(rng):
    # C1: axe hit on the beat: a small wooden "tock".
    return notes([(620, 0.07)], volume=0.45, decay=40.0)


def skill_fail(rng):
    # C1.4: not enough Warmth / cooldown: a short dull fizzle.
    length = 0.16
    return [
        0.35 * noise(rng) * math.exp(-t * 25) * envelope(t, length, 0.002, 0.08)
        + 0.25 * math.sin(2 * math.pi * 140 * t) * math.exp(-t * 20)
        for t in (i / RATE for i in range(int(length * RATE)))
    ]


def coal_blast(rng):
    # C1.4: coal lump bursting: a deep thump with crackling embers.
    length = 0.5
    return [
        (0.7 * math.sin(2 * math.pi * (90 - 60 * t) * t) * math.exp(-t * 7) + 0.6 * noise(rng) * math.exp(-t * 14)
         + (0.3 * noise(rng) if (t * 40) % 1.0 < 0.1 else 0.0) * math.exp(-t * 4))
        * envelope(t, length, 0.002, 0.25)
        for t in (i / RATE for i in range(int(length * RATE)))
    ]


def ash_step(rng):
    # C1.4: Maren turns to ash: a soft airy rush that falls away.
    length = 0.25
    return lowpass([
        0.55 * noise(rng) * math.sin(math.pi * t / length) * envelope(t, length, 0.01, 0.1)
        for t in (i / RATE for i in range(int(length * RATE)))
    ], 0.35)


def fire_eye(rng):
    # C1.4: a high shimmering chime that hangs.
    return notes([(1318, 0.08), (1760, 0.08), (2637, 0.35)], volume=0.35, decay=3.0)


def parry(rng):
    # C1.4: the flaming hand comes up: a short whoosh of fire.
    length = 0.18
    return [
        0.45 * noise(rng) * (t / length) * envelope(t, length, 0.005, 0.06)
        for t in (i / RATE for i in range(int(length * RATE)))
    ]


def parry_success(rng):
    # C1.4: a parry lands: bright clang with a rising ring.
    length = 0.4
    return [
        (0.5 * math.sin(2 * math.pi * 1568 * t) + 0.4 * math.sin(2 * math.pi * (784 + 600 * t) * t)) * math.exp(-t * 8)
        * envelope(t, length, 0.002, 0.15) + 0.4 * noise(rng) * math.exp(-t * 60)
        for t in (i / RATE for i in range(int(length * RATE)))
    ]


def perfect_dodge(rng):
    # C1.4: a near-miss dodge: a quick rising two-note sparkle.
    return notes([(988, 0.05), (1480, 0.12)], volume=0.3, decay=14.0)


def chain_hook(rng):
    # C1.5: chain thrown: fast metallic rattle.
    length = 0.3
    return [
        (0.4 * noise(rng) if (t * 60) % 1.0 < 0.3 else 0.0) * math.exp(-t * 6) * envelope(t, length, 0.002, 0.1)
        + 0.25 * math.sin(2 * math.pi * 1200 * t) * math.exp(-t * 20)
        for t in (i / RATE for i in range(int(length * RATE)))
    ]


def coal_bridge(rng):
    # C1.5: hot coal laid down: a sizzle that settles.
    length = 0.5
    return lowpass([
        0.5 * noise(rng) * math.exp(-t * 4) * envelope(t, length, 0.01, 0.2)
        for t in (i / RATE for i in range(int(length * RATE)))
    ], 0.5)


def ember_mark(rng):
    # C1.5: a mark burns in: a low pluck with a hiss.
    length = 0.3
    return [
        0.5 * math.sin(2 * math.pi * 330 * t) * math.exp(-t * 12) + 0.25 * noise(rng) * math.exp(-t * 18)
        for t in (i / RATE for i in range(int(length * RATE)))
    ]


def fire_ring(rng):
    # C1.5: a ring of fire bursts up: roaring whoosh.
    length = 0.7
    return lowpass([
        0.6 * noise(rng) * math.sin(math.pi * min(t / 0.15, 1.0) / 2) * math.exp(-t * 2.5) * envelope(t, length, 0.01, 0.3)
        for t in (i / RATE for i in range(int(length * RATE)))
    ], 0.3)


def root_torch(rng):
    # C1.5: a torch planted: a thunk and a catching flame.
    length = 0.5
    return [
        0.5 * math.sin(2 * math.pi * 140 * t) * math.exp(-t * 25)
        + 0.4 * noise(rng) * (min(t / 0.2, 1.0)) * math.exp(-t * 4) * envelope(t, length, 0.002, 0.2)
        for t in (i / RATE for i in range(int(length * RATE)))
    ]


def warm_spread(rng):
    # C1.5: warmth gathers: soft rising hum.
    length = 0.6
    return [
        0.35 * math.sin(2 * math.pi * (220 + 220 * t / length) * t) * (t / length) * envelope(t, length, 0.05, 0.1)
        for t in (i / RATE for i in range(int(length * RATE)))
    ]


def warm_crackle(rng):
    # 2026-12-12: the warm ring heals: soft crackling embers.
    length = 0.45
    pops = [rng.uniform(0.0, 0.35) for _ in range(7)]
    out = []
    for i in range(int(length * RATE)):
        t = i / RATE
        v = 0.08 * noise(rng) * envelope(t, length, 0.02, 0.2)
        for p in pops:
            if 0.0 <= t - p < 0.012:
                v += 0.5 * noise(rng) * math.exp(-(t - p) * 400)
        out.append(v)
    return lowpass(out, 0.5)


def chest_open(rng):
    # C2: a wooden lid creaks up, a soft thump.
    length = 0.35
    out = []
    for i in range(int(length * RATE)):
        t = i / RATE
        creak = tone(180 + 120 * t, t, "square") * 0.12 * envelope(t, 0.25, 0.01, 0.1) if t < 0.25 else 0.0
        thump = 0.4 * noise(rng) * math.exp(-max(t - 0.25, 0) * 60) if t >= 0.25 else 0.0
        out.append(creak + thump)
    return lowpass(out, 0.4)


def gate_open(rng):
    # C2: iron bars slide, a low clank.
    length = 0.5
    out = []
    for i in range(int(length * RATE)):
        t = i / RATE
        scrape = 0.15 * noise(rng) * envelope(t, 0.4, 0.02, 0.15)
        clank = 0.35 * tone(110, t) * math.exp(-max(t - 0.38, 0) * 30) if t >= 0.38 else 0.0
        out.append(scrape + clank)
    return lowpass(out, 0.5)


def lever(rng):
    # C2: a lever, a lamp, a valve: one short mechanical click.
    return notes([(420, 0.03), (300, 0.05)], kind="square", volume=0.22, decay=30.0)


def puzzle_solved(rng):
    # C2: a puzzle opens: three rising low notes.
    return notes([(262, 0.12), (330, 0.12), (392, 0.28)], volume=0.45, decay=6.0)


def puzzle_fail(rng):
    # C2: a wrong order: a dull falling buzz.
    return notes([(196, 0.12), (147, 0.22)], kind="square", volume=0.2, decay=8.0)


def _noise_burst(rng, length, decay, volume, cut):
    out = [volume * noise(rng) * math.exp(-(i / RATE) * decay) for i in range(int(length * RATE))]
    return lowpass(out, cut)


def boss_ding(rng):
    # C3: the glint before a REAL boss attack: one short bright ding (feints never have it).
    return notes([(1760, 0.09)], volume=0.35, decay=28.0)


def furnace_hit(rng):
    # C3: a hit on the Foreman's furnace: hollow iron clang.
    return notes([(220, 0.06), (165, 0.14)], kind="square", volume=0.3, decay=18.0)


def furnace_fed(rng):
    # C3: a coal carrier tips its sack into the furnace: a rush of embers.
    return _noise_burst(rng, 0.3, 8.0, 0.35, 0.25)


def furnace_load(rng):
    # C3: the boss loads the furnace: a low roar that rises.
    length = 0.6
    out = []
    for i in range(int(length * RATE)):
        t = i / RATE
        out.append(0.3 * noise(rng) * (t / length) + tone(70 + 60 * t, t, "square") * 0.1)
    return lowpass(out, 0.2)


def furnace_smash(rng):
    # C3: the furnace is put out: a hiss and a heavy clank.
    return [a + b for a, b in zip(_noise_burst(rng, 0.5, 5.0, 0.35, 0.6), notes([(110, 0.5)], kind="square", volume=0.3, decay=7.0) + [0.0] * 30000)]


def furnace_alarm(rng):
    # C3 playtest: the furnace is open to a smash: three quick high bell strikes.
    return notes([(988, 0.12), (1319, 0.12), (988, 0.12), (1319, 0.2)], kind="square", volume=0.22, decay=10.0)


def boss_red_hot(rng):
    # C3: the furnace is loaded: the boss glows red, a crackling whoosh.
    return [a + b for a, b in zip(_noise_burst(rng, 0.5, 4.0, 0.3, 0.35), notes([(98, 0.5)], kind="square", volume=0.15, decay=4.0) + [0.0] * 30000)]


def boss_sweep_windup(rng):
    # C3: the chain whistles as it swings back.
    length = 0.35
    return [tone(900 + 500 * (i / RATE), i / RATE) * 0.15 * envelope(i / RATE, length) for i in range(int(length * RATE))]


def boss_sweep(rng):
    # C3: the chain sweep lands: a whoosh with links rattling.
    return _noise_burst(rng, 0.25, 14.0, 0.45, 0.7)


def boss_anvil(rng):
    # C3: the boss taps its shovel on the anvil (three taps call the night shift).
    return notes([(1320, 0.05), (990, 0.12)], volume=0.35, decay=20.0)


def boss_bash_windup(rng):
    # C3: stone groans before the wall bash.
    length = 0.6
    return lowpass([0.3 * noise(rng) * envelope(i / RATE, length, 0.2) + tone(55, i / RATE, "square") * 0.1 for i in range(int(length * RATE))], 0.1)


def boss_bash(rng):
    # C3: the wall bash: a deep thud.
    return lowpass(_noise_burst(rng, 0.45, 9.0, 0.6, 0.3), 0.3)


def rock_fall(rng):
    # C3: a rock crashes down from a cracked beam.
    return _noise_burst(rng, 0.4, 10.0, 0.55, 0.5)


def whip_windup(rng):
    # C3: the overseer swings its chain whip overhead.
    return notes([(600, 0.08), (700, 0.08), (800, 0.1)], kind="square", volume=0.15, decay=10.0)


def whip_snap(rng):
    # C3: the chain whip cracks.
    return _noise_burst(rng, 0.12, 40.0, 0.6, 0.9)


def rope_snap(rng):
    # C3: the whip snagged on a post is cut: a twang.
    return notes([(330, 0.05), (196, 0.2)], kind="square", volume=0.3, decay=12.0)


def fuse_burn(rng):
    # C3: a fuse lit: a thin crackling hiss.
    return _noise_burst(rng, 0.5, 2.0, 0.2, 0.9)


def barrel_blast(rng):
    # C3: a powder barrel explodes.
    return lowpass(_noise_burst(rng, 0.6, 6.0, 0.7, 0.4), 0.5)


def egg_lay(rng):
    # C3: the brood beetle lays coal eggs: wet clicks.
    return notes([(260, 0.04), (230, 0.04), (200, 0.06)], kind="square", volume=0.18, decay=25.0)


def egg_hatch(rng):
    # C3: eggs crack open.
    return _noise_burst(rng, 0.2, 18.0, 0.4, 0.8)


def beetle_flip(rng):
    # C3: the brood beetle tips onto its back: a heavy clatter.
    return notes([(140, 0.08), (90, 0.25)], kind="square", volume=0.35, decay=9.0)


def alpha_howl(rng):
    # C5: the pack alpha howls to call the ring: a long rising wail.
    length = 0.9
    return [tone(330 + 260 * min(1.0, i / RATE / 0.5), i / RATE) * 0.22 * envelope(i / RATE, length, 0.15) for i in range(int(length * RATE))]


def alpha_whimper(rng):
    # C5: the ring broke and the alpha is stunned: a falling whine.
    length = 0.5
    return [tone(700 - 400 * (i / RATE / length), i / RATE) * 0.18 * envelope(i / RATE, length) for i in range(int(length * RATE))]


def alpha_snarl(rng):
    # C5: the ring held, the alpha frenzies: a rough growl.
    return lowpass(_noise_burst(rng, 0.45, 5.0, 0.45, 0.6), 0.2)


def heart_glow(rng):
    # C5: a heart-root lights up: a soft rising chime.
    return notes([(523, 0.1), (659, 0.1), (784, 0.25)], volume=0.25, decay=6.0)


def root_retreat(rng):
    # C5: the elder root's lines sink back: a dry rustle.
    return _noise_burst(rng, 0.35, 7.0, 0.3, 0.5)


def wisp_split(rng):
    # C5: the mother wisp bursts into sparks: a bright pop.
    return notes([(1046, 0.04), (1568, 0.12)], kind="square", volume=0.2, decay=14.0)


def wisp_puff(rng):
    # C5: a spark goes out: a tiny puff.
    return _noise_burst(rng, 0.12, 30.0, 0.3, 0.9)


def wisp_spit(rng):
    # C5: the mother wisp spits embers.
    return notes([(880, 0.05), (660, 0.06)], kind="square", volume=0.15, decay=20.0)


def wisp_recall(rng):
    # C5: the sparks fly home: a rising whistle.
    length = 0.6
    return [tone(400 + 900 * (i / RATE / length), i / RATE) * 0.12 * envelope(i / RATE, length, 0.1) for i in range(int(length * RATE))]


def wisp_dim(rng):
    # C5: the core spark was lost: the mother wisp dims, a falling tone.
    return notes([(440, 0.12), (330, 0.12), (220, 0.3)], volume=0.25, decay=6.0)


def wisp_merge(rng):
    # C5: the sparks merge again and the wisp heals: a warm chord.
    return [a + b for a, b in zip(notes([(392, 0.4)], volume=0.2, decay=4.0), notes([(587, 0.4)], volume=0.15, decay=4.0))]


def lantern_snuff(rng):
    # C5: the antler's roar puts a lantern out: a short hiss.
    return _noise_burst(rng, 0.3, 10.0, 0.35, 0.8)


def lantern_relight(rng):
    # C5: an arena lantern is lit again: a soft whoomp and a chime.
    return [a + b for a, b in zip(lowpass(_noise_burst(rng, 0.3, 10.0, 0.3, 0.4), 0.3), notes([(659, 0.3)], volume=0.15, decay=8.0))]


def tree_fall(rng):
    # C5: a dead tree cracks and falls on the antler.
    return [a + b for a, b in zip(_noise_burst(rng, 0.7, 5.0, 0.55, 0.45), notes([(110, 0.2), (70, 0.5)], kind="square", volume=0.2, decay=5.0))]


def antler_ring(rng):
    # C5: the antler sets a ring of fire spreading out: a roaring rush.
    length = 0.9
    return lowpass([noise(rng) * 0.35 * envelope(i / RATE, length, 0.3) for i in range(int(length * RATE))], 0.25)


def antler_dim(rng):
    # C5: both lanterns relit: the antlers dim and the boss staggers.
    return notes([(392, 0.12), (294, 0.12), (196, 0.35)], kind="square", volume=0.2, decay=6.0)


def antler_blaze(rng):
    # C5: most lanterns out: the antlers blaze up.
    return [a + b for a, b in zip(_noise_burst(rng, 0.8, 3.0, 0.4, 0.5), notes([(147, 0.8)], kind="square", volume=0.15, decay=3.0))]


def antler_stomp(rng):
    # C5: the antler stomps: a deep thump.
    return lowpass(_noise_burst(rng, 0.4, 9.0, 0.6, 0.3), 0.25)


# --- Lô Hoàn Thiện P1: hit feel -------------------------------------------------------------------

def _impact(rng, length, pitch_start, pitch_drop, noise_amount, noise_decay, ring=0.0, ring_freq=0.0, volume=0.8):
    out = []
    for i in range(int(length * RATE)):
        t = i / RATE
        body = math.sin(2 * math.pi * (pitch_start - pitch_drop * t) * t)
        crack = noise(rng) * noise_amount * math.exp(-t * noise_decay)
        bell = ring * math.sin(2 * math.pi * ring_freq * t) * math.exp(-t * 18) if ring else 0.0
        out.append((0.7 * body + crack + bell) * envelope(t, length, 0.002, length * 0.7) * volume)
    return out


def hit_pickaxe(rng):
    # Balanced thud with a short pick "tick".
    return _impact(rng, 0.12, 170, 600, 0.5, 70, ring=0.15, ring_freq=1400)


def hit_cleaver(rng):
    # Quick bright slice: little body, high hiss.
    out = _impact(rng, 0.08, 320, 900, 0.7, 90, volume=0.7)
    return [s * 0.9 for s in lowpass(out, 0.8)]


def hit_hammer(rng):
    # Heavy low thump.
    return lowpass(_impact(rng, 0.2, 90, 200, 0.6, 30, volume=1.0), 0.25)


def hit_axe(rng):
    # Woody chop.
    return lowpass(_impact(rng, 0.13, 200, 500, 0.65, 55, ring=0.1, ring_freq=600), 0.5)


def _armored(base, ring_freq):
    def make(rng):
        hit_part = base(rng)
        out = []
        for i in range(int(0.22 * RATE)):
            t = i / RATE
            clang = (math.sin(2 * math.pi * ring_freq * t) + 0.5 * math.sin(2 * math.pi * ring_freq * 1.47 * t)) * math.exp(-t * 14)
            out.append(clang * 0.32 + (hit_part[i] * 0.55 if i < len(hit_part) else 0.0))
        return out
    return make


hit_pickaxe_armored = _armored(hit_pickaxe, 1180)
hit_cleaver_armored = _armored(hit_cleaver, 1650)
hit_hammer_armored = _armored(hit_hammer, 620)
hit_axe_armored = _armored(hit_axe, 880)


def enemy_ash(rng):
    # Dry crumble, then a soft falling hiss (ash).
    length = 0.6
    raw = render(length, lambda t: noise(rng))
    out, last = [], 0.0
    for i, s in enumerate(raw):
        t = i / RATE
        grains = 1.0 if rng.random() < 0.08 * math.exp(-t * 4) else 0.25
        amount = 0.6 - 0.5 * (t / length)
        last += amount * (s - last)
        out.append(last * grains * envelope(t, length, 0.005, 0.4) * 0.75)
    return out


def player_hurt(rng):
    # Clear, mid "ugh"-like blip: falling square + noise, unlike enemy hits.
    length = 0.18
    out, phase = [], 0.0
    for i in range(int(length * RATE)):
        t = i / RATE
        phase += (420 - 900 * t) / RATE
        square = 1.0 if (phase % 1.0) < 0.5 else -1.0
        out.append((square * 0.5 + noise(rng) * 0.4 * math.exp(-t * 40)) * envelope(t, length, 0.002, 0.1) * 0.6)
    return lowpass(out, 0.5)


def heartbeat(rng):
    # Two soft low thumps (lub-dub).
    out = []
    for start, freq, vol in [(0.0, 55, 0.7), (0.16, 48, 0.5)]:
        pad = int(start * RATE) - len(out)
        out.extend([0.0] * max(0, pad))
        for i in range(int(0.12 * RATE)):
            t = i / RATE
            out.append(math.sin(2 * math.pi * freq * t) * math.exp(-t * 28) * vol)
    return lowpass(out, 0.3)


def pickup_ore(rng):
    return notes([(880, 0.05), (1175, 0.09)], kind="square", volume=0.2, decay=14.0)


def pickup_wood(rng):
    return notes([(392, 0.05), (523, 0.09)], volume=0.4, decay=16.0)


def pickup_soft(rng):
    return notes([(587, 0.05), (784, 0.08)], volume=0.35, decay=12.0)


def pickup_quest(rng):
    return notes([(784, 0.07), (988, 0.07), (1319, 0.16)], volume=0.35, decay=6.0)


def impact_heavy_low(rng):
    # VFX V8: low layer under very heavy hits, a short sub thump with a dark rumble tail.
    length = 0.45
    out, last = [], 0.0
    for i in range(int(RATE * length)):
        t = i / RATE
        freq = 70.0 - 30.0 * (t / length)
        body = math.sin(2 * math.pi * freq * t) * math.exp(-t * 9)
        last += 0.04 * (noise(rng) - last)
        out.append((body * 0.9 + last * 2.5 * math.exp(-t * 5)) * envelope(t, length, 0.002, 0.25))
    return out


def impact_heavy_high(rng):
    # VFX V8: bright layer on top of very heavy hits, a cracking snap with a metallic ring.
    length = 0.3
    out = []
    for i in range(int(RATE * length)):
        t = i / RATE
        crack = noise(rng) * math.exp(-t * 45)
        ring = (tone(1850.0, t) * 0.5 + tone(2730.0, t) * 0.3) * math.exp(-t * 14)
        out.append((crack * 0.7 + ring * 0.35) * envelope(t, length, 0.001, 0.15))
    return out


def boss_phase(rng):
    # VFX V8: boss phase change, a rising dark swell that bursts into a low boom.
    length = 1.2
    out, last = [], 0.0
    for i in range(int(RATE * length)):
        t = i / RATE
        rise = min(1.0, t / 0.7)
        freq = 55.0 + 55.0 * rise
        swell = (tone(freq, t, "saw") * 0.35 + tone(freq * 1.5, t) * 0.2) * rise
        boom = 0.0
        if t > 0.7:
            u = t - 0.7
            last += 0.05 * (noise(rng) - last)
            boom = math.sin(2 * math.pi * 48.0 * u) * math.exp(-u * 6) + last * 2.0 * math.exp(-u * 4)
        out.append((swell * (1.0 if t < 0.7 else math.exp(-(t - 0.7) * 10)) + boom) * envelope(t, length, 0.05, 0.3) * 0.7)
    return out


def memory_mote(rng):
    # VFX V8: a memory mote rising, a soft far-away bell (quiet, long, gentle attack).
    length = 1.6
    out = []
    for i in range(int(RATE * length)):
        t = i / RATE
        bell = tone(1318.5, t) * 0.5 + tone(1975.5, t) * 0.25 + tone(3290.0, t) * 0.08
        out.append(bell * math.exp(-t * 2.6) * envelope(t, length, 0.03, 0.6) * 0.3)
    return out


def statue_scrape(rng):
    # Stone on stone: slow, grainy, low.
    length = 0.5
    raw = lowpass(render(length, lambda t: noise(rng)), 0.12)
    return [s * (0.55 + 0.45 * math.sin(2 * math.pi * 23 * i / RATE)) * envelope(i / RATE, length, 0.04, 0.15) * 1.6
            for i, s in enumerate(raw)]


def name_whisper(rng):
    # A breath with a soft falling voice inside: someone calls a name very quietly.
    length = 0.7
    breath = lowpass(render(length, lambda t: noise(rng)), 0.3)
    return [(s * 0.35 + 0.16 * math.sin(2 * math.pi * (330 - 60 * i / RATE) * i / RATE)) * envelope(i / RATE, length, 0.12, 0.4) * 0.8
            for i, s in enumerate(breath)]


def rite_note(freq):
    """One note of the counting rhyme: a struck stone bell (four clearly different pitches)."""
    def make(rng):
        length = 0.75
        return [(0.5 * math.sin(2 * math.pi * freq * t) * math.exp(-4 * t) + 0.2 * math.sin(2 * math.pi * freq * 2.76 * t) * math.exp(-9 * t))
                * envelope(t, length, 0.003, 0.2) for t in (i / RATE for i in range(int(length * RATE)))]
    return make


SOUNDS = {
    "swing": swing,
    "hit": hit,
    "enemy_windup": enemy_windup,
    "dodge": dodge,
    "pickup": pickup,
    "cook_done": cook_done,
    "coin": coin,
    "ui_click": ui_click,
    "ore_hit": ore_hit,
    "ore_break": ore_break,
    "hearth_kindle": hearth_kindle,
    "bat_screech": bat_screech,
    "thrower_aim": thrower_aim,
    "burner_torch": burner_torch,
    "rock_throw": rock_throw,
    "beetle_windup": beetle_windup,
    "beetle_crash": beetle_crash,
    "charge_up": charge_up,
    "charge_ready": charge_ready,
    "swing_heavy": swing_heavy,
    "boss_slam_windup": boss_slam_windup,
    "boss_slam": boss_slam,
    "boss_charge_windup": boss_charge_windup,
    "boss_summon": boss_summon,
    "boss_roar": boss_roar,
    "boss_warning": boss_warning,
    "crit_hit": crit_hit,
    "wolf_growl": wolf_growl,
    "root_creak": root_creak,
    "root_burst": root_burst,
    "wisp_hiss": wisp_hiss,
    "wisp_burst": wisp_burst,
    "wood_chop": wood_chop,
    "wood_break": wood_break,
    "axe_combo": axe_combo,
    "berry_pick": berry_pick,
    "antler_charge_windup": antler_charge_windup,
    "antler_sweep_windup": antler_sweep_windup,
    "antler_sweep": antler_sweep,
    "antler_call": antler_call,
    "antler_roar": antler_roar,
    "armor_break_windup": armor_break_windup,
    "armor_break": armor_break,
    "charge_lv1": charge_lv1,
    "charge_lv2": charge_lv2,
    "charge_lv3": charge_lv3,
    "knife_throw": knife_throw,
    "knife_return": knife_return,
    "ground_slam_windup": ground_slam_windup,
    "ground_slam": ground_slam,
    "axe_spin": axe_spin,
    "rhythm_tick": rhythm_tick,
    "skill_fail": skill_fail,
    "coal_blast": coal_blast,
    "ash_step": ash_step,
    "fire_eye": fire_eye,
    "parry": parry,
    "parry_success": parry_success,
    "perfect_dodge": perfect_dodge,
    "chain_hook": chain_hook,
    "coal_bridge": coal_bridge,
    "ember_mark": ember_mark,
    "fire_ring": fire_ring,
    "root_torch": root_torch,
    "warm_spread": warm_spread,
    "warm_crackle": warm_crackle,
    "chest_open": chest_open,
    "gate_open": gate_open,
    "lever": lever,
    "puzzle_solved": puzzle_solved,
    "puzzle_fail": puzzle_fail,
    "boss_ding": boss_ding,
    "furnace_hit": furnace_hit,
    "furnace_fed": furnace_fed,
    "furnace_load": furnace_load,
    "furnace_smash": furnace_smash,
    "furnace_alarm": furnace_alarm,
    "boss_red_hot": boss_red_hot,
    "boss_sweep_windup": boss_sweep_windup,
    "boss_sweep": boss_sweep,
    "boss_anvil": boss_anvil,
    "boss_bash_windup": boss_bash_windup,
    "boss_bash": boss_bash,
    "rock_fall": rock_fall,
    "whip_windup": whip_windup,
    "whip_snap": whip_snap,
    "rope_snap": rope_snap,
    "fuse_burn": fuse_burn,
    "barrel_blast": barrel_blast,
    "egg_lay": egg_lay,
    "egg_hatch": egg_hatch,
    "beetle_flip": beetle_flip,
    "alpha_howl": alpha_howl,
    "alpha_whimper": alpha_whimper,
    "alpha_snarl": alpha_snarl,
    "heart_glow": heart_glow,
    "root_retreat": root_retreat,
    "wisp_split": wisp_split,
    "wisp_puff": wisp_puff,
    "wisp_spit": wisp_spit,
    "wisp_recall": wisp_recall,
    "wisp_dim": wisp_dim,
    "wisp_merge": wisp_merge,
    "lantern_snuff": lantern_snuff,
    "lantern_relight": lantern_relight,
    "tree_fall": tree_fall,
    "antler_ring": antler_ring,
    "antler_dim": antler_dim,
    "antler_blaze": antler_blaze,
    "antler_stomp": antler_stomp,
    "hit_pickaxe": hit_pickaxe,
    "hit_cleaver": hit_cleaver,
    "hit_hammer": hit_hammer,
    "hit_axe": hit_axe,
    "hit_pickaxe_armored": hit_pickaxe_armored,
    "hit_cleaver_armored": hit_cleaver_armored,
    "hit_hammer_armored": hit_hammer_armored,
    "hit_axe_armored": hit_axe_armored,
    "enemy_ash": enemy_ash,
    "player_hurt": player_hurt,
    "heartbeat": heartbeat,
    "pickup_ore": pickup_ore,
    "pickup_wood": pickup_wood,
    "pickup_soft": pickup_soft,
    "pickup_quest": pickup_quest,
    "impact_heavy_low": impact_heavy_low,
    "impact_heavy_high": impact_heavy_high,
    "boss_phase": boss_phase,
    "memory_mote": memory_mote,
    "statue_scrape": statue_scrape,
    "name_whisper": name_whisper,
    "rite_note_coal": rite_note(262),
    "rite_note_leaf": rite_note(330),
    "rite_note_sap": rite_note(440),
    "rite_note_flame": rite_note(587),
}


def write(path, samples):
    with wave.open(path, "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s)) * 32767)) for s in samples))


def main():
    # Optional ids on the command line: write only those (keeps the other files untouched).
    wanted = set(sys.argv[1:])
    os.makedirs(OUT_DIR, exist_ok=True)
    for sound_id, make in SOUNDS.items():
        if wanted and sound_id not in wanted:
            continue
        path = os.path.join(OUT_DIR, "sfx_%s_placeholder.wav" % sound_id)
        write(path, make(random.Random(sound_id)))
        print("wrote", os.path.normpath(path))


if __name__ == "__main__":
    main()
