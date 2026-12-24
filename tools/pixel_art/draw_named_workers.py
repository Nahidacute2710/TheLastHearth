#!/usr/bin/env python3
"""Lô D1: the five named workers of the Shift Log, 48x48, twice each.

Hollow (enemies/workers/enm_worker_<id>_v2): the Hollow Miner's or Thrower's poses with their own
gear on top: Harl broad with a candle on his hat, Wenna's red kerchief, Tam's two short picks,
Ilse's map roll and tape measure, Corr's long beard and the plank on his shoulder.
Themselves (characters/workers/chr_worker_<id>_v2): the same gear, warm, breathing at the bar.
Writes .pxl files (--force overwrites hand edits).
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import draw_hollow_miner_v2 as hm  # noqa: E402
import draw_npcs_v2 as npc  # noqa: E402
import figure_v2 as fv  # noqa: E402
import palette as pal  # noqa: E402
from canvas import PxlFile  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
SRC = os.path.join(ROOT, "source_art", "pixel")
G = {
    "O": pal.FIRE_YELLOW, "F": pal.FIRE_ORANGE, "x": pal.ASH_WHITE, "z": pal.ASH_LIGHT, "Z": pal.ASH, "k": pal.WARM_SHADOW,
    "R": pal.DANGER, "r": pal.WINE, "D": pal.WOOD_DARK, "W": pal.WOOD_MID, "w": pal.WOOD_LIGHT, "b": pal.BRICK,
    "m": pal.SLATE, "M": pal.STONE_LIGHT, "g": pal.GOLD, "P": pal.CLOTH_BLUE, "q": pal.CLOTH_MOSS,
    "S": pal.SKIN_LIGHT, "s": pal.SKIN_DARK, "e": pal.ASH_BLACK, "H": pal.WOOD_DARK, "h": pal.WARM_SHADOW,
}


def P(rows):
    return fv.part(rows, G)


CANDLE = P([".O.", "OFO", ".x.", ".x.", "zxz"])
KERCHIEF = {
    "down": P(["..RRRRRR..", ".RRrRRRRR.", "RRRRRRrRRR", "RrrrrrrrrR", "R........R"]),
    "up": P(["..RRRRRR..", ".RRRRrRRR.", "RRRRRRRRRR", "RRRrRRRRrR", "rRRRrrRRRr", ".rRRrrRRr.", "...rRRr...", "...R..R...", "..Rr..rR.."]),
    "side": P(["..RRRRR...", ".RRrRRRR..", "RRRRRRrRR.", "rrrrrrrrrr", "Rr........", ".RR.......", "R.r......."]),
}
TAPE = P([".gg.", "gkkg", "gkkg", ".gg."])
ROLL = P(["....xz.", "...xxzx", "..xxbx.", ".xxbx..", "xxzx...", "zxx....", ".z....."])
PICK2 = P([".MMm.", "Mk.wm", "m..W.", "...W.", "...w."])
BEARD = {
    "down": P(["zz....zz", "zzzzzzzz", ".zzxxzz.", ".zzxzzz.", "..zxzz..", "..zzzZ..", "...zZ...", "...z...."]),
    "side": P(["zz.zzz", ".zzxzz", ".zzxzZ", "..zxz.", "..zzZ.", "...zZ.", "...z.."]),
}
PLANK = P(["wwwwwwwwwwwwwwwwwwww", "WWWbWWWWWWWWWbWWWWWW", "DDDDDDDDDDDDDDDDDDDD"])
SHOULDERS = P([".DWWWWWWWWWWD.", "DWWwWWWWWWwWWD", "DWW........WWD", "DD..........DD"])

_seen = {}
_compose = fv.compose
_tilt = hm.tilt


def _mark_tilt(c, *args, **kw):
    out = _tilt(c, *args, **kw)
    _seen["head"] = out
    return out


def gear(who, d, hx, hy):
    """Extra layers over a head whose top-left is (hx, hy); torso starts 8 lower."""
    ty = hy + 8
    if who == "harl":
        over = [(CANDLE, hx + 3, hy - 4)]
        return [(SHOULDERS, hx - 2 if d != "side" else hx - 7, ty)], over
    if who == "wenna":
        return [], [(KERCHIEF[d], hx, hy - (0 if d != "up" else 0))]
    if who == "tam":
        if d == "side":                          # both strapped across the back
            return [(PICK2, hx - 9, ty - 4), (PICK2, hx - 6, ty - 5)], []
        return [], [(PICK2, hx - 5, ty - 1), (PICK2, hx + 9, ty - 1, True)]
    if who == "ilse":
        back = [(ROLL, hx + 5, ty - 6), (ROLL, hx + 7, ty - 4)]
        if d == "side":
            back = [(ROLL, hx - 7, ty - 5), (ROLL, hx - 5, ty - 6)]
        if d == "up":
            return [], back + [(TAPE, hx + 1, ty + 10)]
        return back, [(TAPE, hx + (0 if d == "side" else 1), ty + 9)]
    # corr
    beard = [] if d == "up" else [(BEARD[d], hx + (3 if d == "side" else 1), hy + 7)]
    return [], beard + [(PLANK, hx - 9 if d != "side" else hx - 12, ty)]


def dress(who):
    def compose(layers, size=fv.SIZE):
        d, spot, at = None, None, 0
        for n, layer in enumerate(layers):
            if layer is None:
                continue
            for k in ("side", "down", "up"):
                if layer[0] is hm.HEAD[k]:
                    d, spot, at = k, layer, n
            if layer[0] is _seen.get("head"):
                d, spot, at = _seen["d"], layer, n
        if spot is None:
            return _compose(layers, size)
        under, over = gear(who, d, spot[1], spot[2])
        # shoulders and rolls go right under the head, the rest on top of everything
        return _compose(list(layers[:at]) + under + list(layers[at:]) + over, size)
    return compose


def hollow(who):
    fv.compose = dress(who)
    hm.tilt = _mark_tilt
    path = os.path.join(SRC, "enemies", f"enm_worker_{who}_v2.pxl")
    pxl = PxlFile(f"ASSET-153 enm_worker_{who}_v2", "sheet", f"the-last-hearth/assets/enemies/workers/enm_worker_{who}_v2", (48, 48))
    pxl.fps = ["death=14", "walk=10"]
    for action, make in (("idle", hm.idle), ("walk", hm.walk), ("windup", hm.windup), ("attack", hm.attack), ("hurt", hm.hurt), ("stunned", hm.stunned)):
        for d in ("down", "up", "side"):
            _seen["d"] = d
            for i, c in enumerate(make(d)):
                pxl.add(f"{action} {d} {i}", c)
    _seen["d"] = "side"
    for i, c in enumerate(hm.death()):
        pxl.add(f"death - {i}", c)
    pxl.save(path, f"D1: {who}, turned Hollow (draw_named_workers.py).")
    fv.compose = _compose
    hm.tilt = _tilt


# ------------------------------------------------------------------------- themselves, at the bar
FACE = {
    "harl": P(["..DDDDDDDD..", ".DWWWWWWWWD.", "DDDDDDDDDDDD", ".HSSSSSSSSH.", ".HSeSSSSeSH.", ".SSSSssSSSS.", "..SHHHHHHS..", "..sHHHHHHs..", "...HHHHHH..."]),
    "wenna": P(["...RRRRRR...", "..RRrRRRRR..", ".RRRRRRrRRR.", ".RrrrrrrrrR.", ".bSSSSSSSSb.", ".bSeSSSSeSb.", ".bSSSSSSSSb.", ".bsSSrrSSsb.", ".b.sSSSSs.b.", ".bb......bb."]),
    "tam": P(["............", "...wwWww....", "..wwwwwwww..", ".wwWwwwwWww.", ".wSSSSSSSSw.", ".wSeSSSSeSw.", "..SSSSSSSS..", "..sSbbbbSs..", "...sSSSSs..."]),
    "ilse": P(["...mmmmmm...", "..mmmmmmmm..", ".mmhmmmmmmm.", ".mSSSSSSSSm.", ".mSMeSSMeSm.", ".mSSMSSMSSm.", ".mSSSSSSSSm.", "..sSSssSSs..", "mm.sSSSSs.mm", "mm........mm"]),
    "corr": P(["..zzzzzzzz..", ".zzSSSSSSzz.", ".zSSSSSSSSz.", ".zzzSSSSzzz.", ".SSeSSSSeSS.", ".zSSSssSSSz.", ".zzzzsszzzz.", ".zzzzzzzzzz.", "..zzxzzxzz..", "..zzzxxzzz..", "...zxzzxz...", "...zzzzzz...", "....zzZZ....", ".....zZ.....", ".....z......"]),
}
COAT = {"harl": (pal.WOOD_MID, pal.WOOD_DARK), "wenna": (pal.CLOTH_MOSS, pal.MOSS_STONE), "tam": (pal.CLOTH_BLUE, pal.SLATE),
        "ilse": (pal.WINE, pal.WARM_SHADOW), "corr": (pal.ASH, pal.SLATE)}


def person(who, bob=0, blink=False, arm_dy=0):
    main, dark = COAT[who]
    torso = npc.OLD_MINER["torso"].copy()
    torso.recolor({pal.CLOTH_BLUE: main, npc.M["u"]: dark})
    arm = npc.ARM["U"].copy()
    arm.recolor({pal.CLOTH_BLUE: main, npc.M["u"]: dark})
    head = FACE[who].copy()
    if blink:
        head.recolor({pal.ASH_BLACK: pal.SKIN_DARK})
    low = 2 if who == "tam" else 0           # Tam is a head shorter than the rest
    ty = 22 + bob + low
    hx, hy = 18, ty - head.h + (1 if who != "corr" else 6)
    layers = [(npc.LEGS, 19, 35), (torso, 17, ty)]
    if who == "ilse":
        layers = [(ROLL, 30, ty - 8), (ROLL, 32, ty - 5)] + layers
    if who == "harl":
        layers.append((SHOULDERS, 17, ty))
    layers += [(arm, 15, ty + 1 + arm_dy), (arm, 31, ty + 1 + arm_dy, True), (head, hx, hy)]
    if who == "harl":
        layers.append((CANDLE, 22, hy - 5))
    if who == "tam":
        layers += [(PICK2, 11, ty + 6), (PICK2, 32, ty + 6, True)]
    if who == "ilse":
        layers.append((TAPE, 18, ty + 10))
    if who == "wenna":
        layers.append((P([".zz.", "zZZz", ".zz."]), 32, ty + 9))
    if who == "corr":
        layers.append((npc.OLD_MINER["mug"], 31, ty + 8 + arm_dy))
    return fv.finish(fv.compose(layers), npc.DARK, npc.RIM, rim_side=-1, shadow_rx=8)


def main():
    if os.path.exists(os.path.join(SRC, "enemies", "enm_worker_harl_v2.pxl")) and "--force" not in sys.argv:
        print("exists (hand edits?); use --force to overwrite")
        return
    for who in FACE:
        hollow(who)
        pxl = PxlFile(f"ASSET-154 chr_worker_{who}_v2", "sheet", f"the-last-hearth/assets/characters/workers/chr_worker_{who}_v2", (48, 48))
        pxl.fps = ["idle=4"]
        for i, c in enumerate(npc.breathing(lambda bob=0, blink=False, arm_dy=0, w=who: person(w, bob, blink, arm_dy))):
            pxl.add(f"idle down {i}", c)
        pxl.save(os.path.join(SRC, "characters", f"chr_worker_{who}_v2.pxl"), f"D1: {who}, relit, at the bar (draw_named_workers.py).")
        print("wrote", who)


if __name__ == "__main__":
    main()
