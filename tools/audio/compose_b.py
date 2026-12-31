#!/usr/bin/env python3
"""D7: a second version (B) of seven pieces, so that there is something to choose from. Version A
(compose.py) stays what the game plays; B is heard on the sound page of the debug test room.

    python3 tools/audio/compose_b.py                # everything, into assets/audio/music/version_b/
    python3 tools/audio/compose_b.py boss_antler    # only pieces whose name contains a word

What is different: every piece is a whole form of two to two and a half minutes, voices are led from
chord to chord, phrases rise and fall, and the three great bosses share nothing: each has a key, a
metre, a ground, a tune and an orchestra of its own. The theme ("bep lua": a fourth up, a step back,
home) is somewhere in all of them; in the fights it is what the boss still remembers.
"""
from __future__ import annotations

import re
import sys
from concurrent.futures import ThreadPoolExecutor

import compose
from compose import DRY, HALL, LINES, OUT, STONE, WARM, WOOD_ROOM
from score import *  # noqa: F403

QUALITY = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "sus": (0, 5, 7), "dim": (0, 3, 6)}
TAMBOURINE, SHAKER, CLAVES, SIDE_STICK, SNARE, BASS_DRUM = 54, 70, 75, 37, 38, 35


class Chord:
    """'Gm/Bb': its notes and what lies under them."""

    def __init__(self, name: str) -> None:
        root, quality, bass = re.fullmatch(r"([A-G][#b]?)(m|7|sus|dim)?(?:/([A-G][#b]?))?", name).groups()
        self.name = name
        self.root = pitch(root + "0") % 12
        self.tones = [(self.root + step) % 12 for step in QUALITY[quality or ""]]
        self.bass = pitch((bass or root) + "0") % 12

    def low(self, floor: int) -> int:
        """The bass note at or above `floor`."""
        return floor + (self.bass - floor) % 12


def voiced(names: list, middle: int, count: int = 3) -> list:
    """Every chord as `count` notes around `middle`, each as near as can be to the one before it."""
    out, last = [], None
    for name in names:
        tones = Chord(name).tones
        best = None
        for start in range(middle - 9, middle + 6):
            if start % 12 not in tones:
                continue
            notes, tone = [start], start + 1
            while len(notes) < count:
                if tone % 12 in tones:
                    notes.append(tone)
                tone += 1
            far = abs(sum(notes) / count - middle) * 0.6 + (sum(abs(a - b) for a, b in zip(notes, last)) if last else 0)
            if best is None or far < best[0]:
                best = (far, notes)
        last = best[1]
        out.append(last)
    return out


def sing(part: Part, at: float, text: str, force: float, shift: int = 0, bar: float = 0.0) -> float:
    """A line with breath in it: it swells towards its highest note and lets go at the end."""
    words = [w.split(":") for w in text.replace("|", " ").split()]
    tones = [pitch(t) for t, _ in words if t != "-"]
    low, high = min(tones), max(tones)
    whole = sum(float(b) for _, b in words)
    start = at
    for index, (tone, length) in enumerate(words):
        beats = float(length)
        if tone != "-":
            place = (at - start) / whole
            height = (pitch(tone) - low) / max(high - low, 1)
            shape = 0.88 + 0.16 * height + 0.06 * np.sin(np.pi * place) - (0.08 if index == len(words) - 1 else 0.0)
            accent = 1.05 if bar and abs((at - start) % bar) < 0.01 else 1.0
            part.note(at, beats * 0.96, pitch(tone) + shift, min(force * shape * accent, 1.0))
        at += beats
    return at


def bars(text: str) -> list:
    return text.split()


THEME_CHORDS = {1: bars("Dm F Bb C"), 2: bars("Dm F C Dm"), 3: bars("F Bb Gm Dm")}


# --- the inn --------------------------------------------------------------------------------------------

STRAIN = "C5:1.5 A4:0.5 C5:1 | G4:2 C5:1 | D5:1.5 C5:0.5 A4:1 | F4:3 | A4:1 C5:1 F5:1 | D5:1.5 Bb4:0.5 G4:1 | E4:1 G4:1 Bb4:1 | G4:2 -:1 | C5:1.5 A4:0.5 C5:1 | G4:2 C5:1 | D5:1.5 E5:0.5 F5:1 | D5:2 Bb4:1 | G4:1 Bb4:1 D5:1 | C5:1.5 Bb4:0.5 G4:1 | A4:3 | F4:2 -:1"
STRAIN_CHORDS = bars("F C/E Dm Bb F Gm C C7 F C/E Dm Bb Gm C Dm Bb")
BRIDGE = "D4:1 F4:1 Bb4:1 | A4:2 F4:1 | G4:1 Bb4:1 D5:1 | A4:3 | G4:1 Bb4:1 Eb5:1 | D5:2 Bb4:1 | C5:1 Bb4:1 G4:1 | E4:3 | D4:1 F4:1 Bb4:1 | C5:2 A4:1 | Bb4:1 A4:1 G4:1 | G4:3"
BRIDGE_CHORDS = bars("Bb F/A Gm Dm Eb Bb C C Bb F/A Gm C")


def tavern_day_b() -> Piece:
    """The door stands open: plucked strings and woodwind, a morning with bread in it. No squeeze box."""
    p = Piece("tavern_day_b", 100, 3 * 76, 211)
    guitar, bass, dulcimer = p.part(GUITAR, 0.8, -0.25), p.part(PIZZ, 0.6, 0.05), p.part(DULCIMER, 0.34, 0.4)
    flute, reed, violin, cello, brush = p.part(FLUTE, 0.52, 0.2), p.part(CLARINET, 0.54, -0.1), p.part(VIOLIN, 0.46, 0.28), p.part(CELLO, 0.46, -0.2), p.part(DRUMS, 0.3, 0.1)
    theme = THEME_CHORDS[1] + THEME_CHORDS[2] + THEME_CHORDS[3]
    plan = bars("F C/E Dm C") + theme + STRAIN_CHORDS + BRIDGE_CHORDS + theme + STRAIN_CHORDS + bars("Bb C Dm C")
    assert len(plan) == 76
    for bar, (name, notes) in enumerate(zip(plan, voiced(plan, 57))):
        at, root = bar * 3, Chord(name).low(40)
        light = bar < 4 or bar >= 72
        guitar.note(at, 1.4, root + (12 if root < 43 else 0), 0.56)
        for step, tone in ((0.5, 0), (1, 1), (1.5, 2), (2, 1), (2.5, 0) if bar % 2 else (2.5, 2)):
            guitar.note(at + step, 0.9, notes[tone], 0.46 if step in (1, 2) else 0.36)
        if not light:
            bass.note(at, 0.9, root, 0.6)
            if bar % 2:
                bass.note(at + 2, 0.6, root + 7 if (root + 7) % 12 in Chord(name).tones else root, 0.44)
        if 16 <= bar < 32 or bar >= 44 and not light:
            brush.note(at + 1, 0.1, SHAKER, 0.3).note(at + 2, 0.1, SHAKER, 0.36).note(at + 2.5, 0.1, SHAKER, 0.22)
        if 16 <= bar < 32 or 56 <= bar < 72:
            for step, tone in ((0, 2), (1, 0), (1.5, 1), (2, 2)):
                dulcimer.note(at + step, 0.8, notes[tone] + 12, 0.42 if step == 0 else 0.3)
        if 32 <= bar < 56:
            cello.note(at, 2.9, notes[0] - (12 if notes[0] > 57 else 0), 0.42)
    sing(flute, 2 * 3, "-:3 C5:1 D5:1 E5:1", 0.4, 12)
    for number, line in enumerate((1, 2, 3)):
        sing(flute, (4 + number * 4) * 3, LINES[line], 0.6, 12, 3)
    sing(reed, 16 * 3, STRAIN, 0.62, 0, 3)
    sing(violin, 24 * 3, "F4:3 | E4:3 | F4:2 A4:1 | Bb4:3 | Bb4:2 G4:1 | E4:3 | F4:3 | D4:3", 0.42)
    sing(reed, 32 * 3, BRIDGE, 0.58, 0, 3)
    sing(flute, 40 * 3, "F5:3 | F5:2 C5:1 | D5:2 Bb4:1 | E5:3", 0.44, 0)
    for number, line in enumerate((1, 2, 3)):
        sing(violin, (44 + number * 4) * 3, LINES[line], 0.62, 0, 3)
    sing(reed, 44 * 3, "F4:3 | F4:2 E4:1 | D4:2 F4:1 | G4:3 | F4:3 | C4:3 | C4:2 E4:1 | F4:3 | C4:3 | D4:2 F4:1 | D4:3 | F4:3", 0.42)
    sing(flute, 56 * 3, STRAIN, 0.58, 12, 3)
    sing(violin, 64 * 3, "F4:3 | E4:3 | F4:2 A4:1 | Bb4:3 | Bb4:2 G4:1 | E4:3 | F4:3 | D4:3", 0.46)
    sing(reed, 72 * 3, "D4:1 F4:1 Bb4:1 | G4:3 | F4:2 A4:1 | G4:3", 0.46)
    return p


NIGHT = "D4:2 F4:1 | C4:3 | Bb3:2 D4:1 | A3:3 | D4:2 F4:1 | G4:2 E4:1 | E4:2 C4:1 | D4:3"
NIGHT_CHORDS = bars("Bb F/A Gm Dm Bb C Am Dm")


def tavern_night_b() -> Piece:
    """The fire has burnt low. A piano that nobody asked to play, and a cello in the next room."""
    p = Piece("tavern_night_b", 60, 3 * 48, 221)
    piano, right, cello, vibes, pad = p.part(PIANO, 0.62, -0.12), p.part(PIANO, 0.66, 0.08), p.part(CELLO, 0.5, 0.22), p.part(VIBES, 0.34, 0.35), p.part(SLOW_STRINGS, 0.3)
    plan = bars("Dm Dm Bb C") + THEME_CHORDS[1] + THEME_CHORDS[2] + NIGHT_CHORDS + THEME_CHORDS[3] + THEME_CHORDS[2] + NIGHT_CHORDS + THEME_CHORDS[1] + bars("Bb Gm Dm Bb Gm Am Dm C")
    assert len(plan) == 48
    for bar, (name, notes) in enumerate(zip(plan, voiced(plan, 59))):
        at, root = bar * 3, Chord(name).low(36)
        hush = 0.82 if bar < 4 or bar >= 40 else 1.0
        piano.note(at, 2.9, root, 0.44 * hush).note(at + 0.5, 2.4, root + 7 if (root + 7) % 12 in Chord(name).tones else root + 12, 0.3 * hush)
        piano.note(at + 1, 1.9, notes[1], 0.34 * hush).note(at + 1.5, 1.4, notes[2], 0.28 * hush)
        if bar % 2 == 0:
            piano.note(at + 2, 0.9, notes[1], 0.26 * hush).note(at + 2.5, 0.5, notes[0], 0.22 * hush)
        if 12 <= bar < 40:
            pad.chord(at, 3.0, notes, 0.3 if bar < 28 else 0.36)
    sing(right, 4 * 3, LINES[1], 0.5, 0, 3)
    sing(right, 8 * 3, LINES[2], 0.48, 0, 3)
    sing(cello, 12 * 3, NIGHT, 0.52, 0, 3)
    sing(vibes, 20 * 3, LINES[3], 0.46, 12, 3)
    sing(right, 24 * 3, LINES[2], 0.5, 12, 3)
    sing(cello, 28 * 3, NIGHT, 0.58, 0, 3)
    sing(right, 28 * 3, "-:1 Bb4:1 D5:1 | -:1 A4:1 C5:1 | -:1 G4:1 Bb4:1 | -:1 A4:1 F4:1 | -:1 F4:1 Bb4:1 | -:1 G4:1 C5:1 | -:1 A4:1 C5:1 | A4:3", 0.36)
    sing(right, 36 * 3, "A4:1 D5:1 C5:1 | A4:3 | -:1 F4:1 G4:1 | E4:3", 0.42)
    sing(cello, 40 * 3, "D4:3 | Bb3:3 | A3:3 | -:3 | G3:3 | E3:3 | F3:3 | -:3", 0.36)
    sing(vibes, 43 * 3, "-:1 D5:1 F5:1 | D5:3 | -:1 C5:1 E5:1 | A4:3", 0.32)
    return p


# --- the mine: calm and fight ------------------------------------------------------------------------------

MINE_PLAN = bars("Dm Dm Dm Dm Dm Dm Eb Dm") + bars("Dm Dm Bb Bb Gm Gm Dm Dm") + bars("Bb Bb C C Dm Dm Dm Dm") + bars("Gm Gm Eb Eb Dm Dm Am Am") + bars("Dm C Bb Gm Dm C Eb Dm") + bars("Dm Dm Bb Gm Dm Dm Eb Dm")
WORK_SONG = "D3:2 F3:2 | G3:2 E3:2 | F3:2 D3:2 | G3:4 | A3:2 F3:2 | G3:2 C4:2 | Bb3:2 G3:2 | A3:4"


def mine_calm_b() -> Piece:
    """Water on wood, a long way down. Somebody hums the work song and stops whenever you listen."""
    p = Piece("mine_calm_b", 84, 4 * 48, 231)
    low, drip, wood, men, call, glass, dulcimer = p.part(CONTRABASS, 0.56), p.part(MARIMBA, 0.5, -0.3), p.part(PIZZ, 0.3, 0.4), p.part(CHOIR, 0.44, 0.1), p.part(HORN, 0.38, -0.35), p.part(VIBES, 0.3, 0.3), p.part(DULCIMER, 0.42, 0.25)
    for bar, name in enumerate(MINE_PLAN):
        at, chord = bar * 4, Chord(name)
        root = chord.low(33)
        if bar == 0 or MINE_PLAN[bar - 1] != name or bar % 4 == 0:
            run = 1
            while bar + run < 48 and MINE_PLAN[bar + run] == name and (bar + run) % 4:
                run += 1
            low.note(at, run * 4 - 0.4, root, 0.46)
        fifth = 7 if (root + 7) % 12 in chord.tones else 12
        # 3 + 3 + 2, never quite all of it: water does not count.
        for index, (step, move) in enumerate(((0, 24), (1.5, 24 + fifth), (3, 36), (3.5, 24 + chord_third(chord)))):
            if (bar * 5 + index * 3) % 7 not in (1, 4) or step == 0 and bar % 2 == 0:
                drip.note(at + step, 0.6, root + move, (0.44, 0.32, 0.38, 0.26)[index])
        if bar % 4 == 2:
            wood.note(at + 2.5, 0.4, root + 36, 0.36).note(at + 3.25, 0.4, root + 24 + fifth, 0.28)
    sing(call, 8 * 4, "A3:1 D4:1 C4:2 | A3:4 | -:8 | D4:1 Bb3:1 A3:2 | G3:4 | -:8", 0.46)
    sing(men, 10 * 4, "F3:2 D3:2 | F3:4", 0.42)
    sing(men, 14 * 4, "A3:1 G3:1 F3:2 | D3:4", 0.42)
    sing(glass, 16 * 4, "D5:4 | F5:4 | E5:4 | C5:4 | A4:4 | -:4 | F5:2 E5:2 | D5:4", 0.36)
    sing(dulcimer, 24 * 4, "D4:1 G4:1 Bb4:2 | A4:1 G4:3 | Eb4:1 G4:1 Bb4:2 | G4:4 | A4:1 D5:1 C5:2 | A4:4 | C5:1 A4:1 E4:2 | E4:4", 0.44)
    sing(men, 32 * 4, WORK_SONG, 0.5, 0, 4)
    sing(call, 32 * 4, "-:8 | -:8 | -:4 | E4:2 G4:2 | G4:4 | F4:4", 0.34, -12)
    sing(dulcimer, 41 * 4, "A4:1 D5:1 C5:1 A4:1 | F4:4 | -:4 | A4:1 D5:1 C5:2 | -:12", 0.34)
    sing(glass, 45 * 4, "A4:4 | Bb4:4 | A4:4", 0.28)
    return p


def chord_third(chord: Chord) -> int:
    return (chord.tones[1] - chord.bass) % 12


def mine_fight_b() -> Piece:
    """The shift has come back to work, all of it at once."""
    p = Piece("mine_fight_b", 84, 4 * 48, 232)
    drum, tom, low, mid, brass, strings, pick_, stick = p.part(TAIKO, 0.78), p.part(TOM, 0.5, -0.25), p.part(CONTRABASS, 0.72, 0.08), p.part(CELLO, 0.6, -0.15), p.part(TROMBONE, 0.44, 0.2), p.part(STRINGS, 0.44, -0.05), p.part(PIZZ, 0.46, 0.35), p.part(DRUMS, 0.3, 0.3)
    upper = voiced(MINE_PLAN, 62)
    for bar, name in enumerate(MINE_PLAN):
        at, chord = bar * 4, Chord(name)
        root = chord.low(33)
        fifth = 7 if (root + 7) % 12 in chord.tones else 12
        full = bar % 8 >= 4 or bar >= 32
        for beat, force in ((0, 0.86), (1.5, 0.64), (3, 0.74)) + (((0.75, 0.38), (2.25, 0.4)) if full else ()):
            drum.note(at + beat, 0.4, 43 if beat == 0 else 48, force)
        for step in range(8):
            low.note(at + step * 0.5, 0.4, root + (0, 0, 12, 0, 0, 12, 0, fifth)[step] , (0.76, 0.5, 0.6, 0.66, 0.5, 0.6, 0.7, 0.54)[step])
        # sixteen picks on the rock face, three by three
        for step in range(16):
            if step % 3 == 0 or step == 14:
                mid.note(at + step * 0.25, 0.24, root + 24 + (0, fifth, 12, fifth, 0, chord_third(chord))[step // 3], 0.62 if step == 0 else 0.48)
        for step in (2, 6, 10, 13):
            pick_.note(at + step * 0.25, 0.2, upper[bar][step % 3] + 12, 0.42)
        stick.note(at + 1, 0.1, SIDE_STICK, 0.4).note(at + 3, 0.1, SIDE_STICK, 0.46)
        if full:
            stick.note(at + 2.5, 0.1, SIDE_STICK, 0.24)
        if bar % 8 == 7:
            for step in range(6):
                tom.note(at + 2.5 + step * 0.25, 0.3, 58 - step * 2, 0.44 + step * 0.06)
        elif bar % 2:
            tom.note(at + 3.5, 0.3, 50, 0.44).note(at + 3.75, 0.3, 48, 0.5)
        if 16 <= bar < 32:
            strings.chord(at, 3.9, upper[bar], 0.42)
    sing(brass, 8 * 4, "A3:1 D4:1 C4:1 A3:1 | D3:4 | F3:2 D3:2 | Bb2:4 | G3:1 Bb3:1 A3:1 G3:1 | D3:4 | F3:2 E3:2 | D3:4", 0.64, 0, 4)
    sing(strings, 32 * 4, WORK_SONG, 0.62, 12, 4)
    sing(brass, 32 * 4, WORK_SONG, 0.6, 0, 4)
    sing(strings, 40 * 4, "A4:1 D5:1 C5:1 A4:1 | F4:2 D4:2 | D4:2 F4:2 | G4:4 | A4:1 D5:1 C5:1 A4:1 | F4:4 | G4:2 Bb4:2 | A4:4", 0.62, 0, 4)
    return p


# --- the three great bosses: nothing in common ---------------------------------------------------------------

F_A = bars("Cm Cm Fm G Cm Ab Fm G")
F_B = bars("Eb Bb Fm Cm Ab Eb Fm G")
F_T = bars("Cm Eb Ab Bb Cm Eb Fm G")
FOREMAN_PLAN = F_A + F_A + F_B + F_A + F_T + F_B + F_A
ORDERS = "C4:0.5 C4:0.5 Eb4:1 C4:1 G3:1 | C4:0.5 C4:0.5 Eb4:1 F4:1 G4:1 | Ab4:1.5 G4:0.5 F4:1 C4:1 | D4:2 B3:2 | C4:0.5 C4:0.5 Eb4:1 C4:1 G3:1 | Ab3:0.5 C4:0.5 Eb4:1 Ab4:2 | F4:1.5 Eb4:0.5 C4:1 Ab3:1 | G3:2 B3:2"
REPLY = "G4:3 Bb4:1 | F4:3 D4:1 | Ab4:3 C5:1 | G4:4 | C5:3 Eb5:1 | Bb4:3 G4:1 | Ab4:2 F4:2 | D4:2 B4:2"


def boss_foreman_low_b() -> Piece:
    """C minor, a march with a hammer on every second beat: orders, and the shift that answers them."""
    p = Piece("boss_foreman_low_b", 104, 4 * 56, 241)
    low, tuba, drum, anvil, snare = p.part(CONTRABASS, 0.72), p.part(TROMBONE, 0.5, -0.2), p.part(TAIKO, 0.8), p.part(STEEL, 0.26, 0.3), p.part(DRUMS, 0.34, 0.15)
    for bar, name in enumerate(FOREMAN_PLAN):
        at, chord = bar * 4, Chord(name)
        root = chord.low(31)
        for step, move, force in ((0, 0, 0.82), (0.5, 0, 0.5), (1, 12, 0.6), (2, 0, 0.74), (2.5, 7, 0.52), (3, 12, 0.6), (3.5, chord_third(chord), 0.54)):
            low.note(at + step, 0.42, root + move, force)
        third = 48 + (chord.tones[1] - 48) % 12
        tuba.note(at, 0.9, root + 12, 0.66).note(at + 2, 0.9, root + 12, 0.58)
        tuba.note(at + 1, 0.5, third, 0.46).note(at + 3, 0.5, third, 0.5)
        drum.note(at, 0.4, 41, 0.88).note(at + 2, 0.4, 41, 0.76).note(at + 3.5, 0.3, 46, 0.5)
        anvil.note(at + 1, 0.5, 84 + (chord.root - 84) % 12 - 12, 0.5).note(at + 3, 0.5, 84 + (chord.root - 84) % 12 - 12, 0.58)
        for step in (1, 1.5, 3, 3.25, 3.5) if bar % 4 != 3 else (1, 1.5, 2, 2.5, 3, 3.25, 3.5, 3.75):
            snare.note(at + step, 0.1, SNARE, 0.4 if step in (1, 3) else 0.24)
    return p


def boss_foreman_high_b() -> Piece:
    p = Piece("boss_foreman_high_b", 104, 4 * 56, 242)
    horn, bone, strings, chop, tom = p.part(HORN, 0.64, 0.15), p.part(TROMBONE, 0.44, 0.3), p.part(STRINGS, 0.52, -0.15), p.part(CELLO, 0.44, -0.3), p.part(TOM, 0.46, -0.3)
    upper = voiced(FOREMAN_PLAN, 55)
    for section in (0, 1, 3, 6):
        sing(horn, section * 32, ORDERS, 0.74, 0, 4)
        if section:
            sing(bone, section * 32, ORDERS, 0.6, -12, 4)
    for section in (2, 5):
        sing(strings, section * 32, REPLY, 0.66, 0, 4)
        sing(horn, section * 32, "Eb4:4 | D4:4 | C4:4 | Eb4:4 | Eb4:4 | Eb4:2 G4:2 | F4:2 C4:2 | B3:4", 0.5)
    # what he was before: the song of the fire, in the only bars without the snare's haste above them
    remembered = "G4:1 C5:1 Bb4:1 G4:1 | G4:2 F4:1 Eb4:1 | Ab4:1 C5:1 Eb5:2 | D5:2 Bb4:2 | G4:1 C5:1 Bb4:1 G4:1 | Eb5:2 Bb4:2 | Ab4:2 F4:2 | G4:4"
    sing(strings, 4 * 32, remembered, 0.68, 0, 4)
    sing(horn, 4 * 32, remembered, 0.54, -12, 4)
    for bar in range(56):
        at = bar * 4
        if not 32 <= bar < 40:
            for step in range(8):
                chop.note(at + step * 0.5, 0.3, upper[bar][(0, 1, 2, 1)[step % 4]], 0.56 if step % 4 == 0 else 0.4)
        if bar % 8 == 7:
            for step in range(8):
                tom.note(at + 2 + step * 0.25, 0.3, 60 - step * 2, 0.4 + step * 0.05)
        elif bar % 2:
            tom.note(at + 3.5, 0.3, 52, 0.5)
    return p


A_A = bars("Em Em D D Em Em C D G G D D C Am B B")
A_B = bars("Am Am Em Em F F C C Am Am Em Em C D B B")
A_T = bars("Em G C D Em G D Em Em G C D Em G D Em")
ANTLER_PLAN = A_A + A_A + A_B + A_A + A_T + A_B
HUNT = "E4:1.5 B3:1.5 | E4:0.5 F#4:0.5 G4:0.5 B4:1.5 | A4:1.5 F#4:1.5 | D4:3 | E4:1.5 B3:1.5 | E4:0.5 F#4:0.5 G4:0.5 E4:1.5 | G4:1.5 E4:1.5 | F#4:3 | B4:1.5 G4:1.5 | B4:0.5 A4:0.5 G4:0.5 D5:1.5 | A4:1.5 F#4:1.5 | A4:3 | G4:0.5 F#4:0.5 E4:0.5 C5:1.5 | A4:1.5 C5:1.5 | B4:1.5 F#4:1.5 | D#4:3"
CROWN = "C5:3 | E5:1.5 C5:1.5 | B4:3 | G4:1.5 E4:1.5 | A4:3 | C5:1.5 A4:1.5 | G4:3 | E4:3 | C5:3 | E5:1.5 A5:1.5 | G5:3 | E5:1.5 B4:1.5 | C5:1.5 G4:1.5 | D5:1.5 A4:1.5 | B4:3 | F#4:1.5 D#4:1.5"


def boss_antler_low_b() -> Piece:
    """E minor, 6/8 at a gallop. Skins, a drone of fifths, hooves on roots. No brass band, no choir: a hunt."""
    p = Piece("boss_antler_low_b", 132, 3 * 96, 251)
    drone, low, pluck, drum, tom, rattle = p.part(FIDDLE, 0.4, -0.25), p.part(CONTRABASS, 0.7), p.part(PIZZ, 0.54, 0.25), p.part(TAIKO, 0.78), p.part(TOM, 0.52, 0.3), p.part(DRUMS, 0.26, -0.2)
    upper = voiced(ANTLER_PLAN, 60)
    for bar, name in enumerate(ANTLER_PLAN):
        at, chord = bar * 3, Chord(name)
        root = chord.low(33)
        fifth = 7 if (root + 7) % 12 in chord.tones else 12
        # hooves: long, short, long, short
        low.note(at, 0.9, root, 0.78).note(at + 1, 0.4, root + 12, 0.5).note(at + 1.5, 0.9, root + fifth, 0.64).note(at + 2.5, 0.4, root + 12, 0.5)
        drum.note(at, 0.4, 43, 0.84).note(at + 1, 0.3, 50, 0.46).note(at + 1.5, 0.4, 46, 0.7).note(at + 2.5, 0.3, 50, 0.5)
        if bar % 4 == 3:
            for step in range(6):
                tom.note(at + step * 0.5, 0.25, 62 - step * 2, 0.4 + 0.06 * step)
        else:
            tom.note(at + 0.5, 0.2, 60, 0.34).note(at + 2, 0.2, 57, 0.44)
        for step in range(6):
            pluck.note(at + step * 0.5, 0.3, upper[bar][(0, 1, 2, 0, 2, 1)[step]] + (12 if bar % 2 else 0), 0.54 if step % 3 == 0 else 0.36)
        rattle.note(at + 0.5, 0.1, SHAKER, 0.24).note(at + 1.5, 0.1, SHAKER, 0.36).note(at + 2.5, 0.1, SHAKER, 0.24)
        if bar % 2 == 0:
            drone.chord(at, 5.8 if ANTLER_PLAN[bar] == ANTLER_PLAN[min(bar + 1, 95)] else 2.9, [root + 24, root + 24 + fifth], 0.46)
        elif ANTLER_PLAN[bar] != ANTLER_PLAN[bar - 1]:
            drone.chord(at, 2.9, [root + 24, root + 24 + fifth], 0.46)
    return p


def boss_antler_high_b() -> Piece:
    p = Piece("boss_antler_high_b", 132, 3 * 96, 252)
    horn, horn_2, pipe, violin, trem = p.part(HORN, 0.66, -0.15), p.part(HORN, 0.46, 0.3), p.part(SHAKUHACHI, 0.5, 0.25), p.part(VIOLIN, 0.5, 0.1), p.part(TREMOLO, 0.32, -0.3)
    for section in (0, 1, 3):
        sing(horn, section * 48, HUNT, 0.76, 0, 3)
    sing(horn_2, 48, "-:3 | -:1.5 E4:1.5 | F#4:1.5 D4:1.5 | A3:3 | -:3 | -:1.5 B3:1.5 | E4:1.5 C4:1.5 | A3:3 | G4:1.5 D4:1.5 | -:1.5 G4:1.5 | F#4:1.5 D4:1.5 | F#4:3 | E4:1.5 G4:1.5 | E4:1.5 A4:1.5 | F#4:1.5 D#4:1.5 | B3:3", 0.6)
    for section in (2, 5):
        sing(violin, section * 48, CROWN, 0.68, 0, 3)
        sing(pipe, section * 48 + 24, CROWN.split("|", 8)[8], 0.52, 0, 3)
    sing(violin, 3 * 48, "B4:3 | -:3 | A4:3 | F#4:3 | G4:3 | -:3 | E5:3 | D5:3 | D5:3 | B4:3 | D5:3 | F#5:3 | E5:3 | E5:3 | D#5:3 | F#5:3", 0.5)
    # the wood when it was a wood: the song of the fire a step higher, first a pipe, then everybody
    first = compose.LINE_1 + " | " + compose.LINE_2
    sing(pipe, 4 * 48, first, 0.6, 2, 3)
    sing(horn, 4 * 48 + 24, first, 0.66, -10, 3)
    sing(violin, 4 * 48 + 24, first, 0.6, 2, 3)
    for bar, (name, notes) in enumerate(zip(ANTLER_PLAN, voiced(ANTLER_PLAN, 62))):
        if 32 <= bar < 48 or 72 <= bar:
            trem.chord(bar * 3, 2.9, notes, 0.4)
    return p


C_A = bars("Gm D/F# Dm/F C/E Eb D Cm D")
C_B = bars("Eb Bb/D Cm Gm/Bb Adim D Gm D")
C_T = bars("Gm Bb Eb F Gm Bb Cm D")
CELEBRANT_PLAN = C_A + C_A + C_B + C_T + C_A
PSALM = "Bb3:3 A3:1 | A3:4 | A3:2 D4:2 | C4:2 G3:2 | Bb3:3 G3:1 | A3:2 F#3:2 | G3:2 C4:1 Eb4:1 | D4:4"
LAMENT = "G4:4 | F#4:4 | F4:4 | E4:4 | Eb4:4 | D4:4 | Eb4:2 G4:2 | F#4:4"


def boss_celebrant_low_b() -> Piece:
    """G minor, a procession that walks down its own stairs: the bass sinks by half steps and begins again."""
    p = Piece("boss_celebrant_low_b", 72, 4 * 40, 261)
    low, cello, organ, drum, bell, muffled = p.part(CONTRABASS, 0.7), p.part(CELLO, 0.5, -0.2), p.part(ORGAN, 0.34), p.part(TIMPANI, 0.7, 0.1), p.part(BELLS, 0.4, 0.35), p.part(DRUMS, 0.34, -0.1)
    for bar, (name, notes) in enumerate(zip(CELEBRANT_PLAN, voiced(CELEBRANT_PLAN, 58))):
        at, chord = bar * 4, Chord(name)
        root = chord.low(33)
        low.note(at, 1.9, root, 0.76).note(at + 2, 0.9, root, 0.56).note(at + 3, 0.9, root + 12, 0.6)
        for step in range(8):
            cello.note(at + step * 0.5, 0.44, (root + 12, notes[0], notes[1], notes[0], root + 12, notes[1], notes[2] - 12, notes[0])[step], 0.6 if step % 4 == 0 else 0.42)
        organ.chord(at, 3.92, notes, 0.44)
        beat_tone = 38 + (chord.root - 38) % 12
        for beat, force in ((0, 0.82), (1, 0.44), (1.5, 0.52), (2, 0.66), (3, 0.5), (3.5, 0.44)):
            drum.note(at + beat, 0.4, beat_tone if beat != 3 else 38 + (chord.bass - 38) % 12, force)
        muffled.note(at, 0.1, BASS_DRUM, 0.6)
        for step in (1, 1.67, 2, 3, 3.33, 3.67):
            muffled.note(at + step, 0.1, SNARE, 0.3 if step in (1, 3) else 0.18)
        if bar % 4 == 0:
            bell.note(at, 3.8, 55 + (chord.root - 55) % 12, 0.6)
        elif bar % 4 == 2:
            bell.note(at, 3.8, 55 + (chord.tones[2] - 55) % 12, 0.4)
    return p


def boss_celebrant_high_b() -> Piece:
    p = Piece("boss_celebrant_high_b", 72, 4 * 40, 262)
    men, women, strings, brass, high = p.part(CHOIR, 0.64, -0.15), p.part(CHOIR, 0.5, 0.25), p.part(STRINGS, 0.4, 0.1), p.part(TROMBONE, 0.44, -0.3), p.part(VIOLIN, 0.34, 0.3)
    for section in (0, 1, 4):
        sing(men, section * 32, PSALM, 0.74, 0, 4)
    for section in (1, 4):
        sing(women, section * 32, LAMENT, 0.62, 0, 4)
        sing(brass, section * 32, "G3:4 | F#3:4 | F3:4 | E3:4 | Eb3:4 | D3:4 | C3:4 | D3:4", 0.56)
    sing(women, 2 * 32, "G4:3 F4:1 | F4:2 D4:2 | Eb4:3 D4:1 | D4:4 | C4:2 Eb4:2 | D4:2 A3:2 | Bb3:2 D4:2 | F#4:4", 0.68, 0, 4)
    sing(men, 2 * 32, "Bb3:4 | Bb3:4 | G3:4 | G3:4 | Eb3:2 C4:2 | A3:4 | G3:4 | A3:4", 0.56)
    # before the hood: the song of the fire as a chorale
    sing(women, 3 * 32, "D4:1 G4:1 F4:2 | D4:2 Bb3:2 | Bb3:2 Eb4:2 | C4:4 | D4:1 G4:1 F4:2 | D4:2 F4:2 | Eb4:2 C4:2 | D4:4", 0.7, 0, 4)
    sing(brass, 3 * 32, "G3:4 | F3:4 | G3:4 | F3:4 | G3:4 | F3:4 | G3:4 | F#3:4", 0.52)
    for bar, notes in enumerate(voiced(CELEBRANT_PLAN, 67)):
        if 24 <= bar < 32:
            strings.chord(bar * 4, 3.9, [n - 12 for n in notes], 0.46)
            continue
        # twelve to the bar against the eight of the cello
        for step in range(12):
            strings.note(bar * 4 + step / 3, 0.3, notes[(0, 1, 2, 1, 2, 1)[step % 6]], 0.54 if step % 3 == 0 else 0.36)
        if bar >= 32:
            high.note(bar * 4, 3.9, notes[2], 0.4)
    return p


# --- the breath, first phase -----------------------------------------------------------------------------------

BREATH_PLAN = bars("Dm Dm Dm Dm Bb Bb Gm A") + bars("Dm Dm Gm A Dm Bb Gm A") + bars("Dm Dm C C Dm Dm Bb C") + bars("Dm A/C# Am/C G/B Bb A Gm A") + bars("Dm F C Dm Dm F Gm A") + bars("Dm Dm Bb Bb Gm Gm A A")


def breath_1_b() -> Piece:
    """It breathes. Everything lies low: a heart, dark strings that swell and sink, and under them the old
    fights as it remembers them, one after another, each with its first words. No iron, nothing shrill."""
    p = Piece("breath_1_b", 88, 4 * 48, 271)
    heart, low, pulse, dark, men, reed, horn, harp, drum = p.part(TAIKO, 0.76), p.part(CONTRABASS, 0.7), p.part(CELLO, 0.56, -0.2), p.part(SLOW_STRINGS, 0.48, 0.1), p.part(CHOIR, 0.44, 0.2), p.part(BASSOON, 0.5, -0.1), p.part(HORN, 0.52, 0.15), p.part(HARP, 0.4, 0.35), p.part(TIMPANI, 0.5)
    upper = voiced(BREATH_PLAN, 53)
    for bar, (name, notes) in enumerate(zip(BREATH_PLAN, upper)):
        at, chord = bar * 4, Chord(name)
        root = chord.low(33)
        fifth = 7 if (root + 7) % 12 in chord.tones else 12
        heart.note(at, 0.4, 41, 0.82).note(at + 0.4, 0.4, 38, 0.54).note(at + 2, 0.4, 41, 0.7).note(at + 2.4, 0.4, 38, 0.44)
        # in for two bars, out for two
        breath = (0.72, 0.9, 1.0, 0.84)[bar % 4]
        for step in range(8):
            low.note(at + step * 0.5, 0.42, root + (0, 0, 0, fifth, 0, 0, 12, fifth)[step], (0.74 if step == 0 else 0.62 if step in (3, 6) else 0.46) * breath)
        if bar >= 8:
            for step in range(16):
                pulse.note(at + step * 0.25, 0.22, (notes[0], notes[0], notes[1], notes[0], notes[2], notes[0], notes[1], notes[0])[step % 8], (0.6 if step % 4 == 0 else 0.4) * breath)
        dark.chord(at, 3.95, notes, 0.52 * breath)
        if bar % 4 >= 2:
            men.chord(at, 3.9, [notes[0], notes[2]], 0.44)
        if bar % 8 == 7:
            for step in range(8):
                drum.note(at + 2 + step * 0.25, 0.3, 45, 0.24 + step * 0.05)
        if 32 <= bar < 40:
            for step in range(6):
                harp.note(at + step * 0.5, 1.2, notes[(0, 1, 2, 1, 2, 1)[step]] + 12, 0.4)
    # the shift's orders, the hunt, the psalm
    sing(horn, 8 * 4, "D4:0.5 D4:0.5 F4:1 D4:1 A3:1 | D4:0.5 D4:0.5 F4:1 G4:1 A4:1 | Bb4:1.5 A4:0.5 G4:1 D4:1 | E4:2 C#4:2 | D4:0.5 D4:0.5 F4:1 D4:1 A3:1 | Bb3:2 F4:2 | G4:1.5 F4:0.5 D4:1 Bb3:1 | A3:4", 0.64, -12, 4)
    sing(reed, 16 * 4, "D4:2 A3:2 | D4:0.67 E4:0.67 F4:0.66 A4:2 | G4:2 E4:2 | C4:4 | D4:2 A3:2 | D4:0.67 E4:0.67 F4:0.66 D4:2 | F4:2 D4:2 | E4:4", 0.62, 0, 4)
    sing(men, 24 * 4, "F3:3 E3:1 | E3:4 | E3:2 A3:2 | G3:2 D3:2 | F3:3 D3:1 | E3:2 C#3:2 | D3:2 G3:1 Bb3:1 | A3:4", 0.62, 0, 4)
    # and the song, from its end to its beginning: G A C D A
    sing(horn, 32 * 4, "A3:1 G3:1 A3:1 F3:1 | A3:1 C4:1 A3:2 | G3:1 A3:1 C4:1 E4:1 | D4:2 A3:2 | A3:1 G3:1 A3:1 F3:1 | A3:1 C4:1 F4:2 | D4:2 Bb3:2 | A3:4", 0.62, 0, 4)
    sing(reed, 40 * 4, "A3:4 | F3:4 | D4:2 Bb3:2 | F3:4 | G3:2 Bb3:2 | D4:4 | C#4:4 | E4:4", 0.52)
    sing(horn, 40 * 4, "D3:4 | A3:4 | Bb3:4 | D4:4 | D4:4 | Bb3:4 | A3:4 | A3:4", 0.46)
    return p


SOFT_STONE = (2.8, 0.44, 1500, 5200)
SCORE = {
    tavern_day_b: (-20.5, WARM, True, False), tavern_night_b: (-22.5, WARM, True, False),
    mine_calm_b: (-25.0, STONE, True, False), mine_fight_b: (-19.5, DRY, True, False),
    boss_foreman_low_b: (-19.0, DRY, True, True), boss_foreman_high_b: (-19.5, DRY, True, True),
    boss_antler_low_b: (-19.0, WOOD_ROOM, True, True), boss_antler_high_b: (-19.5, WOOD_ROOM, True, True),
    boss_celebrant_low_b: (-19.0, HALL, True, True), boss_celebrant_high_b: (-19.5, HALL, True, True),
    breath_1_b: (-19.5, SOFT_STONE, True, True),
}


if __name__ == "__main__":
    compose.SCORE = SCORE
    compose.out_path = lambda name, _story: OUT / "version_b" / f"mus_{name}.ogg"
    words = sys.argv[1:]
    chosen = [make for make in SCORE if not words or any(word in make.__name__ for word in words)]
    with ThreadPoolExecutor(3) as pool:
        for line in pool.map(compose.render, chosen):
            print(line, flush=True)
