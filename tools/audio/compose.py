#!/usr/bin/env python3
"""D5: every piece of music in THE LAST HEARTH, written as notes and rendered to OGG.

    python3 tools/audio/compose.py                 # everything (needs fluidsynth, FluidR3, ffmpeg)
    python3 tools/audio/compose.py mine tavern_day # only pieces whose name contains a word

The theme ("bep lua", 3/4): a fourth up, a step back, home: A D' C' A G. Four lines of four bars.
Lines 1-3 turn up everywhere, but every piece breaks off before line 4, the one that comes to rest in
F major. It is played once in the whole game: on the stairs, at the end (ending_stairs).

Areas have two layers of exactly the same length (calm, fight) that run side by side.
"""
from __future__ import annotations

import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np

from score import *  # noqa: F403  (the vocabulary of the score)

OUT = Path(__file__).resolve().parents[2] / "the-last-hearth/assets/audio/music"

LINE_1 = "A4:1 D5:1 C5:1 A4:2 G4:1 F4:1 G4:1 A4:1 E4:3"
LINE_2 = "A4:1 D5:1 C5:1 A4:2 F4:1 G4:1.5 F4:0.5 E4:1 D4:3"
LINE_3 = "F4:1 A4:1 C5:1 D5:2 C5:1 Bb4:1 A4:1 G4:1 A4:3"
LINE_4 = "A4:1 D5:1 E5:1 F5:2 E5:1 D5:1 C5:1 G4:1 F4:6"
CHORDS = {
    1: [["D3", "A3", "F4"], ["F3", "A3", "C4"], ["Bb2", "F3", "D4"], ["C3", "G3", "E4"]],
    2: [["D3", "A3", "F4"], ["F3", "C4", "A4"], ["C3", "G3", "E4"], ["D3", "A3", "F4"]],
    3: [["F3", "C4", "A4"], ["Bb2", "F3", "D4"], ["G3", "Bb3", "D4"], ["D3", "A3", "D4"]],
    4: [["D3", "A3", "F4"], ["Bb2", "F3", "D4"], ["C3", "G3", "E4"], ["F2", "C3", "A3"], ["F2", "C3", "F3"]],
}
LINES = {1: LINE_1, 2: LINE_2, 3: LINE_3, 4: LINE_4}


def pick(part: Part, at: float, chord: list, force: float, pattern=(0, 1, 2, 1, 2, 1), step: float = 0.5, ring: float = 1.4) -> None:
    for index, tone in enumerate(pattern):
        part.note(at + index * step, ring, chord[tone % len(chord)], force * (1.12 if index == 0 else 0.9))


def waltz(part: Part, at: float, chord: list, force: float) -> None:
    part.note(at, 0.9, chord[0], force)
    for beat in (1, 2):
        part.chord(at + beat, 0.45, chord[1:], force * 0.62)


# --- the inn ----------------------------------------------------------------------------------------------

def menu() -> Piece:
    """One guitar by the fire, a cello that knows the song, and long waits."""
    p = Piece("menu", 74, 3 * 32, 11)
    guitar, cello, box, pad = p.part(GUITAR, 0.86, -0.15), p.part(CELLO, 0.62, 0.2), p.part(MUSIC_BOX, 0.42, 0.35), p.part(SLOW_STRINGS, 0.3)
    order = [1, 2, 3, 2, 1, 3]
    bar = 2
    for index in range(2):
        pick(guitar, index * 3, CHORDS[1][0], 0.4)
    for number, line in enumerate(order):
        for chord in range(4):
            pick(guitar, (bar + chord) * 3, CHORDS[line][chord], 0.44 if number < 4 else 0.36)
        voice, shift, force = (guitar, 0, 0.72) if number in (0,) else ((cello, -12, 0.62) if number in (1, 2, 3) else (box, 12, 0.5))
        if number != 3:
            voice.line(bar * 3, LINES[line], force, shift)
        if number in (2, 3):
            for chord in range(4):
                pad.chord((bar + chord) * 3, 3.0, CHORDS[line][chord], 0.4)
        bar += 4 if number != 3 else 5
    # it never finishes: the last bars only ask
    guitar.chord(29 * 3, 5.5, ["C3", "G3", "E4", "G4"], 0.4, 0.09)
    return p


def tavern_day() -> Piece:
    """The morning room: a slow country waltz, squeeze box and fiddle by turns."""
    p = Piece("tavern_day", 112, 3 * 56, 21)
    guitar, bass, box = p.part(GUITAR, 0.8, -0.25), p.part(BASS, 0.7), p.part(ACCORDION, 0.44, 0.22)
    fiddle, wood, spoon = p.part(FIDDLE, 0.5, 0.3), p.part(RECORDER, 0.44, -0.1), p.part(DRUMS, 0.4, 0.1)
    strain = [["F3", "A3", "C4"], ["C3", "G3", "E4"], ["D3", "A3", "F4"], ["Bb2", "F3", "D4"], ["F3", "A3", "C4"], ["G3", "Bb3", "D4"], ["C3", "G3", "E4"], ["C3", "G3", "E4"]]
    tune = "C5:1 A4:1 F4:1 G4:2 E4:1 F4:1 A4:1 D5:1 D5:2 Bb4:1 A4:1.5 Bb4:0.5 C5:1 Bb4:1 G4:1 D4:1 E4:1 F4:1 G4:1 C5:2 -:1"
    tune_2 = "C5:1 A4:1 F4:1 G4:2 C5:1 A4:1 F4:1 A4:1 Bb4:1 D5:1 F5:1 E5:1.5 D5:0.5 C5:1 D5:1 Bb4:1 G4:1 C5:2 G4:1 E4:3"
    plan = [("line", 1), ("line", 2), ("strain", 1), ("strain", 2), ("line", 3), ("line", 2), ("strain", 1), ("strain", 2), ("line", 1), ("line", 3)]
    bar = 0
    for number, (kind, which) in enumerate(plan):
        chords = CHORDS[which][:4] if kind == "line" else strain
        for index, chord in enumerate(chords):
            waltz(guitar, (bar + index) * 3, chord, 0.6)
            bass.note((bar + index) * 3, 1.6, pitch(chord[0]) - (12 if pitch(chord[0]) > 45 else 0), 0.62)
            if number >= 2 and number not in (4, 8):
                spoon.note((bar + index) * 3 + 1, 0.1, 37, 0.22).note((bar + index) * 3 + 2, 0.1, 37, 0.3)
        if kind == "line":
            voice, shift = [(wood, 0), (fiddle, 0)][number % 2]
            voice.line(bar * 3, LINES[which], 0.62, shift + (12 if voice is wood else 0))
        else:
            voice = box if number < 5 else (fiddle if which == 1 else box)
            voice.line(bar * 3, tune if which == 1 else tune_2, 0.62)
            if number > 5:
                wood.line(bar * 3, "A4:3 G4:3 F4:3 F4:3 A4:3 G4:3 G4:3 E4:3", 0.4, 12)
        bar += len(chords)
    assert bar * 3 == p.beats, bar
    return p


def tavern_night() -> Piece:
    """After the last guest: harp, a clarinet, the room breathing."""
    p = Piece("tavern_night", 63, 3 * 28, 31)
    harp, reed, box, pad = p.part(HARP, 0.8, -0.2), p.part(CLARINET, 0.46, 0.15), p.part(VIBES, 0.36, 0.3), p.part(SLOW_STRINGS, 0.3)
    bar = 1
    harp.chord(0, 3.5, ["D3", "A3", "D4", "F4"], 0.4, 0.12)
    for number, line in enumerate([1, 2, 3, 2, 1, 3]):
        for index in range(4):
            chord = CHORDS[line][index]
            harp.note((bar + index) * 3, 2.8, chord[0], 0.46)
            harp.note((bar + index) * 3 + 1, 1.8, chord[1], 0.34).note((bar + index) * 3 + 2, 1.4, chord[2], 0.3)
            if number in (2, 3, 5):
                pad.chord((bar + index) * 3, 3.0, chord, 0.36)
        if number in (0, 2):
            reed.line(bar * 3, LINES[line], 0.5)
        elif number == 4:
            box.line(bar * 3, LINE_1, 0.5, 12)
        elif number == 5:
            reed.line(bar * 3, "F4:1 A4:1 C5:1 D5:3 Bb4:2 A4:1 E4:3", 0.42)
        bar += 4
    harp.chord(25 * 3, 6.0, ["G2", "D3", "Bb3", "F4"], 0.36, 0.14).chord(27 * 3, 2.6, ["C3", "G3", "D4"], 0.32, 0.12)
    return p


# --- the hollow places: calm and fight -----------------------------------------------------------------------

def mine_calm() -> Piece:
    """D phrygian, slow. The work song nobody finishes: a dulcimer far down the gallery."""
    p = Piece("mine_calm", 96, 4 * 32, 41)
    low, deep, dulcimer, bell, glass = p.part(CONTRABASS, 0.62), p.part(CELLO, 0.4, -0.2), p.part(DULCIMER, 0.5, 0.35), p.part(BELLS, 0.26, -0.45), p.part(GLASS, 0.28, 0.2)
    for bar, tone in ((0, "D2"), (8, "Bb1"), (12, "C2"), (16, "D2"), (24, "G1"), (28, "Eb2")):
        low.note(bar * 4, (8 if bar in (0, 16) else 4) * 4 - 4, tone, 0.5)
    for bar, tones in ((4, ["A2", "D3"]), (12, ["G2", "Eb3"]), (20, ["A2", "F3"]), (28, ["Bb2", "Eb3"])):
        deep.note(bar * 4, 7.0, tones[0], 0.34).note(bar * 4 + 7.5, 6.5, tones[1], 0.36)
    dulcimer.line(4 * 2, "A4:1 D5:1 C5:2 A4:4", 0.5)
    dulcimer.line(4 * 10, "A4:1 D5:1 C5:1 A4:1 G4:4", 0.44)
    dulcimer.line(4 * 18, "D4:1 Eb4:1 D4:2 A3:4", 0.44)
    dulcimer.line(4 * 25, "A4:1 D5:1 C5:2 Bb4:2 A4:4", 0.36)
    for beat, tone, force in ((0, "D4", 0.4), (30, "Eb4", 0.28), (64, "D4", 0.36), (86, "A3", 0.3), (116, "Bb3", 0.26)):
        bell.note(beat, 6, tone, force)
    for bar, tones in ((6, ["D5", "A5"]), (14, ["C5", "G5"]), (22, ["F5", "Bb5"]), (30, ["Eb5", "Bb5"])):
        glass.chord(bar * 4, 7.5, tones, 0.3)
    return p


def mine_fight() -> Piece:
    """The same gallery with hammers in it: sleepers, chains, low strings in seven notes."""
    p = Piece("mine_fight", 96, 4 * 32, 42)
    drum, tom, low, mid, iron, brass = p.part(TAIKO, 0.8), p.part(TOM, 0.55, -0.2), p.part(CONTRABASS, 0.74, 0.1), p.part(CELLO, 0.6, -0.15), p.part(DRUMS, 0.4, 0.3), p.part(TROMBONE, 0.42, 0.2)
    roots = ["D2"] * 8 + ["Bb1"] * 4 + ["C2"] * 4 + ["D2"] * 8 + ["G1"] * 4 + ["Eb2"] * 4
    for bar in range(32):
        at, root = bar * 4, pitch(roots[bar])
        for beat, force in ((0, 0.86), (1.5, 0.56), (2.5, 0.66)):
            drum.note(at + beat, 0.5, 45 if beat == 0 else 50, force)
        if bar % 4 == 3:
            for step in range(4):
                tom.note(at + 3 + step * 0.25, 0.3, 57 - step * 3, 0.5 + step * 0.07)
        elif bar % 2:
            tom.note(at + 3, 0.3, 52, 0.46).note(at + 3.5, 0.3, 48, 0.52)
        iron.note(at + 1, 0.2, 56, 0.2).note(at + 3, 0.2, 56, 0.28)
        for step, move in enumerate((0, 0, 7, 0, 12, 0, 7, 1 if bar % 4 == 3 else 10)):
            low.note(at + step * 0.5, 0.4, root + move, 0.72 if step % 4 == 0 else 0.56)
        for step, move in enumerate((12, 12, 13 if bar % 2 else 12, 12)):
            mid.note(at + step, 0.45, root + move, 0.52)
    for bar, text in ((8, "D3:2 F3:2 Eb3:4"), (12, "C3:2 Eb3:2 G3:4"), (24, "G3:2 Bb3:2 A3:4"), (28, "Eb3:3 D3:1 Bb2:4")):
        brass.line(bar * 4, text, 0.6)
    return p


def forest_calm() -> Piece:
    """6/8 at walking pace in E minor. A flute asks, and the wood is slow to answer."""
    p = Piece("forest_calm", 66, 6 * 0.5 * 32, 51)  # 32 bars of 6/8, a beat = a quarter
    flute, harp, low, pad, reed = p.part(SHAKUHACHI, 0.52, 0.2), p.part(HARP, 0.6, -0.3), p.part(CELLO, 0.42), p.part(HALO, 0.2), p.part(BASSOON, 0.4, -0.15)
    for bar, tone, bars in ((0, "E2", 6), (8, "C3", 3), (12, "D3", 3), (16, "E2", 6), (24, "A2", 3), (28, "B2", 3)):
        low.note(bar * 3, bars * 3, tone, 0.4)
    song = "B4:1 E5:1 D5:1 B4:2.5 A4:0.5 B4:3"
    flute.line(3 * 2, song, 0.56)
    reed.line(3 * 9, song, 0.42, -24)
    flute.line(3 * 13, "G4:1 A4:1 B4:1 F#4:4", 0.46)
    flute.line(3 * 19, "B4:1 E5:1 F#5:1 G5:2.5 F#5:0.5 D5:3", 0.5)
    reed.line(3 * 25, "A3:1 C4:1 E4:1 D4:4", 0.38, -12)
    for bar, tones in ((0, ["E3", "B3", "G4"]), (4, ["E3", "B3", "F#4"]), (8, ["C3", "G3", "E4"]), (12, ["D3", "A3", "F#4"]), (16, ["E3", "B3", "G4"]), (22, ["G3", "D4", "B4"]), (24, ["A2", "E3", "C4"]), (28, ["B2", "F#3", "E4"]), (30, ["B2", "F#3", "D#4"])):
        harp.chord(bar * 3, 5.5, tones, 0.4, 0.18)
    for bar, tones in ((6, ["B4", "G5"]), (17, ["B4", "E5"]), (26, ["C5", "E5"])):
        pad.chord(bar * 3, 8.0, tones, 0.3)
    return p


def forest_fight() -> Piece:
    """A hunt: skin drums in six, plucked strings on the run, a horn over the trees."""
    p = Piece("forest_fight", 66, 6 * 0.5 * 32, 52)
    drum, tom, pluck, low, horn, trem = p.part(TAIKO, 0.72), p.part(TOM, 0.5, 0.25), p.part(PIZZ, 0.62, -0.2), p.part(CONTRABASS, 0.62), p.part(HORN, 0.46, 0.15), p.part(TREMOLO, 0.34, -0.1)
    roots = [("E2", ("E3", "G3", "B3"))] * 8 + [("C2", ("E3", "G3", "C4"))] * 4 + [("D2", ("D3", "F#3", "A3"))] * 4 + [("E2", ("E3", "G3", "B3"))] * 8 + [("A1", ("E3", "A3", "C4"))] * 4 + [("B1", ("D#3", "F#3", "B3"))] * 4
    for bar, (root, tones) in enumerate(roots):
        at = bar * 3
        # Two dotted beats a bar, each cut in six.
        for half in range(2):
            drum.note(at + half * 1.5, 0.4, 47 if half == 0 else 52, 0.78 if half == 0 else 0.6)
            for step in range(6):
                pluck.note(at + half * 1.5 + step * 0.25, 0.22, pitch(tones[(0, 1, 2, 1, 2, 1)[step]]) + (12 if half and step > 3 else 0), 0.62 if step % 3 == 0 else 0.42)
                if step in (2, 3, 5):
                    tom.note(at + half * 1.5 + step * 0.25, 0.2, 60 if step == 3 else 55, 0.4 if step != 3 else 0.52)
            low.note(at + half * 1.5, 1.2, root, 0.66).note(at + half * 1.5 + 1.25, 0.22, pitch(root) + 12, 0.46)
        if bar % 8 in (6, 7):
            trem.chord(at, 2.9, [pitch(t) + 12 for t in tones], 0.36 + 0.12 * (bar % 2))
    horn.line(3 * 8, "E3:1 G3:1 C4:1 B3:3 A3:1.5 G3:1.5 E3:3", 0.6)
    horn.line(3 * 16, "B3:1 E4:1 D4:1 B3:3 A3:3 B3:3", 0.62)
    horn.line(3 * 24, "A3:1 C4:1 E4:1 D4:3 B3:1.5 A3:1.5 F#3:3", 0.6)
    return p


def ruins_calm() -> Piece:
    """C minor, a square with nobody in it. Bells that have lost their hours, a choir behind a wall."""
    p = Piece("ruins_calm", 60, 4 * 20, 61)
    bell, choir, organ, box, low = p.part(BELLS, 0.46, -0.2), p.part(CHOIR, 0.32, 0.15), p.part(REED_ORGAN, 0.2, -0.1), p.part(MUSIC_BOX, 0.4, 0.4), p.part(CONTRABASS, 0.4)
    for beat, tone, force in ((0, "C4", 0.5), (3, "G4", 0.34), (6, "Eb4", 0.36), (22, "C4", 0.42), (25, "Ab3", 0.4), (41, "Bb3", 0.42), (44, "F4", 0.3), (60, "C4", 0.46), (63, "D4", 0.3), (66, "G3", 0.42)):
        bell.note(beat, 7, tone, force)
    for beat, length, tones in ((8, 11, ["C3", "G3", "Eb4"]), (28, 9, ["Ab2", "Eb3", "C4"]), (48, 9, ["F3", "Ab3", "C4"]), (68, 9, ["G2", "D3", "C4"])):
        choir.chord(beat, length, tones, 0.42, 0.25)
        low.note(beat, length, pitch(tones[0]) - 12, 0.4)
    organ.chord(38, 8, ["Bb2", "F3", "D4"], 0.3).chord(76, 3.8, ["G2", "D3", "B3"], 0.3)
    box.line(14, "G4:1 C5:1 Bb4:1 G4:2 F4:1", 0.4, 12)
    box.line(53, "G4:1 C5:1 Bb4:1 G4:2 F4:1 Eb4:3", 0.34, 12)
    return p


def ruins_fight() -> Piece:
    """The choir over the wall now, in step. Trembling strings, kettle drums, the same bells struck hard."""
    p = Piece("ruins_fight", 60, 4 * 20, 62)
    drum, trem, low, choir, bell, snare = p.part(TIMPANI, 0.74), p.part(TREMOLO, 0.46, -0.2), p.part(CONTRABASS, 0.7), p.part(CHOIR, 0.52, 0.1), p.part(BELLS, 0.44, 0.3), p.part(DRUMS, 0.34, 0.15)
    harmony = [("C2", ["C4", "Eb4", "G4"])] * 5 + [("Ab1", ["C4", "Eb4", "Ab4"])] * 3 + [("Bb1", ["D4", "F4", "Bb4"])] * 2 + [("F2", ["C4", "F4", "Ab4"])] * 4 + [("C2", ["C4", "Eb4", "G4"])] * 3 + [("G1", ["B3", "D4", "G4"])] * 3
    for bar, (root, tones) in enumerate(harmony):
        at = bar * 4
        for beat, force in ((0, 0.8), (1.5, 0.5), (2, 0.66), (3, 0.5), (3.5, 0.56)):
            drum.note(at + beat, 0.5, pitch(root) + 12 if beat != 3.5 else pitch(root) + 19, force)
        for step in range(16):
            low.note(at + step * 0.25, 0.2, pitch(root) + (12 if step % 8 in (3, 6) else 0), 0.7 if step % 4 == 0 else 0.46)
        trem.chord(at, 3.9, tones, 0.44)
        for step in (1, 1.75, 3, 3.25):
            snare.note(at + step, 0.1, 38, 0.26 if step != 3 else 0.36)
        bell.note(at, 3.0, pitch(tones[0]), 0.5 if bar % 2 == 0 else 0.0001)
    choir.line(4 * 5, "Ab3:3 G3:1 Eb4:4 C4:4 D4:4 F4:4", 0.62)
    choir.line(4 * 10, "C4:3 Ab3:1 F4:4 Eb4:3 C4:1 Ab3:4 G3:4 C4:4 Eb4:4", 0.62)
    choir.line(4 * 17, "D4:4 B3:4 G3:4", 0.64)
    return p


def cellar_calm() -> Piece:
    """Home, seen from below. The tavern's own song with most of its notes taken out."""
    p = Piece("cellar_calm", 60, 3 * 26, 71)
    piano, box, low, glass = p.part(PIANO, 0.62, -0.1), p.part(MUSIC_BOX, 0.4, 0.35), p.part(CONTRABASS, 0.46), p.part(GLASS, 0.26, -0.2)
    piano.line(0, "A3:1 D4:1 -:1 A3:2 -:1 -:3 E3:3", 0.4)
    box.line(3 * 6, "-:1 D5:1 C5:1 -:2 G4:1 -:1 -:1 A4:1 -:3", 0.4, 12)
    piano.line(3 * 11, "F3:1 -:1 C4:1 D4:2 -:1 Bb3:1 -:2 A3:3", 0.38)
    piano.line(3 * 18, "A3:1 D4:1 C4:1 -:2 F3:1 -:3", 0.36)
    box.line(3 * 22, "A4:1 -:1 C5:1 -:3", 0.32, 12)
    for bar, tone, bars in ((0, "D2", 5), (6, "D2", 4), (11, "Bb1", 4), (16, "A1", 5), (22, "G1", 3)):
        low.note(bar * 3, bars * 3, tone, 0.4)
    glass.chord(3 * 4, 8, ["A4", "E5"], 0.24).chord(3 * 15, 8, ["D5", "F5"], 0.24).chord(3 * 23, 7, ["D5", "A5"], 0.22)
    return p


def cellar_fight() -> Piece:
    """A heart going too fast under the same bars."""
    p = Piece("cellar_fight", 60, 3 * 26, 72)
    heart, low, trem, tom, piano = p.part(TAIKO, 0.8), p.part(CELLO, 0.66), p.part(TREMOLO, 0.4, 0.2), p.part(TOM, 0.44, -0.25), p.part(PIANO, 0.5, 0.1)
    roots = ["D2"] * 11 + ["Bb1"] * 4 + ["A1"] * 7 + ["G1"] * 2 + ["A1"] * 2
    for bar, root in enumerate(roots):
        at, base = bar * 3, pitch(root)
        for half in range(2):
            heart.note(at + half * 1.5, 0.3, 41, 0.84).note(at + half * 1.5 + 0.32, 0.3, 38, 0.56)
        for step in range(12):
            low.note(at + step * 0.25, 0.21, base + 12 + (0, 0, 7, 0, 8, 7)[step % 6], 0.64 if step % 6 == 0 else 0.46)
        for step in (0.75, 1.25, 2.25, 2.5, 2.75):
            tom.note(at + step, 0.2, 53, 0.42)
        if bar % 4 >= 2:
            trem.chord(at, 2.9, [base + 24, base + 27 if root != "A1" else base + 28, base + 31], 0.4)
        piano.note(at, 1.0, base, 0.6).note(at, 1.0, base + 12, 0.5)
    return p


# --- bosses: low layer, and a high layer for the second half ------------------------------------------------------

def mini_boss_low() -> Piece:
    p = Piece("mini_boss_low", 132, 4 * 32, 81)
    drum, low, pluck, iron = p.part(TAIKO, 0.8), p.part(CONTRABASS, 0.74), p.part(PIZZ, 0.56, -0.25), p.part(DRUMS, 0.34, 0.3)
    for bar, root in enumerate(MINI_ROOTS):
        at, base = bar * 4, pitch(root)
        for beat, force in ((0, 0.86), (0.75, 0.5), (1.5, 0.66), (2.5, 0.7), (3.25, 0.5)):
            drum.note(at + beat, 0.4, 45 if beat in (0, 2.5) else 52, force)
        for step, move in enumerate((0, 0, 12, 0, 3, 0, 7, 6)):
            low.note(at + step * 0.5, 0.36, base + move, 0.72 if step in (0, 4) else 0.54)
        for step in (1, 3, 4, 7):
            pluck.note(at + step * 0.5, 0.3, base + 24 + (0, 3, 7, 6)[(step + bar) % 4], 0.5)
        iron.note(at + 1, 0.1, 37, 0.4).note(at + 3, 0.1, 37, 0.46)
    return p


MINI_ROOTS = ["D2"] * 8 + ["F2"] * 4 + ["Eb2"] * 4 + ["D2"] * 8 + ["Bb1"] * 4 + ["A1"] * 4


def mini_boss_high() -> Piece:
    p = Piece("mini_boss_high", 132, 4 * 32, 82)
    strings, horn, trem, drum = p.part(STRINGS, 0.5, -0.1), p.part(TROMBONE, 0.5, 0.2), p.part(TREMOLO, 0.4, 0.1), p.part(TOM, 0.5, -0.3)
    # The theme's first call, turned fierce: no line of it is ever finished.
    strings.line(0, "A4:1 D5:1 C5:1 A4:3 -:2 A4:1 D5:1 C5:1 Ab4:3 -:2 A4:1 D5:1 F5:1 E5:2 C5:1 A4:2 G4:2 Ab4:2 A4:4", 0.62)
    strings.line(4 * 8, "C5:2 Ab4:2 F4:3 G4:1 Ab4:2 C5:2 F5:4 Eb5:2 Bb4:2 G4:3 A4:1 Bb4:2 G4:2 Eb4:4", 0.6)
    strings.line(4 * 16, "A4:1 D5:1 C5:1 A4:3 -:2 A4:1 D5:1 C5:1 Ab4:3 -:2 D5:1 F5:1 A5:1 G5:2 F5:1 D5:2 C5:2 C#5:2 D5:4", 0.64)
    strings.line(4 * 24, "D5:3 Bb4:1 F4:4 D5:2 C5:2 Bb4:4 C#5:3 A4:1 E4:4 A4:2 C#5:2 E5:4", 0.62)
    for bar, root in enumerate(MINI_ROOTS):
        base = pitch(root)
        if bar % 2 == 0:
            horn.note(bar * 4, 3.2, base + 12, 0.62).note(bar * 4 + 4, 1.8, base + 19 if root != "A1" else base + 19, 0.56)
        trem.chord(bar * 4, 3.9, [base + 24, base + (28 if root in ("F2", "Eb2", "Bb1", "A1") else 27) + (-1 if root == "F2" else 0)], 0.34)
        for step in (6, 7) if bar % 4 != 3 else (2, 3, 4, 5, 6, 7):
            drum.note(bar * 4 + step * 0.5, 0.3, 58 - step, 0.5)
    return p


# One ground for the three great bosses: the same eight chords and the same bass figure. Each of them
# has their own tempo, their own drum, and their own voice above it.
BOSS_GROUND = [("D2", [0, 3, 7]), ("D2", [0, 3, 7]), ("Bb1", [0, 4, 7]), ("C2", [0, 4, 7]), ("D2", [0, 3, 7]), ("F2", [0, 4, 7]), ("G1", [0, 3, 7]), ("A1", [0, 4, 7])]


def boss_ground(p: Piece, turns: int, bar_beats: float, figure: list, basses: list, pads: list) -> None:
    for bar in range(turns * 8):
        root, chord = BOSS_GROUND[bar % 8]
        base, at = pitch(root), bar * bar_beats
        for part in basses:
            for start, length, move, force in figure:
                part.note(at + start, length, base + (move if move != 99 else chord[1] + 12), force)
        for part, octave, force in pads:
            part.chord(at, bar_beats * 0.97, [base + octave + move for move in chord], force)


FOREMAN_FIGURE = [(0, 0.45, 0, 0.8), (0.5, 0.45, 0, 0.56), (1, 0.45, 12, 0.64), (1.75, 0.2, 0, 0.56), (2, 0.45, 0, 0.72), (2.5, 0.45, 7, 0.56), (3, 0.45, 99, 0.6), (3.5, 0.45, 7, 0.56)]


def boss_foreman_low() -> Piece:
    """He keeps the shift going: anvils on two and four, brass that never goes home."""
    p = Piece("boss_foreman_low", 116, 4 * 32, 91)
    low, brass, drum, iron = p.part(CONTRABASS, 0.76), p.part(TROMBONE, 0.44, -0.2), p.part(TAIKO, 0.8), p.part(DRUMS, 0.42, 0.25)
    boss_ground(p, 4, 4, FOREMAN_FIGURE, [low], [(brass, 12, 0.46)])
    for bar in range(32):
        for beat, force in ((0, 0.86), (1.5, 0.5), (2, 0.74), (3.5, 0.54)):
            drum.note(bar * 4 + beat, 0.4, 43, force)
        iron.note(bar * 4 + 1, 0.2, 56, 0.42).note(bar * 4 + 3, 0.2, 56, 0.5)
    return p


def boss_foreman_high() -> Piece:
    p = Piece("boss_foreman_high", 116, 4 * 32, 92)
    horn, strings, tom, deep = p.part(HORN, 0.62, 0.15), p.part(STRINGS, 0.48, -0.15), p.part(TOM, 0.5, -0.3), p.part(TROMBONE, 0.4, 0.3)
    horn.line(0, "A3:1 D4:1 C4:1 A3:1 -:1 G3:1 A3:2 Bb3:2 D4:2 C4:3 E4:1 D4:2 F4:2 C4:2 A3:2 Bb3:2 G3:2 A3:4", 0.7)
    horn.line(4 * 16, "D4:1 F4:1 E4:1 D4:1 -:1 C4:1 D4:2 F4:2 D4:2 E4:3 G4:1 F4:2 D4:2 C4:2 F4:2 D4:2 Bb3:2 C#4:4", 0.74)
    for turn in (1, 3):
        for bar in range(8):
            root, chord = BOSS_GROUND[bar]
            for step in range(8):
                strings.note((turn * 8 + bar) * 4 + step * 0.5, 0.4, pitch(root) + 24 + chord[(0, 1, 2, 1)[step % 4]], 0.62 if step % 4 == 0 else 0.46)
            deep.note((turn * 8 + bar) * 4, 3.6, pitch(root) + 12, 0.56)
    for bar in range(32):
        for step in ((3, 3.5) if bar % 4 != 3 else (1, 1.5, 2, 2.5, 3, 3.25, 3.5, 3.75)):
            tom.note(bar * 4 + step, 0.3, 58 - int(step * 3), 0.56)
    return p


ANTLER_FIGURE = [(0, 0.45, 0, 0.8), (0.5, 0.45, 7, 0.54), (1.0, 0.45, 12, 0.6), (1.5, 0.45, 0, 0.72), (2.0, 0.45, 7, 0.54), (2.5, 0.45, 99, 0.6)]


def boss_antler_low() -> Piece:
    """The same ground at a run, in six: skins, plucked strings and a hollow flute."""
    p = Piece("boss_antler_low", 108, 3 * 40, 93)
    low, pluck, drum, tom = p.part(CONTRABASS, 0.74), p.part(PIZZ, 0.6, -0.2), p.part(TAIKO, 0.8), p.part(TOM, 0.5, 0.3)
    boss_ground(p, 5, 3, ANTLER_FIGURE, [low], [])
    for bar in range(40):
        root, chord = BOSS_GROUND[bar % 8]
        for step in range(6):
            pluck.note(bar * 3 + step * 0.5, 0.3, pitch(root) + 24 + chord[(0, 2, 1, 2, 1, 2)[step]], 0.6 if step % 3 == 0 else 0.42)
        drum.note(bar * 3, 0.4, 43, 0.86).note(bar * 3 + 1.5, 0.4, 48, 0.68).note(bar * 3 + 2.5, 0.4, 50, 0.46)
        tom.note(bar * 3 + 1, 0.2, 60, 0.42).note(bar * 3 + 2, 0.2, 55, 0.46)
    return p


def boss_antler_high() -> Piece:
    p = Piece("boss_antler_high", 108, 3 * 40, 94)
    horn, flute, strings = p.part(HORN, 0.64, -0.1), p.part(SHAKUHACHI, 0.5, 0.3), p.part(TREMOLO, 0.42, -0.25)
    call = "A3:1 D4:1 C4:1 A3:3 F3:1 Bb3:1 D4:1 C4:3 A3:1 D4:1 F4:1 A4:2 F4:1 D4:1.5 Bb3:1.5 C#4:3"
    horn.line(0, call, 0.72)
    horn.line(3 * 16, call, 0.74)
    flute.line(3 * 8, "D5:1.5 F5:1.5 A5:3 Bb5:1.5 F5:1.5 G5:1.5 E5:1.5 F5:3 A5:1.5 C6:1.5 Bb5:1.5 G5:1.5 A5:3", 0.6)
    horn.line(3 * 24, "D3:3 A3:3 Bb3:3 G3:3 F3:3 A3:3 Bb3:1.5 D4:1.5 C#4:3", 0.68)
    flute.line(3 * 32, "D5:1.5 A5:1.5 F5:3 D5:1.5 Bb5:1.5 G5:3 F5:1.5 D5:1.5 C5:1.5 A5:1.5 G5:1.5 Bb5:1.5 A5:3", 0.6)
    for bar in range(40):
        root, chord = BOSS_GROUND[bar % 8]
        if bar >= 8 and bar // 8 != 3:
            strings.chord(bar * 3, 2.9, [pitch(root) + 24 + move for move in chord], 0.42)
    return p


CELEBRANT_FIGURE = [(0, 1.4, 0, 0.78), (1.5, 0.45, 0, 0.56), (2, 0.9, 12, 0.62), (3, 0.45, 7, 0.56), (3.5, 0.45, 99, 0.56)]


def boss_celebrant_low() -> Piece:
    """The same ground as a procession: organ, kettle drums, a bell on the first beat."""
    p = Piece("boss_celebrant_low", 92, 4 * 24, 95)
    low, organ, drum, bell = p.part(CONTRABASS, 0.72), p.part(ORGAN, 0.3), p.part(TIMPANI, 0.72), p.part(BELLS, 0.46, 0.3)
    boss_ground(p, 3, 4, CELEBRANT_FIGURE, [low], [(organ, 24, 0.44)])
    for bar in range(24):
        root = pitch(BOSS_GROUND[bar % 8][0])
        for beat, force in ((0, 0.8), (1.5, 0.5), (2, 0.6), (3, 0.5), (3.25, 0.4), (3.5, 0.56)):
            drum.note(bar * 4 + beat, 0.4, root + 12, force)
        if bar % 2 == 0:
            bell.note(bar * 4, 6, root + 24, 0.6)
    return p


def boss_celebrant_high() -> Piece:
    p = Piece("boss_celebrant_high", 92, 4 * 24, 96)
    choir, high, strings, snare = p.part(CHOIR, 0.62, -0.1), p.part(CHOIR, 0.42, 0.25), p.part(STRINGS, 0.44, 0.1), p.part(DRUMS, 0.36, 0.1)
    psalm = "D4:3 C4:1 A3:4 Bb3:3 D4:1 E4:4 F4:3 D4:1 C4:4 Bb3:3 G3:1 A3:4"
    choir.line(0, psalm, 0.7)
    choir.line(4 * 8, psalm, 0.7)
    high.line(4 * 8, "F4:4 D4:4 D4:4 G4:4 A4:4 A4:4 D4:4 C#4:4", 0.6)
    choir.line(4 * 16, "A3:1 D4:1 C4:1 A3:1 F3:4 F3:1 Bb3:1 D4:2 C4:4 A3:1 D4:1 F4:2 C4:4 G3:2 Bb3:2 C#4:4", 0.74)
    for bar in range(24):
        root, chord = BOSS_GROUND[bar % 8]
        for step in range(16):
            strings.note(bar * 4 + step * 0.25, 0.22, pitch(root) + 24 + chord[(0, 1, 2, 1)[step % 4]], 0.56 if step % 4 == 0 else 0.36)
        for beat in (1, 1.5, 3, 3.25, 3.5, 3.75):
            snare.note(bar * 4 + beat, 0.1, 38, 0.3)
    return p


# --- the breath: three phases -------------------------------------------------------------------------------

def breath_1() -> Piece:
    """All the old fights at once, breathing in and out. The theme runs backwards."""
    p = Piece("breath_1", 104, 4 * 28, 101)
    low, drum, organ, horn, trem, iron = p.part(CONTRABASS, 0.76), p.part(TAIKO, 0.8), p.part(ORGAN, 0.24), p.part(HORN, 0.56, -0.15), p.part(TREMOLO, 0.42, 0.2), p.part(DRUMS, 0.34, 0.3)
    roots = ["D2"] * 8 + ["Eb2"] * 4 + ["C2"] * 4 + ["Bb1"] * 4 + ["D2"] * 4 + ["A1"] * 4
    for bar, root in enumerate(roots):
        at, base = bar * 4, pitch(root)
        for step, move in enumerate((0, 0, 1, 0, 7, 0, 6, 5)):
            low.note(at + step * 0.5, 0.4, base + move, 0.76 if step % 4 == 0 else 0.56)
        for beat, force in ((0, 0.86), (0.5, 0.5), (2, 0.76), (2.5, 0.46), (3.5, 0.6)):
            drum.note(at + beat, 0.4, 42, force)
        iron.note(at + 1, 0.2, 56, 0.3).note(at + 3, 0.1, 38, 0.36)
        if bar % 2 == 0:
            swell = 0.3 + 0.1 * (bar % 4)
            organ.chord(at, 7.6, [base + 24, base + 31, base + 32], swell)
            trem.chord(at + 4, 3.8, [base + 24, base + 30], 0.42)
    # A G - C D A: the call, from its end to its beginning.
    horn.line(4 * 2, "E3:3 A3:1 G3:1 F3:1 G3:1 A3:1 C4:1 D4:1 A3:4", 0.68)
    horn.line(4 * 10, "Eb3:3 Bb3:1 G3:1 F3:1 G3:2 C4:2 Db4:2 G3:4", 0.68)
    horn.line(4 * 18, "D3:3 E3:1 F3:0.5 G3:1.5 F3:2 A3:2 C4:1 D4:1 A3:4", 0.7)
    return p


def breath_2() -> Piece:
    """It eats names: holes in the bar, one voice after another missing."""
    p = Piece("breath_2", 104, 4 * 28, 102)
    low, drum, glass, choir, piano = p.part(CONTRABASS, 0.72), p.part(TAIKO, 0.8), p.part(GLASS, 0.34, -0.3), p.part(CHOIR, 0.5, 0.1), p.part(PIANO, 0.6)
    roots = ["D2"] * 4 + ["Db2"] * 4 + ["C2"] * 4 + ["B1"] * 4 + ["Bb1"] * 4 + ["A1"] * 8
    for bar, root in enumerate(roots):
        at, base = bar * 4, pitch(root)
        kept = [0, 1, 2, 3, 4, 5, 6, 7]
        if bar % 4 == 1:
            kept = [0, 1, 2, 3]
        elif bar % 4 == 3:
            kept = [0, 3]
        for step in kept:
            low.note(at + step * 0.5, 0.4, base + (0, 12, 0, 7, 0, 12, 6, 7)[step], 0.72 if step % 4 == 0 else 0.54)
        drum.note(at, 0.4, 41, 0.86).note(at + 0.35, 0.4, 38, 0.56)
        if bar % 4 in (0, 2):
            drum.note(at + 2, 0.4, 41, 0.76).note(at + 2.35, 0.4, 38, 0.5).note(at + 3, 0.3, 48, 0.5)
        if bar % 2 == 0:
            piano.note(at, 2.0, base, 0.7).note(at, 2.0, base + 12, 0.6)
            glass.chord(at + 2, 5.0, [base + 36, base + 42], 0.36)
    for bar, text in ((1, "A3:1 D4:1 C4:2"), (5, "Ab3:1 Db4:1 -:2"), (9, "G3:1 -:3"), (13, "-:1 D4:1 C4:2"), (17, "F3:1 Bb3:1 -:2"), (21, "A3:1 D4:1 C4:1 A3:1 G3:4"), (25, "E3:4 C#4:4")):
        choir.line(bar * 4, text, 0.68)
    return p


def breath_3() -> Piece:
    """The names are called. The song comes back a line at a time, each on another voice: lines 1, 2
    and 3, all of them, over and over, and never line 4: that one waits on the stairs."""
    p = Piece("breath_3", 72, 3 * 36, 103)
    box, harp, cello, reed, strings, low = p.part(MUSIC_BOX, 0.5, 0.3), p.part(HARP, 0.66, -0.25), p.part(CELLO, 0.6, 0.1), p.part(CLARINET, 0.46, -0.1), p.part(SLOW_STRINGS, 0.4), p.part(CONTRABASS, 0.46)
    low.note(0, 11.0, "D2", 0.36)
    box.line(3 * 2, "A4:1 D5:1 C5:1 A4:2 G4:1", 0.42, 12)
    bar = 6
    for number, (line, voice, shift) in enumerate(((1, reed, 0), (2, cello, -12), (1, reed, 0), (3, cello, 0), (2, cello, -12), (3, reed, 0))):
        voice.line(bar * 3, LINES[line], 0.52 + 0.03 * number, shift)
        for index, chord in enumerate(CHORDS[line]):
            pick(harp, (bar + index) * 3, chord, 0.34 + 0.03 * number)
            if number >= 2:
                strings.chord((bar + index) * 3, 3.0, chord, 0.34 + 0.04 * number)
                low.note((bar + index) * 3, 2.8, pitch(chord[0]) - 12, 0.36)
        bar += 4 if number != 1 else 5
    harp.chord(31 * 3, 5.0, ["C3", "G3", "E4"], 0.4, 0.12)
    box.line(3 * 33, "A4:1 D5:1 C5:1 A4:4", 0.34, 12)
    return p


# --- the end ------------------------------------------------------------------------------------------------

def ending_table() -> Piece:
    """The two of them at the table: five notes in three quarters of a minute."""
    p = Piece("ending_table", 60, 48, 111)
    piano, glass = p.part(PIANO, 0.5), p.part(GLASS, 0.22, 0.2)
    piano.note(6, 4, "A3", 0.3).note(8, 5, "D4", 0.32).note(22, 5, "C4", 0.28).note(36, 4, "A3", 0.28).note(39, 5, "G3", 0.26)
    glass.chord(14, 9, ["D5", "A5"], 0.2)
    return p


def ending_stairs() -> Piece:
    """The whole song, once. One guitar, then everybody who came home, then line 4 and the rest in F."""
    p = Piece("ending_stairs", 84, 3 * 38, 112)
    guitar, fiddle, cello, box, strings, low = p.part(GUITAR, 0.84, -0.2), p.part(VIOLIN, 0.5, 0.2), p.part(CELLO, 0.62, 0.1), p.part(ACCORDION, 0.34, -0.3), p.part(STRINGS, 0.44), p.part(CONTRABASS, 0.6)
    flute, drum, horn, bell = p.part(FLUTE, 0.44, 0.35), p.part(TIMPANI, 0.4), p.part(HORN, 0.4, -0.15), p.part(VIBES, 0.3, 0.3)
    bar = 1
    guitar.chord(0, 2.8, ["D3", "A3", "D4", "F4"], 0.44, 0.1)
    for turn in range(2):
        for line in (1, 2, 3, 4):
            at = bar * 3
            full = turn == 1
            guitar.line(at, LINES[line], 0.7 if not full else 0.4) if not full and line in (1, 2) else None
            if not full and line in (3, 4):
                cello.line(at, LINES[line] if line == 3 else "A4:1 D5:1 E5:1 F5:2 E5:1 D5:1 C5:1 G4:1 A4:6", 0.62, -12)
            if full:
                fiddle.line(at, LINES[line], 0.74)
                cello.line(at, LINES[line], 0.6, -12)
                if line >= 3:
                    flute.line(at, LINES[line], 0.6, 12)
                    horn.line(at, {3: "C4:3 F4:3 D4:3 F4:3", 4: "F4:3 F4:3 E4:3 F4:6"}[line], 0.56)
            for index, chord in enumerate(CHORDS[line]):
                pick(guitar, (bar + index) * 3, chord, 0.4 if not full else 0.5)
                low.note((bar + index) * 3, 2.7, pitch(chord[0]) - (12 if pitch(chord[0]) > 45 else 0), 0.4 if not full else 0.6)
                if full or line >= 3:
                    strings.chord((bar + index) * 3, 3.0, chord, 0.4 if not full else 0.56)
                if full:
                    box.chord((bar + index) * 3, 2.8, chord[1:], 0.44)
            if full and line in (1, 3, 4):
                drum.note(at, 1.5, "D3" if line != 3 else "F3", 0.5)
            bar += 4 if line != 4 else 5
    # Amen: B flat, F, and the call once more, very small, at home now.
    for part, force in ((strings, 0.4), (guitar, 0.42)):
        part.chord(35 * 3 - 0.0, 3.0, ["Bb2", "F3", "D4"], force)
        part.chord(36 * 3, 6.0, ["F2", "C3", "A3", "F4"], force, 0.12 if part is guitar else 0.0)
    bell.line(35 * 3, "F4:1 Bb4:1 A4:1 F4:6", 0.44, 12)
    return p


def ending_epilogue() -> Piece:
    """The mornings after: the tavern's second strain, light, at ease. No theme: it has been sung."""
    p = Piece("ending_epilogue", 88, 3 * 36, 113)
    guitar, box, wood, pad = p.part(GUITAR, 0.82, -0.2), p.part(VIBES, 0.4, 0.3), p.part(CLARINET, 0.42, 0.1), p.part(SLOW_STRINGS, 0.3)
    chords = [["F3", "C4", "A4"], ["C3", "G3", "E4"], ["D3", "A3", "F4"], ["Bb2", "F3", "D4"], ["F3", "C4", "A4"], ["G3", "Bb3", "D4"], ["C3", "G3", "E4"], ["F2", "C3", "A3"]]
    tune = "C5:1 A4:1 F4:1 G4:2 E4:1 F4:1 A4:1 D5:1 D5:2 Bb4:1 A4:1.5 Bb4:0.5 C5:1 Bb4:1 G4:1 D4:1 E4:1 F4:1 G4:1 F4:3"
    bar = 0
    for turn in range(4):
        for index, chord in enumerate(chords):
            pick(guitar, (bar + index) * 3, chord, 0.44)
            if turn in (1, 3):
                pad.chord((bar + index) * 3, 3.0, chord, 0.34)
        if turn == 0:
            guitar.line(bar * 3, tune, 0.62)
        elif turn == 1:
            wood.line(bar * 3, tune, 0.54)
        elif turn == 2:
            box.line(bar * 3, "A4:3 G4:3 A4:3 F4:3 C5:3 D5:3 E5:3 C5:3", 0.44)
        else:
            wood.line(bar * 3, tune, 0.5)
            box.line(bar * 3, "A4:3 G4:3 A4:3 F4:3 C5:3 D5:3 E5:3 C5:3", 0.34)
        bar += 8 if turn != 1 else 10
        if turn == 1:
            pick(guitar, (bar - 2) * 3, ["Bb2", "F3", "D4"], 0.4)
            pick(guitar, (bar - 1) * 3, ["C3", "G3", "E4"], 0.4)
    guitar.chord(34 * 3, 5.6, ["F2", "C3", "A3", "C4"], 0.4, 0.12)
    return p


def credits() -> Piece:
    """The names on the wall: the tavern waltz, everybody in, slower than in the morning."""
    p = Piece("credits", 96, 3 * 24, 114)
    guitar, bass, fiddle, box, wood = p.part(GUITAR, 0.8, -0.25), p.part(BASS, 0.66), p.part(FIDDLE, 0.46, 0.25), p.part(ACCORDION, 0.4, -0.1), p.part(RECORDER, 0.4, 0.35)
    chords = [["F3", "A3", "C4"], ["C3", "G3", "E4"], ["D3", "A3", "F4"], ["Bb2", "F3", "D4"], ["F3", "A3", "C4"], ["G3", "Bb3", "D4"], ["C3", "G3", "E4"], ["F3", "A3", "C4"]]
    tune = "C5:1 A4:1 F4:1 G4:2 E4:1 F4:1 A4:1 D5:1 D5:2 Bb4:1 A4:1.5 Bb4:0.5 C5:1 Bb4:1 G4:1 D4:1 E4:1 F4:1 G4:1 F4:3"
    for turn in range(3):
        for index, chord in enumerate(chords):
            waltz(guitar, (turn * 8 + index) * 3, chord, 0.6)
            bass.note((turn * 8 + index) * 3, 1.6, pitch(chord[0]) - 12, 0.6)
        (box, fiddle, fiddle)[turn].line(turn * 24, tune, 0.64)
        if turn:
            wood.line(turn * 24, "A4:3 G4:3 A4:3 F4:3 A4:3 G4:3 G4:3 A4:3", 0.42, 12)
        if turn == 2:
            box.line(turn * 24, tune, 0.44, -12)
    return p


# name: (piece, loudness in LUFS, room seconds, room share, darkness of the room in Hz, top in Hz, loops, story)
# The inn is dry and wooden, the hollow places are wide and lose their top. Fight layers are as loud as
# they are because they lie on top of the calm one.
WARM, STONE, WOOD_ROOM, HALL = (1.1, 0.22, 3200, 12000), (3.4, 0.5, 1700, 8500), (2.4, 0.42, 2300, 9500), (4.4, 0.55, 2100, 9000)
DRY = (1.6, 0.26, 2400, 11000)
SCORE = {
    menu: (-20.0, WARM, True, False), tavern_day: (-20.5, WARM, True, False), tavern_night: (-22.5, WARM, True, False),
    mine_calm: (-25.0, STONE, True, False), mine_fight: (-19.5, DRY, True, False),
    mini_boss_low: (-19.5, DRY, True, False), mini_boss_high: (-20.0, DRY, True, False),
    forest_calm: (-25.0, WOOD_ROOM, True, True), forest_fight: (-19.5, DRY, True, True),
    ruins_calm: (-25.0, HALL, True, True), ruins_fight: (-19.5, WOOD_ROOM, True, True),
    cellar_calm: (-26.0, STONE, True, True), cellar_fight: (-20.0, DRY, True, True),
    boss_foreman_low: (-19.0, DRY, True, True), boss_foreman_high: (-19.5, DRY, True, True),
    boss_antler_low: (-19.0, DRY, True, True), boss_antler_high: (-19.5, WOOD_ROOM, True, True),
    boss_celebrant_low: (-19.0, WOOD_ROOM, True, True), boss_celebrant_high: (-19.5, HALL, True, True),
    breath_1: (-18.5, WOOD_ROOM, True, True), breath_2: (-19.0, HALL, True, True), breath_3: (-20.0, WARM, True, True),
    ending_table: (-30.0, HALL, True, True), ending_stairs: (-17.5, WARM, False, True), ending_epilogue: (-21.0, WARM, True, True), credits: (-20.0, WARM, True, True),
}


def out_path(name: str, story: bool) -> Path:
    """Music heard after the demo lies in its own folder, which the demo build leaves out."""
    return OUT / ("story" if story else "") / f"mus_{name}.ogg"


def render(make) -> str:
    level, (seconds, wet, dark, top), loop, story = SCORE[make]
    piece = make()
    data = tone_shape(room(play(piece, loop), seconds, wet, dark, loop), 32.0, top)
    if not loop:
        fade = int(RATE * 3.0)
        data = data[:int((piece.seconds() + 5.0) * RATE)]
        data[-fade:] *= np.linspace(1.0, 0.0, fade)[:, None] ** 2
    data *= 10 ** ((level - loudness(data)) / 20)
    data = limit(data, 10 ** (-3.0 / 20))
    path = out_path(piece.name, story)
    save_ogg(data, path)
    seam = np.abs(data[0] - data[-1]).max() if loop else 0.0
    step = np.percentile(np.abs(np.diff(data[:, 0])), 99.9)
    return f"{piece.name:20s} {len(data) / RATE:6.1f} s  {loudness(data):6.1f} LUFS  peak {20 * np.log10(np.abs(data).max()):5.1f} dB  seam {seam:.4f} (usual step {step:.4f})  {path.stat().st_size // 1024} KB"


if __name__ == "__main__":
    words = sys.argv[1:]
    chosen = [make for make in SCORE if not words or any(word in make.__name__ for word in words)]
    with ThreadPoolExecutor(3) as pool:
        for line in pool.map(render, chosen):
            print(line, flush=True)
