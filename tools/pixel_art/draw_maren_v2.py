#!/usr/bin/env python3
"""Bootstraps Maren (ASSET-001/002) in Phong cách v2: 48x48 frames, 3 directions.

Writes source_art/pixel/characters/chr_innkeeper_v2.pxl (kind sheet). Every part below is drawn
by hand as a grid; each frame is a key pose placing those parts (pose-to-pose). Once the .pxl
exists it is the source of truth: edit it by hand, run build_art.py; run this again only with
--force (overwrites hand edits).

Silhouette (ART_BIBLE "Phong cách v2"): long RED SCARF trailing behind her (it lags the body),
small lantern at the hip (her light), pickaxe on her back when not fighting, leather coat, boots.
About 36 px tall, head:body about 1:3. Warm rim light on the side the light comes from.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import figure_v2 as fv  # noqa: E402
import palette as pal  # noqa: E402
from canvas import PxlFile  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "source_art", "pixel", "characters", "chr_innkeeper_v2.pxl")

M = {
    "H": pal.WARM_SHADOW, "h": pal.WOOD_DARK, "j": pal.BRICK,      # hair dark / mid / light
    "S": pal.SKIN_LIGHT, "s": pal.SKIN_DARK, "e": pal.ASH_BLACK,   # skin, eyes
    "R": pal.DANGER, "r": pal.WINE,                                 # red scarf
    "C": pal.WOOD_MID, "c": pal.WOOD_LIGHT, "d": pal.BRICK, "D": pal.WOOD_DARK,  # leather coat
    "W": pal.STONE_COLD,                                            # shirt under the coat
    "B": pal.WARM_SHADOW, "g": pal.GOLD,                            # belt, buckle
    "T": pal.SLATE, "t": pal.STONE_COLD,                            # trousers
    "K": pal.WOOD_DARK, "k": pal.WARM_SHADOW,                       # boots
    "L": pal.BRICK, "O": pal.FIRE_YELLOW, "F": pal.FIRE_CORE,       # lantern frame, flame
    "w": pal.WOOD_MID, "v": pal.WOOD_DARK,                          # pickaxe handle
    "M": pal.METAL, "m": pal.SLATE, "l": pal.ASH_WHITE,             # pickaxe head
    "x": pal.ASH_WHITE, "y": pal.FIRE_YELLOW, "z": pal.FIRE_ORANGE, # smear / sparks
}
# Selective outline: dark tone of each material (ART_BIBLE "Phong cách v2", never pure black).
DARK = {
    pal.SKIN_LIGHT: pal.WOOD_DARK, pal.SKIN_DARK: pal.WOOD_DARK,
    pal.DANGER: pal.WINE, pal.WINE: pal.WARM_SHADOW,
    pal.SLATE: pal.NIGHT, pal.STONE_COLD: pal.NIGHT,
    pal.METAL: pal.STONE_COLD, pal.ASH_WHITE: pal.STONE_COLD,
    pal.FIRE_YELLOW: pal.EMBER_RED, pal.FIRE_CORE: pal.FIRE_ORANGE, pal.FIRE_ORANGE: pal.EMBER_RED,
}
# Warm rim light from the fire side.
RIM = {
    pal.WARM_SHADOW: pal.WOOD_DARK, pal.WOOD_DARK: pal.BRICK,
    pal.WOOD_MID: pal.WOOD_LIGHT, pal.BRICK: pal.WOOD_MID,
    pal.DANGER: pal.FIRE_ORANGE, pal.WINE: pal.DANGER,
    pal.SKIN_DARK: pal.SKIN_LIGHT,
    pal.SLATE: pal.STONE_LIGHT, pal.STONE_COLD: pal.SLATE,
}


def P(rows):
    return fv.part(rows, M)


# ----------------------------------------------------------------------------------- heads
HEAD = {
    "down": P([
        "...HHHHHH...",
        "..HhhhhhhH..",
        ".HhjjhhhhhH.",
        ".HhHHhhHHhHH",
        ".HHSSHHSSHHH",
        ".HSSSSSSSSHH",
        ".HSeSSSSeSsH",
        ".HSeSSSSeSsH",
        "..SSSSSSSss.",
        "..sSSssSSs..",
        "...sSSSSs...",
    ]),
    "up": P([
        "...HHHHHH...",
        "..HhhhhhhH..",
        ".HhjjhhhhhH.",
        ".HhjhhhhhhHH",
        ".HhhhhhhhhHH",
        ".HHhhhhhhHHH",
        ".HHhhjjhhHHH",
        ".HHHhDDhHHH.",
        "..HHHhhHHH..",
        "..sHHhhHHs..",
        "...sHhhHs...",
    ]),
    "side": P([
        "...HHHHHH..",
        "..HhhhhhhH.",
        ".HhjjjhhhHH",
        "HhhhhhhHHSH",
        "HHhhhhHSSSS",
        "HHHhhHSSSSS",
        "HhHHhSSSeSS",
        "HHHhHSSSeSs",
        ".HHHSSSSSSs",
        "..HsSSSsSs.",
        "...sSSSss..",
    ]),
}
# Hurt: eyes squeezed shut.
HEAD_HURT = {
    "down": P([
        "...HHHHHH...",
        "..HhhhhhhH..",
        ".HhjjhhhhhH.",
        ".HhHHhhHHhHH",
        ".HHSSHHSSHHH",
        ".HSSSSSSSSHH",
        ".HSSSSSSSSsH",
        ".HseSSSSesSH",
        "..SSSSSSSss.",
        "..sSSeeSSs..",
        "...sSSSSs...",
    ]),
    "side": P([
        "...HHHHHH..",
        "..HhhhhhhH.",
        ".HhjjjhhhHH",
        "HhhhhhhHHSH",
        "HHhhhhHSSSS",
        "HHHhhHSSSSS",
        "HhHHhSSSSSS",
        "HHHhHSSSees",
        ".HHHSSSSSSs",
        "..HsSSSeSs.",
        "...sSSSss..",
    ]),
}
HEAD_HURT["up"] = HEAD["up"]
# Ponytail behind the head (it swings with a little lag like the scarf).
PONY = {
    # front/back (fix after S1 review): the ponytail swings behind the head, lagging the body
    "up": [P([".HH.", ".Hh.", ".HH.", ".hH.", "..h."]), P([".HH..", "..Hh.", "..HH.", "...hH", "....h"]),
           P(["..HH.", ".hH..", ".HH..", "hH...", "h...."])],
    "down": [P(["H", "h"]), P(["H.", ".h"]), P([".H", "h."])],
    "side": [P(["HH.", "HhH", ".Hh", ".HH"]), P(["HH..", "HhHH", ".HhH", "..H."]), P([".HH", "HhH", "Hh.", "HH."])],
}

# ---------------------------------------------------------------------------------- torsos
TORSO = {
    "down": P([
        "...RRRRRRRR...",
        "..RRrRRRRRrRR.",
        ".cRRRrrRRRRRd.",
        "CccRRrcWWCCCdC",
        "CccCRrcWWCCCdC",
        "CccCRrcWWCCCdd",
        ".ccCCrcWWCCdd.",
        ".ccCCCcWWCCdd.",
        ".BBBBBBgBBBBB.",
        ".cCCCCCdCCCCd.",
        "ccCCCCCdCCCCdd",
        "cCCCCC..CCCCCd",
    ]),
    "up": P([
        "...RRRRRRRR...",
        "..RRrRRRRRrRR.",
        ".cRRRRRRRRRRd.",
        "CccCCCRRCCCCdC",
        "CccCCCRrCCCCdC",
        "CccCCCRrCCCCdd",
        ".ccCCCRrCCCdd.",
        ".ccCCCCrCCCdd.",
        ".BBBBBBBBBBBB.",
        ".cCCCCCdCCCCd.",
        "ccCCCCCdCCCCdd",
        "cCCCCCCdCCCCCd",
    ]),
    "side": P([
        "..RRRRRR..",
        ".rRRRRRRR.",
        "CcRRRRRRrC",
        "CccCCRrWCC",
        "CccCCCRWCd",
        "CccCCCRWCd",
        "CccCCCCWCd",
        "CccCCCCWCd",
        "BBBBBBBBgB",
        "CccCCCCCdd",
        "CccCCCCCdd",
        ".cCCCCCCd.",
    ]),
}

# ------------------------------------------------------------------------------------ arms
ARM = {
    # Front/back views: one sleeve + hand, drawn for the viewer's left arm (mirror for the right).
    "hang": P(["CCd", "cCd", "cCd", "cCd", "cDd", ".cd", ".cd", ".Dd", ".Ss", ".Ss"]),
    "fwd": P(["CCd", "cCd", "cCd", "cDd", ".cd", ".Dd", ".SS", ".Ss", "..s"]),
    "back": P(["CCd", "cCd", "cCd", "cCd", "cDd", "cd.", "Dd.", "s.."]),
    "up": P([".s.", "SSs", "SSs", "dCd", "cCd", "cCd", "cCd", "cCd", "cCd", "CCd"]),
    "out": P(["CCCd..", "cCCdd.", ".cCCdSs", "..dCSSs", "....ss."]),
    # Side view: near arm (in front of the body) and far arm (behind, darker).
    "s_hang": P(["CCd", "cCd", "cCd", "cCd", "cCd", "cCd", "dCd", "SSs", "Ss."]),
    "s_fwd": P(["CCd.", "cCd.", "cCCd", ".cCd", "..dCs", "..SSs", "..Ss."]),
    "s_back": P([".CCd", ".cCd", "cCd.", "cCd.", "dC..", "Ss..", "s..."]),
    "s_up": P(["..Ss", "..SS", ".dCd", ".cCd", "cCd.", "cCd.", "CCd."]),
    "s_reach": P(["CCd....", "cCCdd..", ".cCCCdS", "...dCSS", "......s"]),
}
FAR = {pal.WOOD_MID: pal.BRICK, pal.WOOD_LIGHT: pal.WOOD_MID, pal.SKIN_LIGHT: pal.SKIN_DARK, pal.BRICK: pal.WOOD_DARK}


def far(c):
    out = c.copy()
    out.recolor(FAR)
    return out


# ------------------------------------------------------------------------------------ legs
LEG = {
    # Front/back view: one trouser leg + boot (13 rows: feet on FOOT_Y when placed at y=33).
    "stand": P(["TTTt", "TTTt", "TTTt", "TTTt", "TTtt", "TTtt", "TTtt", "KKKk", "KKKk", "KKKk", "KKKk", "KKKKk", "kkkkk"]),
    "lift": P(["TTTt", "TTTt", "TTTt", "TTtt", "TTtt", "KKKk", "KKKk", "KKKk", "KKKKk", "kkkkk"]),
    # Side view legs (facing right): stand, forward step, back step, knee up (passing).
    "s_stand": P(["TTTt.", "TTTt.", "TTTt.", "TTTt.", "TTtt.", "TTtt.", "TTtt.", "KKKk.", "KKKk.", "KKKk.", "KKKKk", "KKKKKk", "kkkkkk"]),
    "s_fwd": P(["TTTt...", ".TTTt..", ".TTTt..", "..TTtt.", "..TTtt.", "..TTtt.", "...KKKk", "...KKKk", "...KKKk", "...KKKKk", "...KKKKKk", "...kkkkkk"]),
    "s_back": P(["...TTTt", "...TTTt", "..TTTt.", "..TTtt.", ".TTtt..", ".TTtt..", "KKKk...", "KKKk...", "KKKk...", "KKKKk..", "KKKKk..", "kkkk..."]),
    "s_up": P(["TTTt...", "TTTTTt.", ".TTTTtt", "...KKKk", "...KKKk", "...KKKk", "..KKKKk", "..kkkkk"]),
}

# ---------------------------------------------------------------------------- scarf tails
# The long scarf end, drawn behind the body from the neck. Frames go from hanging to streaming;
# the animation picks the one matching the body's speed a beat LATE (secondary motion).
TAIL_SIDE = [  # anchor (right end, top) at the back of the neck, trailing left
    P(["..rR", ".rRR", ".RR.", "rRR.", "RR..", "Rr..", "r...", "R...", "r..."]),
    P(["....rRR", "..rRRR.", ".RRRr..", "rRRr...", "RRr....", "Rr.....", "r......"]),
    P(["........rRR", ".....rRRRR.", "...rRRRr...", ".rRRr......", "RRr........", "r.........."]),
    P(["..........rRR", ".rr....rRRRR.", "rRRRrRRRr....", "RR..rr.......", "r............"]),
]
TAIL_DOWN = [  # anchor at the neck, the end hangs past the right shoulder
    P(["Rr.", "RRr", ".RR", ".rR", ".RR", ".Rr", "..r"]),
    P(["Rr..", "RRr.", ".RRr", "..RR", "..rR", "...R", "...r"]),
    P(["Rr...", "RRRr.", ".rRRr", "...RR", "...rR", "....r"]),
]
TAIL_UP = [  # back view: the end hangs down her back and swings
    P([".RR.", ".RR.", ".Rr.", ".RR.", ".rR.", ".RR.", ".Rr.", "..r."]),
    P([".RR..", ".RRr.", "..RR.", "..rR.", "..RRr", "...RR", "...r."]),
    P([".RR..", "rRR..", "RRr..", "rR...", "RR...", "Rr...", "r...."]),
]

# ------------------------------------------------------------------------- lantern, tools
LANTERN = P([".L.", "LOL", "LFL", "LOL", "LLL"])
PICK_V = P([  # handle down, head on top (2 px handle, thick curved head)
    "...lMMMMm...",
    ".lMMMwvMMMm.",
    "lM...wv...Mm",
    "l....wv....m",
    ".....wv.....",
    ".....wv.....",
    ".....wv.....",
    ".....wv.....",
    ".....wv.....",
    ".....wv.....",
    ".....wv.....",
    ".....vv.....",
])
PICK_D = P([  # head up-right, handle down-left
    "......lM.....",
    ".....lMMM....",
    "....l...MMw..",
    "........wMMM.",
    ".......wv..Mm",
    "......wv....m",
    ".....wv......",
    "....wv.......",
    "...wv........",
    "..wv.........",
    ".wv..........",
    "vv...........",
])
PICK_BACK_SIDE = PICK_D  # strapped across the back (side view)


def pick(angle):
    """angle: 0 up, 1 up-right, 2 right, 3 down-right, 4 down, 5 down-left, 6 left, 7 up-left."""
    if angle % 2 == 0:
        return fv.rot90(PICK_V, angle // 2)
    return fv.rot90(PICK_D, angle // 2)


# Motion smear arcs (hand drawn): an arc of light pixels the pick sweeps through in one frame.
SMEAR = {
    "down_over": P([
        "....xxxxx....",
        "..xx.....xx..",
        ".x.........x.",
        "x...........x",
        "y...........y",
        "z...........z",
    ]),
    "side_over": P([
        "..xxxx.....",
        ".x....xx...",
        "x.......x..",
        "y........x.",
        "z.........y",
        "..........z",
    ]),
    "side_sweep": P([
        "xxxxxxxxx...",
        "....yyyyyxx.",
        "........zzyx",
    ]),
    "down_sweep": P([
        "xxxxxxxxxxxxx",
        ".yyyyyyyyyyy.",
        "..zzzzzzzzz..",
    ]),
    "big": P([
        ".....xxxxxx.....",
        "...xx......xx...",
        "..x..........x..",
        ".x............x.",
        "x..............x",
        "y..............y",
        "y..............y",
        "z..............z",
    ]),
}
DUST = P(["..x..x..", ".x.y..x.", "z..yy..z", ".zz..zz."])


# ------------------------------------------------------------------------------- the poses
def body(d, *, bob=0, legs=("stand", "stand"), arms=("hang", "hang"), tail=0, pony=0,
         head=None, lean=0, tool=None, tool_at=(0, 0), tool_front=True, smear=None, smear_at=(0, 0),
         back_pick=True, extra=None, squash=0, arm_dy=(0, 0)):
    """One key pose. bob moves head+torso (+ down), lean shifts the upper body sideways."""
    layers = []
    head_c = head or HEAD[d]
    ty = 21 + bob
    hy = 10 + bob + squash
    if d == "side":
        hx, tx = 19 + lean, 19 + lean
        # back layer: scarf tail, ponytail, far arm, far leg, pick on the back
        tails = TAIL_SIDE[tail]
        layers.append((tails, tx + 2 - tails.w + 1, ty + 1))
        layers.append((PONY["side"][pony], hx - 2, hy + 3))
        if back_pick:
            layers.append((PICK_BACK_SIDE, tx - 3, ty - 6))
        if tool is not None and not tool_front:
            layers.append((tool, tool_at[0], tool_at[1]))
        far_arm = far(ARM["s_" + arms[1]])
        layers.append((far_arm, tx + 2, ty + 2))
        far_leg = far(LEG["s_" + legs[1]]).copy()
        far_leg.recolor({pal.SLATE: pal.STONE_COLD, pal.STONE_COLD: pal.NIGHT})
        layers.append((far_leg, 20 + (1 if legs[1] == "s_back" else 0), 33 + (45 - 33 - far_leg.h + 1)))
        near_leg = LEG["s_" + legs[0]]
        layers.append((near_leg, 21, 33 + (45 - 33 - near_leg.h + 1)))
        layers.append((TORSO["side"], tx, ty))
        layers.append((LANTERN, tx + 7, ty + 9))
        layers.append((head_c, hx, hy))
        near = ARM["s_" + arms[0]]
        layers.append((near, tx + 3, ty + 2))
    else:
        hx, tx = 18 + lean, 17 + lean
        if d == "down":
            tails = TAIL_DOWN[tail]
            layers.append((tails, tx + 12, ty + 1))
            if back_pick:
                layers.append((PICK_D, tx - 4, ty - 7))
        else:
            if back_pick:
                pass
        if tool is not None and not tool_front:
            layers.append((tool, tool_at[0], tool_at[1]))
        for i, (leg, lx) in enumerate(((legs[0], 19), (legs[1], 25))):
            c = LEG[leg]
            layers.append((c, lx, 33 + (45 - 33 - c.h + 1), i == 1))
        layers.append((TORSO[d], tx, ty))
        if d == "up":
            if back_pick:
                layers.append((PICK_D, tx + 1, ty - 3))
            tails = TAIL_UP[tail]
            layers.append((tails, tx + 5, ty + 2))
            pony_c = PONY["up"][pony % 3]
            layers.append((pony_c, hx + 3, hy + 7))
        else:
            layers.append((LANTERN, tx + 10, ty + 10))
        layers.append((head_c, hx, hy))
        left, right = ARM[arms[0]], ARM[arms[1]]
        ly = ty + 2 - (left.h - 10 if arms[0] == "up" else 0) - (9 if arms[0] == "up" else 0) + arm_dy[0]
        ry = ty + 2 - (9 if arms[1] == "up" else 0) + arm_dy[1]
        # front/back walk: the forward arm swings in and up, the back arm out (a 1 px read of the swing)
        swing = {"fwd": (1, -1), "back": (-1, 0)}
        lx, lyo = swing.get(arms[0], (0, 0))
        rx, ryo = swing.get(arms[1], (0, 0))
        if d == "down":
            pony_c = PONY["down"][pony % 3]
            layers.insert(0, (pony_c, hx + 10, hy + 7))
        layers.append((left, tx - 2 + lx, ly + lyo))
        layers.append((right, tx + 13 - rx, ry + ryo, True))
    if tool is not None and tool_front:
        layers.append((tool, tool_at[0], tool_at[1]))
    if smear is not None:
        layers.append((smear, smear_at[0], smear_at[1]))
    if extra:
        layers += extra
    c = fv.compose(layers)
    return fv.finish(c, DARK, RIM, rim_side=-1, shadow_rx=8 if d != "side" else 7)


def idle(d):
    # breathing: chest and shoulders rise 1 px (bob -1), the arms catch up a frame later,
    # scarf and ponytail settle after the body
    return [body(d, tail=0, pony=0), body(d, bob=-1, arm_dy=(1, 1), tail=0, pony=0),
            body(d, bob=-1, tail=1, pony=0), body(d, bob=0, arm_dy=(-1, -1), tail=1, pony=0)]


def walk(d):
    frames = []
    if d == "side":
        # contact, down, passing, up (x2, legs swapped). Scarf/ponytail one frame behind the body.
        seq = [
            (("fwd", "back"), 0, ("back", "fwd")),
            (("fwd", "back"), 1, ("back", "fwd")),
            (("stand", "up"), 0, ("hang", "hang")),
            (("back", "up"), -1, ("fwd", "back")),
            (("back", "fwd"), 0, ("fwd", "back")),
            (("back", "fwd"), 1, ("fwd", "back")),
            (("up", "stand"), 0, ("hang", "hang")),
            (("up", "back"), -1, ("back", "fwd")),
        ]
        tails = [2, 3, 3, 2, 2, 3, 3, 2]
        ponies = [1, 1, 0, 1, 1, 1, 0, 1]
        for (legs, bob, arms), tl, pn in zip(seq, tails, ponies):
            frames.append(body(d, legs=legs, bob=bob, arms=arms, tail=tl, pony=pn))
        return frames
    seq = [
        (("stand", "lift"), 0, ("fwd", "back")),
        (("stand", "lift"), 1, ("fwd", "back")),
        (("stand", "stand"), 0, ("fwd", "back")),
        (("stand", "stand"), -1, ("hang", "hang")),
        (("lift", "stand"), 0, ("back", "fwd")),
        (("lift", "stand"), 1, ("back", "fwd")),
        (("stand", "stand"), 0, ("back", "fwd")),
        (("stand", "stand"), -1, ("hang", "hang")),
    ]
    # scarf end and ponytail swing to the side of the leg that just pushed off, one frame late
    tails = [0, 1, 1, 1, 0, 2, 2, 2] if d == "up" else [0, 1, 2, 1, 0, 1, 2, 1]
    ponies = [0, 1, 1, 1, 0, 2, 2, 2]
    for (legs, bob, arms), tl, pn in zip(seq, tails, ponies):
        frames.append(body(d, legs=legs, bob=bob, arms=arms, tail=tl, pony=pn))
    return frames


def combo(d, step, with_tool=True):
    """4 key poses: wind-up, smear, strike, recover. Step 3 is the big finisher."""
    t = (lambda a: pick(a)) if with_tool else (lambda a: None)
    if d == "side":
        if step == 1:  # overhead chop forward
            return [
                body(d, arms=("up", "up"), lean=-1, tool=t(7), tool_at=(14, 3), back_pick=False, tail=1),
                body(d, arms=("reach", "reach"), tool=t(1), tool_at=(27, 6), back_pick=False, smear=SMEAR["side_over"] if with_tool else None, smear_at=(24, 8), tail=2),
                body(d, arms=("reach", "reach"), bob=1, lean=1, tool=t(3), tool_at=(30, 22), back_pick=False, tail=3),
                body(d, arms=("fwd", "fwd"), tool=t(2), tool_at=(29, 22), back_pick=False, tail=2),
            ]
        if step == 2:  # horizontal sweep
            return [
                body(d, arms=("back", "back"), lean=-1, tool=t(6), tool_at=(5, 23), back_pick=False, tail=1, tool_front=False),
                body(d, arms=("reach", "reach"), tool=t(2), tool_at=(27, 21), back_pick=False, smear=SMEAR["side_sweep"] if with_tool else None, smear_at=(26, 19), tail=2),
                body(d, arms=("reach", "reach"), lean=1, tool=t(2), tool_at=(30, 22), back_pick=False, tail=3),
                body(d, arms=("fwd", "fwd"), tool=t(3), tool_at=(28, 24), back_pick=False, tail=2),
            ]
        return [  # finisher: leap up, huge arc, slam into the ground with dust
            body(d, arms=("up", "up"), bob=-2, lean=-1, tool=t(7), tool_at=(13, 0), back_pick=False, tail=0, legs=("up", "stand")),
            body(d, arms=("reach", "reach"), bob=-1, tool=t(1), tool_at=(28, 4), back_pick=False, smear=SMEAR["big"] if with_tool else None, smear_at=(18, 2), tail=3),
            body(d, arms=("reach", "reach"), bob=2, lean=2, tool=t(4), tool_at=(32, 30), back_pick=False, tail=3, legs=("fwd", "back"),
                 extra=[(DUST, 31, 41)] if with_tool else None),
            body(d, arms=("fwd", "fwd"), bob=1, lean=1, tool=t(3), tool_at=(30, 28), back_pick=False, tail=2, legs=("fwd", "back")),
        ]
    if d == "down":
        if step == 1:
            return [
                body(d, arms=("up", "up"), tool=t(0), tool_at=(20, 0), back_pick=False, tail=1, tool_front=False),
                body(d, arms=("fwd", "fwd"), tool=t(0), tool_at=(20, 2), back_pick=False, smear=SMEAR["down_over"] if with_tool else None, smear_at=(18, 4), tail=2),
                body(d, arms=("fwd", "fwd"), bob=1, tool=fv.vflip(PICK_V) if with_tool else None, tool_at=(20, 29), back_pick=False, tail=2),
                body(d, arms=("fwd", "fwd"), tool=fv.vflip(PICK_V) if with_tool else None, tool_at=(20, 28), back_pick=False, tail=1),
            ]
        if step == 2:
            return [
                body(d, arms=("fwd", "back"), lean=-1, tool=t(6), tool_at=(5, 26), back_pick=False, tail=1),
                body(d, arms=("fwd", "fwd"), tool=t(4), tool_at=(20, 29), back_pick=False, smear=SMEAR["down_sweep"] if with_tool else None, smear_at=(17, 36), tail=2),
                body(d, arms=("back", "fwd"), lean=1, tool=t(2), tool_at=(32, 26), back_pick=False, tail=2),
                body(d, arms=("hang", "fwd"), tool=t(3), tool_at=(30, 28), back_pick=False, tail=1),
            ]
        return [
            body(d, arms=("up", "up"), bob=-2, tool=t(0), tool_at=(20, -2), back_pick=False, tail=0, tool_front=False),
            body(d, arms=("fwd", "fwd"), bob=-1, tool=t(0), tool_at=(20, 0), back_pick=False, smear=SMEAR["big"] if with_tool else None, smear_at=(16, 2), tail=2),
            body(d, arms=("fwd", "fwd"), bob=2, tool=fv.vflip(PICK_V) if with_tool else None, tool_at=(20, 33), back_pick=False, tail=2,
                 extra=[(DUST, 20, 42)] if with_tool else None),
            body(d, arms=("fwd", "fwd"), bob=1, tool=fv.vflip(PICK_V) if with_tool else None, tool_at=(20, 31), back_pick=False, tail=1),
        ]
    # up: the swing goes away from the viewer, the pick mostly above her head
    if step == 1:
        return [
            body(d, arms=("hang", "hang"), bob=1, tool=fv.vflip(PICK_V) if with_tool else None, tool_at=(20, 28), back_pick=False, tail=1, tool_front=False),
            body(d, arms=("up", "up"), tool=t(0), tool_at=(20, 2), back_pick=False, smear=SMEAR["down_over"] if with_tool else None, smear_at=(18, 0), tail=2, tool_front=False),
            body(d, arms=("up", "up"), lean=0, tool=t(0), tool_at=(20, -1), back_pick=False, tail=2, tool_front=False),
            body(d, arms=("fwd", "fwd"), tool=t(0), tool_at=(20, 3), back_pick=False, tail=1, tool_front=False),
        ]
    if step == 2:
        return [
            body(d, arms=("back", "fwd"), lean=1, tool=t(2), tool_at=(32, 24), back_pick=False, tail=1, tool_front=False),
            body(d, arms=("up", "up"), tool=t(0), tool_at=(20, 0), back_pick=False, smear=SMEAR["down_sweep"] if with_tool else None, smear_at=(17, 6), tail=2, tool_front=False),
            body(d, arms=("fwd", "back"), lean=-1, tool=t(6), tool_at=(5, 22), back_pick=False, tail=2, tool_front=False),
            body(d, arms=("fwd", "hang"), tool=t(7), tool_at=(8, 18), back_pick=False, tail=1, tool_front=False),
        ]
    return [
        body(d, arms=("up", "up"), bob=-2, tool=t(0), tool_at=(20, -2), back_pick=False, tail=0, tool_front=False),
        body(d, arms=("up", "up"), bob=-1, tool=t(0), tool_at=(20, 0), back_pick=False, smear=SMEAR["big"] if with_tool else None, smear_at=(16, 0), tail=2, tool_front=False),
        body(d, arms=("up", "up"), bob=2, tool=t(0), tool_at=(20, 1), back_pick=False, tail=2, tool_front=False, extra=[(DUST, 20, 6)] if with_tool else None),
        body(d, arms=("fwd", "fwd"), bob=1, tool=t(0), tool_at=(20, 4), back_pick=False, tail=1, tool_front=False),
    ]


# ------------------------------------------------------------------------- the roll (dodge)
BALL = {
    # A curled body seen while rolling: back of the coat, tucked knees, arms round the shins,
    # scarf wrapping round. Hand drawn in 4 rotations (no rotation by code: pixel art breaks).
    0: P([
        "....rRRRr....",
        "..CCRRRRRCC..",
        ".CcCCCRRCCCd.",
        ".ccCCCCCRrCd.",
        "ccCCCCCCCRCdd",
        "cCCCCCCCCCCdd",
        "cCCCCCCCCdCdd",
        "HhCCCCCdSsTKd",
        "HhjCCdSSTTTKK",
        ".HhhsSSTTtKKk",
        "..HHSsTttKKk.",
        "...HHtttKkk..",
        ".....kkkk....",
    ]),
    1: P([
        ".....kKK.....",
        "...kKKKKTD...",
        "..kKKTTTTdD..",
        ".KKTTTSSdCD..",
        ".KTTtSSdCCCd.",
        "kTttsSCCCCCCd",
        "kTtdCCCCCCCCd",
        "jhddCCCCCCCcd",
        "hHCCCCCCCCcc.",
        "HhCRCCCCCcc..",
        ".HHRrCCCcc...",
        "...RRRRrc....",
        ".....rRR.....",
    ]),
}
BALL[2] = fv.rot90(BALL[0], 2)
BALL[3] = fv.rot90(BALL[1], 2)


def dodge(d):
    side = d == "side"
    tail_strip = TAIL_SIDE[3] if side else TAIL_UP[2]
    frames = [
        body(d, bob=2, squash=1, arms=("fwd", "fwd"), legs=("stand", "stand") if not side else ("fwd", "back"), tail=1),
    ]
    for k, rot in enumerate((0, 1, 2, 3)):
        ball = BALL[rot]
        x = 17 + (k * 2 - 3 if side else 0)
        y = 30 - (2 if k in (1, 2) else 0)
        c = fv.compose([(tail_strip, x - tail_strip.w + 4, y + 3) if side else (tail_strip, x + 9, y - 4), (ball, x, y)])
        frames.append(fv.finish(c, DARK, RIM, rim_side=-1, shadow_rx=7))
    frames.append(body(d, bob=1, arms=("out", "hang") if not side else ("fwd", "back"), legs=("stand", "stand") if not side else ("back", "fwd"), tail=3 if side else 2))
    return frames


def hurt(d):
    hurt_head = HEAD_HURT[d]
    if d == "side":
        return [body(d, head=hurt_head, lean=-2, bob=1, arms=("back", "back"), tail=1, pony=2),
                body(d, head=hurt_head, lean=-1, arms=("hang", "back"), tail=2, pony=1)]
    return [body(d, head=hurt_head, bob=1, arms=("out", "out") if False else ("back", "back"), tail=2),
            body(d, head=hurt_head, arms=("hang", "hang"), tail=1)]


def main():
    if os.path.exists(OUT) and "--force" not in sys.argv:
        print(f"{OUT} exists (hand edits?); use --force to overwrite")
        return
    pxl = PxlFile("ASSET-001 ASSET-002 chr_innkeeper_v2", "sheet",
                  "the-last-hearth/assets/characters/innkeeper/chr_innkeeper_v2", (48, 48))
    pxl.fps = ["walk=12", "dodge=14", "pick1=12", "pick2=12", "pick3=12", "attack=12"]
    order = ["idle", "walk", "attack", "pick1", "pick2", "pick3", "dodge", "hurt"]
    for action in order:
        for d in ("down", "up", "side"):
            frames = {
                "idle": idle, "walk": walk, "dodge": dodge, "hurt": hurt,
                "attack": lambda dd: combo(dd, 1, with_tool=False),
                "pick1": lambda dd: combo(dd, 1), "pick2": lambda dd: combo(dd, 2), "pick3": lambda dd: combo(dd, 3),
            }[action](d)
            for i, canvas in enumerate(frames):
                pxl.add(f"{action} {d} {i}", canvas)
    pxl.save(OUT, "ASSET-001/002 Maren, Phong cách v2 (48x48). Grid characters: tools/pixel_art/palette.py.\n"
             "Cells: '<action> <dir> <frame>'. Key poses drawn by draw_maren_v2.py, then edited by hand.")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
