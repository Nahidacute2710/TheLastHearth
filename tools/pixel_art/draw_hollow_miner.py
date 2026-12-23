#!/usr/bin/env python3
"""Bootstraps ASSET-010 enm_hollow_miner (Thợ Mỏ Rỗng) 32x32: idle, walk, windup, attack, stunned,
hurt, death (crumbles to ash).

Writes source_art/pixel/enemies/enm_hollow_miner.pxl (kind sheet), the source of truth afterwards
(edit by hand, run build_art.py; --force overwrites hand edits).

Look (ASSET_GUIDELINES 8.2): hollowed miner, ash-grey cracked skin, torn mining clothes, glowing
pale blue empty eyes, rusty pickaxe, hunched; 1-2 px bigger than Maren. The wind-up is one clear
pose (pickaxe raised high behind the head) held until the strike, so the attack reads at 1x.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import figure as fg  # noqa: E402
import palette as pal  # noqa: E402
from canvas import Canvas, PxlFile  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "source_art", "pixel", "enemies", "enm_hollow_miner.pxl")

M = {
    "M": pal.SLATE, "n": pal.STONE_LIGHT, "m": pal.STONE_COLD, "b": pal.NIGHT,   # dented helmet
    "A": pal.ASH, "a": pal.ASH_LIGHT, "s": pal.SLATE, "c": pal.STONE_COLD,      # ash skin + cracks
    "e": pal.HUSH_BRIGHT, "E": pal.HUSH_MAGIC,                                   # empty glowing eyes
    "O": pal.CLOTH_BLUE, "o": pal.NIGHT, "L": pal.STONE_COLD,                    # torn shirt
    "R": pal.WOOD_DARK, "r": pal.WOOD_MID,                                       # rope belt
    "T": pal.STONE_COLD, "t": pal.NIGHT,                                         # trousers
}
# Rusty pickaxe: dark handle, rust-brown head with a grey edge.
RUSTY = dict(handle=pal.WOOD_DARK, handle_dark=pal.WARM_SHADOW, metal=pal.BRICK,
             metal_dark=pal.WOOD_DARK, metal_light=pal.ASH, length=9)

HEAD = {
    "down": [
        "..MMMMMM..",
        ".MnnMMMMm.",
        "MMnMMMMMMm",
        "bbbbbbbbbb",
        ".aAAAAAAs.",
        ".AeEAAeEs.",
        ".AAAcAAAs.",
        "..sAcAAs..",
    ],
    "up": [
        "..MMMMMM..",
        ".MnnMMMMm.",
        "MMnMMMMMMm",
        "MMMMMMMMMm",
        "bbbbbbbbbb",
        ".AAAAAAAs.",
        ".AAcAAAAs.",
        "..sAAAAs..",
    ],
    "side": [
        "..MMMMMM..",
        ".MnnMMMMm.",
        "MMnMMMMMMm",
        "bbbbbbbbbbb"[:10],
        "..AAAAAAa.",
        "..AcAAAeE.",
        "..sAAAAAAs"[:10],
        "...sAAcs..",
    ],
}
TORSO = {
    "down": [
        "..aAAAAAs...",
        ".OOOOOOOOOo.",
        "OOOLOOOOOOoo",
        "OOOOLOOOOOoo",
        "OOOOOOOLOOoo",
        "RRRRrRRRRRRR",
        "OOOoOOOOoOoo",
        "TO.OOOO.Oo.o",
        "TTTTTTTTTTtt",
    ],
    "up": [
        "..AAAAAAs...",
        ".OOOOOOOOOo.",
        "OOOOOOOOOOoo",
        "OOLOOOOOOOoo",
        "OOOOOOOOLOoo",
        "RRRRRRRRRRRR",
        "OOOOoOOOOOoo",
        "O.OOO.OOOO.o",
        "TTTTTTTTTTtt",
    ],
    "side": [
        "..aAAAs...",
        ".OOOOOOOo.",
        "OOOLOOOOoo",
        "OOOOLOOOoo",
        "OOOOOOOOoo",
        "RRRRRRRrRR",
        "OOOOOOOOoo",
        "O.OOO.OOOo",
        "TTTTTTTTtt",
    ],
}

HEAD_TOP = 8
TORSO_TOP = 15
HIP = 24
FOOT = 29


def legs(c, d, a=0, b=0):
    if d in ("down", "up"):
        for x, lift in ((11, a), (18, b)):
            foot = FOOT - lift
            for y in range(HIP, foot + 1):
                boot = y >= foot - 1
                c.set(x, y, pal.STONE_COLD if not boot else pal.SLATE)
                c.set(x + 1, y, pal.STONE_COLD if not boot else pal.SLATE)
                c.set(x + 2, y, pal.NIGHT if not boot else pal.STONE_COLD)
        return
    for off, back in ((b, True), (a, False)):
        x0, x1 = 14, 14 + off
        foot = FOOT - (1 if back and off > 0 else 0)
        for y in range(HIP, foot + 1):
            t = (y - HIP) / max(foot - HIP, 1)
            x = round(x0 + (x1 - x0) * t)
            boot = y >= foot - 1
            main = (pal.STONE_COLD if back else pal.SLATE) if boot else (pal.NIGHT if back else pal.STONE_COLD)
            c.set(x, y, main)
            c.set(x + 1, y, main)
            c.set(x + 2, y, pal.NIGHT)
        c.set(x1 + 3, foot, pal.STONE_COLD if back else pal.SLATE)


def arm(c, sx, sy, hx, hy, far=False):
    skin, shade = (pal.SLATE, pal.STONE_COLD) if far else (pal.ASH, pal.SLATE)
    fg.limb(c, sx, sy, hx, hy, skin, shade)
    c.set(hx, hy + 1, pal.ASH_LIGHT if not far else pal.ASH)


def body(d, bob=0, legs_ab=(0, 0), hands=None, tool=None, lean=0, eyes=True, head_dy=0):
    """hands: ((x, y), (x, y)) left/right (down, up) or far/near (side); tool: (gx, gy, angle)."""
    c = fg.new()
    head_rows = list(HEAD[d])
    if not eyes:
        head_rows = [r.replace("e", "A").replace("E", "s") for r in head_rows]
    if d in ("down", "up"):
        hl, hr = hands or ((9, 24), (22, 24))
        if tool and d == "up":
            fg.pickaxe(c, tool[0], tool[1] + bob, tool[2], **RUSTY)
        legs(c, d, *legs_ab)
        c.paste(fg.part(TORSO[d], M), 10 + lean, TORSO_TOP + bob)
        c.paste(fg.part(head_rows, M), 11 + lean, HEAD_TOP + bob + head_dy)
        arm(c, 10 + lean, 17 + bob, hl[0], hl[1] + bob, far=d == "up")
        arm(c, 21 + lean, 17 + bob, hr[0], hr[1] + bob, far=d == "up")
        if tool and d == "down":
            fg.pickaxe(c, tool[0], tool[1] + bob, tool[2], **RUSTY)
            c.set(tool[0], tool[1] + bob, pal.ASH_LIGHT)
    else:
        hf, hn = hands or ((13, 24), (16, 24))
        arm(c, 14 + lean, 17 + bob, hf[0], hf[1] + bob, far=True)
        legs(c, d, *legs_ab)
        c.paste(fg.part(TORSO[d], M), 11 + lean, TORSO_TOP + bob)
        c.paste(fg.part(head_rows, M), 13 + lean, HEAD_TOP + bob + head_dy)
        if tool:
            fg.pickaxe(c, tool[0], tool[1] + bob, tool[2], **RUSTY)
        arm(c, 15 + lean, 17 + bob, hn[0], hn[1] + bob)
        if tool:
            c.set(tool[0], tool[1] + bob, pal.ASH_LIGHT)
    return fg.finish(c, shadow_rx=7)


# Resting grip: the pickaxe hangs from the right hand, head down by the feet.
REST = {"down": (23, 24, 100), "up": (8, 24, 80), "side": (17, 24, 60)}


def idle(d):
    out = []
    for bob in (0, 0, 1, 1):
        g = REST[d]
        hands = {"down": ((9, 24), (23, 24)), "up": ((8, 24), (22, 24)), "side": ((13, 24), (17, 24))}[d]
        out.append(body(d, bob=bob, hands=hands, tool=(g[0], g[1], g[2] + bob * 4)))
    return out


def walk(d):
    out = []
    bobs = (0, 1, 0, 0, 1, 0)  # a heavy, sinking shamble
    if d in ("down", "up"):
        lifts = ((0, 0), (2, 0), (1, 0), (0, 0), (0, 2), (0, 1))
        for bob, (a, b) in zip(bobs, lifts):
            g = REST[d]
            sway = 1 if a else (-1 if b else 0)
            hands = ((9, 24), (g[0], g[1])) if d == "down" else ((g[0], g[1]), (22, 24))
            out.append(body(d, bob=bob, legs_ab=(a, b), hands=hands, tool=(g[0], g[1], g[2] + sway * 6), lean=0))
        return out
    for bob, s in zip(bobs, (3, 1, -1, -3, -1, 1)):
        g = REST[d]
        out.append(body(d, bob=bob, legs_ab=(s, -s), hands=((13 + s // 2, 24), (g[0], g[1])),
                        tool=(g[0], g[1], g[2] - s * 4), lean=1))
    return out


# Wind-up: pickaxe hauled up behind the head (frame 3 is the held "about to strike" pose).
# Attack: slam down in front. Both two-handed. (gx, gy, angle, hands, bob, lean)
WINDUP = {
    "down": [(21, 18, -30, ((19, 19), (21, 18)), 0, 0), (20, 12, -80, ((17, 13), (20, 12)), -1, 0), (19, 9, -100, ((16, 10), (19, 9)), -1, -1)],
    "up": [(10, 22, 150, ((10, 21), (12, 22)), 0, 0), (13, 18, 120, ((12, 18), (14, 18)), 0, 0), (16, 22, 90, ((14, 22), (17, 22)), 1, 0)],
    "side": [(15, 19, -150, ((14, 19), (15, 19)), 0, -1), (13, 13, -130, ((13, 14), (14, 13)), -1, -1), (12, 11, -115, ((12, 12), (13, 11)), -1, -2)],
}
ATTACK = {
    "down": [(17, 22, 80, ((15, 21), (17, 22)), 1, 0), (16, 25, 90, ((14, 24), (17, 24)), 2, 0), (16, 25, 95, ((14, 24), (17, 24)), 2, 0)],
    "up": [(16, 12, -90, ((14, 13), (17, 13)), -1, 0), (16, 11, -95, ((14, 12), (17, 12)), -1, 0), (16, 12, -90, ((14, 13), (17, 13)), 0, 0)],
    "side": [(20, 18, 10, ((18, 18), (20, 18)), 1, 1), (21, 22, 50, ((19, 22), (21, 22)), 2, 2), (21, 23, 60, ((19, 23), (21, 23)), 2, 2)],
}


def posed(d, keys):
    out = []
    for gx, gy, angle, hands, bob, lean in keys:
        legs_ab = (2, -1) if d == "side" and lean > 0 else (0, 0)
        out.append(body(d, bob=bob, legs_ab=legs_ab, hands=hands, tool=(gx, gy, angle), lean=lean))
    return out


def stunned(d):
    # Dazed: head lolls, eyes go dark, the pickaxe drags on the floor.
    g = REST[d]
    hands = {"down": ((9, 25), (23, 25)), "up": ((8, 25), (22, 25)), "side": ((13, 25), (17, 25))}[d]
    return [body(d, bob=1, hands=hands, tool=(g[0], g[1] + 1, g[2] + 15), eyes=False, lean=-1, head_dy=1),
            body(d, bob=1, hands=hands, tool=(g[0], g[1] + 1, g[2] + 10), eyes=False, lean=1, head_dy=1)]


def hurt(d):
    g = REST[d]
    hands = {"down": ((8, 21), (23, 21)), "up": ((8, 21), (23, 21)), "side": ((12, 21), (16, 22))}[d]
    return [body(d, bob=-1, hands=hands, tool=(g[0], g[1] - 3, g[2] - 30), lean=-1, eyes=False),
            body(d, hands=hands, tool=(g[0], g[1] - 1, g[2] - 10))]


def _ashify(base, keep_from, sag, cracks):
    """Copy of `base` from row `keep_from` down, `sag` px lower; `cracks` 0..2 = how far to ash."""
    c = Canvas(32, 32)
    for y in range(keep_from, 32):
        for x in range(32):
            v = base.get(x, y)
            if v is None or v == pal.SHADOW or v == pal.ASH_BLACK:
                continue
            h = (x * 7 + y * 13) % 11
            if cracks >= 1 and h == 0 and v in (pal.ASH, pal.ASH_LIGHT, pal.CLOTH_BLUE, pal.SLATE):
                v = pal.HUSH_BRIGHT  # glowing cracks before it breaks
            if cracks >= 2:
                light = v in (pal.ASH_LIGHT, pal.STONE_LIGHT, pal.HUSH_BRIGHT, pal.ASH)
                v = pal.ASH_LIGHT if light and h % 3 == 0 else (pal.ASH if light or h % 2 else pal.SLATE)
            c.set(x, y + sag, v)
    return c


def _flakes(c, n, top, seed):
    for i in range(n):
        x = 7 + (i * 11 + seed * 5) % 19
        y = top - (i * 5 + seed) % 8
        if c.get(x, y) is None:
            c.set(x, y, pal.ASH_LIGHT if i % 2 else pal.ASH)


def _pile(c, rx, ry):
    c.ellipse(16, 28.5, rx, ry, pal.ASH)
    c.ellipse(15, 28, max(rx - 2, 1), max(ry - 0.6, 0.6), pal.ASH_LIGHT)


def death():
    """Crumbles to ash (Ash = Forgetting): cracks glow, the body greys and slumps into a pile."""
    base = body("down", hands=((9, 24), (23, 24)), tool=(23, 24, 100))
    base.px = [[None if v == pal.SHADOW else v for v in row] for row in base.px]
    frames = [_ashify(base, 0, 0, 1), _ashify(base, 0, 1, 2), _ashify(base, 14, 3, 2)]
    _flakes(frames[1], 3, 9, 1)
    _flakes(frames[2], 6, 14, 2)
    pile = Canvas(32, 32)
    _pile(pile, 6, 2.2)
    pile.paste(_ashify(base, 24, 2, 2), 0, 0)
    _flakes(pile, 6, 22, 3)
    flat = Canvas(32, 32)
    _pile(flat, 6, 1.6)
    _flakes(flat, 3, 20, 4)
    low = Canvas(32, 32)
    _pile(low, 5, 1.2)
    frames += [pile, flat, low]
    return [fg.finish(f, shadow_rx=6) for f in frames]


def main():
    if os.path.exists(OUT) and "--force" not in sys.argv:
        print(f"{OUT} exists (hand edits?); use --force to overwrite")
        return
    pxl = PxlFile("ASSET-010 enm_hollow_miner", "sheet",
                  "the-last-hearth/assets/enemies/hollow_miner/enm_hollow_miner", (32, 32))
    for d in ("down", "up", "side"):
        for action, frames in (("idle", idle(d)), ("walk", walk(d)), ("windup", posed(d, WINDUP[d])),
                               ("attack", posed(d, ATTACK[d])), ("stunned", stunned(d)), ("hurt", hurt(d))):
            for i, canvas in enumerate(frames):
                pxl.add(f"{action} {d} {i}", canvas)
    for i, canvas in enumerate(death()):
        pxl.add(f"death - {i}", canvas)
    order = ["idle", "walk", "windup", "attack", "stunned", "hurt", "death"]
    dirs = ["down", "up", "side", "-"]
    pxl.cells.sort(key=lambda cell: (order.index(cell[0].split()[0]), dirs.index(cell[0].split()[1]), int(cell[0].split()[2])))
    pxl.save(OUT, "ASSET-010 Thợ Mỏ Rỗng (enm_hollow_miner). Grid characters: tools/pixel_art/palette.py.\n"
             "Cells: '<action> <dir> <frame>'. windup frame 2 is held until the strike.\n"
             "@fps lines are read by build_art.py (death plays inside the 0.3 s fade).")
    with open(OUT, encoding="utf-8") as f:
        text = f.read()
    with open(OUT, "w", encoding="utf-8") as f:
        f.write(text.replace("@kind sheet\n", "@kind sheet\n@fps death=20\n", 1))
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
