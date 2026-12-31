#!/usr/bin/env python3
"""D7.1: the two people of the ending, animated like everybody else since D7 (ART_BIBLE 10.16, 10.18).

- chr_ysolde_v2 (48x48): old, small, slow. Hand-drawn heads; shawl, skirt and hem follow the body,
  the braid is a chain (rig.Chain). She never makes a movement she does not need: long still frames,
  a breath, one blink. idle, walk (down/up/side); sit, eat, kneel (front, as the game knew them);
  sit_side, eat_side (at a table), gaze (looks into the fire, side), rise (gets up from the chair).
- chr_innkeeper_sit_v2 (64x64): Maren on a chair, side view, on the rig of draw_maren_rig.py.
  sit, eat, bow. Her bowl stands on the table, not in the picture.

    python3 -B tools/pixel_art/draw_ending_people.py [--preview OUT.png]      (OVERWRITES both .pxl)
"""
import math
import os
import sys

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import draw_maren_rig as mr  # noqa: E402
import figure_v2 as fv  # noqa: E402
import palette as pal  # noqa: E402
import rig  # noqa: E402
from canvas import Canvas as Grid, PxlFile  # noqa: E402
from draw_npcs_v2 import DARK, RIM  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
SRC = os.path.join(ROOT, "source_art", "pixel", "characters")
GROUND = 45
CX = 24

def ri(v):
    return int(math.floor(v + 0.5))


class Canvas(Grid):
    """Takes places between two pixels."""

    def poly(self, points, i):
        Grid.poly(self, [(ri(x), ri(y)) for x, y in points], i)

    def line(self, x0, y0, x1, y1, i):
        Grid.line(self, ri(x0), ri(y0), ri(x1), ri(y1), i)

    def rect(self, x, y, w, h, i):
        Grid.rect(self, ri(x), ri(y), ri(w), ri(h), i)

    def ellipse(self, x, y, rx, ry, i):
        Grid.ellipse(self, ri(x), ri(y), rx, ry, i)


M = {"W": pal.ASH_WHITE, "w": pal.ASH_LIGHT, "v": pal.ASH, "S": pal.SKIN_LIGHT, "s": pal.SKIN_DARK, "e": pal.ASH_BLACK, "l": pal.STONE_LIGHT}
HEAD = {
    "down": [
        "....WWWW....",
        "..WWWwwWWW..",
        ".WWwWWWWwWW.",
        ".WwWWwWWWwWv",
        ".WWWSSSSWWwv",
        ".WwSSSSSSwWv",
        ".WSeSSSSeSWv",
        ".wSSSSSSSSwv",
        "..SsSSSSsS..",
        "..sSSssSSs..",
        "...sSSSSs...",
    ],
    "up": [
        "....WWWW....",
        "..WWwWWwWW..",
        ".WWwWWWWwWW.",
        ".WwWWwwWWwWv",
        ".WwWwWWwWwWv",
        ".WWwWwwWwWWv",
        ".vWwWWWWwWWv",
        ".vWWwWWwWWvv",
        "..vWWwwWWvv.",
        "...vvWWvv...",
    ],
    "side": [
        "...WWWWW....",
        ".WWWwwWWWW..",
        ".WwWWWWWwWW.",
        "vWWwWWWWWSS.",
        "vWwWWWwSSSS.",
        "vWWwWWSSSeS.",
        "vWWWwWSSSSSS",
        ".vWWWwSsSSS.",
        "..vWwSSSSs..",
        "...vsSSsss..",
        "....sSSs....",
    ],
}
EYES = {"down": ((3, 6), (8, 6)), "side": ((9, 5),), "up": ()}


def head(d, eye):
    c = fv.part(HEAD[d], M)
    for x, y in EYES[d]:
        if eye == "shut":
            c.set(x, y, pal.SKIN_LIGHT)
            c.set(x, y + 1, pal.SKIN_DARK)
        elif eye == "low":
            c.set(x, y, pal.SKIN_DARK)
            c.set(x, y + 1, pal.ASH_BLACK)
    return c


SLEEVE = (pal.CLOTH_BLUE, pal.STONE_COLD, pal.NIGHT)
SLEEVE_FAR = (pal.STONE_COLD, pal.NIGHT, pal.SHADOW_PURPLE)
SKIRT, SKIRT_LIT, SKIRT_DARK = pal.STONE_COLD, pal.SLATE, pal.NIGHT


def pose(d, **k):
    """nx, ny: neck. head: extra (x, y). hands from the neck. feet from the middle. hem: the skirt lags."""
    out = dict(dir=d, seat=None, y=0.0, x=0.0, lean=0.0, head=(0, 0), eye="open", feet=(0, 0), lift=(0, 0), hem=0.0, flare=0.0,
               near=(-5.5, 12.5) if d != "side" else (3.5, 12.5), far=(5.5, 12.5) if d != "side" else (5.0, 12.0), bowl=False, spoon=None, glow=0, low=0.0)
    out.update(k)
    return out


def neck(p):
    drop = {None: 0.0, "front": 5.5, "side": 6.0, "kneel": 10.0}[p["seat"]] + p["low"]
    return CX + p["x"] + p["lean"] + (1.0 if p["dir"] == "side" else 0.0), 23.5 + p["y"] + drop


def braid_at(p):
    nx, ny = neck(p)
    hx, hy = nx + p["head"][0], ny + p["head"][1]
    return {"down": (hx - 5.0, hy - 3.0), "up": (hx, hy - 1.5), "side": (hx - 4.0, hy - 2.5)}[p["dir"]]



def chair_front(c, y):
    for x in (CX - 10, CX + 9):
        c.rect(x, y - 1, 2, GROUND - y + 1, pal.WOOD_DARK)
        c.set(x, y - 1, pal.WOOD_LIGHT)
    c.rect(CX - 10, y + 1, 21, 2, pal.WOOD_MID)
    c.rect(CX - 10, y + 1, 21, 1, pal.WOOD_LIGHT)
    c.rect(CX - 8, y + 6, 17, 1, pal.WOOD_DARK)


def chair_side(c, x0, top, seat, ground, wide):
    c.rect(x0, top, 2, ground - top + 1, pal.WOOD_DARK)
    c.rect(x0, top, 1, seat - top, pal.WOOD_MID)
    c.rect(x0 - 1, top - 1, 3, 2, pal.WOOD_LIGHT)
    c.rect(x0 + 2, top + 5, 1, 2, pal.WOOD_MID)
    c.rect(x0, seat, wide, 2, pal.WOOD_MID)
    c.rect(x0, seat, wide, 1, pal.WOOD_LIGHT)
    c.rect(x0 + wide - 2, seat + 2, 2, ground - seat - 1, pal.WOOD_DARK)
    c.rect(x0 + 2, seat + 5, wide - 4, 1, pal.WOOD_DARK)


def hand(c, at, far=False):
    x, y = ri(at[0]), ri(at[1])
    c.rect(x - 1, y - 1, 2, 2, pal.SKIN_DARK if far else pal.SKIN_LIGHT)
    if not far:
        c.set(x, y, pal.SKIN_DARK)


def arm(c, shoulder, goal, sign, far=False, front=False):
    # Seen from the front a bent arm is shorter on the screen, not wider.
    bone = 6.1 if not front else min(6.1, max(math.hypot(goal[0] - shoulder[0], goal[1] - shoulder[1]) * 0.53, 2.6))
    elbow, end = rig.bend(shoulder, goal, bone, bone, sign)
    px = rig.stroke([shoulder, elbow, end], [3.4, 3.2, 2.6])
    rig.paint(c, px, *(SLEEVE_FAR if far else SLEEVE))
    hand(c, end, far)
    return end


def skirt(c, p, nx, ny):
    d, seat, hem = p["dir"], p["seat"], p["hem"]
    waist = ny + 9
    if seat == "side":
        knee = (nx + 8.5, 35.0 + p["y"] * 0.3)
        body = [(nx - 5, waist - 1), (nx + 3, waist - 1), knee, (knee[0] + 1.0, GROUND - 1), (knee[0] - 5, GROUND - 1), (knee[0] - 6, 41), (nx - 6, 41)]
        c.poly(body, SKIRT)
        c.poly([(nx - 1, waist + 1), (knee[0] - 1, knee[1]), (knee[0] - 2, knee[1] + 2), (nx - 2, waist + 4)], SKIRT_LIT)
        c.line(knee[0] - 3, knee[1] + 3, knee[0] - 3 + hem * 0.5, GROUND - 2, SKIRT_DARK)
        c.line(knee[0], knee[1] + 3, knee[0], GROUND - 2, SKIRT_DARK)
        c.line(nx - 5, 41, knee[0] - 6, 41, SKIRT_DARK)
        c.rect(ri(knee[0]) - 4, GROUND - 1, 6, 2, pal.WOOD_DARK)
        c.rect(ri(knee[0]) - 4, GROUND - 1, 5, 1, pal.BRICK)
        # apron over the lap
        c.poly([(nx + 1, waist), (nx + 4, waist), (knee[0], knee[1] + 1), (knee[0] + 1, knee[1] + 5), (knee[0] - 2, knee[1] + 5), (nx + 2, waist + 4)], pal.WOOD_LIGHT)
        c.line(knee[0] + 1, knee[1] + 2, knee[0] + 1, knee[1] + 5, pal.WOOD_MID)
        return
    wide = (8.0 if d != "side" else 7.0) + p["flare"]
    if seat == "front":
        c.poly([(nx - 5, waist), (nx + 5, waist), (CX + 9, waist + 6), (CX + 8, GROUND - 1), (CX - 8, GROUND - 1), (CX - 9, waist + 6)], SKIRT)
        c.ellipse(CX - 4, ri(waist + 5), 4, 2, SKIRT_LIT)
        c.ellipse(CX + 4, ri(waist + 5), 4, 2, SKIRT_LIT)
        for k in (-6, -3, 3, 6):
            c.line(CX + k, ri(waist + 8), CX + k, GROUND - 2, SKIRT_DARK)
        c.rect(CX - 5, GROUND - 1, 4, 2, pal.WOOD_DARK)
        c.rect(CX + 2, GROUND - 1, 4, 2, pal.WOOD_DARK)
        if d != "up":
            c.poly([(nx - 3, waist), (nx + 3, waist), (CX + 5, waist + 6), (CX + 5, GROUND - 4), (CX - 5, GROUND - 4), (CX - 5, waist + 6)], pal.WOOD_LIGHT)
            c.line(CX - 4, ri(waist + 7), CX + 4, ri(waist + 7), pal.WOOD_MID)
            c.line(CX + 5, ri(waist + 7), CX + 5, GROUND - 5, pal.WOOD_MID)
        return
    # standing or kneeling: shoes first, the hem over them
    if seat is None:
        for k, side in ((0, -1), (1, 1)):
            fx = CX + side * (3 if d != "side" else 0.5) + p["feet"][k]
            fy = GROUND - 1 - ri(p["lift"][k])
            c.rect(ri(fx) - 2, fy, 5 if d == "side" else 4, 2, pal.WOOD_DARK)
            c.rect(ri(fx) - 2, fy, 4 if d == "side" else 3, 1, pal.BRICK)
    low = GROUND - 2 if seat is None else GROUND
    left, right = CX - wide + hem, CX + wide + hem
    steps = max(ri(low - waist), 1)
    for y in range(steps + 1):
        t = y / steps
        curve = t ** 0.8
        x0 = rig.lerp(nx - 4.5, left, curve)
        x1 = rig.lerp(nx + 4.5, right, curve)
        c.rect(ri(x0), ri(waist) + y, ri(x1) - ri(x0) + 1, 1, SKIRT)
        c.rect(ri(x0), ri(waist) + y, max(ri(1 + 2 * t), 1), 1, SKIRT_LIT if y > 2 else SKIRT)
        c.rect(ri(x1) - 1, ri(waist) + y, 2, 1, pal.SHADOW_PURPLE)
        for f in (0.3, 0.52, 0.76):
            if t > 0.25:
                c.set(ri(rig.lerp(x0, x1, f)), ri(waist) + y, SKIRT_DARK)
    if d != "up":
        shift = 2 if d == "side" else 0
        tip = low - 3
        c.poly([(nx - 3 + shift, waist), (nx + 3 + shift, waist), (CX + 4.5 + shift + hem * 0.8, tip), (CX - 4.5 + shift + hem * 0.8, tip)], pal.WOOD_LIGHT)
        c.line(nx + 3 + shift, waist + 1, CX + 4.5 + shift + hem * 0.8, tip, pal.WOOD_MID)
        c.line(CX - 3 + shift + hem * 0.8, tip, CX + 4 + shift + hem * 0.8, tip, pal.WOOD_MID)
        c.line(nx + shift, waist + 5, nx + shift + hem * 0.4, waist + 8, pal.WOOD_MID)
    else:                                       # the bow of the apron
        c.rect(ri(nx) - 2, ri(waist) + 4, 2, 2, pal.WOOD_LIGHT)
        c.rect(ri(nx) + 1, ri(waist) + 4, 2, 2, pal.WOOD_LIGHT)
        c.line(nx, waist + 5, nx - 1, waist + 10, pal.WOOD_MID)
        c.line(nx, waist + 5, nx + 1, waist + 9, pal.WOOD_LIGHT)


def shawl(c, p, nx, ny):
    d = p["dir"]
    lag = p["hem"] * 0.5
    if d == "side":
        out = [(nx - 4, ny), (nx + 3, ny), (nx + 5 + lag * 0.3, ny + 5), (nx + 3 + lag, ny + 8), (nx - 4 + lag, ny + 10), (nx - 6.5 + lag, ny + 8), (nx - 6, ny + 4)]
        lit = [(nx - 4, ny), (nx - 1, ny), (nx - 3 + lag, ny + 9), (nx - 6.5 + lag, ny + 8), (nx - 6, ny + 4)]
    else:
        out = [(nx - 5, ny), (nx + 5, ny), (nx + 7, ny + 4), (nx + 7.5 + lag, ny + 7), (nx + lag, ny + 10), (nx - 7.5 + lag, ny + 7), (nx - 7, ny + 4)]
        lit = [(nx - 5, ny), (nx - 1, ny), (nx - 3 + lag, ny + 8), (nx - 7.5 + lag, ny + 7), (nx - 7, ny + 4)]
    c.poly(out, pal.ASH)
    c.poly(lit, pal.ASH_LIGHT)
    if d == "down":                             # the two ends cross over the breast
        c.line(nx - 3, ny + 1, nx + 4 + lag, ny + 7, pal.SLATE)
        c.line(nx + 3, ny + 1, nx + 0.5, ny + 4, pal.SLATE)
    elif d == "up":
        c.line(nx + lag, ny + 4, nx + lag, ny + 9, pal.SLATE)
    else:
        c.line(nx + 1, ny + 1, nx + 2 + lag, ny + 8, pal.SLATE)
    # fringe
    cloth = (pal.ASH, pal.ASH_LIGHT)
    for x in range(ri(nx) - 8, ri(nx) + 9, 2):
        rows = [y for y in range(ri(ny), ri(ny) + 12) if c.get(x, y) in cloth]
        if rows and rows[-1] > ny + 5:
            c.set(x, rows[-1] + 1, pal.ASH)
    if d != "up":                               # mended with the red wool of a scarf
        x, y = (ri(nx) + 3, ri(ny) + 4) if d == "down" else (ri(nx) - 2, ri(ny) + 5)
        c.rect(x, y, 3, 3, pal.DANGER)
        c.set(x + 1, y + 1, pal.WINE)
        c.set(x, y + 3, pal.WINE)
        c.set(x + 3, y + 1, pal.WINE)


def figure(p, braid):
    c = Canvas(48, 48)
    d, seat = p["dir"], p["seat"]
    nx, ny = neck(p)
    hx, hy = nx + p["head"][0], ny + p["head"][1]
    if seat == "front":
        chair_front(c, 29)
    elif seat == "side":
        chair_side(c, CX - 9, 25, 40, GROUND, 14)
    back = seat == "side" or d == "side"
    sh_near, sh_far = ((nx - 1.0, ny + 3), (nx + 2.0, ny + 3)) if back else ((nx - 5.5, ny + 3.5), (nx + 5.5, ny + 3.5))
    near, far = (nx + p["near"][0], ny + p["near"][1]), (nx + p["far"][0], ny + p["far"][1])

    def plait():
        pts = braid.p
        px = rig.stroke(pts, [3.0, 2.8, 2.6, 2.2, 1.6])
        for x, y in px:
            c.set(x, y, pal.ASH_WHITE if (x + y) % 3 else pal.ASH_LIGHT)
        for x, y in px:
            if (x + 1, y) not in px:
                c.set(x, y, pal.ASH)
        x, y = pts[-1]
        c.rect(ri(x) - 1, ri(y) - 1, 2, 1, pal.DANGER)

    if back:
        if seat != "side":
            arm(c, sh_far, far, 1, True)
        skirt(c, p, nx, ny)
        if seat == "side":
            arm(c, sh_far, far, 1, True)
        shawl(c, p, nx, ny)
        plait()
        c.paste(head(d, p["eye"]), ri(hx) - 5, ri(hy) - 9)
        end = arm(c, sh_near, near, 1)
    elif d == "down":
        skirt(c, p, nx, ny)
        arm(c, sh_far, far, -1, False, True)
        end = arm(c, sh_near, near, 1, False, True)
        shawl(c, p, nx, ny)
        if seat or p["bowl"]:
            hand(c, far)
            hand(c, near)
        c.paste(head(d, p["eye"]), ri(hx) - 6, ri(hy) - 9)
        plait()
    else:
        skirt(c, p, nx, ny)
        arm(c, sh_far, far, -1, False, True)
        end = arm(c, sh_near, near, 1, False, True)
        shawl(c, p, nx, ny)
        c.paste(head(d, p["eye"]), ri(hx) - 6, ri(hy) - 9)
        plait()
    if p["bowl"]:                               # in her lap, held with the other hand
        bx, by = CX - 1, ri(ny) + 12
        c.ellipse(bx, by + 1, 5, 2, pal.WOOD_MID)
        c.rect(bx - 4, by, 9, 1, pal.FIRE_ORANGE)
        c.rect(bx - 5, by - 1, 11, 1, pal.WOOD_LIGHT)
        hand(c, (bx + 5, by + 1))
    fv.finish(c, DARK, RIM, rim_side=-1, shadow_rx=8 if seat != "side" else 9)
    if p["spoon"] is not None:
        sx, sy = ri(end[0]), ri(end[1])
        dx, dy = p["spoon"]
        c.line(sx, sy, sx + dx, sy + dy, pal.METAL)
        c.set(sx + dx, sy + dy, pal.FIRE_ORANGE if p.get("full", True) else pal.ASH_WHITE)
        c.rect(sx - 1, sy - 1, 2, 2, pal.SKIN_LIGHT)
    if p["glow"]:                               # the fire on her face
        for x in range(48):
            for y in range(48):
                v = c.px[y][x]
                right = c.get(x + 1, y)
                if v in (pal.SKIN_LIGHT, pal.ASH_WHITE, pal.ASH_LIGHT) and (right is None or right in DARK.values()) and y < ri(hy) + 2 and (x + y + p["glow"]) % 3:
                    c.px[y][x] = pal.FIRE_CORE
    return c


def play(poses, fps, loop=True, wind=0.0):
    braid = rig.Chain(5, 2.2, 240.0, 12.0, 0.0)
    braid.rest(braid_at(poses[0]), (wind, 0))
    out = []
    for turn in range(3 if loop else 1):
        out = []
        for p in poses:
            braid.step(braid_at(p), (wind, 0), 1.0 / fps)
            out.append(figure(p, braid))
    return out


def breath(k, n, deep=0.9):
    """0..deep, down on the way out: long at both ends."""
    return deep * (0.5 - 0.5 * math.cos(math.tau * k / n))


def standing(d):
    n = 12
    return [pose(d, y=breath(k, n), head=(0, 0.0 if k < 7 else 0.4), eye="shut" if k == 9 else "open") for k in range(n)]


def walking(d):
    out = []
    n = 8
    for k in range(n):
        t = math.tau * k / n
        s = math.sin(t)
        reach = 3.0 if d == "side" else 0.0
        feet = (s * reach, -s * reach)
        lift = (max(math.cos(t), 0) * 1.4, max(-math.cos(t), 0) * 1.4)
        rock = 0.6 * math.cos(t) if d != "side" else 0.0
        out.append(pose(d, x=rock, y=0.7 * abs(math.cos(t)) * -1 + 0.7, feet=feet, lift=lift, hem=(-1.0 if d == "side" else 0.0) + 0.9 * math.sin(t - 0.8), lean=0.8 if d == "side" else 0.0,
                        near=((-5.5, 12.5 + 0.5 * s) if d != "side" else (3.0 - s * 1.6, 12.0)), far=((5.5, 12.5 - 0.5 * s) if d != "side" else (4.5 + s * 1.6, 11.6)),
                        head=(0.6 if d == "side" else 0, 0.3 * abs(s))))
    return out


FOLDED = dict(near=(-1.5, 13.0), far=(2.0, 13.0))
LAP = dict(near=(6.0, 11.5), far=(7.0, 11.0))


def seated_front():
    n = 14
    return [pose("down", seat="front", y=breath(k, n), eye="shut" if k == 11 else "open", **FOLDED) for k in range(n)]


def eating_front():
    #        dip        rest       lift       mouth      mouth      hold       down
    keys = [(3.5, 11.0, 0, "low"), (3.5, 10.5, 0, "low"), (4.0, 7.5, 0, "low"), (3.0, 3.5, 0.6, "shut"), (2.4, 1.6, 1.0, "shut"), (2.6, 2.4, 0.8, "shut"),
            (4.0, 6.5, 0.2, "shut"), (4.0, 10.0, 0, "open"), (3.6, 11.0, 0, "open"), (3.5, 11.0, 0, "low")]
    return [pose("down", seat="front", head=(0, h), eye=e, near=(x, y), far=(-5.0, 12.5), bowl=True, spoon=(-2, 1), full=2 <= k <= 4) for k, (x, y, h, e) in enumerate(keys)]


def seated_side(gaze=False):
    n = 16 if gaze else 14
    out = []
    for k in range(n):
        out.append(pose("side", seat="side", y=breath(k, n, 0.8), eye="shut" if k == (12 if gaze else 10) else "open",
                        head=(0.4, -0.4) if gaze else (0.4, 0.4), glow=(1 + k // 4) if gaze else 0, **LAP))
    return out


def eating_side():
    keys = [(9.0, 7.6, 0.6, "low"), (9.2, 8.0, 0.8, "low"), (9.0, 8.0, 0.8, "low"), (8.4, 5.0, 0.6, "low"), (7.4, 1.6, 1.0, "low"), (7.0, 0.4, 1.4, "shut"), (7.0, 0.6, 1.2, "shut"),
            (7.6, 3.0, 0.6, "shut"), (8.6, 6.4, 0.4, "open"), (9.0, 7.4, 0.4, "open"), (9.0, 7.6, 0.5, "open")]
    return [pose("side", seat="side", lean=0.6, head=(0.5 + h * 0.6, h), eye=e, near=(x, y), far=(7.5, 9.5), spoon=(3, 0 if y < 3 else 1), full=3 <= k <= 5) for k, (x, y, h, e) in enumerate(keys)]


def rising():
    """From the chair to her feet: leans, pushes up with both hands, stands, straightens."""
    keys = [("front", 0.0, 0.0, 13.0), ("front", 1.0, 0.8, 12.0), ("front", 0.0, 1.4, 11.5), (None, 4.5, 1.2, 11.0), (None, 3.0, 0.9, 11.5), (None, 1.6, 0.5, 12.0), (None, 0.6, 0.2, 12.5), (None, 0.0, 0.0, 12.5)]
    out = []
    for k, (seat, low, h, reach) in enumerate(keys):
        spread = rig.lerp(2.0, 5.5, min(k / 3.0, 1.0))
        out.append(pose("down", seat=seat, low=low, head=(0, h), eye="low" if 1 <= k <= 4 else "open", near=(-spread, reach), far=(spread, reach), flare=0.6 if k in (3, 4) else 0.0))
    return out


def ysolde():
    anims = {}
    for d in ("down", "up", "side"):
        anims[("idle", d)] = play(standing(d), 6)
        anims[("walk", d)] = play(walking(d), 8, wind=-5.0 if d == "side" else 0.0)
    anims[("sit", "-")] = play(seated_front(), 6)
    anims[("eat", "-")] = play(eating_front(), 5)
    anims[("kneel", "-")] = play([pose("down", seat="kneel", y=breath(k, 10, 0.8), eye="low" if k != 6 else "shut", **FOLDED) for k in range(10)], 5)
    anims[("sit_side", "-")] = play(seated_side(), 6)
    anims[("eat_side", "-")] = play(eating_side(), 5)
    anims[("gaze", "-")] = play(seated_side(True), 5)
    anims[("rise", "-")] = play(rising(), 5, loop=False)
    return anims


# --- Maren on her chair -----------------------------------------------------------------------------------
def seat_pose(**k):
    base = dict(hx=-3.5, hy=2.6, lean=0.6, head=(0.4, 0.3), m=(6.8, 8.6), o=(7.6, 7.4), fm=(2.0, 0), fo=(4.0, 0), w=False, lamp=False)
    base.update(k)
    return mr.pose("side", **base)


def maren_frames(poses, fps, spoons=None):
    n = len(poses)
    chains = [rig.Chain(8, 2.4, 230.0, 9.0, 0.0), rig.Chain(4, 2.0, 200.0, 11.0, 0.0), rig.Chain(2, 2.2, 300.0, 4.0)]
    anchors = [mr.scarf_anchor, mr.pony_anchor, mr.lamp_anchor]
    for chain, at in zip(chains, anchors):
        chain.rest(at(poses[0]), (0, 0))
    out = []
    for turn in range(3):
        out = []
        for i, p in enumerate(poses):
            for chain, at in zip(chains, anchors):
                chain.step(at(p), (0, 0), 1.0 / fps)
            body, hold = mr.figure(p, *chains)
            c = Canvas(64, 64)
            chair_side(c, 21, 39, 55, mr.GROUND, 14)
            fv.selective_outline(c, mr.old.DARK)
            c.paste(body, 0, 0)
            if spoons and spoons[i]:
                dx, dy, full = spoons[i]
                x, y = hold[0], hold[1]
                c.line(x + 1, y, x + dx, y + dy, pal.METAL)
                c.set(x + dx, y + dy, pal.FIRE_ORANGE if full else pal.ASH_WHITE)
            out.append(c)
    return out


def maren():
    n = 12
    sit = [seat_pose(hy=2.6 + breath(k, n, 0.8), head=(0.4, 0.3 + breath(k, n, 0.3)), mood="shut" if k == 8 else "") for k in range(n)]
    keys = [(9.8, 6.6, 0.8, 0.4), (10.2, 7.0, 1.0, 0.6), (9.6, 5.0, 1.0, 0.8), (8.2, 1.2, 1.4, 1.2), (7.4, -1.4, 1.6, 1.6), (7.4, -1.6, 1.6, 1.6), (8.2, 0.6, 1.2, 1.0), (9.4, 4.0, 0.9, 0.5), (9.8, 6.4, 0.7, 0.3), (9.8, 6.6, 0.6, 0.3)]
    eat = [seat_pose(m=(x, y), lean=l, head=(0.4 + h * 0.4, h), mood="shut" if k in (4, 5) else "") for k, (x, y, l, h) in enumerate(keys)]
    spoons = [(4, 1 if y > 3 else 0, 2 <= k <= 4) for k, (x, y, l, h) in enumerate(keys)]
    bow = [seat_pose(lean=1.8, head=(1.6, 2.6 + breath(k, 10, 0.6)), hy=2.8 + breath(k, 10, 0.6), mood="shut" if k in (6, 7) else "") for k in range(10)]
    return {("sit", "-"): maren_frames(sit, 6), ("eat", "-"): maren_frames(eat, 6, spoons), ("bow", "-"): maren_frames(bow, 5)}


def write(name, asset, out, size, fps, anims, note):
    pxl = PxlFile("%s %s" % (asset, name), "sheet", out, (size, size))
    pxl.fps = fps
    for (action, d), frames in anims.items():
        for i, c in enumerate(frames):
            pxl.add("%s %s %d" % (action, d, i), c)
    pxl.save(os.path.join(SRC, name + ".pxl"), note)
    print("wrote", name)


def main():
    keeper, guest = ysolde(), maren()
    if "--preview" in sys.argv:
        from PIL import Image
        rows = list(keeper.items()) + list(guest.items())
        z = 3
        sheet = Image.new("RGB", (16 * 48 * z, sum(f[0].h for _, f in rows) * z), (74, 62, 58))
        y = 0
        for _, frames in rows:
            for i, f in enumerate(frames):
                for py in range(f.h):
                    for px in range(f.w):
                        v = f.px[py][px]
                        if v is not None:
                            r, g, b, a = pal.rgba(v)
                            sheet.paste((r, g, b) if a == 255 else (40, 34, 34), (i * f.w * z + px * z, y + py * z, i * f.w * z + px * z + z, y + py * z + z))
            y += frames[0].h * z
        sheet.save(sys.argv[sys.argv.index("--preview") + 1])
        return
    write("chr_ysolde_v2", "ASSET-186", "the-last-hearth/assets/characters/ysolde/chr_ysolde_v2", 48,
          ["idle=6", "walk=8", "sit=6", "eat=5", "kneel=5", "sit_side=6", "eat_side=5", "gaze=5", "rise=5"], keeper, "ASSET-186 Ysolde, D7.1 (48x48), draw_ending_people.py.")
    write("chr_innkeeper_sit_v2", "ASSET-190", "the-last-hearth/assets/characters/innkeeper_sit/chr_innkeeper_sit_v2", 64,
          ["sit=6", "eat=6", "bow=5"], guest, "ASSET-190 Maren seated, side view, D7.1 (64x64), draw_ending_people.py.")


if __name__ == "__main__":
    main()
