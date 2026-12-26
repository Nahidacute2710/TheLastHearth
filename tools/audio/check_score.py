#!/usr/bin/env python3
"""D5: reads the score for mistakes an ear would hear at once, without playing it.

    python3 tools/audio/check_score.py [word]

Prints semitone clashes that are held (two notes a half step or a major seventh/ninth apart for at
least 0.75 s, both clearly played), and lines that end off the bar.
"""
import sys
from collections import Counter

import compose
from score import DRUMS, TAIKO, TIMPANI, TOM, Part

NOTE = ["C", "C#", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"]
# The hollow places are meant to rub: only the warm pieces have to be clean.
WARM = {"menu", "tavern_day", "tavern_night", "breath_3", "ending_table", "ending_stairs", "ending_epilogue", "credits"}


def main() -> int:
    ends: list[tuple[float, float]] = []
    line = Part.line

    def spying(self, at, text, *args, **kwargs):
        end = line(self, at, text, *args, **kwargs)
        ends.append((at, end))
        return end

    Part.line = spying
    bad = 0
    for make in compose.SCORE:
        if len(sys.argv) > 1 and sys.argv[1] not in make.__name__:
            continue
        ends.clear()
        piece = make()
        bar = 3 if piece.name in WARM or "forest" in piece.name or "cellar" in piece.name or "antler" in piece.name else 4
        off = [f"{at:g}->{end:g}" for at, end in ends if abs(end / bar - round(end / bar)) > 0.01]
        notes = [(a, a + n, t, f, i) for i, part in enumerate(piece.parts) if part.program not in (DRUMS, TAIKO, TOM, TIMPANI) for a, n, t, f in part.notes if f > 0.1]
        clashes: Counter = Counter()
        for i, one in enumerate(notes):
            for two in notes[i + 1:]:
                held = (min(one[1], two[1]) - max(one[0], two[0])) * 60 / piece.tempo
                if held >= 0.75 and abs(one[2] - two[2]) % 12 in (1, 11) and abs(one[2] - two[2]) < 26:
                    clashes[f"bar {int(max(one[0], two[0]) // bar)}: {NOTE[one[2] % 12]}{one[2] // 12 - 1}/{NOTE[two[2] % 12]}{two[2] // 12 - 1}"] += 1
        over = max(n[1] for n in notes) - piece.beats
        print(f"{piece.name:20s} clashes {sum(clashes.values()):3d} {'(warm!)' if piece.name in WARM and clashes else ''}  off the bar {off}  past the end {over:.1f} beats")
        if piece.name in WARM:
            bad += len(clashes)
            for text in clashes:
                print("      ", text)
        elif sum(clashes.values()) > 0:
            print("      ", list(clashes)[:8])
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
