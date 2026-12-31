#!/usr/bin/env python3
"""D7 (2026-12-31): Maren's animations, 64x64 frames, 3 directions (docs/ART_BIBLE.md §10.16).

Head and torso are the hand-drawn grids of draw_maren_v2.py; limbs, scarf, ponytail and lantern are
rigged (rig.py). Every pose is a set of numbers: pelvis, lean, hands, feet, weapon angle. Attacks
have a fixed layout the game drives by the phase of the blow, so art and hitbox always agree:
    frames 0-1 wind-up (PlayerAttack STARTUP) | 2-3 strike (ACTIVE) | 4-6 recovery (RECOVERY)
The weapon is NOT in these pictures: "@hold" lines carry where the hand is, the angle and whether it
lies in front of her; HeldWeapon draws the carried weapon there (draw_held_weapons.py).

Writes source_art/pixel/characters/chr_innkeeper_v2.pxl, then run build_art.py chr_innkeeper_v2.
Preview only: draw_maren_rig.py --preview OUT_DIR [action ...]
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import draw_maren_v2 as old  # noqa: E402
import figure_v2 as fv  # noqa: E402
import palette as pal  # noqa: E402
import rig  # noqa: E402
from canvas import Canvas, PxlFile  # noqa: E402

SIZE = 64
CX = 32
GROUND = 61
DIRS = ("down", "up", "side")
UPPER_ARM, FORE_ARM, THIGH, SHIN = 5.0, 5.2, 5.8, 5.8

COAT = (pal.WOOD_LIGHT, pal.WOOD_MID, pal.BRICK)
COAT_FAR = (pal.WOOD_MID, pal.BRICK, pal.WOOD_DARK)
TROUSERS = (pal.STONE_COLD, pal.SLATE, pal.STONE_COLD)
TROUSERS = (pal.SLATE, pal.SLATE, pal.STONE_COLD)
TROUSERS_FAR = (pal.STONE_COLD, pal.STONE_COLD, pal.NIGHT)
BOOTS = (pal.BRICK, pal.WOOD_DARK, pal.WARM_SHADOW)
BOOTS_FAR = (pal.WOOD_DARK, pal.WARM_SHADOW, pal.WARM_SHADOW)

FIST = fv.part(["SSs", "SSs", ".s."], old.M)
FIST_FAR = fv.part(["sss", "sss", ".s."], old.M)
OPEN = fv.part(["S.S.", "SSSS", "SSSs", ".ss."], old.M)
BREAD = fv.part([".cc.", "cggC", "CCCd"], old.M)
LAMP = old.LANTERN

FOOT = {
    "side": {
        "flat": fv.part([".KKKK.", ".KKKKK", ".kkkkk"], old.M),
        "toe": fv.part([".KK..", ".KKK.", "..KKK", "...kk"], old.M),
        "heel": fv.part(["..KKkK", ".KKKK.", ".kkk.."], old.M),
        "knee": fv.part(["kKK..", "kKKK.", "kk..."], old.M),
    },
    "front": {
        "flat": fv.part(["KKKKK", "KKKKk", "kkkkk"], old.M),
        "toe": fv.part([".KKK.", ".KKk.", ".kkk."], old.M),
        "heel": fv.part(["KKKKK", "kkkkk", "kkkk."], old.M),
        "knee": fv.part([".KKK.", ".kkk."], old.M),
    },
}

# Standing pose per direction. hx/hy pelvis, lean = shoulders against the pelvis, head = extra (x, y),
# m/o = main (right, weapon) and other hand from the middle of the shoulders, fm/fo feet from the
# middle on the ground, tm/to foot shape, a = weapon angle (deg, 0 right, 90 down), wf = weapon in
# front, w = weapon in hand, sk = coat skirt lag, tw = shoulders turned.
BASE = {
    "side": dict(hx=0, hy=0, lean=0, head=(0, 0), m=(0.5, 9.2), o=(3.5, 8.6), fm=(-1.5, 0), fo=(2.5, 0), tm="flat", to="flat",
                 a=70, wf=True, w=True, sk=0, tw=0, face=None, mood="", ab=False, lamp=True, hand="", turn=0, item=""),
    "down": dict(hx=0, hy=0, lean=0, head=(0, 0), m=(-8.2, 9), o=(8.2, 9), fm=(-3.5, 0), fo=(3.5, 0), tm="flat", to="flat",
                 a=110, wf=True, w=True, sk=0, tw=0, face=None, mood="", ab=False, lamp=True, hand="", turn=0, item=""),
    "up": dict(hx=0, hy=0, lean=0, head=(0, 0), m=(8.2, 9), o=(-8.2, 9), fm=(3.5, 0), fo=(-3.5, 0), tm="flat", to="flat",
               a=70, wf=False, w=True, sk=0, tw=0, face=None, mood="", ab=False, lamp=True, hand="", turn=0, item=""),
}


def pose(d, **changes):
    out = dict(BASE[d])
    out.update(changes)
    out["dir"] = d
    return out


def mix(a, b, t):
    out = dict(b if t >= 0.5 else a)
    for key in ("hx", "hy", "lean", "a", "sk", "tw"):
        out[key] = rig.lerp(a[key], b[key], t)
    for key in ("head", "m", "o", "fm", "fo"):
        out[key] = (rig.lerp(a[key][0], b[key][0], t), rig.lerp(a[key][1], b[key][1], t))
    return out


def r(v):
    return int(math.floor(v + 0.5))


# ------------------------------------------------------------------------------------ drawing
def sheared(grid, lean, skirt):
    """Torso rows slide sideways: the shoulders by `lean`, the coat hem by `skirt`."""
    pad = 8
    out = Canvas(grid.w + pad * 2, grid.h)
    last = grid.h - 1
    for y in range(grid.h):
        k = r(lean * (1.0 - y / (last - 2.0))) if y < last - 2 else 0
        if y >= last - 2:
            k += r(skirt * (y - last + 3) / 3.0)
        for x in range(grid.w):
            v = grid.px[y][x]
            if v is not None:
                out.set(x + pad + k, y, v)
    return out, pad


def head_grid(d, mood):
    if mood == "hurt":
        return old.HEAD_HURT[d]
    if mood == "shout" and d != "up":
        c = old.HEAD[d].copy()
        for x, y in (((5, 9), (6, 9), (5, 10), (6, 10)) if d == "down" else ((8, 9), (9, 9), (8, 10))):
            c.set(x, y, pal.WINE)
        return c
    if mood == "shut" and d != "up":
        c = old.HEAD[d].copy()
        for x, y in (((3, 6), (8, 6)) if d == "down" else ((8, 6),)):
            c.set(x, y, pal.SKIN_LIGHT)
        for x, y in (((3, 7), (8, 7)) if d == "down" else ((8, 7),)):
            c.set(x, y, pal.SKIN_DARK)
        return c
    return old.HEAD[d]


def neck(p):
    return CX + p["hx"] + p["lean"], 39.5 + p["hy"]


def head_at(p):
    nx, ny = neck(p)
    base = -5 if p["dir"] == "side" else -6
    return nx + base + p["head"][0], ny - 13.5 + p["head"][1] + abs(p["lean"]) * 0.18


def scarf_anchor(p):
    nx, ny = neck(p)
    return {"side": (nx - 3.5, ny - 0.8), "down": (nx + 4.5, ny - 1.0), "up": (nx + 0.5, ny + 0.6)}[p["dir"]]


def pony_anchor(p):
    hx, hy = head_at(p)
    return {"side": (hx + 1.0, hy + 5.0), "down": (hx + 10.6, hy + 6.5), "up": (hx + 6.0, hy + 7.0)}[p["dir"]]


def lamp_anchor(p):
    nx, ny = neck(p)
    base = {"side": (3.0, 7.0), "down": (6.5, 7.6), "up": (-6.0, 8.0)}[p["dir"]]
    return nx - p["lean"] + base[0], ny + base[1]


def draw_chain(c, chain, widths, light, dark, band=0):
    pts = chain.p
    for i in range(len(pts) - 2, -1, -1):
        px = rig.stroke([pts[i], pts[i + 1]], [widths[i], widths[i + 1]])
        tone = light if band == 0 or (i // band) % 2 == 0 else dark
        for x, y in px:
            c.set(x, y, tone)
        for x, y in px:
            if (x, y + 1) not in px and (x + 1, y) not in px:
                c.set(x, y, dark)


def leg(c, hip, foot, shape, sign, far, front):
    ankle = (foot[0], foot[1] - 2.6)
    # Seen from the front a bent knee points at us: the leg only gets shorter on the screen.
    far_off = math.hypot(ankle[0] - hip[0], ankle[1] - hip[1])
    bone = min(THIGH, max(far_off * 0.515, 2.0)) if front else THIGH
    knee, end = rig.bend(hip, ankle, bone, bone, sign)
    trousers, boots = (TROUSERS_FAR, BOOTS_FAR) if far else (TROUSERS, BOOTS)
    rig.paint(c, rig.stroke([hip, knee, end], [4.2, 4.0, 3.4]), *trousers)
    top = (rig.lerp(knee[0], end[0], 0.35), rig.lerp(knee[1], end[1], 0.35))
    rig.paint(c, rig.stroke([top, end], [4.0, 3.8]), *boots)
    grid = FOOT["front" if front else "side"][shape]
    if far:
        grid = grid.copy()
        grid.recolor({pal.WOOD_DARK: pal.WARM_SHADOW})
    c.paste(grid, r(end[0]) - (2 if front else 3), r(end[1]) + 3 - grid.h, front and sign < 0)


def bones(d, shoulder, hand):
    """Upper and lower arm as long as they look: from the front a bent arm is shorter, not wider."""
    if d == "side":
        return UPPER_ARM, FORE_ARM
    far = math.hypot(hand[0] - shoulder[0], hand[1] - shoulder[1])
    k = min(1.0, max(far * 1.14, 5.0) / (UPPER_ARM + FORE_ARM))
    return UPPER_ARM * k, FORE_ARM * k


def arm(c, shoulder, hand, sign, far, over, open_hand=False, item="", d="side"):
    elbow, end = rig.bend(shoulder, hand, *bones(d, shoulder, hand), sign)
    px = rig.stroke([shoulder, elbow, end], [3.6, 3.4, 2.9])
    if over:
        rig.contour(c, px, pal.WOOD_DARK, {pal.WOOD_LIGHT, pal.WOOD_MID, pal.BRICK, pal.STONE_COLD, pal.DANGER, pal.WINE, pal.WARM_SHADOW})
    rig.paint(c, px, *(COAT_FAR if far else COAT))
    fist = OPEN if open_hand else (FIST_FAR if far else FIST)
    c.paste(fist, r(end[0]) - 1, r(end[1]) - 1)
    if item == "bread":
        c.paste(BREAD, r(end[0]) - 1, r(end[1]) - 3)
    return end


def figure(p, scarf, pony, lamp):
    """Draws one pose. Returns (canvas, hold) with hold = (x, y, angle, front, edge) of the weapon."""
    d = p["dir"]
    c = Canvas(SIZE, SIZE)
    nx, ny = neck(p)
    hipx, hipy = CX + p["hx"], 48.5 + p["hy"]
    torso, pad = sheared(old.TORSO[d], p["lean"], p["sk"])
    head = head_grid(d, p["mood"])
    hx, hy = head_at(p)
    side = d == "side"
    if side:
        sm, so = (nx - 1.0 - p["tw"], ny), (nx + 1.5 + p["tw"], ny + 0.2)
        gm, go = 1, 1
    else:
        s = -1 if d == "down" else 1
        sm, so = (nx + 6.6 * s, ny + p["tw"]), (nx - 6.6 * s, ny - p["tw"])
        gm, go = (1, -1) if d == "down" else (-1, 1)
    hand_m = (nx + p["m"][0], ny + p["m"][1])
    hand_o = (nx + p["o"][0], ny + p["o"][1])
    angle = math.radians(p["a"])
    _, end_m = rig.bend(sm, hand_m, *bones(d, sm, hand_m), gm)
    if p.get("two"):
        hand_o = (end_m[0] + math.cos(angle) * p["two"], end_m[1] + math.sin(angle) * p["two"])

    def arm_main(over=True):
        return arm(c, sm, hand_m, gm, False, over, "m" in p["hand"], p["item"], d)

    def arm_other(over=True):
        return arm(c, so, hand_o, go, side, over and not side, "o" in p["hand"], "", d)

    def legs():
        if side:
            leg(c, (hipx + 0.8, hipy), (CX + p["fo"][0], GROUND + p["fo"][1]), p["to"], -1, True, False)
            leg(c, (hipx - 0.6, hipy), (CX + p["fm"][0], GROUND + p["fm"][1]), p["tm"], -1, False, False)
        else:
            s = -1 if d == "down" else 1
            for hip_s, foot, shape in ((-s, p["fo"], p["to"]), (s, p["fm"], p["tm"])):
                leg(c, (hipx + 3.2 * hip_s, hipy), (CX + foot[0], GROUND + foot[1]), shape, 1 if hip_s < 0 else -1, False, True)

    def tail():
        draw_chain(c, scarf, [3.2, 3.6, 3.6, 3.4, 3.2, 3.0, 2.8, 2.2], pal.DANGER, pal.WINE, 3)

    def hair():
        draw_chain(c, pony, [2.6, 3.2, 2.8, 1.6], pal.WOOD_DARK, pal.WARM_SHADOW)

    def body():
        c.paste(torso, r(hipx) - old.TORSO[d].w // 2 - pad, r(ny - 2.5))

    def lantern():
        if p["lamp"]:
            c.paste(LAMP, r(lamp.p[-1][0]) - 2, r(lamp.p[-1][1]) - 1)

    if side:
        tail()
        hair()
        arm_other()
        legs()
        body()
        lantern()
        if p["ab"]:
            arm_main()
        c.paste(head, r(hx), r(hy))
        if not p["ab"]:
            arm_main()
    elif d == "down":
        tail()
        hair()
        if p["ab"]:
            arm_main(False)
            arm_other(False)
        legs()
        body()
        lantern()
        c.paste(head, r(hx), r(hy))
        if not p["ab"]:
            arm_other()
            arm_main()
    else:
        if p["ab"]:
            arm_main(False)
            arm_other(False)
        legs()
        lantern()
        body()
        if not p["ab"]:
            arm_other()
            arm_main()
        tail()
        c.paste(head, r(hx), r(hy))
        hair()
    fv.rim_light(c, old.RIM, -1)
    fv.selective_outline(c, old.DARK)
    feet = (p["fm"][0] + p["fo"][0]) * 0.5
    c.shadow(CX + r(feet * 0.7 + p["hx"] * 0.3), GROUND + 1, 8 if not side else 7, 1)
    return c, (r(end_m[0]), r(end_m[1]), p["a"], p["wf"], p["w"])


# ------------------------------------------------------------------------------------ a sequence
def play(poses, fps, wind, loop):
    """Renders `poses` with cloth and hair following. wind: (x, y) or one per frame."""
    n = len(poses)
    winds = wind if isinstance(wind, list) else [wind] * n
    chains = [rig.Chain(8, 2.4, 230.0, 9.0, 0.24), rig.Chain(4, 2.0, 200.0, 11.0, 0.2), rig.Chain(2, 2.2, 300.0, 4.0)]
    anchors = [scarf_anchor, pony_anchor, lamp_anchor]
    out = []
    seen = poses[0]["dir"]
    for chain, at in zip(chains, anchors):
        chain.rest(at(poses[0]), winds[0] if loop else (0, 0))
    rounds = 4 if loop else 1
    for turn in range(rounds):
        for i, p in enumerate(poses):
            for chain, at in zip(chains, anchors):
                if p["dir"] != seen:
                    dx, dy = at(p)[0] - chain.p[0][0], at(p)[1] - chain.p[0][1]
                    chain.p = [(x + dx, y + dy) for x, y in chain.p]
                chain.step(at(p), winds[i], 1.0 / fps)
            seen = p["dir"]
            if turn == rounds - 1:
                c, hold = figure(p, *chains)
                if p["face"] == "flip":
                    c = c.flipped()
                    hold = (SIZE - 1 - hold[0], hold[1], 180 - hold[2], hold[3], hold[4])
                out.append((c, hold))
    return out


# ------------------------------------------------------------------------------------ the moves
def ready(d):
    """Between blows: a low fighting stance, the start and the end of every attack."""
    if d == "side":
        return pose(d, hy=1.2, lean=1.2, m=(5, 6), o=(6, 4), fm=(-4, 0), fo=(4, 0), a=-40)
    if d == "down":
        return pose(d, hy=1.2, m=(-6, 7), o=(4, 7), fm=(-5, 0), fo=(4.5, 0), a=70)
    return pose(d, hy=1.2, m=(7, 5), o=(-6, 5), fm=(5, 0), fo=(-4.5, 0), a=-60, ab=True)


def idle(d):
    out = []
    for i in range(8):
        k = math.sin(i / 8.0 * math.tau)
        late = math.sin((i - 1.4) / 8.0 * math.tau)
        up = -0.9 if k > 0.3 else (-0.4 if k > -0.3 else 0.3)
        m, o = BASE[d]["m"], BASE[d]["o"]
        out.append(pose(d, hy=max(up, 0) , head=(0, -0.8 * (k > 0.2)), tw=0,
                        m=(m[0], m[1] - 0.8 * late - 0.6), o=(o[0], o[1] - 0.8 * late - 0.4), sk=0.6 * late,
                        fm=(-2.4, 0) if d == "side" else BASE[d]["fm"], fo=(3.0, 0) if d == "side" else BASE[d]["fo"]))
        out[-1]["lean"] = 0.0 if d != "side" else 0.3 + 0.3 * k
        out[-1]["chest"] = k
    return out


def run(d, guard=False):
    """8 frames; the foot on the ground moves back at exactly the walking speed (no sliding)."""
    out = []
    reach = 6.6 if not guard else 4.0
    for i in range(8):
        feet = []
        for phase in (i / 8.0, (i / 8.0 + 0.5) % 1.0):
            if phase < 0.42:  # on the ground, front to back
                t = phase / 0.42
                feet.append((rig.lerp(reach, -reach, t), 0.0, "heel" if t < 0.2 else ("toe" if t > 0.8 else "flat")))
            else:  # swings forward, heel first up behind her
                t = (phase - 0.42) / 0.58
                feet.append((rig.lerp(-reach - 1, reach + 1, rig.ease(t)), -(6.0 if not guard else 2.5) * math.sin(math.pi * min(t * 1.15, 1.0)), "toe" if t < 0.55 else "heel"))
        bounce = -1.6 * math.sin((i / 8.0 * 2 % 1.0) * math.pi) + 1.0
        swing = math.cos(i / 8.0 * math.tau)
        if d == "side":
            p = pose(d, hy=bounce, lean=3.0, head=(0.6, 0.3), fm=(feet[0][0], feet[0][1]), fo=(feet[1][0], feet[1][1]), tm=feet[0][2], to=feet[1][2],
                     m=(-1.0 - 5.0 * swing, 7.4 - 1.4 * abs(swing)), o=(2.0 + 6.0 * swing, 6.8 - 1.8 * max(swing, 0)), sk=-1.6 + 0.8 * swing,
                     a=165 - 12 * swing, wf=False)
        else:
            s = -1 if d == "down" else 1
            legs = []
            for f, shape in ((feet[0], None), (feet[1], None)):
                lift = f[1]
                # seen from the front a stride is depth: a foot ahead is lower on the screen
                depth = f[0] * (0.32 if d == "down" else -0.32)
                legs.append((depth * (1 if lift == 0 else 0.5) + lift * 0.8, "knee" if lift < -2 else "flat"))
            p = pose(d, hy=bounce, lean=0.8 * swing * s, head=(0, 0.6 if d == "down" else -0.2),
                     fm=(3.0 * s, legs[0][0] - 1.0), fo=(-3.0 * s, legs[1][0] - 1.0), tm=legs[0][1], to=legs[1][1],
                     m=(s * (8.0 - 1.2 * abs(swing)), 7.4 + 2.2 * swing * s * -1), o=(-s * (8.0 - 1.2 * abs(swing)), 7.4 + 2.2 * swing * s),
                     tw=0.9 * swing, sk=0.9 * swing, a=(130 if d == "down" else 50), wf=(d == "up"))
        out.append(p)
    return out


WALK_WIND = {"side": (-150, -14), "down": (62, -84), "up": (0, 90)}


def guard_pose(d, i=0, hit=0.0):
    """Weapon held across, body behind it, knees bent."""
    k = 0.5 * math.sin(i / 4.0 * math.tau)
    if d == "side":
        return pose(d, hy=2.6 + k * 0.5 + hit, hx=-1 - 2 * hit, lean=0.6 - 2.5 * hit, head=(-0.6, 0.8), m=(7.5 - 2 * hit, 6.5 + k), two=6.0, o=(8, 0), fm=(-6, 0), fo=(4.5, 0), a=-82 + 8 * hit, mood="shut" if hit > 0.6 else "")
    if d == "down":
        return pose(d, hy=2.6 + k * 0.5 + hit, m=(-7, 7 + k - hit * 1.5), two=12.0, o=(6, 5), fm=(-5.5, 0), fo=(5.5, 0), a=-14, head=(0, 0.8), mood="shut" if hit > 0.6 else "")
    return pose(d, hy=2.6 + k * 0.5 + hit, m=(7, 5 + k), two=12.0, o=(-6, 3), fm=(5.5, 0), fo=(-5.5, 0), a=-166, ab=True, head=(0, 0.8))


def guard_walk(d):
    out = []
    for i, step in enumerate(run(d, True)):
        p = guard_pose(d, i / 2.0)
        for key in ("fm", "fo", "tm", "to"):
            p[key] = step[key]
        p["hy"] = 2.0 + 0.5 * step["hy"]
        out.append(p)
    return out


def parry(d):
    """The weapon knocks the blow aside: a sharp turn outwards, then back behind it."""
    if d == "side":
        flung = pose(d, hy=1.5, hx=2, lean=3, m=(10, -2), two=0, o=(-3, 6), fm=(-7, 0), fo=(6, 0), a=-15, mood="shout")
        open_ = pose(d, hy=0.5, hx=1, lean=-1.5, m=(4, -9), o=(-4, 5), fm=(-6, 0), fo=(6, 0), a=-115, mood="shout", ab=True, wf=False)
    elif d == "down":
        flung = pose(d, hy=1.5, m=(-10, 4), two=0, o=(8, 6), a=165, fm=(-6, 0), fo=(5.5, 0), lean=-2, mood="shout")
        open_ = pose(d, hy=0.5, m=(-9, -7), o=(8, 6), a=-130, fm=(-6, 0), fo=(5.5, 0), lean=-2, mood="shout")
    else:
        flung = pose(d, hy=1.5, m=(10, 2), two=0, o=(-8, 6), a=-10, fm=(6, 0), fo=(-5.5, 0), lean=2)
        open_ = pose(d, hy=0.5, m=(9, -7), o=(-8, 6), a=-50, fm=(6, 0), fo=(-5.5, 0), lean=2)
    return [flung, open_, mix(open_, ready(d), 0.35), mix(open_, ready(d), 0.8)]


def hurt(d):
    if d == "side":
        hit = pose(d, hx=-3, hy=0.5, lean=-5, head=(-2.2, 1.2), m=(6, 1), o=(8, 3), fm=(-6, 0), fo=(5, -3), to="heel", a=-30, mood="hurt", sk=2)
        back = pose(d, hx=-3, hy=2.5, lean=-2, head=(0.5, 1.5), m=(4, 6), o=(5, 5), fm=(-8, 0), fo=(3, 0), a=20, mood="hurt", sk=1)
    elif d == "down":
        hit = pose(d, hy=0, lean=2, head=(1, -1), m=(-10, 1), o=(10, -1), fm=(-5, 0), fo=(5, -2), a=140, mood="hurt", tw=1.5)
        back = pose(d, hy=3, lean=1, head=(0, 1.5), m=(-8, 6), o=(5, 7), fm=(-5.5, 0), fo=(5.5, 0), a=110, mood="hurt")
    else:
        hit = pose(d, hy=0, lean=-2, head=(-1, -1), m=(10, 1), o=(-10, -1), fm=(5, 0), fo=(-5, -2), a=40, tw=1.5)
        back = pose(d, hy=3, lean=-1, head=(0, 1.5), m=(8, 6), o=(-6, 7), fm=(5.5, 0), fo=(-5.5, 0), a=70)
    return [hit, mix(hit, back, 0.6), back, mix(back, ready(d), 0.6)]


def lantern(d):
    """Thắp Lại: the lantern goes up in her free hand, the weapon rests."""
    out = []
    for i in range(6):
        t = min(i / 2.0, 1.0)
        b = 0.4 * math.sin(i * 1.6)
        if d == "side":
            p = pose(d, lean=0.5 * t, head=(0, -0.6 * t), m=(-2, 8.8), o=(rig.lerp(4, 7, t), rig.lerp(8, -9.5 + b, rig.ease(t))), fm=(-3.5, 0), fo=(3.5, 0), a=110, wf=False)
        elif d == "down":
            p = pose(d, head=(0.4 * t, -0.6 * t), m=(-8.4, 8.6), o=(rig.lerp(8, 8, t), rig.lerp(8, -10 + b, rig.ease(t))), a=100)
        else:
            p = pose(d, head=(0, -0.6 * t), m=(8.4, 8.6), o=(rig.lerp(-8, -7, t), rig.lerp(8, -10 + b, rig.ease(t))), a=80)
        p["lamp"] = i < 1
        out.append(p)
    return out


def eat(d):
    out = []
    for i in range(4):
        bite = 1.0 if i in (1, 2) else 0.0
        if d == "side":
            p = pose(d, hy=1.2, lean=0.8, head=(0.2 + 0.8 * bite, 0.6 * bite), m=(6.0, 0.6 - bite), o=(5, 3), fm=(-3, 0), fo=(3, 0), w=False, item="bread", mood="shut" if bite else "")
        elif d == "down":
            p = pose(d, hy=1.2, head=(0, 0.8 * bite), m=(-2, 1.4 - bite), o=(3, 3), w=False, item="bread", mood="shut" if bite else "")
        else:
            p = pose(d, hy=1.2, head=(0, 0.8 * bite), m=(3, 2 - bite), o=(-3, 3), w=False, ab=True)
        out.append(p)
    return out


def cast(d):
    """A skill leaves her open hand: gather at the chest, throw forward, hold, back."""
    if d == "side":
        gather = pose(d, hy=2, hx=-1, lean=-2, m=(-5, 6), o=(2, 5), hand="o", fm=(-5, 0), fo=(3, 0), a=150, wf=False)
        out = pose(d, hy=1, hx=2, lean=3.5, m=(-6, 5), o=(11, -1), hand="o", fm=(-7, 0), fo=(6, 0), a=165, wf=False, mood="shout", to="flat", tm="toe")
    elif d == "down":
        gather = pose(d, hy=2.4, m=(-9, 5), o=(1, 4), hand="o", fm=(-5, 0), fo=(5, 0), a=150)
        out = pose(d, hy=1.5, lean=-1, m=(-10, 3), o=(4, 9), hand="o", fm=(-6, 0), fo=(5, 1), a=165, mood="shout")
    else:
        gather = pose(d, hy=2.4, m=(9, 5), o=(-1, 4), hand="o", fm=(5, 0), fo=(-5, 0), a=30, ab=False)
        out = pose(d, hy=0.5, lean=1, m=(10, 4), o=(-4, -10), hand="o", fm=(6, 0), fo=(-5, -1), a=20)
    return [mix(ready(d), gather, 0.7), gather, out, out, mix(out, ready(d), 0.4), mix(out, ready(d), 0.8)]


def charge(d, level):
    """The hammer goes back and down; deeper and shaking harder with each level."""
    k = (0.0, 0.5, 1.0, 1.5)[level]
    out = []
    for i in range(4):
        shake = (0.0, 0.5, 0.8, 1.3)[level] * (1 if i % 2 else -1)
        if d == "side":
            p = pose(d, hx=-1.5 - k, hy=1.5 + 1.8 * k, lean=-1.5 - 1.2 * k + shake * 0.4, head=(1.0 + 0.4 * k, 0.4), m=(-6.5 - 0.6 * k, 4 - 3.0 * k + shake), two=5, fm=(-6 - k, 0), fo=(5 + k, 0), a=170 + 18 * k, wf=False, mood="" if level < 3 else "shout")
        elif d == "down":
            p = pose(d, hy=1.5 + 1.8 * k, lean=-1.5 - k + shake * 0.4, m=(-9, 4 - 2.5 * k + shake), two=5, fm=(-5.5 - k, 0), fo=(5.5 + k, 0), a=175 + 20 * k, tw=1.0 + k * 0.5, mood="" if level < 3 else "shout")
        else:
            p = pose(d, hy=1.5 + 1.8 * k, lean=1.5 + k + shake * 0.4, m=(9, 4 - 2.5 * k + shake), two=5, fm=(5.5 + k, 0), fo=(-5.5 - k, 0), a=5 - 20 * k, tw=1.0 + k * 0.5, wf=True)
        out.append(p)
    return out


# --- blows: (wind-up, middle of the swing, end of the swing) ------------------------------------------
def blow(kind, d, power=1.0, two=0.0):
    """Key poses of one blow. `power` widens stance, lean and crouch; `two` = other hand on the shaft."""
    k = power
    s = d == "side"
    if kind == "chop":
        if s:
            keys = [dict(hx=-2 * k, lean=-2.5 * k, m=(-5, -8.5), a=-155, wf=False, fm=(-4 * k, 0), fo=(3 * k, -1), to="heel"),
                    dict(hx=1, hy=0.5, lean=2, m=(7, -5), a=-40, fm=(-5 * k, 0), fo=(5 * k, 0), mood="shout"),
                    dict(hx=2.5 * k, hy=2 * k, lean=4 * k, m=(8.5, 6), a=48, fm=(-6.5 * k, 0), tm="toe", fo=(6 * k, 0), sk=-2, mood="shout")]
        elif d == "down":
            keys = [dict(hy=-0.6, lean=1, m=(-3, -11), o=(6, 4), a=-75, wf=False, ab=True, fm=(-4, 0), fo=(4, 0)),
                    dict(hy=1, m=(-5, 1), o=(7, 5), a=60, fm=(-5, 1), fo=(4, -1), mood="shout"),
                    dict(hy=2.6 * k, lean=-1, m=(-1, 11.5), o=(8, 3), a=82, fm=(-5.5 * k, 1), fo=(5 * k, -1), mood="shout")]
        else:
            keys = [dict(hy=1, lean=-1, m=(5, -7), o=(-6, 5), a=75, wf=True, fm=(4, 0), fo=(-4, 0)),
                    dict(hy=0, m=(4, -11), o=(-6, 3), a=-70, ab=True, fm=(5, -1), fo=(-4, 0)),
                    dict(hy=1.6 * k, lean=1, head=(0, 1.2), m=(1, -9), o=(-7, 2), a=-98, ab=True, fm=(5 * k, -1.4), fo=(-5 * k, 0.4))]
    elif kind == "sweep":
        if s:
            keys = [dict(hx=-1.5 * k, hy=1, lean=-2 * k, m=(-7, 3), a=185, wf=False, tw=1, fm=(-4 * k, 0), fo=(4 * k, 0)),
                    dict(hx=1, hy=1.6, lean=1.5, m=(4, 8), a=78, fm=(-5 * k, 0), fo=(5 * k, 0), mood="shout"),
                    dict(hx=2.5 * k, hy=1.6 * k, lean=3 * k, m=(9.5, 2), a=-16, fm=(-6.5 * k, 0), tm="toe", fo=(6 * k, 0), sk=-2, mood="shout")]
        elif d == "down":
            keys = [dict(hy=1, lean=-2 * k, m=(-9.5, 1), o=(4, 6), a=195, tw=1.5, fm=(-5 * k, 0), fo=(4, 0)),
                    dict(hy=1.6, m=(-4, 9), o=(8, 5), a=105, fm=(-5 * k, 1), fo=(5, 0), mood="shout"),
                    dict(hy=1.6 * k, lean=2.4 * k, m=(6.5, 7.5), o=(9, 1), a=14, tw=-1.5, fm=(-5 * k, 1), fo=(5.5 * k, 0), mood="shout")]
        else:
            keys = [dict(hy=1, lean=2 * k, m=(9.5, 3), o=(-4, 6), a=12, tw=1.5, wf=True, fm=(5 * k, 0), fo=(-4, 0)),
                    dict(hy=1, m=(5, -6), o=(-8, 5), a=-65, ab=True, fm=(5 * k, -1), fo=(-5, 0)),
                    dict(hy=1.6 * k, lean=-2.4 * k, m=(-6, -3), o=(-9, 3), a=-168, ab=True, tw=-1.5, fm=(5 * k, -1), fo=(-5.5 * k, 0))]
    elif kind == "back":
        if s:
            keys = [dict(hx=-1, hy=1.6, lean=0.5, m=(-3, 8), a=128, wf=True, tw=-1, fm=(-3, 0), fo=(5 * k, 0)),
                    dict(hx=1, hy=1, lean=1.5, m=(7, 6), a=40, fm=(-5 * k, 0), fo=(5 * k, 0), mood="shout"),
                    dict(hx=2 * k, hy=0, lean=0.5, head=(-0.5, -0.5), m=(7.5, -6.5), a=-72, fm=(-6 * k, 0), tm="toe", fo=(5.5 * k, 0), sk=-2, mood="shout")]
        elif d == "down":
            keys = [dict(hy=1.6, lean=2 * k, m=(5, 5), o=(8, 6), a=0, tw=-1.5, fm=(-4, 0), fo=(5 * k, 0)),
                    dict(hy=1.6, m=(-2, 10), o=(8, 5), a=85, fm=(-5, 0), fo=(5 * k, 1), mood="shout"),
                    dict(hy=1.2 * k, lean=-2.4 * k, m=(-10, 3), o=(7, 7), a=172, tw=1.5, fm=(-5.5 * k, 0), fo=(5 * k, 1), mood="shout")]
        else:
            keys = [dict(hy=1.6, lean=-2 * k, m=(-4, 0), o=(-9, 5), a=-172, ab=True, tw=-1.5, fm=(4, 0), fo=(-5 * k, 0)),
                    dict(hy=1, m=(3, -8), o=(-8, 6), a=-100, ab=True, fm=(5, 0), fo=(-5 * k, -1)),
                    dict(hy=1.2 * k, lean=2.4 * k, m=(10, 0), o=(-7, 7), a=-8, tw=1.5, wf=True, fm=(5.5 * k, 0), fo=(-5 * k, -1))]
    elif kind == "rise":
        if s:
            keys = [dict(hx=-1, hy=3.6 * k, lean=2, m=(-4, 8.5), a=140, fm=(-6 * k, 0), fo=(4 * k, 0)),
                    dict(hx=1.5, hy=1.5, lean=2.5, m=(7.5, 6), a=35, fm=(-6 * k, 0), fo=(5 * k, 0), mood="shout"),
                    dict(hx=2 * k, hy=-1.6 * k, lean=-1.5 * k, head=(-1, -0.6), m=(5.5, -9.5), a=-88, wf=True, fm=(-5 * k, -1), tm="toe", fo=(4.5 * k, 0), sk=-2, mood="shout")]
        elif d == "down":
            keys = [dict(hy=3.6 * k, lean=2, m=(5, 9), o=(8, 5), a=48, fm=(-5 * k, 0), fo=(5 * k, 0)),
                    dict(hy=1, lean=0, m=(-4, 9), o=(8, 5), a=120, fm=(-5 * k, 0), fo=(5 * k, 0), mood="shout"),
                    dict(hy=-1.4 * k, lean=-2 * k, m=(-8, -7.5), o=(8, 6), a=-122, fm=(-4 * k, 0), fo=(4.5 * k, 0), mood="shout")]
        else:
            keys = [dict(hy=3.6 * k, lean=2, m=(8, 8), o=(-7, 5), a=60, wf=True, fm=(5 * k, 0), fo=(-5 * k, 0)),
                    dict(hy=1, m=(8, -3), o=(-8, 5), a=-30, ab=True, fm=(5 * k, 0), fo=(-5 * k, 0)),
                    dict(hy=-1.4 * k, lean=-2 * k, m=(0, -11), o=(-8, 6), a=-112, ab=True, fm=(4 * k, 0), fo=(-4.5 * k, 0))]
    elif kind == "slam":
        if s:
            keys = [dict(hx=-2 * k, hy=-2, lean=-3.5 * k, head=(0, -0.6), m=(-4, -10), a=-168, wf=False, ab=True, fm=(-3, 0), tm="toe", fo=(4, -3 * k), to="knee", sk=1),
                    dict(hx=1, hy=-2.4, lean=2, m=(6, -8), a=-62, fm=(-5, -2), tm="toe", fo=(6 * k, -2), mood="shout"),
                    dict(hx=3 * k, hy=4.4 * k, lean=5.2, head=(0.6, 0.6), m=(9.5, 7), a=44, fm=(-8, 0), tm="toe", fo=(7, 0), sk=-3, mood="shout")]
        elif d == "down":
            keys = [dict(hy=-2, lean=0, m=(-1.5, -12), a=-92, wf=False, ab=True, fm=(-4, 0), tm="toe", fo=(4, -2.5 * k), to="knee"),
                    dict(hy=-2.4, m=(-2, -4), a=-60, fm=(-5, -1), fo=(5, -1), mood="shout"),
                    dict(hy=4.4 * k, m=(-0.5, 11), a=88, fm=(-6.5, 1), fo=(6.5, 0), head=(0, 1.4), mood="shout")]
        else:
            keys = [dict(hy=-1.6, m=(3, -9), a=82, wf=True, fm=(4, 0), tm="toe", fo=(-4, -2.5 * k), to="knee"),
                    dict(hy=-2.4, m=(2.5, -12), a=-88, ab=True, fm=(5, -1), fo=(-5, -1)),
                    dict(hy=3.6 * k, head=(0, 1.6), m=(0.5, -7), a=-90, ab=True, fm=(6.5, 0), fo=(-6.5, 0))]
    elif kind == "stab":
        if s:
            keys = [dict(hx=-2.5 * k, hy=1.6, lean=-1.5 * k, m=(-6, 3.5), o=(6, 2), a=-4, fm=(-5 * k, 0), fo=(3, 0)),
                    dict(hx=2, hy=1.6, lean=2.5, m=(6, 3), o=(-2, 6), a=0, fm=(-7 * k, 0), tm="toe", fo=(6 * k, -1), to="heel", mood="shout"),
                    dict(hx=3.6 * k, hy=2.6 * k, lean=4.6 * k, m=(11, 1), o=(-6, 5), a=2, fm=(-9 * k, 0), tm="toe", fo=(7.5 * k, 0), sk=-3, mood="shout")]
        elif d == "down":
            keys = [dict(hy=0.6, lean=-1, m=(-7, 1), o=(5, 7), a=88, fm=(-5, -1), fo=(4, 0)),
                    dict(hy=1.6, m=(-4, 7), o=(8, 5), a=88, fm=(-5, 0), fo=(5, 0), mood="shout"),
                    dict(hy=3 * k, lean=1, head=(0, 1), m=(-1.5, 11.5), o=(9, 2), a=90, fm=(-5, 1.6), fo=(6, -2), mood="shout")]
        else:
            keys = [dict(hy=1.6, lean=1, m=(7, 4), o=(-5, 6), a=-88, wf=True, fm=(5, 0.6), fo=(-4, 0)),
                    dict(hy=1, m=(5, -4), o=(-8, 5), a=-90, ab=True, fm=(5, 0), fo=(-5, 0)),
                    dict(hy=0.6, lean=-1, m=(1.5, -10), o=(-9, 3), a=-90, ab=True, fm=(5, -2.4), fo=(-6, 1))]
    elif kind == "ram":
        up = {"side": (9, 6, -86), "down": (-6, 9, -10), "up": (7, -2, -170)}[d]
        if s:
            keys = [dict(hx=-3, hy=3, lean=-2, m=(2, 7), a=-96, fm=(-6, 0), fo=(3, 0)),
                    dict(hx=3, hy=2.4, lean=5, m=(9, 6), a=-84, fm=(-8, -1), tm="toe", fo=(6, -2), to="heel", mood="shout"),
                    dict(hx=4, hy=2.4, lean=5.5, m=(10, 5), a=-80, fm=(6, 0), fo=(-8, -2), to="toe", sk=-3, mood="shout")]
        else:
            q = -1 if d == "down" else 1
            keys = [dict(hy=3.4, m=(q * 6, 5), a=up[2], ab=d == "up", fm=(q * 5, 0), fo=(-q * 5, 0)),
                    dict(hy=2, m=(up[0], up[1]), a=up[2], ab=d == "up", fm=(q * 4, 1), fo=(-q * 4, -3), to="knee", mood="shout"),
                    dict(hy=2, m=(up[0], up[1] + (1.5 if d == "down" else -3)), a=up[2], ab=d == "up", fm=(q * 4, -3), tm="knee", fo=(-q * 4, 1), mood="shout")]
        two = 9.0
    elif kind == "dash":
        if s:
            keys = [dict(hx=-2, hy=4, lean=1, m=(-6, 6), o=(5, 5), a=170, wf=False, fm=(-6, 0), fo=(4, 0)),
                    dict(hx=2, hy=4, lean=7, head=(1, 1.4), m=(-7, 1), o=(6, 6), a=190, wf=False, fm=(-10, -2), tm="toe", fo=(7, -1), to="heel", sk=-3, mood="shout"),
                    dict(hx=3, hy=3.6, lean=6.5, head=(1, 1.2), m=(10, 3), o=(-6, 4), a=-10, fm=(-10, 0), tm="toe", fo=(8, 0), sk=-3, mood="shout")]
        else:
            q = -1 if d == "down" else 1
            keys = [dict(hy=4, m=(q * 8, 4), a=90 - q * 80, fm=(q * 5, 0), fo=(-q * 5, 0)),
                    dict(hy=4, lean=q * 2, head=(0, 1.5 if d == "down" else -0.5), m=(q * 10, 1), a=90 - q * 100, fm=(q * 5, -3), tm="knee", fo=(-q * 5, 1), mood="shout"),
                    dict(hy=3.4, lean=-q * 2, head=(0, 1 if d == "down" else 0), m=(-q * 6, 6 if d == "down" else -3), ab=d == "up", a=90 - q * 260 if d == "down" else -170, fm=(q * 5, 1), fo=(-q * 6, -1), mood="shout")]
    elif kind == "throw":
        if s:
            keys = [dict(hx=-2.5, hy=0.6, lean=-3, m=(-7, -6), o=(7, 1), a=-150, wf=False, ab=True, fm=(-5, 0), fo=(4, -2), to="heel"),
                    dict(hx=1, hy=0.6, lean=2, m=(5, -7), o=(0, 6), a=-40, fm=(-6, 0), fo=(6, 0), mood="shout"),
                    dict(hx=3, hy=1.6, lean=4.5, m=(10.5, 1), o=(-6, 5), a=10, hand="m", w=False, fm=(-8, 0), tm="toe", fo=(6.5, 0), sk=-3, mood="shout")]
        elif d == "down":
            keys = [dict(hy=0, lean=-1.5, m=(-9, -7), o=(6, 6), a=-120, fm=(-5, -1), fo=(4, 0), tw=1.5),
                    dict(hy=1, m=(-6, 0), o=(8, 5), a=60, fm=(-5, 1), fo=(4, 0), mood="shout"),
                    dict(hy=2, lean=1.5, m=(1, 10), o=(9, 3), a=80, hand="m", w=False, fm=(-5, 1.6), fo=(5, -1), tw=-1.5, mood="shout")]
        else:
            keys = [dict(hy=1, lean=1.5, m=(9, -4), o=(-6, 6), a=60, wf=True, fm=(5, 0), fo=(-4, 0), tw=1.5),
                    dict(hy=0.6, m=(7, -9), o=(-8, 5), a=-60, ab=True, fm=(5, -1), fo=(-4, 0)),
                    dict(hy=1, lean=-1.5, m=(1, -10), o=(-9, 3), a=-90, hand="m", w=False, ab=True, fm=(5, -2), fo=(-5, 0), tw=-1.5)]
    else:
        raise ValueError(kind)
    out = [pose(d, **key) for key in keys]
    if two:
        for p in out:
            p["two"] = two
    return out


def attack(d, kind, power=1.0, two=0.0, hold=0.0, recoil=0.0, leap=0.0):
    """7 frames of one blow. leap lifts her off the floor in the middle of the swing."""
    wind, middle, hit = blow(kind, d, power, two)
    start = ready(d)
    first = mix(start, wind, 0.62)
    over = dict(hit)
    turn = 1.0 if hit["a"] >= wind["a"] else -1.0
    over["a"] = hit["a"] + turn * 10
    over["hy"] = hit["hy"] + 0.6
    over["mood"] = ""
    if leap:
        for p, up in ((wind, 0.0), (middle, leap)):
            p["hy"] -= up
            p["fm"] = (p["fm"][0] + (1 if up else 0), p["fm"][1] - up)
            p["fo"] = (p["fo"][0], p["fo"][1] - up)
            if up:
                p["tm"], p["to"] = "toe", "knee"
    end = pose(d, **{k: v for k, v in start.items() if k in BASE[d]})
    if turn > 0 and end["a"] > hit["a"]:
        end["a"] -= 360
    if abs(end["a"] - hit["a"]) > 180:
        end["a"] += 360 if end["a"] < hit["a"] else -360
    if abs(start["a"] - wind["a"]) > 180:
        first["a"] = rig.lerp(start["a"] + (360 if start["a"] < wind["a"] else -360), wind["a"], 0.62)
    frames = [first, wind, middle, hit, over, mix(over, end, 0.45), mix(over, end, 0.85)]
    for p in frames:
        p["edge"] = turn
        if "two" in p and not two and kind != "ram":
            p.pop("two")
    frames[-1].pop("two", None)
    return frames


def spin(d, power=1.0, two=0.0, turns=1):
    """The whole body turns once: the pictures of the other directions, weapon always outwards."""
    order = {"side": ["side", "down", "side<", "up"], "down": ["down", "side<", "up", "side"], "up": ["up", "side", "down", "side<"]}[d]
    out = []
    coil = blow("sweep", d, power, two)[0]
    out += [mix(ready(d), coil, 0.6), coil]
    for i, look in enumerate((order[1], order[2], order[3], order[0])):
        flip = look.endswith("<")
        e = look.rstrip("<")
        if e == "side":
            p = pose(e, hy=2 * power, lean=1.5, m=(10, 3), a=2, o=(-5, 5), fm=(-5, 0), fo=(5, 0), sk=-2.4, mood="shout")
        elif e == "down":
            p = pose(e, hy=2 * power, lean=-1, m=(-10.5, 4), a=172, o=(9, 5), fm=(-5, 0), fo=(5, 0), sk=2.4, mood="shout")
        else:
            p = pose(e, hy=2 * power, lean=1, m=(10.5, 3), a=8, o=(-9, 5), fm=(5, 0), fo=(-5, 0), sk=2.4, wf=True)
        if flip:
            p["face"] = "flip"
        if two:
            p["two"] = two
        out.append(p)
    out.append(mix(out[-1], ready(d), 0.7))
    out[-1].pop("two", None)
    for p in out:
        p["edge"] = -1.0
    return out


def dodge(d):
    """Down, over the shoulder, up: two frames of a dive, the ball, the landing."""
    dive = {
        "side": pose("side", hx=-1, hy=4.5, lean=7, head=(1.6, 2.6), m=(8, 7), o=(9, 6), fm=(-9, 0), tm="toe", fo=(-3, 0), to="toe", w=False),
        "down": pose("down", hy=6, head=(0, 2.4), m=(-5, 9), o=(5, 9), fm=(-4, -1), fo=(4, -1), w=False),
        "up": pose("up", hy=5, head=(0, 1.5), m=(5, 0), o=(-5, 0), fm=(4, 1), fo=(-4, 1), ab=True, w=False),
    }[d]
    land = {
        "side": pose("side", hx=1, hy=5, lean=3.5, head=(0.8, 1), m=(5, 8), o=(-4, 5), fm=(-6, 0), tm="toe", fo=(5, 0), w=False),
        "down": pose("down", hy=5, head=(0, 1), m=(-6, 9), o=(8, 5), fm=(-5.5, 0), fo=(5.5, 0), w=False),
        "up": pose("up", hy=5, head=(0, 1), m=(7, 8), o=(-8, 5), fm=(5.5, 0), fo=(-5.5, 0), w=False),
    }[d]
    return dive, land


# Rolled up small: hair and scarf inside, knees against the chest, boots last.
TUCKED = fv.part([
    ".....cCCCCC......",
    "...cCCCCCCCCd....",
    "..cCCCCCCCCCCd...",
    ".cCCCRRrCCCCCCd..",
    ".cCRRRRRrCCCCCd..",
    ".CRRHHHHRCCCCCBd.",
    "..HHhhhhHHCCCBBTt",
    ".HHhjjhhhHdBBTTTt",
    ".HhhhhhHSSTTTTTTt",
    ".HHhHHSSSSTTTTTt.",
    "..HHSSeSSCCTTTKKK",
    "...HSSSSdCCCSKKKK",
    "....sSSs.dCSSKKKk",
    "..........TTtKKk.",
    "..........tttkkk.",
], old.M)


def ball(angle, d):
    grid = Canvas(21, 21)
    grid.paste(TUCKED, 2, 3)
    return rig.turned(grid, (10, 10), 23, angle)


def dodge_frames(d):
    dive, land = dodge(d)
    wind = {"side": (-300, -20), "down": (10, -240), "up": (0, 220)}[d]
    frames = play([mix(ready(d), dive, 0.55), dive], 30, wind, False)
    chain = rig.Chain(8, 2.4, 120.0, 14.0, 0.3)
    rolls = []
    for i in range(3):
        c = Canvas(SIZE, SIZE)
        x, y = CX + (i - 1) * 2 * (d == "side"), GROUND - 8 - (2 if i == 1 else 0)
        if i == 0:
            chain.rest((x, y - 3), wind)
        chain.step((x - (3 if d == "side" else 0), y - 3), wind, 1 / 24.0)
        turn = (0.55 + i * 2.1) * (1 if d != "up" else -1)
        b = ball(turn, d)
        if d != "up":
            draw_chain(c, chain, [3.2, 3.6, 3.6, 3.4, 3.2, 3.0, 2.8, 2.2], pal.DANGER, pal.WINE, 3)
        c.paste(b, r(x) - 11, r(y) - 11)
        if d == "up":
            draw_chain(c, chain, [3.2, 3.6, 3.6, 3.4, 3.2, 3.0, 2.8, 2.2], pal.DANGER, pal.WINE, 3)
        fv.rim_light(c, old.RIM, -1)
        fv.selective_outline(c, old.DARK)
        c.shadow(r(x), GROUND + 1, 8, 1)
        rolls.append((c, (CX, 40, 0, False, False)))
    tail = play([land, mix(land, ready(d), 0.6)], 24, [(wind[0] * 0.6, wind[1] * 0.6), (0, 0)], False)
    return frames + rolls + tail


def death(d):
    """Knees, then the floor. Always ends lying on her side (the side picture)."""
    if d == "side":
        kneel = pose(d, hx=-1, hy=7, lean=1, head=(1, 2.5), m=(3, 9), o=(4, 8), fm=(-9, 0), tm="toe", fo=(-4, 0), to="toe", mood="hurt", w=False)
        fall = pose(d, hx=1, hy=8, lean=7, head=(3, 6), m=(6, 7), o=(7, 6), fm=(-10, 0), tm="toe", fo=(-6, 0), to="toe", mood="hurt", w=False)
    elif d == "down":
        kneel = pose(d, hy=7, head=(0, 2.5), m=(-7, 9), o=(7, 9), fm=(-5, -1), tm="knee", fo=(5, -1), to="knee", mood="hurt", w=False)
        fall = pose(d, hy=9, lean=4, head=(3, 5), m=(-5, 8), o=(6, 7), fm=(-5, -1), tm="knee", fo=(5, -1), to="knee", mood="hurt", w=False)
    else:
        kneel = pose(d, hy=7, head=(0, 2.5), m=(7, 9), o=(-7, 9), fm=(5, -1), tm="knee", fo=(-5, -1), to="knee", w=False)
        fall = pose(d, hy=9, lean=-4, head=(-3, 5), m=(5, 8), o=(-6, 7), fm=(5, -1), tm="knee", fo=(-5, -1), to="knee", w=False)
    first = hurt(d)[0]
    out = play([first, mix(first, kneel, 0.6), kneel, kneel, fall], 9, (0, 0), False)
    lying = lying_picture()
    return out + [(lying, (CX, 50, 0, False, False)), (lying, (CX, 50, 0, False, False))]


def lying_picture():
    """On her side, scarf spread over the ash."""
    c = Canvas(SIZE, SIZE)
    y = GROUND - 9
    scarf = fv.part([
        "...........rRRR",
        ".....rRRRrRRRRr",
        "..rRRRrrRRRr...",
        "RRRr...........",
        "rr.............",
    ], old.M)
    head = fv.rot90(old.HEAD_HURT["side"], 1)
    torso = fv.rot90(old.TORSO["side"], 1)
    c.paste(scarf, 6, y + 5)
    legs = fv.part([
        "TTTTTTt....KKk",
        "TTTTTTTTTTKKKk",
        "tTTTTTTTTTKKKk",
        ".ttttTTTTTKKKKk",
        "......tttt.KKKk",
        "............kkk",
    ], old.M)
    c.paste(legs, 38, y + 3)
    c.paste(torso, 27, y - 1)
    c.paste(head, 17, y - 1)
    c.paste(fv.part(["cCCCCd.", "dCCCCCSS", ".dddddSs"], old.M), 28, y + 7)
    fv.rim_light(c, old.RIM, -1)
    fv.selective_outline(c, old.DARK)
    c.shadow(33, GROUND + 1, 18, 1)
    return c


# ---------------------------------------------------------------------------------- the list
# action -> (kind, options). Names: <weapon>_<n> combo, _f<n> finisher, _dodge/_parry/_swap openings, _special.
BLOWS = {
    "pick_1": ("chop", dict(power=1.0)),
    "pick_2": ("rise", dict(power=0.8)),
    "pick_3": ("slam", dict(power=0.9, two=5)),
    "pick_f1": ("back", dict(power=1.2)),
    "pick_f2": ("sweep", dict(power=1.4, two=5)),
    "pick_f3": ("slam", dict(power=1.15, two=5, leap=3)),
    "pick_dodge": ("stab", dict(power=0.9)),
    "pick_parry": ("rise", dict(power=1.2, two=5)),
    "pick_swap": ("sweep", dict(power=1.0)),
    "pick_special": ("throw", dict()),
    "cleaver_1": ("chop", dict(power=0.7)),
    "cleaver_2": ("back", dict(power=0.7)),
    "cleaver_3": ("sweep", dict(power=0.7)),
    "cleaver_4": ("stab", dict(power=0.9)),
    "cleaver_f1": ("dash", dict()),
    "cleaver_f2": ("spin", dict(power=1.0)),
    "cleaver_f3": ("stab", dict(power=0.8)),
    "cleaver_dodge": ("spin", dict(power=1.3)),
    "cleaver_parry": ("back", dict(power=1.0)),
    "cleaver_swap": ("stab", dict(power=1.1)),
    "cleaver_special": ("throw", dict()),
    "hammer_1": ("sweep", dict(power=1.3, two=5)),
    "hammer_2": ("back", dict(power=1.3, two=5)),
    "hammer_3": ("slam", dict(power=1.0, two=5)),
    "hammer_f1": ("ram", dict()),
    "hammer_f2": ("spin", dict(power=1.5, two=5)),
    "hammer_f3": ("slam", dict(power=1.25, two=5, leap=4)),
    "hammer_dodge": ("stab", dict(power=1.0, two=5)),
    "hammer_parry": ("slam", dict(power=1.1, two=5, leap=2)),
    "hammer_swap": ("sweep", dict(power=1.4, two=5)),
    "hammer_c1": ("sweep", dict(power=1.4, two=5)),
    "hammer_c2": ("chop", dict(power=1.35, two=5)),
    "hammer_c3": ("slam", dict(power=1.3, two=5, leap=3)),
    "hammer_special": ("slam", dict(power=1.2, two=5, leap=6)),
    "axe_1": ("sweep", dict(power=1.1, two=4)),
    "axe_2": ("back", dict(power=1.1, two=4)),
    "axe_3": ("spin", dict(power=1.2, two=4)),
    "axe_f1": ("chop", dict(power=1.2, two=4, leap=5)),
    "axe_f2": ("spin", dict(power=1.6, two=4)),
    "axe_f3": ("slam", dict(power=1.1, two=4)),
    "axe_dodge": ("sweep", dict(power=1.5)),
    "axe_parry": ("rise", dict(power=1.1, two=4)),
    "axe_swap": ("spin", dict(power=1.0)),
    "axe_special": ("throw", dict()),
    "attack": ("chop", dict(power=0.8)),
}
FPS = {"idle": 7, "walk": 16, "guardwalk": 10, "guard": 5, "parry": 16, "hurt": 16, "death": 9, "relight": 9, "eat": 6,
       "cast": 16, "charge1": 10, "charge2": 13, "charge3": 18, "dodge": 24, "spinning": 20}


def spinning(d):
    """The axe special held: turning on the spot for as long as it lasts (loop)."""
    frames = spin(d, 1.4)[2:6]
    return frames


def render(action, d):
    """[(canvas, hold)] of one animation in one direction. hold = (x, y, angle, front, shown)."""
    if action in BLOWS:
        kind, options = BLOWS[action]
        poses = spin(d, **options) if kind == "spin" else attack(d, kind, **options)
        push = {"side": -1, "down": 0, "up": 0}[d]
        out = play(poses, 18, [(0, 0), (0, 0), (push * 110, 10), (push * 90, 20), (push * 30, 20), (0, 0), (0, 0)], False)
        return [(c, h + (int(p.get("edge", 1.0)),)) for (c, h), p in zip(out, poses)]
    if action == "dodge":
        frames = dodge_frames(d)
    elif action == "death":
        frames = death(d)
    else:
        moves = {
            "idle": (idle, (0, 0), True), "walk": (run, WALK_WIND[d], True), "guard": (lambda e: [guard_pose(e, i) for i in range(4)], (0, 0), True),
            "guardwalk": (guard_walk, tuple(v * 0.4 for v in WALK_WIND[d]), True), "parry": (parry, (0, 0), False),
            "block": (lambda e: [guard_pose(e, 0, 1.0), guard_pose(e, 0, 0.6), guard_pose(e, 0, 0.2)], (0, 0), False),
            "hurt": (hurt, {"side": (60, 0), "down": (0, 60), "up": (0, -40)}[d], False), "relight": (lantern, (6, -20), False),
            "eat": (eat, (0, 0), True), "cast": (cast, [(0, 0), (0, 0), (-160 if d == "side" else 0, -60), (-60 if d == "side" else 0, 0), (0, 0), (0, 0)], False),
            "charge1": (lambda e: charge(e, 1), (0, 0), True), "charge2": (lambda e: charge(e, 2), (10, -40), True),
            "charge3": (lambda e: charge(e, 3), (20, -110), True), "spinning": (spinning, (0, -30), True),
        }
        make, wind, loop = moves[action]
        frames = play(make(d), FPS.get(action, 10), wind, loop)
    return [(c, h + (1,)) for c, h in frames]


ORDER = ["idle", "walk", "dodge", "guard", "guardwalk", "block", "parry", "hurt", "death", "relight", "eat", "cast",
         "charge1", "charge2", "charge3", "spinning"] + list(BLOWS)


def preview(folder, wanted):
    from PIL import Image
    import draw_held_weapons as held
    k = 4
    os.makedirs(folder, exist_ok=True)
    for action in wanted:
        weapon = held.for_action(action)
        rows = []
        for d in DIRS:
            row = []
            for c, (x, y, a, front, shown, edge) in render(action, d):
                layer = held.picture(weapon, a, edge) if shown else None
                full = Canvas(SIZE, SIZE)
                if layer is not None and not front:
                    full.paste(layer, x - layer.w // 2, y - layer.h // 2)
                full.paste(c, 0, 0)
                if layer is not None and front:
                    full.paste(layer, x - layer.w // 2, y - layer.h // 2)
                row.append(full)
            rows.append(row)
        w = max(len(row) for row in rows)
        im = Image.new("RGB", (w * SIZE, 3 * SIZE), (62, 66, 80))
        for j, row in enumerate(rows):
            for i, c in enumerate(row):
                for y in range(SIZE):
                    for x in range(SIZE):
                        v = c.px[y][x]
                        if v is not None:
                            im.putpixel((i * SIZE + x, j * SIZE + y), pal.rgba(v)[:3])
        im.resize((im.width * k, im.height * k), 0).save(os.path.join(folder, action + ".png"))


def main():
    if "--preview" in sys.argv:
        at = sys.argv.index("--preview")
        preview(sys.argv[at + 1], sys.argv[at + 2:] or ORDER)
        return
    pxl = PxlFile("ASSET-001 ASSET-002 chr_innkeeper_v2", "sheet",
                  "the-last-hearth/assets/characters/innkeeper/chr_innkeeper_v2", (SIZE, SIZE))
    pxl.fps = [f"{action}={FPS.get(action, 18)}" for action in ORDER]
    for action in ORDER:
        for d in DIRS:
            frames = render(action, d)
            hold = []
            for i, (canvas, (x, y, a, front, shown, edge)) in enumerate(frames):
                pxl.add(f"{action} {d} {i}", canvas)
                hold += [x, y, r(a) % 360, int(front) + 2 * int(shown) + 4 * int(edge < 0)]
            pxl.holds[f"{action}_{d}"] = hold
    pxl.save(old.OUT, "ASSET-001/002 Maren (64x64), rigged poses: written by tools/pixel_art/draw_maren_rig.py.\n"
             "Change the poses there, not here. Cells: '<action> <dir> <frame>'.")
    print(f"wrote {old.OUT}")


if __name__ == "__main__":
    main()
