#!/usr/bin/env python3
"""D7: lays out every animation of a character on one sheet and measures it, to judge and compare.

    python3 -B tools/pixel_art/animation_audit.py OUT_DIR [--assets DIR] [name part...]
    python3 -B tools/pixel_art/animation_audit.py --table BEFORE.csv AFTER.csv OUT.md    (scores 1-5)

Per character: OUT_DIR/<name>.png (a row per animation, front and side view) and one line per
animation in OUT_DIR/audit.csv:
  reach   how far the outline of the most different frame is from standing, % of the figure (pose strength)
  steps   average change from frame to frame, % (0 = a frozen picture)
  small   the same as `reach` after shrinking the figure to a third (does it still read?)
  slide   walks only: the lowest feet pixels stay this many px off where a planted foot would be
"""
import csv
import glob
import os
import re
import sys

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def load(tres, assets):
    text = open(tres, encoding="utf-8").read()
    sheets = {}
    for path, key in re.findall(r'path="res://assets/([^"]+)" id="([^"]+)"', text):
        sheets[key] = Image.open(os.path.join(assets, path)).convert("RGBA")
    atlas = {}
    for key, body in re.findall(r'\[sub_resource type="AtlasTexture" id="([^"]+)"\]\n(.*?)(?=\n\[|\Z)', text, re.S):
        sheet = sheets[re.search(r'ExtResource\("([^"]+)"\)', body).group(1)]
        x, y, w, h = (int(float(v)) for v in re.search(r"Rect2\(([^)]*)\)", body).group(1).split(","))
        atlas[key] = sheet.crop((x, y, x + w, y + h))
    out = {}
    for frames, loop, name, speed in re.findall(r'"frames": \[(.*?)\],\s*"loop": (\w+),\s*"name": &"(\w+)",\s*"speed": ([\d.]+)', text, re.S):
        out[name] = ([atlas[k] for k in re.findall(r'SubResource\("([^"]+)"\)', frames)], float(speed), loop == "true")
    return out


def mask(im):
    return [a > 110 for a in im.getchannel("A").getdata()]  # the soft shadow does not count


def differ(a, b):
    both = sum(1 for p, q in zip(a, b) if p or q)
    return 100.0 * sum(1 for p, q in zip(a, b) if p != q) / max(both, 1)


def small(im):
    return im.resize((max(im.width // 3, 1), max(im.height // 3, 1)), Image.BOX)


def slide(frames):
    """Mean distance the planted foot jumps against a steady walk: how uneven its travel is."""
    xs = []
    for im in frames:
        px = im.load()
        cols = [x for x in range(im.width) for y in range(im.height - 7, im.height - 2) if px[x, y][3] > 200]
        xs.append((min(cols), max(cols)) if cols else (0, 0))
    fronts = [b - a for a, b in xs]
    return max(fronts) - min(fronts)


def points(value, steps):
    """1..5: how many of the four thresholds `value` passes."""
    return 1 + sum(1 for t in steps if value >= t)


def scores(rows):
    """{who: (wind-up, force, follow-through, small shape, feet)} from the measured lines of one audit."""
    out = {}
    for who in dict.fromkeys(r["who"] for r in rows):
        own = [r for r in rows if r["who"] == who]
        pick = lambda *names: [r for r in own if r["animation"].startswith(names)]  # noqa: E731
        best = lambda some, key: max([int(r[key]) for r in some] or [0])  # noqa: E731
        ready = pick("windup", "charge", "pick_1", "cleaver_1", "hammer_1", "axe_1") or pick("habit", "stir", "eat")
        blows = pick("attack", "pick", "cleaver", "hammer", "axe") or pick("habit", "eat", "chat")
        rest = pick("recover", "pick", "cleaver", "hammer", "axe") or pick("talk", "sit")
        gait = [r for r in pick("stride", "walk")]
        own_wind = min(len([r for r in ready if r["animation"].startswith("windup")]), 5)
        out[who] = (min(points(best(ready, "reach"), (14, 24, 34, 44)), 5 if own_wind != 1 else 3), points(best(blows, "steps"), (12, 20, 30, 40)),
                    1 if not rest else points(best(rest, "reach"), (1, 15, 25, 35)), points(best(ready + blows, "small"), (15, 25, 35, 45)),
                    1 if not gait else points(best(gait, "steps"), (1, 6, 12, 18)))
    return out


def total(values):
    given = [v for v in values if v != "–"]
    return f"{sum(given)}/{5 * len(given)}"


def table(before, after, out):
    read = lambda p: list(csv.DictReader(open(p, encoding="utf-8")))  # noqa: E731
    old, new = scores(read(before)), scores(read(after))
    lines = ["| Nhân vật | Lấy đà | Lực đòn | Thu đòn | Dáng khi nhỏ | Chân | Tổng trước | Tổng sau |", "| --- | --- | --- | --- | --- | --- | --- | --- |"]
    for who in sorted(new, key=lambda w: sum(old.get(w, (0,)))):
        a, b = old.get(who), new[who]
        if who.startswith("chr_") and who != "chr_innkeeper":  # nobody in the inn strikes a blow
            a, b = [v and [*v[:1], "–", *v[2:]] for v in (a, b)]
        cells = ["–" if y == "–" else f"{x} → {y}" for x, y in zip(a or ("–",) * 5, b)]
        lines.append(f"| {who} | " + " | ".join(cells) + f" | {total(a) if a else '–'} | {total(b)} |")
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")
    print(sum(sum(v) for v in old.values()) / len(old), "->", sum(sum(v) for v in new.values()) / len(new), "of 25")


def main():
    args = sys.argv[1:]
    if args[:1] == ["--table"]:
        table(*args[1:4])
        return
    assets = os.path.join(ROOT, "the-last-hearth", "assets")
    if "--assets" in args:
        i = args.index("--assets")
        assets = args[i + 1]
        del args[i:i + 2]
    out, wanted = args[0], args[1:]
    os.makedirs(out, exist_ok=True)
    rows = []
    found = sorted(glob.glob(os.path.join(assets, "characters", "**", "*_frames.tres"), recursive=True)
                   + glob.glob(os.path.join(assets, "enemies", "**", "*_frames.tres"), recursive=True))
    for tres in found:
        name = os.path.basename(tres).replace("_frames.tres", "")
        if "_v2" not in name or (wanted and not any(w in name for w in wanted)):
            continue
        name = name.replace("_v2", "")
        anims = load(tres, assets)
        actions = []
        for anim in anims:
            action = re.sub(r"_(down|up|side)$", "", anim)
            if action not in actions:
                actions.append(action)
        stand = anims.get("idle_side", anims.get("idle", anims.get("idle_down", next(iter(anims.values())))))[0][0]
        w, h = stand.size
        s = 2 if w <= 64 else 1
        cols = max(sum(len(anims[a][0]) for a in (f"{ac}_down", f"{ac}_side", ac) if a in anims) for ac in actions) + 1
        sheet = Image.new("RGB", (90 + cols * w * s, len(actions) * h * s), (58, 54, 64))
        draw = ImageDraw.Draw(sheet)
        for r, action in enumerate(actions):
            draw.text((4, r * h * s + 6), action, fill=(255, 230, 170))
            c = 0
            for view in (f"{action}_down", f"{action}_side", action):
                if view not in anims:
                    continue
                frames, speed, loop = anims[view]
                base = anims.get("idle" + view[len(action):], ([stand], 0, True))[0][0]
                for im in frames:
                    big = im.resize((im.width * s, im.height * s), Image.NEAREST)
                    sheet.paste(big, (90 + c * w * s, r * h * s), big)
                    c += 1
                if not view.endswith("_down"):
                    masks, still = [mask(im) for im in frames], mask(base)
                    tiny, tiny_still = [mask(small(im)) for im in frames], mask(small(base))
                    rows.append([name, action, len(frames), f"{speed:g}", round(max(differ(m, still) for m in masks)),
                                 round(sum(differ(masks[i], masks[i - 1]) for i in range(1, len(masks))) / max(len(masks) - 1, 1)),
                                 round(max(differ(m, tiny_still) for m in tiny)), slide(frames) if action.startswith(("walk", "stride")) else ""])
                c += 1 if view.endswith("_down") else 0
        sheet.save(os.path.join(out, name + ".png"))
    with open(os.path.join(out, "audit.csv"), "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["who", "animation", "frames", "fps", "reach", "steps", "small", "slide"])
        w.writerows(rows)
    print(f"{len(rows)} animations of {len({r[0] for r in rows})} characters -> {out}")


if __name__ == "__main__":
    main()
