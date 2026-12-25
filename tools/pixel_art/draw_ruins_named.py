#!/usr/bin/env python3
"""Lô D3: the people of Vael who can come home, 48x48.

Hollow (enemies/workers/enm_worker_<id>_v2), each on top of the creature they turned into:
Edda, the lamplighter (townsfolk; blue shawl, a long lighting pole); Joss, the night watchman
(watchman; moss coat, white moustache); Pell, the apprentice copyist (lesser scribe; brick robe,
paper rolls on the back); Anselm, the oldest hearthkeeper (keeper; bare head, white beard).
At the bar (characters/{workers,customers}/chr_*_v2): the same four, warm, plus Maeve and Dorrin the
bakers and Halden, who carried the torch. --force overwrites hand edits.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import draw_celebrant as order  # noqa: E402
import draw_demo_enemies_v2 as base  # noqa: E402
import draw_named_workers as nw  # noqa: E402
import draw_npcs_v2 as npc  # noqa: E402
import draw_ruins_enemies_v2 as common  # noqa: E402
import draw_ruins_people as street  # noqa: E402
import figure_v2 as fv  # noqa: E402
import palette as pal  # noqa: E402
from canvas import Canvas, PxlFile  # noqa: E402

FOOT = 45


def bare(c):
    """Takes off the outline and shadow so the figure can be finished again with its new things."""
    c.recolor({pal.SHADOW: None, pal.NIGHT: None})
    return c


# ----------------------------------------------------------------------------- turned Hollow
def edda(d, *, flash=False, dim=False, **kw):
    c = bare(_townsfolk(d, **kw))
    c.recolor({pal.ASH_LIGHT: pal.STONE_COLD, pal.ASH: pal.CLOTH_BLUE, pal.SLATE: pal.SHADOW_PURPLE, pal.WINE: pal.GOLD})
    hx, top, pose = 24 + kw.get("sway", 0), 17 + kw.get("bob", 0), kw.get("pose", "hold")
    fx = 4 if d == "side" else 0
    c.line(hx + fx - 5, top + 1, hx + fx + 4, top, pal.ASH_WHITE)        # white hair under the shawl
    c.line(hx + fx - 4, top, hx + fx + 3, top - 1, pal.ASH_LIGHT)
    x = hx + (12 if d != "side" else -7)
    y0, y1 = (FOOT, 4) if pose == "hold" else (top + 16, top - 12)
    c.line(x, y0, x + (0 if pose == "hold" else 4), y1, pal.WOOD_LIGHT)
    c.line(x + 1, y0, x + 1 + (0 if pose == "hold" else 4), y1, pal.WOOD_MID)
    tip = x + (0 if pose == "hold" else 4)
    c.rect(tip - 1, y1 - 3, 3, 3, pal.FIRE_YELLOW)
    c.rect(tip, y1 - 5 - kw.get("step", 0) % 2, 1, 3, pal.FIRE_CORE)
    return base.finish(c, 48, 10, flash, dim, foot=FOOT)


def joss(d, *, flash=False, dim=False, **kw):
    c = bare(_watchman(d, **kw))
    c.recolor({pal.SLATE: pal.MOSS_STONE, pal.STONE_COLD: pal.CLOTH_MOSS, pal.WINE: pal.GOLD, pal.ASH: pal.GLOW_MOSS})
    hx, hy = 24 + kw.get("sway", 0) + (3 if d == "side" else 0), 13 + kw.get("bob", 0)
    if d != "up":
        c.rect(hx - 4, hy + 5, 9, 2, pal.ASH_WHITE)                       # the moustache of the street
        c.rect(hx - 5, hy + 6, 2, 3, pal.ASH_WHITE)
        c.rect(hx + 4, hy + 6, 2, 3, pal.ASH_WHITE)
        c.set(hx, hy + 6, pal.ASH_BLACK)
    return base.finish(c, 48, 9, flash, dim, foot=FOOT)


def pell(d, *, flash=False, dim=False, **kw):
    c = bare(_scribe(d, **kw))
    c.recolor({pal.CLOTH_BLUE: pal.BRICK, pal.HOLLOW_MID: pal.WOOD_MID, pal.SHADOW_PURPLE: pal.WINE})
    cx, top = 24 + kw.get("sway", 0), 10 + kw.get("bob", 0)
    if d == "side":
        c.paste(nw.ROLL, cx - 13, top + 13)
        c.paste(nw.ROLL, cx - 10, top + 11)
    elif d == "up":
        for k in (-5, -1, 3):
            c.paste(nw.ROLL, cx + k - 1, top + 17 + abs(k) // 2)
    else:
        c.paste(nw.ROLL, cx + 7, top + 8)
        for x, y in ((-3, 30), (3, 32), (0, 27)):                         # ink down the front
            c.rect(cx + x, top + y, 2, 2, pal.ASH_BLACK)
    return base.finish(c, 48, 9, flash, dim, foot=FOOT)


def anselm(d, *, flash=False, dim=False, **kw):
    c = bare(_keeper(d, **kw))
    hx, top = 24 + kw.get("sway", 0) + (4 if d == "side" else 0), 17 + kw.get("bob", 0)
    c.rect(hx - 6, top - 10, 13, 12, None)                                # no gilt flame: a bare old head
    c.ellipse(hx, top + 3, 5, 5, pal.HOLLOW_LIGHT)
    c.ellipse(hx + 1, top + 1, 4, 3, pal.HOLLOW_LIGHT)
    if d == "up":
        c.rect(hx - 5, top + 4, 11, 4, pal.ASH_LIGHT)
    else:
        c.rect(hx - 5, top + 2, 2, 5, pal.ASH_LIGHT)
        if d == "down":
            c.rect(hx + 4, top + 2, 2, 5, pal.ASH_LIGHT)
        c.rect(hx - 3, top + 3, 7, 3, pal.ASH_BLACK)
        c.set(hx - 2 if d == "down" else hx + 1, top + 4, pal.HOLLOW_GLOW)
        c.set(hx + 2, top + 4, pal.HOLLOW_GLOW)
        c.poly([(hx - 4, top + 6), (hx + 4, top + 6), (hx + 2, top + 17), (hx, top + 20), (hx - 2, top + 17)], pal.ASH_WHITE)
        c.line(hx - 1, top + 8, hx - 1, top + 16, pal.ASH_LIGHT)
        c.line(hx + 2, top + 8, hx + 1, top + 15, pal.ASH_LIGHT)
    return base.finish(c, 48, 11, flash, dim, foot=FOOT)


_townsfolk, _watchman, _scribe, _keeper = common.townsfolk, street.watchman, common.scribe, order.keeper
HOLLOW = {
    "edda": (common, "townsfolk", edda, common.townsfolk_anims),
    "joss": (street, "watchman", joss, street.watchman_anims),
    "pell": (common, "scribe", pell, common.scribe_anims),
    "anselm": (order, "keeper", anselm, order.keeper_anims),
}


def write_hollow(who):
    module, name, look, anims = HOLLOW[who]
    plain = getattr(module, name)
    setattr(module, name, look)
    frames = anims()
    setattr(module, name, plain)
    pxl = PxlFile(f"ASSET-178 enm_worker_{who}_v2", "sheet", f"the-last-hearth/assets/enemies/workers/enm_worker_{who}_v2", (48, 48))
    for action in base.ORDER:
        for d in ("down", "up", "side", "-"):
            for i, c in enumerate(frames.get((action, d), [])):
                pxl.add(f"{action} {d} {i}", c)
    pxl.save(os.path.join(nw.SRC, "enemies", f"enm_worker_{who}_v2.pxl"), f"D3: {who}, turned Hollow (draw_ruins_named.py).")


# --------------------------------------------------------------------- themselves, at the bar
nw.G.update({"v": pal.WARM_SHADOW, "y": pal.WOOD_LIGHT, "B": pal.CLOTH_BLUE, "Q": pal.MOSS_STONE, "E": pal.EMBER_RED, "K": pal.ASH_BLACK, "n": pal.SHADOW_PURPLE})
P = nw.P
FACE = {
    "edda": P(["....xzx.....", "...xzzzx....", "..BBBBBBBB..", ".BBBPPBBBBB.", ".Bxzxxxxzxn.", ".BxSSSSSSxn.", ".BSeSSSSeSn.", ".BSSSSSSSSn.", ".BBsSrrSsnn.", "..BBssssnn.."]),
    "joss": P(["...QQQQQQ...", "...QqqqqQ...", "...gggggg...", "qqqqqqqqqqqq", "QQQQQQQQQQQQ", "..SeSSSSeS..", "..SSSSSSSS..", "..xxxxxxxx..", ".xxzxssxzxx.", ".x..ssss..x."]),
    "pell": P(["............", "...vvvvv.v..", "..vvvvvvvvx.", ".vvvHvvvvxz.", ".vvSvSSvSxv.", ".vSeSSSSeSv.", "..SSSSSSKS..", "..SSSrrSSS..", "...sSSSSs..."]),
    "anselm": P(["...SSSSSS...", "..SSSSSSSS..", ".zSSSSSSSSz.", ".xSxxSSxxSx.", ".xSeSSSSeSx.", ".xSSSssSSSx.", ".xxxxssxxxx.", ".xxxxxxxxxx.", "..xxzxxzxx..", "..xxxxxxxx..", "...xzxxzx...", "...xxxxxx...", "....xzxx....", "....xxx.....", ".....x......"]),
    "maeve": P(["...EEEEEE...", "..EExEEEEE..", ".EEEEEExEEE.", "EErrrrrrrrE.", "E.bSSSSSSb..", "..SeSSSSeS..", "..SSSSSSSS..", "..RSSrrSSR..", "...sSSSSs..."]),
    "dorrin": P(["..xxxxxxxx..", ".xxxxxxxxxx.", ".xxxxxxxzxx.", "..zzzzzzzz..", ".bSSSSSSSSb.", ".SSeSSSSeSS.", ".SSSSssSSSS.", ".SbbbbbbbbS.", ".SbbSssSbbS.", "..SSSSSSSS.."]),
    "halden": P(["...DDDDDD...", "..DDDbDDDDD.", ".DDDDDDbDDD.", ".DDSSSSDDDD.", ".DSSSSSxxxD.", ".DSeSSSxxxD.", ".DSSSSSrxxD.", ".DDSrrSSsDD.", ".D.sSSSSs.D.", ".DD......DD."]),
}
COAT = {"edda": (pal.CLOTH_BLUE, pal.SHADOW_PURPLE), "joss": (pal.CLOTH_MOSS, pal.MOSS_STONE), "pell": (pal.BRICK, pal.WINE),
        "anselm": (pal.WINE, pal.WARM_SHADOW), "maeve": (pal.SLATE, pal.STONE_COLD), "dorrin": (pal.WOOD_LIGHT, pal.WOOD_MID),
        "halden": (pal.WOOD_DARK, pal.WARM_SHADOW)}
CUSTOMERS = ("maeve", "dorrin", "halden")


def person(who, bob=0, blink=False, arm_dy=0):
    main, dark = COAT[who]
    torso, arm = npc.OLD_MINER["torso"].copy(), npc.ARM["U"].copy()
    for part in (torso, arm):
        part.recolor({pal.CLOTH_BLUE: main, npc.M["u"]: dark})
    head = FACE[who].copy()
    if blink:
        head.recolor({pal.ASH_BLACK: pal.SKIN_DARK})
    ty = 22 + bob + {"pell": 2, "edda": 1, "maeve": 2, "halden": -1}.get(who, 0)
    wide = 2 if who == "dorrin" else 0
    under = Canvas(48, 48)
    if who in ("edda", "maeve", "anselm"):                                # long skirts and the robe
        cloth, fold = {"edda": (pal.CLOTH_BLUE, pal.SHADOW_PURPLE), "maeve": (pal.BRICK, pal.WINE), "anselm": (pal.WINE, pal.WARM_SHADOW)}[who]
        under.poly([(18, ty + 11), (29, ty + 11), (33, 45), (14, 45)], cloth)
        for x0, x1 in ((20, 18), (24, 24), (28, 30)):
            under.line(x0, ty + 14, x1, 44, fold)
        if who == "anselm":
            under.line(14, 44, 33, 44, pal.GOLD)
    layers = [(npc.LEGS, 19, 35), (under, 0, 0), (torso, 17, ty)]
    if wide:
        belly = Canvas(48, 48)
        belly.ellipse(24, ty + 8, 11, 9, main)
        belly.ellipse(24, ty + 9, 8, 9, pal.ASH_WHITE)
        belly.rect(17, ty + 14, 15, 9, pal.ASH_WHITE)
        belly.rect(14, ty + 13, 21, 1, pal.WOOD_MID)
        layers.append((belly, 0, 0))
    over = Canvas(48, 48)
    if who == "maeve":
        over.poly([(20, ty + 3), (28, ty + 3), (31, 42), (17, 42)], pal.ASH_WHITE)
        over.rect(18, ty + 11, 12, 1, pal.ASH_LIGHT)
        over.rect(22, ty + 16, 5, 4, pal.ASH_LIGHT)
    elif who == "joss":
        for y in (3, 7, 11):
            over.set(22, ty + y, pal.GOLD)
            over.set(26, ty + y, pal.GOLD)
        over.poly([(33, ty + 11), (36, ty + 11), (38, ty + 16), (31, ty + 16)], pal.GOLD)   # the hand bell, clapper tied
        over.rect(31, ty + 16, 8, 1, pal.WOOD_LIGHT)
    elif who == "anselm":
        over.line(18, ty + 1, 22, ty + 9, pal.GOLD)
        over.line(29, ty + 1, 25, ty + 9, pal.GOLD)
    elif who == "halden":
        over.rect(17, ty - 1, 14, 3, pal.FIRE_ORANGE)                      # the torchbearers' neckcloth
        over.rect(27, ty + 2, 3, 7, pal.EMBER_RED)
    elif who == "edda":
        over.poly([(16, ty), (31, ty), (27, ty + 7), (24, ty + 9), (20, ty + 7)], pal.STONE_COLD)
        over.line(16, ty, 23, ty + 9, pal.ASH_LIGHT)
        over.line(31, ty, 24, ty + 9, pal.ASH_LIGHT)
    elif who == "pell":
        for x, y in ((21, 6), (25, 10), (20, 12)):
            over.rect(x, ty + y, 2, 1, pal.ASH_BLACK)
    layers.append((over, 0, 0))
    layers += [(arm, 15 - wide * 2, ty + 1 + arm_dy), (arm, 31 + wide * 2, ty + 1 + arm_dy, True)]
    low = 6 if who == "anselm" else 1
    layers.append((head, 18, ty - head.h + low))
    if who == "pell":
        layers = [(nw.ROLL, 30, ty - 5), (nw.ROLL, 32, ty - 2)] + layers
    if who == "edda":                                                     # her pole, and it is lit
        pole = Canvas(48, 48)
        pole.rect(35, 6, 2, 39, pal.WOOD_LIGHT)
        pole.rect(36, 6, 1, 39, pal.WOOD_MID)
        pole.rect(34, 2, 4, 4, pal.FIRE_YELLOW)
        pole.rect(35, 0 + arm_dy % 2, 2, 5, pal.FIRE_CORE)
        layers = [(pole, 0, 0)] + layers
    if who == "halden":                                                   # empty bracket where the torch hung
        strap = Canvas(48, 48)
        strap.line(19, ty + 1, 29, ty + 12, pal.WOOD_LIGHT)
        layers.insert(3, (strap, 0, 0))
    return fv.finish(fv.compose(layers), npc.DARK, npc.RIM, rim_side=-1, shadow_rx=8 + wide)


def main():
    if os.path.exists(os.path.join(nw.SRC, "enemies", "enm_worker_edda_v2.pxl")) and "--force" not in sys.argv:
        print("exists (hand edits?); use --force to overwrite")
        return
    for who in HOLLOW:
        write_hollow(who)
    for who in FACE:
        guest = who in CUSTOMERS
        name = f"chr_{who}_v2" if guest else f"chr_worker_{who}_v2"
        pxl = PxlFile(f"ASSET-179 {name}", "sheet", f"the-last-hearth/assets/characters/{'customers' if guest else 'workers'}/{name}", (48, 48))
        pxl.fps = ["idle=4"]
        for i, c in enumerate(npc.breathing(lambda bob=0, blink=False, arm_dy=0, w=who: person(w, bob, blink, arm_dy))):
            pxl.add(f"idle down {i}", c)
        pxl.save(os.path.join(nw.SRC, "characters", f"{name}.pxl"), f"D3: {who}, at the tavern (draw_ruins_named.py).")
        print("wrote", who)


if __name__ == "__main__":
    main()
