#!/usr/bin/env python3
"""D2 (ECONOMY_V2.md section 3): resources per day out of bot logs.

usage: python3 tools/economy_table.py <bot_runs folder or .jsonl files...>
For every resource: earned / spent / left per day (median of the games), and the largest stock seen
as a multiple of the next hearth price. Then trips per hearth level."""
import collections
import glob
import json
import os
import statistics
import sys


def main():
    files = []
    for a in sys.argv[1:]:
        files += sorted(glob.glob(os.path.join(a, "*.jsonl"))) if os.path.isdir(a) else [a]
    days, ratio, trips, gold_only = collections.defaultdict(list), collections.defaultdict(list), collections.defaultdict(list), 0
    for path in files:
        with open(path, encoding="utf-8") as f:
            for line in f:
                if not line.endswith("}\n"):
                    continue  # the game is still writing this line
                e = json.loads(line)
                if e["ev"] == "ledger":
                    for item in set(e["in"]) | set(e["out"]) | set(e["stock"]):
                        days[(item, e["closed"])].append((e["in"].get(item, 0), e["out"].get(item, 0), e["stock"].get(item, 0)))
                    for item, price in e["next"].items():
                        if price > 0:
                            ratio[(item, e["hearth"])].append(e["stock"].get(item, 0) / price)
                    lacks = [i for i, p in e["next"].items() if e["stock"].get(i, 0) < p]
                    gold_only += lacks == ["gold"]
                elif e["ev"] == "hearth":
                    trips[e["level"]].append(e.get("trips", 0))
    items = sorted({i for i, _ in days}, key=lambda i: -sum(sum(v[0] for v in days[k]) for k in days if k[0] == i))
    last = max((d for _, d in days), default=0)
    print("| Loại | " + " | ".join(f"N{d}" for d in range(1, last + 1)) + " |\n|---" * 1 + "|---" * last + "|")
    for item in items:
        row = []
        for d in range(1, last + 1):
            v = days.get((item, d))
            row.append("" if not v else "+%d −%d =%d" % tuple(round(statistics.median(c)) for c in zip(*v)))
        print(f"| {item} | " + " | ".join(row) + " |")
    print("\nTồn kho mỗi sáng / giá lửa kế tiếp (trung vị, lớn nhất):")
    for (item, level), v in sorted(ratio.items()):
        print(f"  {item} ở lửa {level}: {statistics.median(v):.1f}, {max(v):.1f}")
    print("\nChuyến về an toàn cho mỗi cấp lửa (trung vị, lớn nhất):")
    for level, v in sorted(trips.items()):
        print(f"  cấp {level}: {statistics.median(v):.0f}, {max(v)}  ({len(v)} ván)")
    print(f"\nSố sáng chỉ thiếu vàng: {gold_only}")


if __name__ == "__main__":
    main()
