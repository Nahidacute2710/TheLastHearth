#!/usr/bin/env python3
"""Lô D2: the three Forest keepers, same way as the five miners (draw_named_workers.py).

Runa: moss hood with a jay feather, bill-hook. Osk: broad, wolf-fur collar, felling axe. Linnet: the
youngest, a straw-coloured braid and a map tube; the Elder Root holds her, so she has no Hollow sheet.
Writes enemies/enm_worker_<id>_v2.pxl and characters/chr_worker_<id>_v2.pxl (--force overwrites).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import draw_named_workers as nw  # noqa: E402
import draw_hollow_miner_v2 as hm  # noqa: E402
import draw_npcs_v2 as npc  # noqa: E402
import palette as pal  # noqa: E402
from canvas import PxlFile  # noqa: E402

nw.G.update({"l": pal.ASH_LIGHT, "v": pal.WARM_SHADOW, "q": pal.CLOTH_MOSS, "Q": pal.MOSS_STONE, "y": pal.WOOD_LIGHT, "B": pal.CLOTH_BLUE, "u": pal.HOLLOW_GLOW_DEEP})
P = nw.P
HOOD = {
    "down": P(["....qqqq...B", "..qqqqqqqqB.", ".qqqQqqqqBq.", ".qqQQQQQQqq.", "qqQ......Qqq", "qQ........Qq", "qQ........Qq", "qqQ......Qqq", ".qqq....qqq."]),
    "up": P(["....qqqq...B", "..qqqqqqqqB.", ".qqqQqqqqBq.", ".qqqqqQqqqq.", "qqqqqqqqqqqq", "qqqQqqqqQqqq", "qqqqqqqqqqqq", ".qqqqQqqqqq.", ".Qqqqqqqqqq.", "..QqqqqqqQ.."]),
    "side": P(["...qqqqq...", ".qqqqqqqqB.", "qqqQqqqqqqB", "qqqqQQQQQQ.", "qqqQ.......", "qqqQ.......", "qqqqQ......", ".qqqqQ.....", ".Qqqqq....."]),
}
FUR = {
    "down": P(["..zz......zz..", ".zZzzz..zzzZz.", "zzzxzzzzzzxzzz", "zZzzzxzzxzzzZz", ".zz.zzZZzz.zz."]),
    "side": P(["zzz.......", "zZzzzz....", "zzzxzzzzz.", ".zZzzxzzZz", "..zz.zzz.."]),
}
FUR["up"] = FUR["down"]
AXE = {
    "low": P(["w.......", ".w......", "..v..M..", "...w.MM.", "....wMMl", "...MMMMl", ".....MM."]),
    "high": P([".lMM....", ".lMMMw..", "..MMw...", "...v....", "..w.....", ".w......", "w......."]),
    "strike": P(["w........", ".ww......", "...vw....", ".....ww..", "....MMwM.", ".....MMM.", "......lll"]),
    "v": P(["lMM..", "lMMw.", "lMMw.", "...v.", "...w.", "...w.", "...v."]),
}
_gear = nw.gear


def gear(who, d, hx, hy):
    if who == "runa":
        return [], [(HOOD[d], hx - 1, hy - 2)]
    if who == "osk":
        return [], [(FUR[d], hx - (2 if d != "side" else 5), hy + 7)]
    return _gear(who, d, hx, hy)


nw.gear = gear
FACE = {
    "runa": P(["....qqqq...B", "..qqqqqqqqB.", ".qqqQqqqqBq.", ".qQbbbbbbQq.", "qqbSSSSSSbqq", "qQSeSSSSeSQq", "qQSSSSSSSSQq", "qq.sSrrSs.qq", ".qq.ssss.qq."]),
    "osk": P(["............", "..DDDDDDDD..", ".DDbDDDDbDD.", ".DSSSSSSSSD.", ".SSeSSSSeSS.", ".DSSSssSSSD.", ".DDDDssDDDD.", ".DDbDDDDbDD.", "..DDDDDDDD..", "...DDbbDD..."]),
    "linnet": P(["....yyyy....", "..yyyyyyyy..", ".yywyyyywyy.", ".ywSSSSSSwy.", ".ySeSSSSeSy.", ".ySSSSSSSSy.", "..SSSrrSSS..", "...sSSSSs.y.", "..........yw", "..........yy", "..........wy", "..........y."]),
}
COATS = {"runa": (pal.MOSS_STONE, pal.CLOTH_MOSS), "osk": (pal.BRICK, pal.WOOD_DARK), "linnet": (pal.CLOTH_MOSS, pal.MOSS_STONE)}
_compose = nw._compose


def person(who, bob=0, blink=False, arm_dy=0):
    """nw.person with the keeper's own things on top."""
    import figure_v2 as fv
    main, dark = COATS[who]
    torso, arm = npc.OLD_MINER["torso"].copy(), npc.ARM["U"].copy()
    for part in (torso, arm):
        part.recolor({pal.CLOTH_BLUE: main, npc.M["u"]: dark})
    head = FACE[who].copy()
    if blink:
        head.recolor({pal.ASH_BLACK: pal.SKIN_DARK})
    ty = 22 + bob + (1 if who == "linnet" else 0)
    layers = [(npc.LEGS, 19, 35)]
    if who == "linnet":
        layers = [(nw.ROLL, 31, ty - 7)] + layers
    layers += [(torso, 17, ty), (arm, 15, ty + 1 + arm_dy), (arm, 31, ty + 1 + arm_dy, True)]
    if who == "osk":
        layers.append((FUR["down"], 17, ty - 2))
    layers.append((head, 18, ty - (9 if who == "linnet" else head.h) + 1 + (1 if who == "osk" else 0)))
    return fv.finish(fv.compose(layers), npc.DARK, npc.RIM, rim_side=-1, shadow_rx=8)


def main():
    if os.path.exists(os.path.join(nw.SRC, "enemies", "enm_worker_runa_v2.pxl")) and "--force" not in sys.argv:
        print("exists (hand edits?); use --force to overwrite")
        return
    for name, grid in AXE.items():
        hm.PICK[name] = hm.P(["".join(ch if ch in "lMmwv" else "." for ch in row) for row in _rows(grid)])
    for who in FACE:
        if who != "linnet":
            nw.hollow(who)
        pxl = PxlFile(f"ASSET-161 chr_worker_{who}_v2", "sheet", f"the-last-hearth/assets/characters/workers/chr_worker_{who}_v2", (48, 48))
        pxl.fps = ["idle=4"]
        for i, c in enumerate(npc.breathing(lambda bob=0, blink=False, arm_dy=0, w=who: person(w, bob, blink, arm_dy))):
            pxl.add(f"idle down {i}", c)
        pxl.save(os.path.join(nw.SRC, "characters", f"chr_worker_{who}_v2.pxl"), f"D2: {who}, at the bar (draw_keepers.py).")
        print("wrote", who)


def _rows(grid):
    back = {pal.STONE_LIGHT: "M", pal.WOOD_LIGHT: "w", None: "."}
    return ["".join(back.get(grid.get(x, y), "l" if grid.get(x, y) is not None else ".") for x in range(grid.w)) for y in range(grid.h)]


if __name__ == "__main__":
    main()
