"""D5: the small music engine behind tools/audio/compose.py.

A Piece is a list of instrument parts (notes in beats). It is written as a MIDI file, played by
FluidSynth with the FluidR3 GM sound font (MIT licence, see docs/AUDIO_CREDITS.md), given a room
(circular convolution, so the tail of the end already lies under the start) and saved as OGG.
What rings past the end of a looping piece is laid under its start: the seam is inside held notes.
"""
from __future__ import annotations

import os
import random
import struct
import subprocess
import tempfile
import wave
from pathlib import Path

import numpy as np

RATE = 44100
SOUND_FONT = os.environ.get("SOUND_FONT", "/usr/share/sounds/sf2/FluidR3_GM.sf2")
TICKS = 480

# General MIDI programs used by the score.
PIANO, MUSIC_BOX, VIBES, MARIMBA, BELLS, DULCIMER = 0, 10, 11, 12, 14, 15
ORGAN, REED_ORGAN, ACCORDION, GUITAR = 19, 20, 21, 24
BASS, VIOLIN, VIOLA, CELLO, CONTRABASS, TREMOLO, PIZZ, HARP, TIMPANI = 32, 40, 41, 42, 43, 44, 45, 46, 47
STRINGS, SLOW_STRINGS, CHOIR, TROMBONE, HORN = 48, 49, 52, 57, 60
OBOE, BASSOON, CLARINET, FLUTE, RECORDER, SHAKUHACHI = 68, 70, 71, 73, 74, 77
GLASS, HALO, FIDDLE, STEEL, TAIKO, TOM = 92, 94, 110, 114, 116, 117
DRUMS = -1  # the drum channel

NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def pitch(name: str) -> int:
    """'Bb3' -> 58."""
    semitone = NAMES[name[0]]
    rest = name[1:]
    while rest[0] in "#b":
        semitone += 1 if rest[0] == "#" else -1
        rest = rest[1:]
    return semitone + 12 * (int(rest) + 1)


class Part:
    def __init__(self, program: int, volume: float = 0.8, pan: float = 0.0) -> None:
        self.program = program
        self.volume = volume
        self.pan = pan
        self.notes: list[tuple[float, float, int, float]] = []

    def note(self, at: float, length: float, tone: int | str, force: float = 0.7) -> "Part":
        self.notes.append((at, length, pitch(tone) if isinstance(tone, str) else tone, force))
        return self

    def chord(self, at: float, length: float, tones: list, force: float = 0.6, roll: float = 0.0) -> "Part":
        for index, tone in enumerate(tones):
            self.note(at + index * roll, length - index * roll, tone, force)
        return self

    def line(self, at: float, text: str, force: float = 0.7, shift: int = 0, legato: float = 0.97) -> float:
        """'A4:1 D5:1 -:2' (dash = rest). Returns the beat after the line."""
        for word in text.split():
            tone, length = word.split(":")
            beats = float(length)
            if tone != "-":
                self.note(at, beats * legato, pitch(tone) + shift, force)
            at += beats
        return at


class Piece:
    def __init__(self, name: str, tempo: float, beats: float, seed: int = 1) -> None:
        self.name = name
        self.tempo = tempo
        self.beats = beats
        self.parts: list[Part] = []
        self.random = random.Random(seed)

    def part(self, program: int, volume: float = 0.8, pan: float = 0.0) -> Part:
        self.parts.append(Part(program, volume, pan))
        return self.parts[-1]

    def seconds(self) -> float:
        return self.beats * 60.0 / self.tempo


def _varlen(value: int) -> bytes:
    out = [value & 0x7F]
    value >>= 7
    while value:
        out.append((value & 0x7F) | 0x80)
        value >>= 7
    return bytes(reversed(out))


def _midi(piece: Piece, passes: int) -> bytes:
    events: list[tuple[int, int, bytes]] = [(0, 0, b"\xff\x51\x03" + int(60e6 / piece.tempo).to_bytes(3, "big"))]
    channels = [c for c in range(16) if c != 9]
    for index, part in enumerate(piece.parts):
        channel = 9 if part.program == DRUMS else channels.pop(0)
        if part.program != DRUMS:
            events.append((0, 1, bytes([0xC0 | channel, part.program])))
        for control, value in ((7, int(part.volume * 127)), (10, int(64 + part.pan * 60)), (91, 0), (93, 0)):
            events.append((0, 1, bytes([0xB0 | channel, control, min(value, 127)])))
        # A player is never exactly on the beat, but does the same thing every time round.
        played = [(at + piece.random.gauss(0.0, 0.006) * piece.tempo / 60.0, length, tone, force * piece.random.uniform(0.92, 1.06)) for at, length, tone, force in part.notes]
        for turn in range(passes):
            for at, length, tone, force in played:
                start = max(int((at + turn * piece.beats) * TICKS), 0)
                end = max(start + int(length * TICKS), start + 20)
                events.append((start, 3, bytes([0x90 | channel, tone, max(1, min(127, int(force * 127)))])))
                events.append((end, 2, bytes([0x80 | channel, tone, 0])))
    events.sort(key=lambda e: (e[0], e[1]))
    track, now = b"", 0
    for at, _order, data in events:
        track += _varlen(at - now) + data
        now = at
    track += _varlen(TICKS * 8) + b"\xff\x2f\x00"
    return b"MThd" + struct.pack(">IHHH", 6, 0, 1, TICKS) + b"MTrk" + struct.pack(">I", len(track)) + track


def _perform(piece: Piece, part: Part) -> np.ndarray:
    """One instrument on its own, once through, with 6 s for its last note to die away."""
    solo = Piece(piece.name, piece.tempo, piece.beats, len(part.notes) * 131 + part.program)
    solo.parts = [part]
    with tempfile.TemporaryDirectory() as folder:
        midi, sound = Path(folder) / "a.mid", Path(folder) / "a.wav"
        midi.write_bytes(_midi(solo, 1))
        subprocess.run(["fluidsynth", "-ni", "-q", "-g", "0.6", "-R", "0", "-C", "0", "-r", str(RATE), "-O", "s16", "-T", "wav", "-F", str(sound), SOUND_FONT, str(midi)], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        with wave.open(str(sound)) as reader:
            data = np.frombuffer(reader.readframes(reader.getnframes()), dtype=np.int16).reshape(-1, 2).astype(np.float32) / 32768.0
    size = int(round(piece.seconds() * RATE)) + 6 * RATE
    return np.pad(data, ((0, max(0, size - len(data))), (0, 0)))[:size]


def play(piece: Piece, loop: bool) -> np.ndarray:
    """Stereo float array: exactly one turn for a loop (what rings past the end lies under the
    start), everything plus its tail otherwise.
    The sound font's instruments differ by 30 dB, so each part is first brought to the same loudness
    and then to its place in the picture: Part.volume 0.8 is the front, 0.4 lies 8 dB behind it."""
    length = int(round(piece.seconds() * RATE))
    mix = np.zeros((length + 6 * RATE, 2), dtype=np.float32)
    for part in piece.parts:
        sound = _perform(piece, part)
        goal = -20.0 + 26.0 * np.log10(part.volume / 0.8)
        mix += sound * 10 ** ((goal - loudness(sound)) / 20)
    if not loop:
        return mix[:length + 4 * RATE]
    whole = mix[:length].copy()
    whole[:6 * RATE] += mix[length:]
    return whole


def room(data: np.ndarray, seconds: float, wet: float, dark: float, loop: bool, seed: int = 5) -> np.ndarray:
    """A made-up room: decaying noise that loses its top as it fades. Circular for a loop."""
    count = int(seconds * RATE)
    source = np.random.default_rng(seed)
    time = np.arange(count) / RATE
    size = len(data) if loop else len(data) + count
    out = np.empty((size, 2), dtype=np.float32)
    for side in range(2):
        noise = source.standard_normal(count)
        spectrum = np.fft.rfft(noise)
        band = np.fft.rfftfreq(count, 1.0 / RATE)
        spectrum *= 1.0 / (1.0 + (band / dark) ** 2) * (band / (band + 160.0))
        tail = np.fft.irfft(spectrum, count) * np.exp(-6.2 * time / seconds) * np.minimum(time / 0.018, 1.0)
        tail /= np.sqrt(np.sum(tail ** 2))
        dry = np.pad(data[:, side], (0, size - len(data)))
        kernel = np.zeros(size)
        kernel[:min(count, size)] = tail[:size]
        out[:, side] = dry * (1.0 - wet * 0.35) + wet * np.fft.irfft(np.fft.rfft(dry) * np.fft.rfft(kernel), size)
    return out


def tone_shape(data: np.ndarray, low_cut: float = 32.0, high_cut: float = 15000.0) -> np.ndarray:
    band = np.fft.rfftfreq(len(data), 1.0 / RATE)
    shape = (band / low_cut) ** 2 / (1.0 + (band / low_cut) ** 2) / (1.0 + (band / high_cut) ** 4)
    return np.stack([np.fft.irfft(np.fft.rfft(data[:, s]) * shape, len(data)) for s in range(2)], axis=1).astype(np.float32)


def loudness(data: np.ndarray) -> float:
    """Integrated loudness (LUFS, ITU-R BS.1770 gating) of a stereo float array."""
    band = np.fft.rfftfreq(len(data), 1.0 / RATE)
    s = 2j * np.pi * np.maximum(band, 1e-3)
    high = s ** 2 / (s ** 2 + 2 * np.pi * 38.0 * 2.0 * s + (2 * np.pi * 38.0) ** 2)
    shelf = 10 ** (4.0 / 20 * (band ** 2 / (band ** 2 + 1500.0 ** 2)))
    power = np.zeros(len(data))
    for side in range(data.shape[1]):
        power += np.fft.irfft(np.fft.rfft(data[:, side]) * high * shelf, len(data)) ** 2
    block, hop = int(0.4 * RATE), int(0.1 * RATE)
    total = np.concatenate([[0.0], np.cumsum(power)])
    starts = np.arange(0, max(len(data) - block, 1), hop)
    means = (total[np.minimum(starts + block, len(data))] - total[starts]) / block
    level = -0.691 + 10 * np.log10(np.maximum(means, 1e-12))
    kept = means[level > -70.0]
    if len(kept) == 0:
        return -70.0
    gate = -0.691 + 10 * np.log10(kept.mean()) - 10.0
    kept = means[level > max(gate, -70.0)]
    return float(-0.691 + 10 * np.log10(kept.mean()))


def limit(data: np.ndarray, ceiling: float) -> np.ndarray:
    """Turns single peaks down for a moment (look-ahead, 5 ms) instead of clipping them."""
    peak = np.abs(data).max(axis=1)
    need = np.minimum(1.0, ceiling / np.maximum(peak, 1e-9))
    if need.min() >= 1.0:
        return data
    width = int(0.005 * RATE)
    for step in (1, 2, 4, 8, 16, 32, 64, 128, width - 127):
        need = np.minimum(need, np.minimum(np.roll(need, step), np.roll(need, -step)))
    kernel = np.hanning(2 * width + 1)
    kernel /= kernel.sum()
    padded = np.concatenate([need[-width:], need, need[:width]])
    smooth = np.convolve(padded, kernel, mode="valid")
    return data * smooth[:, None]


def save_ogg(data: np.ndarray, path: Path, quality: float = 4.0) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    raw = (np.clip(data, -1.0, 1.0) * 32767.0).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(RATE), "-ac", str(data.shape[1]), "-i", "-", "-c:a", "libvorbis", "-q:a", str(quality), "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", "-serial_offset", "7", str(path)], input=raw, check=True)
