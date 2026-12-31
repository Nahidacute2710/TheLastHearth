#!/usr/bin/env python3
"""D7: does a long game grow? Reads the "memory" lines a bot game writes on every arrival at the inn
(tests/bot/bot_monitor.gd) and compares the second quarter of the game with the last one.
usage: memory_trend.py GAME.jsonl [...]"""
import json
import sys

KEYS = ("mb", "objects", "nodes", "resources", "orphans")


def middle(rows, key):
    values = sorted(row[key] for row in rows)
    return values[len(values) // 2]


for path in sys.argv[1:]:
    rows = [json.loads(line) for line in open(path, encoding="utf-8") if '"memory"' in line]
    if len(rows) < 8:
        print(f"{path}: only {len(rows)} measurements")
        continue
    quarter = len(rows) // 4
    early, late = rows[quarter:quarter * 2], rows[-quarter:]
    print(f"{path}: {len(rows)} measurements over {rows[-1]['t'] / 3600:.1f} hours of play")
    for key in KEYS:
        print(f"  {key:9} first {rows[0][key]:>9} | 2nd quarter {middle(early, key):>9} | last quarter {middle(late, key):>9} | highest {max(r[key] for r in rows):>9}")
