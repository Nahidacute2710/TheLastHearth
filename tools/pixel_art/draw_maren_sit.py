#!/usr/bin/env python3
"""D5: Maren sitting at a table, seen from the side (the soup and the last morning).

Writes source_art/pixel/characters/chr_innkeeper_sit_v2.pxl from the parts of draw_maren_v2.py: her
chair under her, coat hanging over the seat, the pickaxe left at the door. Her bowl stands on the
table in front of her, so `eat` only lifts the spoon. Same rule as the other sheets: once the .pxl
exists it is the source of truth (--force overwrites hand edits).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import draw_maren_v2 as maren  # noqa: E402
import figure_v2 as fv  # noqa: E402
import palette as pal  # noqa: E402
from canvas import Canvas, PxlFile  # noqa: E402

P = maren.P
OUT = os.path.join(maren.ROOT, "source_art", "pixel", "characters", "chr_innkeeper_sit_v2.pxl")
TORSO_Y = 26
FOOT = 45

THIGH = P(["TTTTTTTTT.", "TTTTTTTTTt", "TTTTTTTTTt", "tttttTTTTt"])
SHIN = P(["TTTt.", "TTTt.", "KKKk.", "KKKk.", "KKKKk", "kkkkk"])
COAT = P(["Cccccdd", "CcccDdd", ".cccDd.", "..cDd.."])
SPOON_LOW = P(["CCd....", "cCCd...", ".cCCdd.", "...dCSS", "....sSS"])
SPOON_MID = P(["CCd....", "cCCdSS.", ".cCCSSs", "..dd..."])
SPOON_HIGH = P([".....SS", "...dCSs", "CCdCCd.", "cCCCd..", ".cCd..."])


def chair():
    c = Canvas(48, 48)
    c.rect(15, TORSO_Y - 1, 2, FOOT - TORSO_Y + 1, pal.WOOD_DARK)          # back post and hind leg
    c.rect(15, TORSO_Y - 2, 3, 2, pal.WOOD_MID)
    c.rect(17, TORSO_Y + 4, 1, 2, pal.WOOD_MID)
    c.rect(15, FOOT - 5, 14, 2, pal.WOOD_MID)                               # seat
    c.rect(26, FOOT - 3, 2, 4, pal.WOOD_DARK)                               # front leg
    return c


def seated(bob=0, tail=0, arm=None, spoon=None, look=0, far_arm="s_fwd"):
    tx, ty = 19, TORSO_Y + bob
    hx, hy = 19 + look, ty - 11 + look
    tails = maren.TAIL_SIDE[tail]
    layers = [(chair(), 0, 0), (tails, tx + 2 - tails.w + 1, ty + 1), (maren.PONY["side"][0], hx - 2, hy + 3)]
    dark = maren.far(SHIN).copy()
    dark.recolor({pal.SLATE: pal.STONE_COLD, pal.STONE_COLD: pal.NIGHT})
    layers += [(maren.far(maren.ARM[far_arm]), tx + 4, ty + 3), (dark, 27, FOOT - 5), (maren.TORSO["side"], tx, ty)]
    layers += [(THIGH, 21, FOOT - 9), (SHIN, 29, FOOT - 5), (COAT, 19, FOOT - 9)]
    layers.append((maren.HEAD["side"], hx, hy))
    near = arm or maren.ARM["s_fwd"]
    ay = ty + (0 if near is SPOON_HIGH else 2)
    layers.append((near, tx + 3, ay))
    c = fv.compose(layers)
    if spoon is not None:
        x, y = spoon
        c.line(x, y + bob, x + 3, y - 1 + bob, pal.METAL)
        c.set(x + 3, y - 1 + bob, pal.FIRE_ORANGE)
    return fv.finish(c, maren.DARK, maren.RIM, rim_side=-1, shadow_rx=9)


def main():
    if os.path.exists(OUT) and "--force" not in sys.argv:
        print(OUT, "exists (hand edits?); use --force to overwrite")
        return
    pxl = PxlFile("ASSET-190 chr_innkeeper_sit_v2", "sheet", "the-last-hearth/assets/characters/innkeeper_sit/chr_innkeeper_sit_v2", (48, 48))
    pxl.fps = ["sit=3", "eat=4", "bow=2"]
    anims = {
        "sit": [seated(), seated(bob=1), seated(bob=1, tail=0), seated()],
        "eat": [seated(arm=SPOON_LOW, spoon=(29, 32)), seated(arm=SPOON_MID, spoon=(29, 29)), seated(arm=SPOON_HIGH, spoon=(29, 25)), seated(arm=SPOON_MID, spoon=(29, 29))],
        "bow": [seated(look=1), seated(look=1, bob=1)],                    # looks down at the table
    }
    for action, frames in anims.items():
        for i, c in enumerate(frames):
            pxl.add("%s - %d" % (action, i), c)
    pxl.save(OUT, "ASSET-190 Maren seated, side view, D5 (48x48).")
    print("wrote", OUT)


if __name__ == "__main__":
    main()
