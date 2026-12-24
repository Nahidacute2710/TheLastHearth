#!/usr/bin/env python3
"""Lô A9: the Ash Hunter and the three staff (Brenna, Pip, Odo), 48x48, and Odo's supply crate.
Phong cách v2, warm people: warm palette, warm rim from the fire side.

Silhouettes: the Hunter wears a whole wolf pelt, ears up, a longbow across the back; Brenna is
round, headscarf knotted on top, a ladle as long as her arm; Pip is thin with a mop of hair and a
tray held above it; Odo is as wide as a door with a pack frame of firewood towering over his head.

Hunter: idle. Brenna: idle, stir. Pip: idle, walk (down/up/side). Odo: idle.
Writes source_art/pixel/characters/chr_<id>_v2.pxl, props/env_supply_crate_<n>.pxl (--force).
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import figure_v2 as fv  # noqa: E402
import palette as pal  # noqa: E402
from canvas import Canvas, PxlFile  # noqa: E402
import draw_npcs_v2 as npc  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
CHAR_DIR = os.path.join(ROOT, "source_art", "pixel", "characters")
PROP_DIR = os.path.join(ROOT, "source_art", "pixel", "props")

M = dict(npc.M)
M.update({
    "r": pal.EMBER_RED, "R": pal.FIRE_ORANGE,                     # Brenna's hair
    "y": pal.WOOD_LIGHT, "Y": pal.GOLD,                           # Pip's hair
    "V": pal.WINE, "v": pal.WARM_SHADOW,                          # wine cloth
    "X": pal.ASH_WHITE, "z": pal.ASH_LIGHT, "Z": pal.ASH,         # linen, white beard
    "G": pal.STONE_LIGHT, "n": pal.SLATE, "N": pal.STONE_COLD,    # wolf pelt
    "b": pal.CLOTH_BLUE, "j": pal.NIGHT, "i": pal.METAL,
})
DARK = dict(npc.DARK)
DARK.update({pal.WINE: pal.WARM_SHADOW, pal.EMBER_RED: pal.WOOD_DARK, pal.FIRE_ORANGE: pal.EMBER_RED,
             pal.WOOD_LIGHT: pal.WOOD_DARK, pal.GOLD: pal.WOOD_MID, pal.METAL: pal.SLATE})
RIM = dict(npc.RIM)
RIM.update({pal.WINE: pal.DANGER, pal.EMBER_RED: pal.FIRE_ORANGE, pal.WOOD_LIGHT: pal.GOLD})


def P(rows):
    return fv.part(rows, M)


def done(layers, shadow=9, extra=None):
    c = fv.compose(layers)
    if extra is not None:
        extra(c)
    return fv.finish(c, DARK, RIM, rim_side=-1, shadow_rx=shadow)


def eyes_shut(head):
    out = head.copy()
    out.recolor({pal.ASH_BLACK: pal.SKIN_DARK})
    return out


# ------------------------------------------------------------------------------------ hunter
H_HEAD = P([
    "..n..........n..",
    ".nGn........nGn.",
    ".nGGn.nnnn.nGGn.",
    ".nGGGnGGGGnGGGn.",
    "..nGGGGGGGGGGn..",
    "..nGNYGGGGYNGn..",
    "..nGGGGGGGGGGn..",
    "..nGGGnjjnGGGn..",
    ".nGGXnXXXXnXGGn.",
    ".nGnaSSSSSSanGn.",
    ".nGnSSSSSSSSnGn.",
    ".nGnSeSSSSeSnGn.",
    ".nGnSSSSsSSVnGn.",
    ".nGnsSSssSSsnGn.",
    "..nGnsSSSSsnGn..",
    "..nGGnnssnnGGn..",
])
H_TORSO = P([
    "...nGGGGGGGGGGn...",
    "..nGGnGGGGGGnGGn..",
    ".nGGnGnGGGGnGnGGn.",
    ".nGnQnGGnnGGnQnGn.",
    "nGGnQQnGGGGnQQnGGn",
    "nGnQQdQnGGnQQQQnGn",
    "nGnQQQdQnnQQQQQnGn",
    ".n.qQQQdQQQQQQq.n.",
    "...qQQQQdQQQQQq...",
    "...DDDDDDgDDDDD...",
    "...qQQxxQQQdQQq...",
    "...qQQxQQQQdQQq...",
    "...qQQQQqqQQQQq...",
    "...qqQQq..qQQqq...",
])


def hunter(bob=0, blink=False, arm_dy=0):
    def bow(c):
        """The longbow across the back: a tall arc past the shoulder, strung."""
        for k in range(31):
            t = (k - 15) / 15.0
            x = 39 - round(6 * t * t)
            c.set(x, 9 + k + bob, pal.WOOD_LIGHT if k % 5 else pal.BRICK)
            c.set(x + 1, 9 + k + bob, pal.WOOD_DARK)
            if c.get(33, 9 + k + bob) is None:
                c.set(33, 9 + k + bob, pal.ASH_LIGHT)
        for k, dx in enumerate((8, 10, 12)):                   # arrows over the other shoulder
            c.line(dx, 14 + bob - k % 2, dx + 4, 26 + bob, pal.WOOD_MID)
            c.rect(dx - 1, 12 + bob - k % 2, 2, 3, pal.ASH_WHITE if k % 2 else pal.WINE)
    head = eyes_shut(H_HEAD) if blink else H_HEAD
    return done([(npc.LEGS, 19, 35), (H_TORSO, 15, 21 + bob), (head, 16, 7 + bob),
                 (npc.ARM["Q"], 15, 26 + bob + arm_dy), (npc.ARM["Q"], 31, 26 + bob + arm_dy, True)], 10, bow)


# ------------------------------------------------------------------------------------ Brenna
B_HEAD = P([
    ".....VV.VV....",
    "....VVVVVV....",
    "...VVVVVVVV...",
    "..VVVxVVVxVV..",
    "..VVVVVVVVVV..",
    ".rRvvvvvvvvRr.",
    ".rRSSSSSSSSRr.",
    ".rRSeSSSSeSRr.",
    ".rSSSSSSSSSSr.",
    "..SRSSssSSRS..",
    "..sSSSrrSSSs..",
    "...ssSSSSss...",
])
B_TORSO = P([
    "...CCSSSSCC...",
    "..CCCXSSXCCC..",
    ".CCCXXXXXXCCC.",
    "CCCXXXXXXXXCCC",
    "CCXXXXXXXXXXCC",
    "CCXXXXXXXXXXCC",
    "dCXXXXXXXXXXCd",
    "dDDDDDDDDDDDDd",
    "dCXXXXXXXXXXCd",
    "dCXXzXXXXzXXCd",
    "CCXXzRXXXzXXCC",
    "CCXXzXXXXzXXCC",
    "CCXXXXXXXXXXCC",
    "dCXzXXzXXzXXCd",
    "dCCzzCCCzzzCCd",
    ".dCCCCCCCCCCd.",
])


def brenna(bob=0, blink=False, arm_dy=0, stir=None):
    def arms(c):
        y = 25 + bob
        if stir is None:                                       # fist on the hip, ladle on the shoulder
            for a, b in (((15, y), (11, y + 5)), ((11, y + 5), (16, y + 9))):
                c.line(*a, *b, pal.SKIN_LIGHT)
                c.line(a[0] + 1, a[1], b[0] + 1, b[1], pal.SKIN_LIGHT)
                c.line(a[0], a[1] + 1, b[0], b[1] + 1, pal.SKIN_DARK)
            c.rect(32, y + arm_dy, 3, 8, pal.SKIN_LIGHT)
            c.rect(34, y + arm_dy, 1, 8, pal.SKIN_DARK)
            c.rect(32, y - 2, 3, 3, pal.WOOD_MID)
            c.line(34, y + 8 + arm_dy, 39, y - 14 + arm_dy, pal.METAL)
            c.line(35, y + 8 + arm_dy, 40, y - 14 + arm_dy, pal.SLATE)
            c.ellipse(41, y - 16 + arm_dy, 4, 3.4, pal.METAL)
            c.ellipse(41, y - 16 + arm_dy, 2.2, 1.6, pal.SLATE)
            c.rect(32, y + 6 + arm_dy, 4, 3, pal.SKIN_LIGHT)
        else:                                                  # both hands on the ladle, down in the pot (left)
            dx, dy = ((-2, 0), (0, 2), (2, 0), (0, -1))[stir]
            hx, hy = 10 + dx, y + 3 + dy
            c.line(hx + 1, hy - 7, hx - 5, hy + 10, pal.METAL)
            c.line(hx + 2, hy - 7, hx - 4, hy + 10, pal.SLATE)
            for sx, sy in ((15, y), (31, y + 2)):
                c.line(sx, sy, hx + 3, hy + (sx > 20) * 3 - 1, pal.SKIN_LIGHT)
                c.line(sx, sy + 1, hx + 3, hy + (sx > 20) * 3, pal.SKIN_LIGHT)
                c.line(sx, sy + 2, hx + 3, hy + (sx > 20) * 3 + 1, pal.SKIN_DARK)
            c.rect(hx - 1, hy - 2, 4, 5, pal.SKIN_LIGHT)
            c.set(hx - 1, hy + 2, pal.SKIN_DARK)
    head = eyes_shut(B_HEAD) if blink else B_HEAD
    legs = P(["vVVVVVVVVVVVVv", "vVVVVVVVVVVVVv", "vVVvVVVVVvVVVv", "vVVvVVVVVvVVVv", ".KKKk....KKKk.", "KKKKk....KKKKk", "kkkkk....kkkkk"])
    return done([(legs, 17, 39), (B_TORSO, 17, 23 + bob), (head, 17 - (0 if stir is None else 1), 12 + bob)], 10, arms)


# --------------------------------------------------------------------------------------- Pip
PIP_HEAD = {
    "down": P([
        "..y.yYy.yy..",
        ".yYyYYYyYYy.",
        "yYYYYYYYYYYy",
        "yYYYyYYYyYYy",
        "yYyySyySSyYy",
        ".ySSSSSSSSy.",
        ".SSeSSSSeSS.",
        "..SSSSSSSS..",
        "..sRSssSRs..",
        "...sSSSSs...",
    ]),
    "side": P([
        "..yy.yYy.y..",
        ".yYYYYYYYYy.",
        "yYYYYYYYYYYy",
        "yYYYYYYYYyY.",
        "yYYYyySSySS.",
        "yYYSSSSSSSS.",
        ".yYsSSSSeSS.",
        "..ySSSSSSSSS",
        "...sSSSRSs..",
        "....sSSSS...",
    ]),
    "up": P([
        "..y.yYy.yy..",
        ".yYyYYYyYYy.",
        "yYYYYYYYYYYy",
        "yYYYyYYYyYYy",
        "yYYYYYYYYYYy",
        "yYyYYYYYYyYy",
        ".yYYYyYYYYy.",
        ".yYYYYYYyYy.",
        "..yyYYYYyy..",
        "...sSSSSs...",
    ]),
}
PIP_TORSO = {
    "down": P([
        "..XXzSSzXX..",
        ".XbbXXXXbbX.",
        ".XbbbXXbbbX.",
        ".zbbbXgbbbz.",
        "..bbbXXbbb..",
        "..bbbXgbbb..",
        "..bbbbbbbb..",
        "..DDDDgDDD..",
        "..XXXXXXXX..",
        "..XXXXXXXX..",
        "..zXXzXXXz..",
        "..zXXzXXXz..",
        "..zzXzzXzz..",
    ]),
    "side": P([
        "...XXSSz....",
        "...bbbXX....",
        "..bbbbbXX...",
        "..bbbbbbX...",
        "..bbbbbbX...",
        "..bbbbbbX...",
        "..bbbbbbb...",
        "..DDDDDDD...",
        "..TTtXXXX...",
        "..TTTXXXXX..",
        "..TTTXXXXX..",
        "..TTTzXXXz..",
        "..TTT.zXz...",
    ]),
    "up": P([
        "..XXbbbbXX..",
        ".XbbbbbbbbX.",
        ".XbbbbbbbbX.",
        ".zbbbbbbbbz.",
        "..bbbjbbbb..",
        "..bbbjbbbb..",
        "..bbbbbbbb..",
        "..DDDXXDDD..",
        "..TTTXXTTT..",
        "..TTTXzTTT..",
        "..TTT.XTTT..",
        "..TTT..TTT..",
        "..TTT..TTT..",
    ]),
}
LEG = P(["TTt", "TTt", "TTt", "TTt", "TTt", "TTt", ".Tt", "KKk", "KKk"])


def pip(d="down", bob=0, blink=False, arm_dy=0, step=-1):
    swing = 0 if step < 0 else (3, 0, -3, 0)[step % 4]
    lift = (0, 0) if step < 0 else ((0, 2), (0, 0), (2, 0), (0, 0))[step % 4]

    def tray(c):
        """One arm straight up, the tray flat on the finger tips; the other holds a cloth."""
        y = 24 + bob
        up_x = 31 if d != "up" else 15
        if d == "side":
            up_x = 27
        c.rect(up_x, y - 14 + arm_dy, 2, 15, pal.ASH_WHITE)
        c.rect(up_x + 2, y - 14 + arm_dy, 1, 15, pal.ASH_LIGHT)
        c.rect(up_x, y - 17 + arm_dy, 3, 4, pal.SKIN_LIGHT)
        tx = up_x + (2 if d != "up" else 1)
        c.rect(tx - 7, y - 19 + arm_dy, 15, 1, pal.ASH_WHITE)
        c.rect(tx - 8, y - 18 + arm_dy, 17, 1, pal.METAL)
        c.rect(tx - 6, y - 17 + arm_dy, 13, 1, pal.SLATE)
        lx = 15 if d == "down" else 31 if d == "up" else 21
        if d == "side":
            c.line(lx + 1, y + 1, lx + 1 + swing, y + 9, pal.ASH_WHITE)
            c.line(lx + 2, y + 1, lx + 2 + swing, y + 9, pal.ASH_LIGHT)
            c.rect(lx + swing, y + 9, 3, 3, pal.SKIN_LIGHT)
            c.rect(lx + swing, y + 11, 4, 6, pal.DANGER)
        else:
            c.rect(lx, y, 2, 9, pal.ASH_WHITE)
            c.rect(lx + (0 if d == "up" else 1), y + 1, 1, 8, pal.ASH_LIGHT)
            c.rect(lx, y + 9, 2, 2, pal.SKIN_LIGHT)
            c.rect(lx - 1, y + 8, 4, 2, pal.DANGER)
            c.rect(lx - 1, y + 10, 3, 6, pal.DANGER)
            c.rect(lx + 1, y + 10, 1, 6, pal.WINE)
    head = eyes_shut(PIP_HEAD[d]) if blink else PIP_HEAD[d]
    if d == "side":
        legs = [(LEG, 20 - swing, 36 - lift[0]), (LEG, 22 + swing, 36 - lift[1])]
    else:
        legs = [(LEG, 20, 36 - lift[0]), (LEG, 25, 36 - lift[1])]
    body = [(PIP_TORSO[d], 18, 24 + bob), (head, 18, 14 + bob)]
    if d == "side":                                            # the raised arm is the far one
        far = Canvas(48, 48)
        tray(far)
        near = Canvas(48, 48)
        near.px = [[p if y > 24 + bob and x < 27 else None for x, p in enumerate(row)] for y, row in enumerate(far.px)]
        return done(legs + [(far, 0, 0)] + body + [(near, 0, 0)], 7)
    return done(legs + body, 7, tray)


# --------------------------------------------------------------------------------------- Odo
O_HEAD = P([
    "....SSSSSS....",
    "..SSSSSSSSSS..",
    ".SSSSSSSSSSSs.",
    ".SSSSSSSSSSSs.",
    ".SXXXSSSXXXSs.",
    "SSSeSSSSSeSSss",
    "sSSSSSssSSSSss",
    ".XSSSssssSSSX.",
    ".XXXXXXXXXXXX.",
    ".XXzXXssXXzXX.",
    "..XXXXXXXXXX..",
    "..XXzXXXXzXX..",
    "...XXXzXXXX...",
    "....XXzXXX....",
    ".....XXXX.....",
])
O_TORSO = P([
    "...uUUUUUUUUUUUUu...",
    "..uUUDDUUUUUUDDUUu..",
    ".uUUUDDUUUUUUDDUUUu.",
    "uUUUUDDUUUUUUDDUUUUu",
    "uUUUUDDUUUUUUDDUUUUu",
    "uUUUUDDUUUUUUDDUUUUu",
    ".uUUUDDUUUUUUDDUUUu.",
    "..uUUDDUUUUUUDDUUu..",
    "..uUUUUUUUUUUUUUUu..",
    "..BBBBBBBggBBBBBBB..",
    "..uUUUUUUuuUUUUUUu..",
    "..TTTTTTTttTTTTTTT..",
    "..TTTTTTTttTTTTTTT..",
])


def odo(bob=0, blink=False, arm_dy=0):
    def pack(c):
        """The pack frame: two poles and a wall of split logs, higher than his head."""
        for x in (13, 33):
            c.rect(x, 4 + bob, 2, 26, pal.BRICK)
            c.rect(x, 4 + bob, 1, 26, pal.WOOD_LIGHT)
        rows = ((6, 5), (11, 4), (16, 5), (21, 4))
        for k, (y, n) in enumerate(rows):
            for i in range(n):
                x = 16 + i * 4 + (0 if n == 5 else 2)
                c.ellipse(x + 1.5, y + 2 + bob, 2.6, 2.6, pal.WOOD_DARK)
                c.ellipse(x + 1.5, y + 2 + bob, 1.8, 1.8, pal.WOOD_LIGHT if (i + k) % 3 else pal.WOOD_MID)
                c.set(x + 1, y + 1 + bob, pal.BRICK)
        c.rect(12, 13 + bob, 24, 1, pal.WOOD_MID)
    base_c = Canvas(48, 48)
    pack(base_c)
    arm = P(["uUUU", "uUUU", "uUUU", "uUUU", "sSSS", "sSSS", "sSSS", "sSSS", "sSSs", "SSSS", "SSSs"])
    legs = P(["TTTTTt..TTTTTt", "TTTTTt..TTTTTt", "TTTTTt..TTTTTt", "TTTTTt..TTTTTt", "KKKKKk..KKKKKk", "KKKKKk..KKKKKk", "KKKKKk..KKKKKk", "kkkkkk..kkkkkk"])
    head = eyes_shut(O_HEAD) if blink else O_HEAD
    return done([(base_c, 0, 0), (legs, 17, 38), (O_TORSO, 14, 25 + bob), (head, 17, 13 + bob),
                 (arm, 10, 26 + bob + arm_dy), (arm, 34, 26 + bob + arm_dy, True)], 12)


# ------------------------------------------------------------------------------------- crate
def crate(level):
    """Odo's delivery: an open crate, `level` 1..3 = how full of coal and split wood."""
    c = Canvas(28, 26)
    for i in range((3, 5, 7)[level - 1]):
        x, y = 5 + (i % 4) * 5 + (i // 4) * 2, 11 - (i // 4) * 4 - (i * 7) % 3
        if i % 2:
            c.ellipse(x + 1, y + 2, 3, 3, pal.WOOD_DARK)
            c.ellipse(x + 1, y + 2, 2.1, 2.1, pal.WOOD_LIGHT)
            c.set(x + 1, y + 1, pal.BRICK)
        else:
            c.poly([(x - 2, y + 4), (x - 1, y), (x + 2, y - 1), (x + 5, y + 4)], pal.NIGHT)
            c.line(x - 1, y, x + 2, y - 1, pal.SLATE)
            c.set(x + 2, y + 2, pal.EMBER_RED)
    c.rect(2, 13, 24, 11, pal.WOOD_MID)
    c.rect(2, 13, 24, 1, pal.WOOD_LIGHT)
    for y in (16, 20):
        c.rect(2, y, 24, 1, pal.WOOD_DARK)
    for x in (2, 23):
        c.rect(x, 13, 3, 11, pal.BRICK)
        c.set(x + 1, 15, pal.METAL)
        c.set(x + 1, 21, pal.METAL)
    c.outline(pal.WARM_SHADOW)
    c.shadow(14, 25, 12, 0)
    return c


def sheets():
    b = npc.breathing
    return {
        "customers/chr_ash_hunter": ("ASSET-072", {("idle", "down"): b(hunter)}, ["idle=4"]),
        "staff/chr_brenna": ("ASSET-073", {("idle", "down"): b(brenna), ("stir", "down"): [brenna(bob=k % 2, stir=k) for k in range(4)]}, ["idle=4", "stir=5"]),
        "staff/chr_pip": ("ASSET-074", {**{("idle", "down"): b(pip)}, **{("walk", d): [pip(d, bob=-(k % 2), step=k) for k in range(4)] for d in ("down", "up", "side")}}, ["idle=4", "walk=8"]),
        "staff/chr_odo": ("ASSET-075", {("idle", "down"): b(odo)}, ["idle=4"]),
    }


def main():
    force = "--force" in sys.argv
    for path, (asset, anims, fps) in sheets().items():
        name = os.path.basename(path)
        out = os.path.join(CHAR_DIR, name + "_v2.pxl")
        if os.path.exists(out) and not force:
            print(f"{out} exists (hand edits?); use --force to overwrite")
            continue
        pxl = PxlFile(f"{asset} {name}_v2", "sheet", f"the-last-hearth/assets/characters/{path}_v2", (48, 48))
        pxl.fps = fps
        for (action, d), frames in anims.items():
            for i, c in enumerate(frames):
                pxl.add(f"{action} {d} {i}", c)
        pxl.save(out, f"{asset} {name}, Phong cách v2 / A9 (draw_villagers_v2.py).")
        print(f"wrote {out}")
    for level in (1, 2, 3):
        out = os.path.join(PROP_DIR, f"env_supply_crate_{level}.pxl")
        if os.path.exists(out) and not force:
            continue
        pxl = PxlFile(f"ASSET-076 env_supply_crate_{level}", "image", f"the-last-hearth/assets/environments/tavern/env_supply_crate_{level}.png", (28, 26))
        pxl.add("crate", crate(level))
        pxl.save(out, "A9 supply crate (draw_villagers_v2.py).")


if __name__ == "__main__":
    main()
