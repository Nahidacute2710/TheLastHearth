#!/usr/bin/env python3
"""Bootstraps the demo's tavern regulars in Phong cách v2 (48x48): the Weary Traveler, the Old
Miner and the Ash Road Courier. They sit or stand at their table, facing the room, so each has an
idle (breathing) loop facing down; the SpriteAnimator plays "idle_down" for figures without a body.

Writes source_art/pixel/characters/chr_<id>_v2.pxl. Hand-drawn parts, key poses; warm palette and
warm rim light (people and memories are warm, ART_BIBLE 10.11). Edit the .pxl by hand afterwards;
--force overwrites hand edits.

Silhouettes (read when filled black): the Traveler's hood and tall walking stick, the Old Miner's
helmet lamp and long beard, the Courier's flat cap and the big satchel on the hip.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import figure_v2 as fv  # noqa: E402
import palette as pal  # noqa: E402
from canvas import PxlFile  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT_DIR = os.path.join(ROOT, "source_art", "pixel", "characters")

M = {
    "S": pal.SKIN_LIGHT, "s": pal.SKIN_DARK, "e": pal.ASH_BLACK,
    "H": pal.WARM_SHADOW, "h": pal.WOOD_DARK,                     # hair / dark leather
    "Q": pal.CLOTH_MOSS, "q": pal.MOSS_STONE,                     # traveler's cloak
    "U": pal.CLOTH_BLUE, "u": pal.SLATE,                          # miner's work shirt
    "C": pal.WOOD_MID, "c": pal.WOOD_LIGHT, "d": pal.BRICK, "D": pal.WOOD_DARK,  # coats, straps
    "W": pal.WOOD_MID, "w": pal.WOOD_DARK,                        # wood: stick, bag
    "A": pal.ASH, "a": pal.ASH_LIGHT, "m": pal.SLATE, "M": pal.STONE_LIGHT,  # grey cloth, beard, cap
    "B": pal.WARM_SHADOW, "g": pal.GOLD,                          # belt, buckle
    "T": pal.SLATE, "t": pal.STONE_COLD,                          # trousers
    "K": pal.WOOD_DARK, "k": pal.WARM_SHADOW,                     # boots
    "O": pal.FIRE_YELLOW, "F": pal.FIRE_CORE, "L": pal.BRICK,     # lamp flame, lamp frame
    "x": pal.ASH_WHITE, "P": pal.BRICK, "p": pal.WARM_SHADOW,     # letters, pack
}
DARK = {
    pal.SKIN_LIGHT: pal.WOOD_DARK, pal.SKIN_DARK: pal.WOOD_DARK,
    pal.CLOTH_MOSS: pal.MOSS_STONE, pal.MOSS_STONE: pal.NIGHT, pal.CLOTH_BLUE: pal.SLATE,
    pal.SLATE: pal.NIGHT, pal.STONE_COLD: pal.NIGHT, pal.ASH: pal.SLATE, pal.ASH_LIGHT: pal.ASH,
    pal.STONE_LIGHT: pal.SLATE, pal.ASH_WHITE: pal.STONE_COLD,
    pal.FIRE_YELLOW: pal.EMBER_RED, pal.FIRE_CORE: pal.FIRE_ORANGE,
}
RIM = {
    pal.WARM_SHADOW: pal.WOOD_DARK, pal.WOOD_DARK: pal.BRICK, pal.WOOD_MID: pal.WOOD_LIGHT,
    pal.BRICK: pal.WOOD_MID, pal.SKIN_DARK: pal.SKIN_LIGHT, pal.MOSS_STONE: pal.CLOTH_MOSS,
    pal.CLOTH_MOSS: pal.GLOW_MOSS, pal.SLATE: pal.STONE_LIGHT, pal.CLOTH_BLUE: pal.STONE_LIGHT,
    pal.ASH: pal.ASH_LIGHT, pal.STONE_COLD: pal.SLATE,
}


def P(rows):
    return fv.part(rows, M)


LEGS = P([".TTt..TTt.", ".TTt..TTt.", ".TTt..TTt.", ".TTt..TTt.", ".TTt..TTt.", ".TTt..TTt.", ".TTt..Ttt.", ".KKk..KKk.", ".KKk..KKk.", "KKKk..KKKk", "kkkk..kkkk"])
ARM = {
    "Q": P(["qQ", "qQ", "qQ", "qQ", "qQ", "qQ", "qQ", "SS", "ss"]),
    "U": P(["uU", "uU", "uU", "uU", "uU", "uU", "SS", "Ss", "ss"]),
    "C": P(["DC", "DC", "DC", "DC", "DC", "DC", "DC", "SS", "ss"]),
}

# -------------------------------------------------------------------------- weary traveler
TRAVELER = {
    "head": P([
        "....qqqqqq....",
        "...qQQQQQQq...",
        "..qQQQQQQQQq..",
        "..qQqHHHHqQq..",
        ".qQqHhhhhHqQq.",
        ".qQqSSSSSSqQq.",
        ".qQqSeSSeSqQq.",
        ".qQqSSSSSsqQq.",
        ".qQqhSSSShqQq.",
        "..qQqsSSsqQq..",
        "..qQQqqqqQQq..",
    ]),
    "head_blink": P([
        "....qqqqqq....",
        "...qQQQQQQq...",
        "..qQQQQQQQQq..",
        "..qQqHHHHqQq..",
        ".qQqHhhhhHqQq.",
        ".qQqSSSSSSqQq.",
        ".qQqShSShSqQq.",
        ".qQqSSSSSsqQq.",
        ".qQqhSSSShqQq.",
        "..qQqsSSsqQq..",
        "..qQQqqqqQQq..",
    ]),
    "torso": P([
        "..qQQQQQQQQQQq..",
        ".qQQQQQQQQQQQQq.",
        ".qQQqQQQQQQqQQq.",
        "qQQQqQQddQQqQQQq",
        "qQQQqQQQQQQqQQQq",
        "qQQQqQQQQQQqQQQq",
        "qQQqQQQQQQQQqQQq",
        "qQQqQQQQQQQQqQQq",
        ".qQqQQQQQQQQqQq.",
        ".qQqQQQQQQQQqQq.",
        ".qQQqQQQQQQqQQq.",
        "..qQqQQQQQQqQq..",
        "..qqqQqqqqQqqq..",
        "...q..q..q..q...",
    ]),
    "pack": P(["pPPPPp", "PPPPPP", "pPPPPp"]),
    "stick": P([".w.", "wWw", ".W.", ".W.", ".W.", ".W.", ".w.", ".W.", ".W.", ".W.", ".W.", ".w.", ".W.", ".W.",
                ".W.", ".W.", ".w.", ".W.", ".W.", ".W.", ".W.", ".W.", ".W.", ".W.", ".w.", ".W.", ".W.", ".W.",
                ".W.", ".W.", ".w."]),
}


def traveler(bob=0, blink=False, arm_dy=0):
    t = TRAVELER
    layers = [
        (t["pack"], 21, 18 + bob),                       # the pack shows above the shoulders
        (LEGS, 19, 35),
        (t["torso"], 16, 21 + bob),
        (t["head_blink"] if blink else t["head"], 17, 10 + bob),
        (ARM["Q"], 15, 23 + bob + arm_dy),
        (t["stick"], 32, 14 + bob),                      # the walking stick, held in the right hand
        (P(["SS", "Ss"]), 32, 29 + bob + arm_dy),
    ]
    return fv.finish(fv.compose(layers), DARK, RIM, rim_side=-1, shadow_rx=9)


# ------------------------------------------------------------------------------- old miner
OLD_MINER = {
    "head": P([
        ".....LL.....",
        "....LOFL....",
        "...hLOOLh...",
        "..hWWWWWWh..",
        ".hWWWWWWWWh.",
        ".hhhhhhhhhh.",
        "..sSSSSSSs..",
        "..SaSSSSaS..",
        "..SeSSSSeS..",
        "..SSSssSSs..",
        ".aaSSSSSSaa.",
        ".aaaaSSaaaa.",
        "..aaaaaaaa..",
        "...aaaaaa...",
        "....aAaa....",
        ".....aA.....",
    ]),
    "torso": P([
        "...UUUUUUUU...",
        "..UUDUUUUDUU..",
        ".uUUDUUUUDUUu.",
        "uUUUDUUUUDUUUu",
        "uUUUDUUUUDUUUu",
        "uUUUDUUUUDUUUu",
        ".uUUDUUUUDUUu.",
        ".uUUDUUUUDUUu.",
        ".BBBBBBgBBBBB.",
        ".TTTTTTtTTTTT.",
        "TTTTTTTtTTTTTt",
        "TTTTTT..TTTTTt",
    ]),
    "mug": P(["MMMM.", "MaaMM", "MaaM.", "MMMM."]),
}


def old_miner(bob=0, blink=False, arm_dy=0, flame=0):
    o = OLD_MINER
    head = o["head"].copy()
    if blink:
        head.recolor({pal.ASH_BLACK: pal.SKIN_DARK})
    if flame:
        head.recolor({pal.FIRE_CORE: pal.FIRE_YELLOW})
    layers = [
        (LEGS, 19, 35),
        (o["torso"], 17, 23 + bob),       # stooped: shoulders lower than Maren's
        (head, 18, 9 + bob),
        (ARM["U"], 15, 24 + bob + arm_dy),
        (ARM["U"], 31, 24 + bob + arm_dy, True),
        (o["mug"], 31, 31 + bob + arm_dy),  # his mug of soup, always in hand
    ]
    return fv.finish(fv.compose(layers), DARK, RIM, rim_side=-1, shadow_rx=8)


# ---------------------------------------------------------------------------- ash courier
COURIER = {
    "head": P([
        "...mmmmmm...",
        "..mMMMMMMm..",
        ".mMMMMMMMMm.",
        ".mmmmmmmmmmmm",
        ".HHSSSSSSHH.",
        ".HSSSSSSSSH.",
        ".HSeSSSSeSH.",
        "..SSSSSSSs..",
        "..sSSssSSs..",
        "...sSSSSs...",
    ]),
    "torso": P([
        "...aAAAAAAa...",
        "..aAAAAAAAAa..",
        ".cCaaAAAAaaDc.",
        "CcCCCcCCCDDCCd",
        "CcCCCcCCDDCCCd",
        "CcCCCcCDDCCCCd",
        ".cCCCcDDCCCCd.",
        ".cCCCDDCCCCCd.",
        ".BBBDBBBBBBBB.",
        ".cCDCCCdCCCCd.",
        "cCDCCCCdCCCCdd",
        "cCCCCC..CCCCCd",
    ]),
    "satchel": P(["wwwwwww", "wxxxxxw", "wWxWWWw", "wWWWWWw", "wWWgWWw", "wWWWWWw", "wwwwwww"]),
    "scarf_end": [P(["aA", "Aa", ".A", ".a"]), P(["aA", "Aa", "A.", "a."])],
}


def courier(bob=0, blink=False, arm_dy=0, scarf=0):
    c = COURIER
    head = c["head"].copy()
    if blink:
        head.recolor({pal.ASH_BLACK: pal.SKIN_DARK})
    layers = [
        (LEGS, 19, 35),
        (c["torso"], 17, 22 + bob),
        (c["scarf_end"][scarf], 27, 25 + bob),
        (head, 18, 12 + bob),
        (ARM["C"], 15, 24 + bob + arm_dy),
        (ARM["C"], 31, 24 + bob + arm_dy, True),
        (c["satchel"], 12, 31 + bob),     # the letter satchel, low on the left hip
    ]
    return fv.finish(fv.compose(layers), DARK, RIM, rim_side=-1, shadow_rx=9)


def breathing(make, **extra_by_frame):
    """Idle: chest rises 1 px, the arms follow a frame later, a blink on the last frame."""
    poses = [dict(bob=0), dict(bob=-1, arm_dy=1), dict(bob=-1), dict(bob=0, arm_dy=-1, blink=True)]
    frames = []
    for i, pose in enumerate(poses):
        for key, values in extra_by_frame.items():
            pose[key] = values[i]
        frames.append(make(**pose))
    return frames


NPCS = {
    "weary_traveler": ("ASSET-020", traveler, {}),
    "old_miner": ("ASSET-021", old_miner, {"flame": [0, 1, 0, 1]}),
    "ash_courier": ("ASSET-022", courier, {"scarf": [0, 0, 1, 1]}),
}


def main():
    for npc_id, (asset, make, extra) in NPCS.items():
        out = os.path.join(OUT_DIR, f"chr_{npc_id}_v2.pxl")
        if os.path.exists(out) and "--force" not in sys.argv:
            print(f"{out} exists (hand edits?); use --force to overwrite")
            continue
        pxl = PxlFile(f"{asset} chr_{npc_id}_v2", "sheet", f"the-last-hearth/assets/characters/customers/chr_{npc_id}_v2", (48, 48))
        pxl.fps = ["idle=4"]
        for i, c in enumerate(breathing(make, **extra)):
            pxl.add(f"idle down {i}", c)
        pxl.save(out, f"{asset} {npc_id}, Phong cách v2 (48x48), idle facing the room.")
        print(f"wrote {out}")


if __name__ == "__main__":
    main()
