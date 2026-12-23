#!/usr/bin/env python3
"""Bootstraps ASSET-001/002 chr_innkeeper (Maren) 32x32: idle, walk, attack, pickaxe combo, dodge, hurt.

Writes source_art/pixel/characters/chr_innkeeper.pxl (kind sheet). That file is the source of
truth: once it exists, edit it by hand and run build_art.py; run this again only with --force,
which overwrites hand edits.

Look (ASSET_GUIDELINES 8.1): short dark hair tied back, dark red scarf, worn brown leather coat,
satchel, sturdy boots. Light from the top-left: left edges light, right edges shaded.
Feet stand on row 29 so the sprite's bottom-centre sits on the body origin (offset (0, -16)).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import figure as fg  # noqa: E402
import palette as pal  # noqa: E402
from canvas import PxlFile  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "source_art", "pixel", "characters", "chr_innkeeper.pxl")

M = {
    "H": pal.WARM_SHADOW, "h": pal.WOOD_DARK,           # hair
    "S": pal.SKIN_LIGHT, "s": pal.SKIN_DARK,             # skin
    "e": pal.ASH_BLACK,                                  # eyes
    "R": pal.WINE, "r": pal.EMBER_RED, "q": pal.WARM_SHADOW,  # scarf
    "C": pal.WOOD_MID, "c": pal.WOOD_LIGHT, "D": pal.BRICK, "d": pal.WOOD_DARK,  # leather coat
    "B": pal.WOOD_DARK, "g": pal.ASH_LIGHT,              # belt, buckle
    "P": pal.BRICK, "p": pal.WOOD_DARK,                  # satchel
    "T": pal.STONE_COLD, "t": pal.NIGHT,                 # trousers
    "K": pal.WOOD_DARK, "k": pal.WARM_SHADOW,            # boots
}

HEAD = {
    "down": [
        "..HHHHHH..",
        ".HhhhhhhH.",
        "HhhHhhHHHH",
        "HhHSSSSHHH",
        "HHSSSSSSsH",
        "HSSeSSeSsH",
        "HSSeSSeSsH",
        ".HSSSSSsH.",
        "..sSSSss..",
    ],
    "up": [
        "..HHHHHH..",
        ".HhhhhhhH.",
        "HhhhhhhHHH",
        "HhhhhHHHHH",
        "HhhhHHHHHH",
        "HHhHHhHHHH",
        "HHHhHHHHHH",
        ".HHHrrHHH.",
        "..sHhHHs..",
    ],
    "side": [
        "..HHHHH...",
        ".HhhhhhH..",
        "HhhhhhHHH.",
        "HhhhHSSSH.",
        "hhhHSSSSS.",
        "HHHHSSSeS.",
        "rHHsSSSeSS",
        "HHHHSSSSS.",
        ".H.HsSSs..",
    ],
}
# Eyes squeezed shut when hit.
HURT_EYES = {"down": ("HSSeSSeSsH", "HSSSSSSSsH", "HseeSeesSH"), "side": ("HHHHSSSeS.", "HHHHSSSSS.", "HHHHSSees.")}

TORSO = {
    "down": [
        ".rRRRRRRq.",
        "cCrRRRRqCD",
        "cCCRRqCCCD",
        "cCCCRqCCCD",
        "cCCCRRCCCD",
        "cCCCqCCCCD",
        "BBBBgBBBBB",
        "cCCCdCCCCD",
        "cCCCdCCCDD",
        ".cCCdCCDD.",
    ],
    "up": [
        ".rRRRRRRq.",
        "cCRRRRRRqD",
        "cCCdCCCCdD",
        "cCCCdCCdCD",
        "cCCCCddCCD",
        "cCCCCdCCCD",
        "BBBBBBBBBB",
        "cCCCCdCCCD",
        "cCCCCdCCDD",
        ".cCCCdCDD.",
    ],
    "side": [
        ".rRRRRq.",
        "cCrRRqCD",
        "cCCRqCCD",
        "cCCCqCCD",
        "pPPCCCCD",
        "PPPCCCCD",
        "BPPBBBgB",
        "cCCCCCCD",
        "cCCCCCDD",
        ".cCCCDD.",
    ],
}

HEAD_TOP = 6
TORSO_TOP = 15
HIP = 25
FOOT = 29


def legs(c, d, a=0, b=0, crouch=0):
    """Legs. down/up: a, b = how far each foot is lifted. side: a, b = stride offsets (+ forward)."""
    hip = HIP + crouch
    if d in ("down", "up"):
        for x, lift in ((12, a), (17, b)):
            foot = FOOT - lift
            for y in range(hip, foot + 1):
                is_boot = y >= foot - 1
                c.set(x, y, pal.WOOD_DARK if is_boot else pal.STONE_COLD)
                c.set(x + 1, y, pal.WOOD_DARK if is_boot else pal.STONE_COLD)
                c.set(x + 2, y, pal.WARM_SHADOW if is_boot else pal.NIGHT)
        return
    # Side view: two legs from the hip, the back one darker.
    for off, back in ((b, True), (a, False)):
        x0, x1 = 15, 15 + off
        lift = 1 if back and off > 0 else 0
        foot = FOOT - lift
        for y in range(hip, foot + 1):
            t = (y - hip) / max(foot - hip, 1)
            x = round(x0 + (x1 - x0) * t)
            is_boot = y >= foot - 1
            main = (pal.WARM_SHADOW if back else pal.WOOD_DARK) if is_boot else (pal.NIGHT if back else pal.STONE_COLD)
            c.set(x, y, main)
            c.set(x + 1, y, main)
            c.set(x + 2, y, pal.WARM_SHADOW if is_boot else pal.NIGHT)
        if not back or True:
            c.set(x1 + 3, foot, pal.WARM_SHADOW if back else pal.WOOD_DARK)  # boot toe points forward


def head(c, d, dx=0, dy=0, hurt=False):
    rows = list(HEAD[d])
    if hurt and d in HURT_EYES:
        open_row, plain, shut = HURT_EYES[d]
        rows = [plain if r == open_row else r for r in rows]
        rows[5] = shut
    x = 11 if d != "side" else 11
    c.paste(fg.part(rows, M), x + dx, HEAD_TOP + dy)


def torso(c, d, dx=0, dy=0):
    x = 11 if d != "side" else 12
    c.paste(fg.part(TORSO[d], M), x + dx, TORSO_TOP + dy)


def arm(c, sx, sy, hx, hy, far=False):
    coat, shade = (pal.BRICK, pal.WOOD_DARK) if far else (pal.WOOD_MID, pal.BRICK)
    fg.limb(c, sx, sy, hx, hy, coat, shade)
    c.set(hx, hy + 1, pal.SKIN_LIGHT)
    c.set(hx + 1, hy + 1, pal.SKIN_DARK)


def body(d, bob=0, legs_ab=(0, 0), hands=None, tool=None, crouch=0, hurt=False, head_dx=0, lean=0):
    """One frame. hands: ((x, y), (x, y)) for the left/right (or far/near) hand."""
    c = fg.new()
    y = bob + crouch
    if d in ("down", "up"):
        hl, hr = hands or ((9, 22), (22, 22))
        far_tool = d == "up"
        if tool and far_tool:
            fg.pickaxe(c, tool[0], tool[1] + y, tool[2])
        legs(c, d, *legs_ab, crouch=crouch)
        torso(c, d, lean, y)
        head(c, d, head_dx + lean, y, hurt)
        arm(c, 10 + lean, 16 + y, hl[0], hl[1] + y, far=d == "up")
        arm(c, 20 + lean, 16 + y, hr[0], hr[1] + y, far=d == "up")
        if tool and not far_tool:
            fg.pickaxe(c, tool[0], tool[1] + y, tool[2])
            # Hands over the handle.
            c.set(tool[0], tool[1] + y, pal.SKIN_LIGHT)
    else:
        hf, hn = hands or ((14, 23), (16, 23))
        arm(c, 15 + lean, 16 + y, hf[0], hf[1] + y, far=True)
        legs(c, d, *legs_ab, crouch=crouch)
        torso(c, d, lean, y)
        head(c, d, head_dx + lean, y, hurt)
        if tool:
            fg.pickaxe(c, tool[0], tool[1] + y, tool[2])
        arm(c, 16 + lean, 16 + y, hn[0], hn[1] + y)
        if tool:
            c.set(tool[0], tool[1] + y, pal.SKIN_LIGHT)
    return fg.finish(c)


def ball(d, phase):
    """Dodge roll: Maren tucked into a ball, hair patch rotating with the roll."""
    c = fg.new()
    c.ellipse(16, 23, 7, 6.5, pal.WOOD_MID)
    c.ellipse(15, 22, 5, 4.5, pal.WOOD_LIGHT)
    c.ellipse(16.5, 23.5, 5, 4.5, pal.WOOD_MID)
    c.rect(19, 24, 3, 3, pal.BRICK)
    spots = {
        "down": [((13, 17), (19, 17)), ((10, 21), (13, 27))],
        "up": [((13, 17), (19, 17)), ((19, 21), (22, 26))],
        "side": [((18, 17), (22, 20)), ((19, 25), (22, 28))],
    }[d][phase]
    (x0, y0), (x1, y1) = spots
    c.ellipse((x0 + x1) / 2, (y0 + y1) / 2, max((x1 - x0) / 2, 2), max((y1 - y0) / 2, 2), pal.WARM_SHADOW)
    c.set(x0 + 1, y0 + 1, pal.WOOD_DARK)
    # Scarf band and a boot across the roll.
    c.line(10, 24 - phase, 22, 21 + phase, pal.WINE)
    c.line(10, 25 - phase, 22, 22 + phase, pal.EMBER_RED if phase else pal.WINE)
    bx, by = ((12, 27), (20, 27))[phase]
    c.rect(bx, by, 3, 2, pal.WOOD_DARK)
    return fg.finish(c, shadow_rx=7)


# --- animations --------------------------------------------------------------------------------
def idle(d):
    out = []
    for bob in (0, 0, 1, 1):
        if d == "side":
            hands = ((14, 23), (17, 23 - bob))
        else:
            hands = ((9, 22), (22, 22))
        out.append(body(d, bob=bob, hands=hands))
    return out


def walk(d):
    out = []
    bobs = (0, -1, 0, 0, -1, 0)
    if d in ("down", "up"):
        lifts = ((0, 0), (2, 0), (1, 0), (0, 0), (0, 2), (0, 1))
        for bob, (a, b) in zip(bobs, lifts):
            # The arm opposite the lifted foot swings forward (lower on screen when facing down).
            sw = 1 if b else (-1 if a else 0)
            hands = ((9, 22 + sw), (22, 22 - sw)) if d == "down" else ((9, 22 - sw), (22, 22 + sw))
            out.append(body(d, bob=bob, legs_ab=(a, b), hands=hands))
        return out
    strides = (3, 1, -1, -3, -1, 1)
    for bob, s in zip(bobs, strides):
        hands = ((15 + s // 2, 23), (16 - s, 22))
        out.append(body(d, bob=bob, legs_ab=(s, -s), hands=hands))
    return out


# Pickaxe combo poses per direction: (grip x, grip y, tool angle, hands, bob, lean).
# Step 1: chop from over the shoulder; step 2: backhand sweep; step 3: overhead slam (finisher).
COMBO = {
    "down": {
        1: [(21, 14, -60, ((19, 15), (21, 14)), 0, 1), (17, 24, 80, ((15, 23), (17, 24)), 1, 0), (12, 25, 120, ((11, 24), (13, 25)), 1, -1)],
        2: [(10, 22, 200, ((9, 21), (11, 22)), 0, -1), (20, 24, 30, ((18, 23), (20, 24)), 0, 1), (23, 20, -20, ((21, 20), (23, 20)), 0, 1)],
        3: [(16, 10, -95, ((14, 11), (17, 11)), -1, 0), (16, 25, 90, ((14, 24), (17, 24)), 2, 0), (16, 26, 90, ((14, 25), (17, 25)), 2, 0)],
    },
    "up": {
        1: [(21, 22, 60, ((19, 21), (21, 22)), 0, 1), (17, 13, -80, ((15, 14), (17, 13)), -1, 0), (12, 12, -120, ((11, 13), (13, 12)), 0, -1)],
        2: [(10, 19, 160, ((9, 19), (11, 19)), 0, -1), (20, 14, -30, ((18, 15), (20, 14)), 0, 1), (23, 17, 10, ((21, 17), (23, 17)), 0, 1)],
        3: [(16, 25, 95, ((14, 24), (17, 24)), 1, 0), (16, 11, -90, ((14, 12), (17, 12)), -1, 0), (16, 10, -90, ((14, 11), (17, 11)), 0, 0)],
    },
    "side": {
        1: [(14, 14, -130, ((13, 15), (14, 14)), 0, -1), (21, 20, 20, ((19, 20), (21, 20)), 1, 1), (21, 24, 70, ((19, 24), (21, 24)), 1, 1)],
        2: [(13, 23, 160, ((13, 22), (14, 23)), 0, -1), (21, 18, -20, ((19, 19), (21, 18)), 0, 1), (19, 14, -70, ((18, 15), (19, 14)), -1, 0)],
        3: [(15, 11, -110, ((14, 12), (15, 11)), -1, -1), (22, 22, 40, ((20, 22), (22, 22)), 2, 1), (22, 24, 70, ((20, 24), (22, 24)), 2, 1)],
    },
}


def combo(d, step, with_tool=True):
    out = []
    for gx, gy, angle, hands, bob, lean in COMBO[d][step]:
        legs_ab = (1, -1) if d == "side" and lean > 0 else (0, 0)
        out.append(body(d, bob=0, crouch=max(bob, 0), legs_ab=legs_ab, hands=hands,
                        tool=(gx, gy - max(bob, 0), angle) if with_tool else None, lean=lean,
                        head_dx=0))
    return out


def dodge(d):
    return [
        body(d, crouch=2, hands=((10, 22), (21, 22)) if d != "side" else ((17, 22), (19, 22))),
        ball(d, 0),
        ball(d, 1),
        body(d, crouch=1, hands=((9, 22), (22, 22)) if d != "side" else ((15, 23), (17, 23))),
    ]


def hurt(d):
    if d == "side":
        return [body(d, hurt=True, lean=-1, hands=((12, 19), (13, 20))),
                body(d, hurt=True, hands=((13, 21), (15, 22)))]
    return [body(d, hurt=True, bob=-1, hands=((7, 18), (24, 18))),
            body(d, hurt=True, hands=((8, 20), (23, 20)))]


def main():
    if os.path.exists(OUT) and "--force" not in sys.argv:
        print(f"{OUT} exists (hand edits?); use --force to overwrite")
        return
    pxl = PxlFile("ASSET-001 ASSET-002 chr_innkeeper", "sheet",
                  "the-last-hearth/assets/characters/innkeeper/chr_innkeeper", (32, 32))
    for d in ("down", "up", "side"):
        anims = {
            "idle": idle(d),
            "walk": walk(d),
            "attack": combo(d, 1, with_tool=False),
            "pick1": combo(d, 1),
            "pick2": combo(d, 2),
            "pick3": combo(d, 3),
            "dodge": dodge(d),
            "hurt": hurt(d),
        }
        for action, frames in anims.items():
            for i, canvas in enumerate(frames):
                pxl.add(f"{action} {d} {i}", canvas)
    # build_art wants each action's cells grouped; reorder by action then direction.
    order = ["idle", "walk", "attack", "pick1", "pick2", "pick3", "dodge", "hurt"]
    pxl.cells.sort(key=lambda cell: (order.index(cell[0].split()[0]), ["down", "up", "side"].index(cell[0].split()[1]), int(cell[0].split()[2])))
    pxl.save(OUT, "ASSET-001/002 Maren (chr_innkeeper). Grid characters: tools/pixel_art/palette.py.\n"
             "Cells: '<action> <dir> <frame>'. pick1-3 = Cuốc Chim combo steps (SpriteAnimator).")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
