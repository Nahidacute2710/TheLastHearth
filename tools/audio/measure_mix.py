#!/usr/bin/env python3
"""D5: numbers for a recorded bot run (tests/bot/mix_recorder.gd).

    python3 tools/audio/measure_mix.py /tmp/mix/overseer [more...]

Loudness of the whole and of each bus, true clipping, and for every attack warning: how far it stands
above everything else (blows, music, ambience) in its own band, 700-3200 Hz, while it sounds.
"""
import sys
import wave

import numpy as np

from score import RATE, loudness


def read(path: str) -> np.ndarray:
    with wave.open(path) as reader:
        assert reader.getframerate() in (44100, 48000), reader.getframerate()
        return np.frombuffer(reader.readframes(reader.getnframes()), dtype=np.int16).reshape(-1, reader.getnchannels()).astype(np.float32) / 32768.0


def band_power(data: np.ndarray, low: float, high: float, hop: int) -> np.ndarray:
    mono = data.mean(axis=1)
    f = np.fft.rfftfreq(len(mono), 1.0 / RATE)
    kept = np.fft.irfft(np.fft.rfft(mono) * ((f > low) & (f < high)), len(mono)) ** 2
    return kept[:len(kept) // hop * hop].reshape(-1, hop).mean(axis=1)


def main() -> None:
    for name in sys.argv[1:]:
        whole = read(f"{name}_master.wav")
        parts = {bus: read(f"{name}_{bus}.wav") for bus in ("music", "blows", "warning", "ambience")}
        size = min(len(whole), *(len(p) for p in parts.values()))
        peak = 20 * np.log10(max(np.abs(whole).max(), 1e-6))
        flat = int((np.abs(whole) >= 0.999).sum())
        print(f"{name.split('/')[-1]}: {len(whole) / RATE:.0f} s, whole {loudness(whole):.1f} LUFS, peak {peak:.1f} dBFS, clipped samples {flat}; " + ", ".join(f"{bus} {loudness(p):.1f}" for bus, p in parts.items()))
        hop = RATE // 20
        warn = band_power(parts["warning"][:size], 700, 3200, hop)
        rest = sum(band_power(parts[bus][:size], 700, 3200, hop) for bus in ("music", "blows", "ambience"))
        on = warn > 1e-6
        starts = [i for i in range(1, len(on)) if on[i] and not on[i - 1]]
        gains = []
        for start in starts:
            end = start
            while end < len(on) and on[end]:
                end += 1
            gains.append(10 * np.log10(warn[start:end].max() / max(rest[start:end].mean(), 1e-9)))
        if gains:
            print(f"    warnings {len(gains)}: above the rest by median {np.median(gains):.1f} dB, worst tenth {np.percentile(gains, 10):.1f} dB, {sum(g < 0 for g in gains)} below it")


if __name__ == "__main__":
    main()
