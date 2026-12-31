#!/usr/bin/env python3
"""D7 (2026-12-31): everybody of the inn moves. Guests, the relit, Dorrin and the hired hands get, from
the heads, coats and things already drawn for them (draw_npcs_v2, draw_named_workers, draw_keepers,
draw_ruins_named, draw_villagers_v2): breathing with a little life, a walk seen from three sides,
sitting, eating, talking, and one or two habits of their own (HABITS). Arms and legs are drawn here
(rig.py) so they can go anywhere; side and back views are made from the front one.

    python3 -B tools/pixel_art/draw_folk.py [id...] [--sheet OUT.png]

Writes source_art/pixel/characters/chr_<...>_v2.pxl whole; build_art.py makes the sheets.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import draw_keepers as keepers  # noqa: E402
import draw_named_workers as nw  # noqa: E402
import draw_npcs_v2 as npc  # noqa: E402
import draw_ruins_named as named  # noqa: E402
import draw_villagers_v2 as vil  # noqa: E402
import figure_v2 as fv  # noqa: E402
import palette as pal  # noqa: E402
import rig  # noqa: E402
from canvas import Canvas, PxlFile, write_png  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "source_art", "pixel", "characters")
FOOT = 45
MIDDLE = 24
SKIN = (pal.SKIN_LIGHT, pal.SKIN_LIGHT, pal.SKIN_DARK)
FACE_TONES = {pal.SKIN_LIGHT, pal.SKIN_DARK}


# ------------------------------------------------------------------ what the figures are made of
def layers_of(make):
    """The parts a front view is put together from, before outline and light."""
    got = []
    real = fv.compose

    def spy(layers, size=48):
        got.append([x for x in layers if x is not None])
        return real(layers, size)
    fv.compose = spy
    make()
    fv.compose = real
    return got[0]


def rows_of(c):
    """(first, last) filled column of every row, or None."""
    out = []
    for y in range(c.h):
        xs = [x for x in range(c.w) if c.px[y][x] is not None]
        out.append((xs[0], xs[-1]) if xs else None)
    return out


def head_back(head, hair):
    """From behind: no face, no beard; `hair` = (mid, dark) of what covers the back of the head."""
    out = head.copy()
    spans = rows_of(head)
    skin = [y for y in range(head.h) if any(v in FACE_TONES for v in head.px[y])]
    if not skin:
        return out
    top, last = skin[0], skin[-1]
    for y in range(head.h):
        if spans[y] is None:
            continue
        a, b = spans[y]
        if y > last:
            for x in range(a, b + 1):
                out.px[y][x] = None
        elif y >= top:
            for x in range(a, b + 1):
                if head.px[y][x] is not None:
                    out.px[y][x] = hair[1] if x in (a, b) or (x % 4 == 2 and y > top + 1) else hair[0]
    mid = (spans[last][0] + spans[last][1]) // 2                 # the nape
    if last == head.h - 1:
        for x in range(mid - 1, mid + 3):
            out.px[last][x] = pal.SKIN_DARK
    return out


def head_side(head, hair, turn=4):
    """Looking to the right: the face slides over, what covers the head follows it."""
    out = head.copy()
    spans = rows_of(head)
    skin = [y for y in range(head.h) if any(v in FACE_TONES for v in head.px[y])]
    if not skin:
        return out
    for y in range(skin[0], head.h):
        if spans[y] is None:
            continue
        a, b = spans[y]
        beard = y > skin[-1]
        for x in range(a, b + 1):
            if x - turn >= a:
                out.px[y][x] = head.px[y][x - turn]
            else:
                out.px[y][x] = None if beard else (hair[1] if x == a else hair[0])
        if out.px[y][b] == pal.ASH_BLACK:                        # the far eye is out of sight
            out.px[y][b] = pal.SKIN_LIGHT
        if pal.ASH_BLACK in head.px[y]:                          # nose
            if b + 1 < out.w and y + 1 < out.h and spans[y + 1] is not None:
                out.px[y + 1][min(spans[y + 1][1] + 1, out.w - 1)] = pal.SKIN_LIGHT
    return out


def body_side(body):
    """The front of the coat squeezed to its near two thirds, the buttons at the leading edge."""
    out = Canvas(48, 48)
    for y in range(48):
        xs = [x for x in range(48) if body.px[y][x] is not None]
        if not xs:
            continue
        a, b = xs[0], xs[-1]
        wide = max(int(round((b - a + 1) * 0.72)), 2)
        left = MIDDLE - wide // 2
        for i in range(wide):
            out.px[y][left + i] = body.px[y][a + i]
    return out


def body_back(body, main, keep):
    """The coat from behind: the edges stay, the front's buttons, bibs and laps go."""
    out = body.copy()
    for y in range(48):
        xs = [x for x in range(48) if body.px[y][x] is not None]
        if len(xs) < 5:
            continue
        for x in xs[2:-2]:
            if body.px[y][x] not in keep:
                out.px[y][x] = main
    return out


# ------------------------------------------------------------------------------ things in hands
def rod(c, x0, y0, x1, y1, light, dark=None):
    c.line(int(round(x0)), int(round(y0)), int(round(x1)), int(round(y1)), light)
    if dark is not None:
        c.line(int(round(x0)) + 1, int(round(y0)), int(round(x1)) + 1, int(round(y1)), dark)


def put(grid):
    """A small picture held by its middle."""
    def draw(c, x, y, k=0):
        c.paste(grid, int(round(x - grid.w / 2.0)), int(round(y - grid.h / 2.0)))
    return draw


def stick(c, x, y, k=0):
    x, y = int(round(x)), int(round(y))
    c.rect(x, y - 15, 1, FOOT - y + 15, pal.WOOD_MID)
    c.rect(x + 1, y - 15, 1, FOOT - y + 15, pal.WOOD_DARK)
    c.rect(x - 1, y - 14, 3, 1, pal.WOOD_MID)


def mug(c, x, y, k=0):
    x, y = int(round(x)), int(round(y))
    c.rect(x - 2, y - 2, 4, 4, pal.STONE_LIGHT)
    c.rect(x + 1, y - 2, 1, 4, pal.SLATE)
    c.rect(x - 2, y - 2, 4, 1, pal.WOOD_LIGHT)
    c.set(x + 2, y - 1, pal.SLATE)


def letter(c, x, y, k=0):
    x, y = int(round(x)), int(round(y))
    c.rect(x - 3, y - 3, 6, 4, pal.ASH_WHITE)
    c.line(x - 3, y - 3, x, y - 1, pal.ASH_LIGHT)
    c.line(x + 2, y - 3, x, y - 1, pal.ASH_LIGHT)
    c.set(x, y - 1, pal.WINE)


def paper(c, x, y, k=0):
    x, y = int(round(x)), int(round(y))
    c.rect(x - 5, y - 6, 11, 7, pal.ASH_WHITE)
    for i, n in enumerate((7, 5, 8)):
        c.rect(x - 4, y - 5 + i * 2, n, 1, pal.ASH)
    c.set(x + 3, y - 3, pal.EMBER_RED)


def booklet(c, x, y, k=0):
    x, y = int(round(x)), int(round(y))
    c.rect(x - 4, y - 3, 8, 6, pal.WINE)
    c.rect(x - 3, y - 4, 7, 5, pal.ASH_WHITE)
    c.rect(x, y - 4, 1, 5, pal.ASH)


def quill(c, x, y, k=0):
    rod(c, x, y, x + 3, y - 6, pal.ASH_WHITE, pal.ASH_LIGHT)


def pebble(c, x, y, k=0):
    c.rect(int(round(x)) - 1, int(round(y)) - 1, 3, 3, pal.ASH)
    c.set(int(round(x)) - 1, int(round(y)) - 1, pal.ASH_LIGHT)


def pick(c, x, y, k=0):
    x, y = int(round(x)), int(round(y))
    rod(c, x - 1, y + 4, x + 1, y - 5, pal.WOOD_MID)
    c.line(x - 3, y - 4, x + 1, y - 6, pal.METAL)
    c.line(x + 1, y - 6, x + 5, y - 4, pal.STONE_LIGHT)


def bell(c, x, y, k=0):
    x, y = int(round(x)), int(round(y))
    lean = (0, 2, 0, -2)[k % 4]
    c.poly([(x - 1 + lean // 2, y), (x + 2 + lean // 2, y), (x + 4 + lean, y + 6), (x - 3 + lean, y + 6)], pal.GOLD)
    c.rect(x - 3 + lean, y + 6, 8, 1, pal.WOOD_LIGHT)
    c.rect(x + lean * 2, y + 7, 2, 1, pal.WOOD_DARK)


def lit_pole(c, x, y, k=0):
    x, y = int(round(x)), int(round(y))
    top = max(y - 22, 3)
    c.rect(x, top, 1, min(y + 14, FOOT) - top, pal.WOOD_LIGHT)
    c.rect(x + 1, top, 1, min(y + 14, FOOT) - top, pal.WOOD_MID)
    c.rect(x - 1, top - 2, 4, 4, pal.FIRE_YELLOW)
    c.rect(x, top - 3 + k % 2, 2, 5, pal.FIRE_CORE)


def ladle(c, x, y, k=0):
    x, y = int(round(x)), int(round(y))
    rod(c, x, y + 3, x + 2, y - 11, pal.METAL, pal.SLATE)
    c.ellipse(x + 3, y - 13, 3.4, 2.8, pal.METAL)
    c.ellipse(x + 3, y - 13, 1.8, 1.3, pal.SLATE)


def ladle_down(c, x, y, k=0):
    x, y = int(round(x)), int(round(y))
    rod(c, x + 2, y - 6, x - 3, y + 11, pal.METAL, pal.SLATE)


def spoon(c, x, y, k=0):
    rod(c, x, y, x - 3, y - 2, pal.METAL)
    c.rect(int(round(x)) - 4, int(round(y)) - 3, 2, 2, pal.METAL)


def tray(c, x, y, k=0):
    x, y = int(round(x)), int(round(y))
    c.rect(x - 8, y - 2, 17, 1, pal.ASH_WHITE)
    c.rect(x - 7, y - 1, 15, 1, pal.STONE_LIGHT)


def rag(c, x, y, k=0):
    x, y = int(round(x)), int(round(y))
    c.rect(x - 3, y, 6, 3, pal.DANGER)
    c.rect(x - 2 + k % 2, y + 3, 4, 1, pal.WINE)


def pin(c, x, y, k=0):
    """Dorrin's rolling pin, turning in his fist."""
    x, y = int(round(x)), int(round(y))
    ends = (((0, -6), (0, 6)), ((5, -4), (-5, 4)), ((6, 0), (-6, 0)), ((5, 4), (-5, -4)))[k % 4]
    (ax, ay), (bx, by) = ends
    rod(c, x + ax, y + ay, x + bx, y + by, pal.WOOD_LIGHT, pal.WOOD_MID)
    c.line(x + ax // 2, y + ay // 2 + 1, x + bx // 2, y + by // 2 + 1, pal.WOOD_LIGHT)


def flame(c, x, y, k=0):
    x, y = int(round(x)), int(round(y))
    c.rect(x - 1, y - 3, 3, 3, pal.FIRE_ORANGE)
    c.rect(x - 1 + k % 2, y - 5 - k % 3, 2, 4, pal.FIRE_YELLOW)
    c.set(x, y - 2, pal.FIRE_CORE)


def arrow(c, x, y, k=0):
    rod(c, x - 7, y + 1, x + 6, y - 2, pal.WOOD_LIGHT)
    c.rect(int(x) - 8, int(y), 3, 2, pal.ASH_WHITE)
    c.rect(int(x) + 6, int(y) - 3, 2, 2, pal.METAL)


def hook(c, x, y, k=0):
    """Runa's bill-hook, whetted on her palm."""
    rod(c, x, y + 3, x + 1, y - 4, pal.WOOD_MID)
    c.line(int(x) + 1, int(y) - 5, int(x) + 2, int(y) - 11, pal.METAL)
    c.line(int(x) + 2, int(y) - 11, int(x) - 1, int(y) - 12, pal.METAL)
    c.line(int(x) + 2, int(y) - 5, int(x) + 3, int(y) - 11, pal.STONE_LIGHT)
    if k % 3 == 1:
        c.set(int(x) - 1, int(y) - 9, pal.FIRE_CORE)


def toy(c, x, y, k=0):
    """The small wooden wolf Osk whittles."""
    x, y = int(round(x)), int(round(y))
    c.rect(x - 3, y - 2, 6, 3, pal.WOOD_LIGHT)
    c.rect(x - 5, y - 4, 3, 3, pal.WOOD_LIGHT)
    c.set(x - 5, y - 5, pal.WOOD_LIGHT)
    for dx in (-3, 2):
        c.rect(x + dx, y + 1, 1, 2, pal.WOOD_MID)


def knife(c, x, y, k=0):
    rod(c, x, y, x - 4, y - 2, pal.METAL)
    if k % 3 == 0:
        c.set(int(x) - 6, int(y) + 3, pal.WOOD_LIGHT)
        c.set(int(x) - 8, int(y) + 6, pal.WOOD_LIGHT)


def tape(c, x, y, k=0):
    x, y = int(round(x)), int(round(y))
    c.ellipse(x, y, 3, 3, pal.GOLD)
    c.ellipse(x, y, 1.2, 1.2, pal.WOOD_MID)


def dough(c, x, y, k=0):
    x, y = int(round(x)), int(round(y))
    c.ellipse(x, y, 4.4 - k % 2, 2.6 + k % 2, pal.ASH_WHITE)
    c.rect(x - 2, y + 1, 5, 1, pal.ASH_LIGHT)


def trunk(c, x, y, k=0):
    """A whole ash trunk: what Odo carries across his shoulders."""
    x, y = int(round(x)), int(round(y))
    c.rect(x - 20, y - 3, 41, 7, pal.BRICK)
    c.rect(x - 20, y - 3, 41, 2, pal.WOOD_MID)
    c.rect(x - 20, y + 3, 41, 1, pal.WOOD_DARK)
    for i, dx in enumerate(range(-15, 18, 6)):
        c.rect(x + dx, y - 1 + i % 3, 4, 1, pal.WOOD_DARK)
    for side in (-1, 1):
        cx = x + 20 * side
        c.ellipse(cx + (0 if side < 0 else 1), y + 0.5, 3, 4.2, pal.WOOD_LIGHT)
        c.ellipse(cx + (0 if side < 0 else 1), y + 0.5, 1.5, 2.4, pal.WOOD_MID)
    for dx in (-10, 10):
        c.rect(x + dx, y - 3, 2, 7, pal.ASH_LIGHT)                # the ropes


def billet(c, x, y, k=0):
    x, y = int(round(x)), int(round(y))
    c.rect(x - 6, y - 2, 12, 5, pal.WOOD_MID)
    c.rect(x - 6, y - 2, 12, 1, pal.WOOD_LIGHT)
    c.ellipse(x + 6, y + 0.5, 2, 2.8, pal.WOOD_LIGHT)


# ------------------------------------------------------------------------------------ the folk
class Folk:
    """One person: parts, colours, what is always with them, and what they do with their hands."""

    def __init__(self, asset, path, make, legs=(pal.SLATE, pal.STONE_COLD), hair=(pal.WOOD_DARK, pal.WARM_SHADOW), head=None, sleeve=None, drop=(), skirt=None,
                 boots=(pal.WOOD_DARK, pal.WARM_SHADOW), item=None, item_left=None, bare=False, back=None, wide=0, dark=npc.DARK, lights=npc.RIM, stoop=0, main=None, extra=None,
                 habits=None, hung_side=0, tall_legs=0, erase=0):
        self.hung_side = hung_side
        self.asset, self.path, self.legs, self.hair, self.skirt, self.boots = asset, path, legs, hair, skirt, boots
        self.item, self.item_left, self.bare, self.wide, self.dark, self.lights, self.stoop = item, item_left, bare, wide, dark, lights, stoop
        self.extra, self.habits, self.tall_legs = extra, habits or {}, tall_legs
        parts = layers_of(make)
        heads = [i for i, l in enumerate(parts) if l[0] is head or (head is None and l[0].w in (12, 13, 14, 16) and l[0].h >= 9 and l[2] < 19 and l[0].w != 14 | 0)]
        at = heads[-1] if head is None else next(i for i, l in enumerate(parts) if l[0].w == head.w and l[0].h == head.h and l[2] <= 16)
        self.head, self.hx, self.hy = parts[at][0], parts[at][1], parts[at][2]
        body, behind, hung = Canvas(48, 48), Canvas(48, 48), Canvas(48, 48)
        seen_torso = False
        for i, l in enumerate(parts):
            c, x, y = l[0], l[1], l[2]
            flip = l[3] if len(l) > 3 else False
            kind = (c.w, c.h)
            if i == at or i in drop or kind in ((2, 9), (4, 11)) or (kind == (10, 11) and x == 19):
                continue
            if skirt is not None and kind == (48, 48) and not seen_torso:
                continue                                          # the skirt is drawn here, it swings
            seen_torso = seen_torso or (kind[0] >= 12 and kind[1] >= 12 and kind[0] < 48)
            (body if seen_torso and i < at + 1 and kind[0] >= 12 else (hung if seen_torso else behind)).paste(c, x, y, flip)
        for part in (body, hung) if erase else ():               # drawn here instead, so that it moves
            part.px = [[v if x < erase else None for x, v in enumerate(row)] for row in part.px]
        self.body, self.behind, self.hung = body, behind, hung
        self.top = min(y for y in range(48) if any(v is not None for v in body.px[y]))
        self.main = main if main is not None else self._common(body)
        self.sleeve = sleeve or (self.main, self.main, self.dark.get(self.main, pal.WARM_SHADOW))
        self.views = {"down": (self.head, body), "side": (head_side(self.head, self.hair), body_side(body)),
                      "up": (head_back(self.head, self.hair), body_back(body, self.main, back or (pal.WARM_SHADOW, pal.WOOD_DARK)))}

    @staticmethod
    def _common(body):
        count = {}
        for row in body.px:
            for v in row:
                if v is not None:
                    count[v] = count.get(v, 0) + 1
        return max(count, key=count.get)

    # -- pieces ----------------------------------------------------------------------------------
    def _leg(self, c, hip, foot, near=True, bent=1):
        goal = (foot[0], foot[1] - 2.5)
        far = math.hypot(goal[0] - hip[0], goal[1] - hip[1])
        half = max(far / 2 * 1.015, 3.5) if bent > 0 or not self._sideways else max(4.3, far / 2 * 1.02)
        knee, end = rig.bend(hip, goal, half, half, bent)
        cells = rig.stroke([hip, knee, end], [4.0, 3.6, 3.0])
        light, dark = self.legs
        if not near:
            light = dark = self.legs[1]
        rig.paint(c, cells, light, light, dark)
        x, y = int(round(foot[0])), int(round(foot[1]))
        c.rect(x - 2, y - 3, 4, 2, self.boots[0])
        c.rect(x - 2, y - 1, 4, 1, self.boots[1])
        return x, y

    def _arm(self, c, shoulder, hand, out, near=True):
        half = max(3.9, math.hypot(hand[0] - shoulder[0], hand[1] - shoulder[1]) / 2 * 1.03)
        elbow, end = rig.bend(shoulder, hand, half, half, out)
        light, mid, dark = self.sleeve
        if not near:
            light = mid = dark
        upper = rig.stroke([shoulder, elbow, end], [3.4, 3.2, 2.8])
        rig.paint(c, upper, light, mid, dark)
        rig.contour(c, upper, self.dark.get(dark, pal.WARM_SHADOW), {v for row in self.body.px for v in row if v is not None})
        if self.bare:
            rig.paint(c, rig.stroke([elbow, end], [2.8, 2.6]), *SKIN)
        x, y = int(round(end[0])), int(round(end[1]))
        c.rect(x - 1, y - 1, 3, 3, pal.SKIN_LIGHT)
        c.rect(x, y + 1, 2, 1, pal.SKIN_DARK)
        return end

    def _skirt(self, c, d, bob, swing, low=0):
        cloth, fold, hem = self.skirt
        top, half = self.top + 11 + bob + low, 7 if d == "side" else 9
        c.poly([(18 + (1 if d == "side" else 0), top), (30 - (1 if d == "side" else 0), top), (MIDDLE + half + 1 + max(swing, 0), FOOT), (MIDDLE - half + min(swing, 0), FOOT)], cloth)
        for x0, x1 in ((20, MIDDLE - half // 2 - 1), (24, MIDDLE), (28, MIDDLE + half // 2 + 2)):
            c.line(x0, top + 3, x1 + swing // 2, FOOT - 1, fold)
        if hem is not None:
            for x in range(48):
                if c.px[FOOT - 1][x] is not None:
                    c.px[FOOT - 1][x] = hem

    # -- one picture -----------------------------------------------------------------------------
    def draw(self, d="down", bob=0, feet=None, left=None, right=None, look=0, nod=0, blink=False, swing=0, k=0, item=True, item_left=True, seat=False, sway=0,
             thing=None, thing_left=None, over=None, squat=0):
        """`left`/`right`: hands, px from (middle, shoulder line); left is the one on the left of the picture."""
        c = Canvas(48, 48)
        self._sideways = d == "side"
        head, body = self.views[d]
        low = 5 if seat else squat
        ty = self.top + bob + low
        mid = MIDDLE + sway
        half = 6.5 + self.wide
        hang = 11
        left = left or (-8.5 - self.wide, hang)
        right = right or (8.5 + self.wide, hang)
        if d == "up":                                             # what is in the right hand stays there
            left, right = (-right[0], right[1]), (-left[0], left[1])
        hl, hr = (MIDDLE + left[0] + sway * 0.5, ty + left[1]), (MIDDLE + right[0] + sway * 0.5, ty + right[1])
        behind = Canvas(48, 48)
        if d != "side":
            behind.paste(self.behind, sway, bob + low, d == "up")
        else:
            behind.paste(self.behind, -4, bob + low + 1)
        c.paste(behind, 0, 0)
        if self.extra is not None:
            self.extra(c, d, bob + low, k, "back")
        front = []
        if d == "side":
            hands = [(MIDDLE - 1 + sway + left[0], ty + left[1]), (MIDDLE + 1 + sway + right[0], ty + right[1])]
            self._far = self._arm(c, (MIDDLE + 1 + sway, ty + 3), hands[0], 1, near=False)
        # legs
        feet = feet or ((-3, 0), (3, 0))
        if self.skirt is not None:
            if not seat:
                for i, (x, up) in enumerate(feet):
                    if d != "up":
                        c.rect(MIDDLE + int(round(x)) - 2, FOOT - 1 - int(round(max(up, 0))), 4, 2, self.boots[0])
            self._skirt(c, d, bob, swing, low)
        elif seat:
            for i, side in enumerate((-1, 1)):
                x = MIDDLE + side * 3
                shin = rig.stroke([(x, ty + 13), (x + side, FOOT - 3)], [4.0, 3.2])
                rig.paint(c, shin, self.legs[0], self.legs[0], self.legs[1])
                c.rect(x + side - 2, FOOT - 3, 4, 2, self.boots[0])
                c.rect(x + side - 2, FOOT - 1, 4, 1, self.boots[1])
        else:
            hips = 1.0 if d == "side" else 3.0
            order = (0, 1) if d == "side" else (1, 0)
            for i in order:
                x, up = feet[i]
                hip = (MIDDLE + sway + (hips if i else -hips), 35.5 + bob * 0.5 + squat * 0.7 - self.tall_legs)
                self._leg(c, hip, (MIDDLE + x, FOOT - max(up, 0)), near=(i == 1) or d != "side", bent=-1 if d == "side" else (1 if i == 0 else -1))
        if seat:                                                  # the lap, thighs towards us
            cloth = self.legs if self.skirt is None else self.skirt[:2]
            c.ellipse(MIDDLE, ty + 13, 8 + self.wide, 3.2, cloth[0])
            c.rect(MIDDLE - 6, ty + 15, 13, 1, cloth[1])
        # arms behind the coat when seen from the back
        shoulders = ((mid - half, ty + 3), (mid + half, ty + 3))
        if d == "up":
            for shoulder, hand, out in ((shoulders[0], hl, 1), (shoulders[1], hr, -1)):
                front.append(self._arm(c, shoulder, hand, out))
        c.paste(body, sway, bob + low)
        for x0, y0, x1, y1 in ():
            pass
        if d == "down":
            c.paste(self.hung, sway, bob + low)
        elif d == "side":
            near = self.hung.copy()                               # only what hangs on the near side
            near.px = [[v if x <= MIDDLE else None for x, v in enumerate(row)] for row in near.px]
            c.paste(near, sway + self.hung_side, bob + low)
        if self.extra is not None:
            self.extra(c, d, bob + low, k, "body")
        if d == "up" and self.item is not None and item:
            self.item(c, *front[0], k)
        face = head
        if d == "down" and look:
            face = head_side(self.head, self.hair, 2)
            if look < 0:
                face = face.flipped()
        if blink and d != "up":
            face = face.copy()
            for y in range(face.h):
                for x in range(1, face.w - 1):
                    if face.px[y][x] == pal.ASH_BLACK:
                        face.px[y][x] = pal.SKIN_DARK
        hx, hy = self.hx + sway + (1 if d == "side" else 0), self.hy + bob + low + nod
        beard_over = self.head.h >= 14
        if not beard_over:
            c.paste(face, hx, hy)
        if d == "down":
            for shoulder, hand, out, sign in ((shoulders[0], hl, 1, -1), (shoulders[1], hr, -1, 1)):
                front.append(self._arm(c, shoulder, hand, out))
        elif d == "side":
            front = [self._far, self._arm(c, (MIDDLE - 1 + sway, ty + 3), hands[1], 1)]
        if beard_over:
            c.paste(face, hx, hy)
        if self.extra is not None:
            self.extra(c, d, bob + low + nod, k, "front")
        if d != "up":
            for own, wanted, hand, now in ((self.item_left, item_left, front[0], thing_left), (self.item, item, front[1], thing)):
                if now is not None:
                    now(c, hand[0], hand[1], k)
                    c.rect(int(round(hand[0])) - 1, int(round(hand[1])), 3, 2, pal.SKIN_LIGHT)
                elif own is not None and wanted:
                    own(c, hand[0], hand[1], k)
                    c.rect(int(round(hand[0])) - 1, int(round(hand[1])), 3, 2, pal.SKIN_LIGHT)
        if over is not None:
            over(c, ty, k)
        return fv.finish(c, self.dark, self.lights, rim_side=-1, shadow_rx=8 + self.wide)

    # -- what everybody does ---------------------------------------------------------------------
    def rest_hands(self):
        return (-8.5 - self.wide, 11), (8.5 + self.wide, 11)

    def cells(self):
        out = {}
        (lx, ly), (rx, ry) = self.rest_hands()
        ly, ry = (self.habits.get("rest") or ((0, ly), (0, ry)))[0][1], (self.habits.get("rest") or ((0, ly), (0, ry)))[1][1]
        rest = self.habits.get("rest")
        if rest:
            (lx, ly), (rx, ry) = rest
        add = lambda name, d, frames: out.__setitem__((name, d), frames)  # noqa: E731
        # Breathing: the chest, then the arms, the weight from one leg to the other, a look aside.
        add("idle", "down", [self.draw(left=(lx, ly), right=(rx, ry), k=0), self.draw(bob=-1, left=(lx, ly + 1), right=(rx, ry + 1), k=1), self.draw(bob=-1, left=(lx - 0.5, ly), right=(rx + 0.5, ry), sway=1, k=2),
                             self.draw(left=(lx, ly), right=(rx, ry), sway=1, look=1, k=3), self.draw(bob=-1, left=(lx, ly + 1), right=(rx, ry + 1), look=1, k=4), self.draw(left=(lx, ly - 1), right=(rx, ry - 1), blink=True, k=5)])
        # The walk: heel, down, passing, up, and the same with the other foot.
        for d in ("down", "up", "side"):
            frames = []
            for i in range(8):
                t = i / 8.0 * math.tau
                bob = (0, 1, 0, -1)[i % 4] if self.skirt is None else (0, 0, -1, -1)[i % 4]
                s = math.sin(t + math.pi / 2)
                if d == "side":
                    feet = []
                    for part in (0.5, 0.0):
                        p = (i / 8.0 + part) % 1.0
                        feet.append((6 - 24 * p, 0) if p < 0.5 else (-6 + 24 * (p - 0.5), 3.2 * math.sin((p - 0.5) * math.tau)))
                    hands = ((5.5 * s - 1, 9.5 - abs(s)), (-5.5 * s - 1, 9.5 - abs(s)))
                    if self.item is not None and rest is None:
                        hands = (hands[0], (3.5 - 1.5 * s, 7))
                    if rest:
                        hands = ((lx * 0.4, ly), (rx * 0.4, ry))
                    frames.append(self.draw("side", bob=bob, feet=feet, left=hands[0], right=hands[1], swing=int(round(2 * s)), k=i))
                else:
                    ups = [max(0.0, 3.4 * math.sin(t + (0 if n else math.pi))) for n in (0, 1)]
                    feet = ((-2.6, ups[0]), (2.6, ups[1]))
                    left, right = (lx + 0.6 * s, ly - 1.4 * max(s, 0)), (rx + 0.6 * s, ry - 1.4 * max(-s, 0))
                    frames.append(self.draw(d, bob=bob, feet=feet, left=left, right=right, sway=(1 if math.sin(t) > 0.5 else -1 if math.sin(t) < -0.5 else 0) if self.skirt is None else 0, swing=int(round(1.5 * math.sin(t))), k=i))
            add("walk", d, frames)
        lap = ((-3.5, 12), (3.5, 12))
        plain = dict(item=False, item_left=False, seat=True)
        add("sit", "down", [self.draw(left=lap[0], right=lap[1], k=0, **plain), self.draw(bob=-1, left=(-3.5, 13), right=(3.5, 13), k=1, **plain),
                            self.draw(bob=-1, left=(-3.5, 13), right=(3.5, 13), look=1, k=2, **plain), self.draw(left=lap[0], right=lap[1], blink=True, k=3, **plain)])
        # Eating: down to the bowl, up to the mouth, chewing twice.
        bites = (((5, 11), 1, False), ((4.5, 6), 1, False), ((2.5, 1.5), 1, False), ((2.5, 1), 0, True), ((5, 8), 0, True), ((5.5, 11), 0, False))
        add("eat", "down", [self.draw(left=(-5, 11), right=hand, nod=nod, blink=shut, thing=spoon, k=i, **plain) for i, (hand, nod, shut) in enumerate(bites)])
        # Talking with the hands, seated and standing.
        words = (((-3.5, 12), (8, 6), 0), ((-3.5, 12), (9.5, 3), -1), ((-8, 6), (8.5, 5), 0), ((-6, 9), (5, 9), 0), ((-3.5, 12), (3.5, 12), 1), ((-3.5, 12), (6, 8), 0))
        add("chat", "down", [self.draw(left=a, right=b, nod=n, look=1 if i in (1, 2) else 0, blink=i == 4, k=i, **plain) for i, (a, b, n) in enumerate(words)])
        add("talk", "down", [self.draw(left=(lx, ly) if i not in (2, 3) else (-9, 5), right=(rx, ry) if self.item is not None else (b[0] + 1.5, b[1]), nod=n, bob=-(i % 2), look=1 if i in (1, 2) else 0, blink=i == 4, k=i) for i, (a, b, n) in enumerate(words)])
        for name, frames in self.habits.items():
            if name != "rest":
                add(name, "down", [self.draw(k=i, **pose) for i, pose in enumerate(frames)])
        return out


H = dict
SHOULDER_L, SHOULDER_R = (-7, 1), (7, 1)


def both(poses, **more):
    """((left hand), (right hand), nod) ... -> poses."""
    return [H(left=p[0], right=p[1], nod=p[2] if len(p) > 2 else 0, **more) for p in poses]


def raise_mug():
    return [H(right=(7, 8), thing=mug), H(right=(5, 4), thing=mug), H(right=(3, 0.5), thing=mug, nod=-1), H(right=(3, 0), thing=mug, nod=-1, blink=True), H(right=(3, 0.5), thing=mug, nod=-1, blink=True), H(right=(6, 5), thing=mug, bob=-1)]


def tossed(c, ty, k):
    pebble(c, MIDDLE + 6, ty + (6, 0, -6, -9, -6, 0)[k % 6])


def sparks(c, ty, k):
    if k % 4 == 2:
        for x, y in ((-2, -3), (2, -5), (0, -7), (4, -2)):
            c.set(MIDDLE + x, ty + 4 + y, pal.FIRE_CORE)


def flour(c, ty, k):
    if k % 2:
        for x, y in ((-5, 10), (6, 11), (0, 13), (4, 14)):
            c.set(MIDDLE + x, ty + y, pal.ASH_WHITE)


def bow_and_arrows(c, d, bob, k, when):
    if when != ("front" if d == "up" else "back"):
        return
    side = -1 if d == "up" else 1
    if d == "side":
        for i in range(27):
            c.set(15 - round(4 * (1 - ((i - 13) / 13.0) ** 2)), 13 + i + bob, pal.WOOD_LIGHT if i % 5 else pal.BRICK)
        return
    for i in range(31):
        t = (i - 15) / 15.0
        x = MIDDLE + side * (15 - round(6 * t * t))
        c.set(x, 9 + i + bob, pal.WOOD_LIGHT if i % 5 else pal.BRICK)
        c.set(x + side, 9 + i + bob, pal.WOOD_DARK)
        if c.get(MIDDLE + side * 9, 9 + i + bob) is None:
            c.set(MIDDLE + side * 9, 9 + i + bob, pal.ASH_LIGHT)
    for i, dx in enumerate((-16, -14, -12)):
        c.line(MIDDLE + side * -dx * -1, 14 + bob - i % 2, MIDDLE + side * (dx + 4), 26 + bob, pal.WOOD_MID)
        c.rect(MIDDLE + side * dx - 1, 12 + bob - i % 2, 2, 3, pal.ASH_WHITE if i % 2 else pal.WINE)


def odo_trunk(c, d, bob, k, when):
    """Across both shoulders, behind the head: his shape from any distance."""
    if when != "back" or d == "side":
        if when == "body" and d == "side":                        # seen end-on, over the near shoulder
            for r, tone in ((5.5, pal.BRICK), (4.4, pal.WOOD_LIGHT), (2.6, pal.WOOD_MID), (0.8, pal.BRICK)):
                c.ellipse(MIDDLE - 6, 23 + bob, r, r, tone)
        return
    trunk(c, MIDDLE, 22 + bob)


def odo_trunk_up(c, d, bob, k, when):
    odo_trunk(c, d, bob, k, when if d != "up" else {"front": "back"}.get(when, ""))


ODO_LOAD = {"on": True}


def odo_extra(c, d, bob, k, when):
    if ODO_LOAD["on"]:
        odo_trunk_up(c, d, bob, k, when)


class Odo(Folk):
    """Without his trunk when a pose says so."""

    def draw(self, *args, load=True, **more):
        ODO_LOAD["on"] = load and not more.get("seat")
        out = super().draw(*args, **more)
        ODO_LOAD["on"] = True
        return out


def pip(d="down"):
    return lambda: vil.pip(d)


def folk():
    cust, work, staff = "customers/chr_%s", "workers/chr_worker_%s", "staff/chr_%s"
    person, keeper, relit = nw.person, keepers.person, named.person
    moss, wood, grey = (pal.CLOTH_MOSS, pal.MOSS_STONE), (pal.WOOD_DARK, pal.WARM_SHADOW), (pal.ASH_LIGHT, pal.ASH)
    out = {
        "weary_traveler": Folk("ASSET-020", cust % "weary_traveler", npc.traveler, hair=moss, head=npc.TRAVELER["head"], drop=(5, 6), item=stick, main=pal.CLOTH_MOSS,
                               sleeve=(pal.CLOTH_MOSS, pal.CLOTH_MOSS, pal.MOSS_STONE), habits={
                                   "rest": ((-8.5, 9), (9, 7)),
                                   "habit": both([((-3, 7), (3, 7)), ((-2, 6), (2, 7)), ((-3, 6), (3, 6)), ((-2, 7), (2, 6)), ((-1, 3), (1, 3), 1), ((-1, 3), (1, 3), 1)], item=False)}),
        "old_miner": Folk("ASSET-021", cust % "old_miner", npc.old_miner if hasattr(npc, "old_miner") else npc.miner, hair=grey, drop=(5,), item=mug, main=pal.CLOTH_BLUE, habits={
            "rest": ((-8.5, 10), (7.5, 8)), "habit": raise_mug()}),
        "ash_courier": Folk("ASSET-022", cust % "ash_courier", npc.courier, hair=(pal.WARM_SHADOW, pal.ASH_BLACK), main=pal.WOOD_MID, hung_side=6, habits={
            "habit": [H(left=(-8, 10), right=(-3, 9), look=-1, nod=1), H(left=(-8, 10), right=(-2, 7), thing=letter, nod=1), H(left=(-4, 5), right=(3, 5), thing=letter, nod=1),
                      H(left=(-4, 5), right=(3, 5), thing=letter, nod=1, blink=True), H(left=(-8, 9), right=(8, 1), thing=letter, look=1), H(left=(-8, 10), right=(-3, 9), thing=letter, look=-1, nod=1)]}),
        "ash_hunter": Folk("ASSET-072", cust % "ash_hunter", vil.hunter, hair=(pal.STONE_LIGHT, pal.SLATE), head=vil.H_HEAD, main=pal.CLOTH_MOSS, dark=vil.DARK, lights=vil.RIM, extra=bow_and_arrows, habits={
            "habit": [H(left=(-6, 6), right=(4, 7), thing=arrow, nod=1), H(left=(-4, 6), right=(4, 7), thing=arrow, nod=1), H(left=(-1, 5), right=(4, 7), thing=arrow, nod=1),
                      H(left=(2, 5), right=(4, 7), thing=arrow, nod=1), H(left=(-6, 7), right=(5, 3), thing=arrow, look=1), H(left=(-6, 7), right=(5, 3), thing=arrow, look=1, blink=True)]}),
        "maeve": Folk("ASSET-179", cust % "maeve", lambda: relit("maeve"), hair=(pal.WARM_SHADOW, pal.ASH_BLACK), skirt=(pal.BRICK, pal.WINE, None), main=pal.SLATE, back=(pal.ASH_WHITE,), habits={
            "habit": [H(left=(-3, 8), right=(3, 9), over=flour, nod=1), H(left=(-2, 9), right=(2, 7), over=flour, nod=1), H(left=(-3, 7), right=(3, 9), over=flour), H(left=(-2, 9), right=(2, 8), over=flour),
                      H(left=(-8, 7), right=(4, 0), look=1), H(left=(-8, 7), right=(4, 0), look=1, blink=True)]}),
        "dorrin": Folk("ASSET-179", cust % "dorrin", lambda: relit("dorrin"), hair=(pal.ASH_WHITE, pal.ASH_LIGHT), wide=3, main=pal.WOOD_LIGHT, item=None, habits={
            "habit": [H(right=(9, 5), thing=pin), H(right=(9, 5), thing=pin, look=1), H(right=(9, 4), thing=pin, look=1), H(right=(9, 5), thing=pin), H(left=(-4, 8), right=(9, 6), thing=pin, bob=-1), H(left=(-5, 9), right=(9, 6), thing=pin, blink=True)]}),
        "halden": Folk("ASSET-179", cust % "halden", lambda: relit("halden"), hair=wood, main=pal.WOOD_DARK, habits={
            "habit": [H(left=(-2, 7), right=(3, 7), thing_left=flame, nod=1), H(left=(-2, 7), right=(6, 7), thing_left=flame, nod=1), H(left=(-3, 5), right=(7, 9), thing_left=flame), H(left=(-3, 5), right=(7, 9), thing_left=flame, blink=True),
                      H(left=(-2, 7), right=(2, 4), thing_left=flame, nod=1), H(left=(-3, 8), right=(2, 7), nod=1)]}),
        "harl": Folk("ASSET-154", work % "harl", lambda: person("harl"), hair=wood, main=pal.WOOD_MID, habits={
            "habit": [H(right=(8, 4)), H(right=(5, -7), nod=1), H(right=(4, -9), nod=1), H(right=(4, -10), nod=1, blink=True), H(right=(5, -8), nod=1), H(right=(8, 3), look=1)]}),
        "wenna": Folk("ASSET-154", work % "wenna", lambda: person("wenna"), hair=(pal.BRICK, pal.WOOD_DARK), drop=(5,), main=pal.CLOTH_MOSS, item=pebble, habits={
            "habit": [H(right=(6, 7), item=False, over=tossed), H(right=(6, 5), item=False, over=tossed, nod=-1), H(right=(6, 6), item=False, over=tossed, nod=-1, look=1), H(right=(6, 7), item=False, over=tossed, nod=-1, look=1),
                      H(right=(6, 6), item=False, over=tossed, nod=-1), H(right=(6, 6), item=False, over=tossed)]}),
        "tam": Folk("ASSET-154", work % "tam", lambda: person("tam"), hair=(pal.WOOD_LIGHT, pal.WOOD_MID), drop=(5, 6), main=pal.CLOTH_BLUE, item=pick, item_left=pick, habits={
            "habit": [H(left=(-7, 6), right=(7, 6)), H(left=(-4, 5), right=(4, 5)), H(left=(-2.5, 4), right=(2.5, 4), over=sparks, bob=-1), H(left=(-5, 5), right=(5, 5)), H(left=(-8, 7), right=(8, 7), look=1), H(left=(-8, 8), right=(8, 8), look=1, blink=True)]}),
        "ilse": Folk("ASSET-154", work % "ilse", lambda: person("ilse"), hair=(pal.SLATE, pal.STONE_COLD), main=pal.WINE, habits={
            "habit": [H(left=(-3, 5), right=(3, 5), thing_left=tape, nod=1), H(left=(-5, 5), right=(5, 5), thing_left=tape, nod=1), H(left=(-7, 5), right=(7, 5), thing_left=tape, nod=1, over=lambda c, ty, k: c.rect(17, ty + 5, 14, 1, pal.GOLD)),
                      H(left=(-8, 5), right=(8, 5), thing_left=tape, over=lambda c, ty, k: c.rect(16, ty + 5, 16, 1, pal.GOLD)), H(left=(-8, 5), right=(8, 5), thing_left=tape, look=1, over=lambda c, ty, k: c.rect(16, ty + 5, 16, 1, pal.GOLD)),
                      H(left=(-4, 5), right=(4, 5), thing_left=tape, nod=1)]}),
        "corr": Folk("ASSET-154", work % "corr", lambda: person("corr"), hair=grey, drop=(5,), main=pal.ASH, item=mug, habits={
            "rest": ((-8.5, 10), (7.5, 8)), "habit": raise_mug()}),
        "runa": Folk("ASSET-161", work % "runa", lambda: keeper("runa"), hair=moss, main=pal.MOSS_STONE, habits={
            "habit": [H(left=(-3, 3), right=(3, 9), thing=hook, nod=1), H(left=(-1, 0), right=(3, 9), thing=hook, nod=1), H(left=(0, -1), right=(3, 9), thing=hook, nod=1), H(left=(-2, 2), right=(3, 9), thing=hook, nod=1),
                      H(left=(-7, 7), right=(6, 7), thing=hook, look=1), H(left=(-7, 7), right=(6, 7), thing=hook, look=1, blink=True)]}),
        "osk": Folk("ASSET-161", work % "osk", lambda: keeper("osk"), hair=wood, main=pal.BRICK, habits={
            "habit": [H(left=(-4, 7), right=(5, 6), thing_left=toy, thing=knife, nod=1), H(left=(-4, 7), right=(3, 7), thing_left=toy, thing=knife, nod=1), H(left=(-4, 7), right=(1, 8), thing_left=toy, thing=knife, nod=1),
                      H(left=(-4, 7), right=(4, 6), thing_left=toy, thing=knife, nod=1), H(left=(-4, 2), right=(7, 9), thing_left=toy), H(left=(-4, 2), right=(7, 9), thing_left=toy, blink=True)]}),
        "linnet": Folk("ASSET-161", work % "linnet", lambda: keeper("linnet"), hair=(pal.WOOD_LIGHT, pal.WOOD_MID), main=pal.CLOTH_MOSS, habits={
            "habit": [H(left=(-5, 6), right=(5, 6), thing=lambda c, x, y, k: paper(c, MIDDLE, y), nod=1), H(left=(-5, 6), right=(5, 6), thing=lambda c, x, y, k: paper(c, MIDDLE, y), nod=1, blink=True),
                      H(left=(-5, 6), right=(2, 4), thing=lambda c, x, y, k: paper(c, MIDDLE, y + 2), nod=1), H(left=(-5, 6), right=(-2, 4), thing=lambda c, x, y, k: paper(c, MIDDLE, y + 2), nod=1),
                      H(left=(-5, 7), right=(9, 1), look=1), H(left=(-5, 7), right=(9, 1), look=1)]}),
        "edda": Folk("ASSET-179", work % "edda", lambda: relit("edda"), hair=(pal.CLOTH_BLUE, pal.SHADOW_PURPLE), skirt=(pal.CLOTH_BLUE, pal.SHADOW_PURPLE, None), drop=(0,), main=pal.CLOTH_BLUE, item=lit_pole, habits={
            "rest": ((-8, 9), (11, 7)),
            "habit": [H(left=(-8, 9), right=(11, 6)), H(left=(4, 5), right=(10, 2), look=1, nod=-1), H(left=(4, 4), right=(10, 0), look=1, nod=-1), H(left=(4, 4), right=(10, -1), look=1, nod=-1), H(left=(4, 4), right=(10, 0), look=1, nod=-1, blink=True), H(left=(-6, 7), right=(11, 4))]}),
        "joss": Folk("ASSET-179", work % "joss", lambda: relit("joss"), hair=grey, main=pal.CLOTH_MOSS, item=bell, erase=31, habits={
            "habit": [H(right=(8, 3)), H(right=(9, 1), bob=-1), H(right=(8, 3)), H(right=(7, 1), bob=-1), H(right=(8, 8), look=1), H(right=(8, 9), look=1, blink=True)]}),
        "pell": Folk("ASSET-179", work % "pell", lambda: relit("pell"), hair=(pal.WARM_SHADOW, pal.ASH_BLACK), main=pal.BRICK, habits={
            "habit": [H(left=(-3, 7), right=(2, 5), thing_left=booklet, thing=quill, nod=1), H(left=(-3, 7), right=(3, 6), thing_left=booklet, thing=quill, nod=1), H(left=(-3, 7), right=(1, 6), thing_left=booklet, thing=quill, nod=1),
                      H(left=(-3, 7), right=(3, 5), thing_left=booklet, thing=quill, nod=1), H(left=(-3, 7), right=(5, 1), thing_left=booklet, thing=quill, look=1), H(left=(-3, 7), right=(5, 1), thing_left=booklet, thing=quill, look=1, blink=True)]}),
        "anselm": Folk("ASSET-179", work % "anselm", lambda: relit("anselm"), hair=(pal.SKIN_LIGHT, pal.SKIN_LIGHT), skirt=(pal.WINE, pal.WARM_SHADOW, pal.GOLD), main=pal.WINE, habits={
            "habit": [H(left=(-2, 8), right=(2, 8)), H(left=(-1, 7), right=(1, 7), nod=1), H(left=(-1, 7), right=(1, 7), nod=2, blink=True), H(left=(-1, 7), right=(1, 7), nod=2, blink=True), H(left=(-1, 7), right=(1, 7), nod=1), H(left=(-6, 7), right=(6, 7), nod=-1)]}),
        "brenna": Folk("ASSET-073", staff % "brenna", vil.brenna, hair=(pal.FIRE_ORANGE, pal.EMBER_RED), head=vil.B_HEAD, drop=(0,), main=pal.WOOD_MID, legs=(pal.WINE, pal.WARM_SHADOW), bare=True, sleeve=(pal.WOOD_MID, pal.WOOD_MID, pal.BRICK), item=ladle,
                       dark=vil.DARK, lights=vil.RIM, skirt=(pal.WINE, pal.WARM_SHADOW, None), back=(pal.WARM_SHADOW, pal.WOOD_DARK), habits={
                           "rest": ((-8.5, 8), (9, 6)),
                           "stir": [H(left=(-9 + 3 * math.cos(t), 4 + 1.6 * math.sin(t)), right=(-5 + 3 * math.cos(t), 7 + 1.6 * math.sin(t)), thing_left=ladle_down, item=False, look=-1, nod=1 if i in (1, 2) else 0, bob=-1 if i in (4, 5) else 0)
                                    for i, t in ((i, i / 8.0 * math.tau) for i in range(8))],
                           "taste": [H(right=(8, 6), nod=0), H(right=(6, 10), nod=1), H(right=(4, 13), nod=0, look=1), H(right=(3, 12.5), nod=-1, blink=True), H(right=(3, 12.5), nod=-1, blink=True), H(right=(9, 5), look=1)],
                           "chop": [H(left=(-5, 10), right=(5, 4), thing=knife, look=-1, nod=1), H(left=(-5, 10), right=(1, 10), thing=knife, look=-1, nod=1, bob=1), H(left=(-6, 10), right=(5, 5), thing=knife, look=-1, nod=1), H(left=(-6, 10), right=(0, 10), thing=knife, look=-1, nod=1, bob=1)]}),
        "pip": Folk("ASSET-074", staff % "pip", vil.pip, hair=(pal.GOLD, pal.WOOD_LIGHT), head=vil.PIP_HEAD["down"], drop=(0, 1), main=pal.CLOTH_BLUE, sleeve=(pal.ASH_WHITE, pal.ASH_WHITE, pal.ASH_LIGHT), item=tray, item_left=rag, dark=vil.DARK, lights=vil.RIM,
                    habits={
                        "rest": ((-8, 9), (10, -11)),
                        "wipe": [H(left=(-8 + 5 * math.sin(t), 10 + 1.4 * math.cos(t)), right=(6, 9), item=False, item_left=False, thing_left=rag, nod=1, squat=1, look=-1, bob=0) for t in (i / 6.0 * math.tau for i in range(6))],
                        "serve": [H(left=(-7, 9), right=(8, -2)), H(left=(-5, 7), right=(6, 3), nod=1), H(left=(-4, 9), right=(4, 7), nod=1), H(left=(-4, 9), right=(4, 7), nod=2)]}),
        "odo": Odo("ASSET-075", staff % "odo", vil.odo, hair=(pal.SKIN_LIGHT, pal.SKIN_LIGHT), head=vil.O_HEAD, drop=(0, 1), main=pal.CLOTH_BLUE, bare=True, wide=3, extra=odo_extra, dark=vil.DARK, lights=vil.RIM, back=(pal.WOOD_DARK, pal.WARM_SHADOW),
                   habits={
                       "rest": ((-15, -3), (15, -3)),
                       "stack": [H(load=False, left=(-7, 13), right=(7, 13), squat=4, bob=0, thing=lambda c, x, y, k: billet(c, MIDDLE, y), nod=2), H(load=False, left=(-6, 10), right=(6, 10), squat=2, thing=lambda c, x, y, k: billet(c, MIDDLE, y), nod=1),
                                 H(load=False, left=(-6, 7), right=(6, 7), thing=lambda c, x, y, k: billet(c, MIDDLE, y)), H(load=False, left=(2, 8), right=(13, 8), look=1, thing=lambda c, x, y, k: billet(c, x - 3, y)),
                                 H(load=False, left=(5, 10), right=(14, 10), look=1, squat=1, nod=1), H(load=False, left=(-9, 11), right=(10, 11), squat=2, nod=1)],
                       "stretch": [H(load=False, left=(-9, 10), right=(9, 10)), H(load=False, left=(-9, 9), right=(8, 0), nod=1), H(load=False, left=(-9, 9), right=(5, -9), nod=1, blink=True), H(load=False, left=(-9, 9), right=(3, -9), nod=1, blink=True), H(load=False, left=(-7, 9), right=(7, 9), bob=-1, nod=-1, blink=True), H(load=False, left=(-7, 9), right=(7, 9), bob=-1, nod=-1)]}),
    }
    return out


FPS = {"idle": 4, "walk": 11, "sit": 3, "eat": 4, "chat": 4, "talk": 4, "habit": 3, "stir": 8, "taste": 4, "chop": 7, "wipe": 7, "serve": 8, "stack": 4, "stretch": 3}


def main():
    args = sys.argv[1:]
    sheet = None
    if "--sheet" in args:
        at = args.index("--sheet")
        sheet = args[at + 1]
        del args[at:at + 2]
    people = folk()
    rows = []
    for who, one in people.items():
        if args and who not in args:
            continue
        cells = one.cells()
        name = os.path.basename(one.path)
        pxl = PxlFile("%s %s_v2" % (one.asset, name), "sheet", "the-last-hearth/assets/characters/%s_v2" % one.path, (48, 48))
        pxl.fps = ["%s=%d" % (a, FPS[a]) for a in dict.fromkeys(a for a, _ in cells)]
        for (action, d), frames in cells.items():
            for i, c in enumerate(frames):
                pxl.add("%s %s %d" % (action, d, i), c)
        pxl.save(os.path.join(OUT, name + "_v2.pxl"), "D7: %s at the inn (draw_folk.py)." % who)
        rows.append([c for frames in cells.values() for c in frames])
        print("wrote", who, len(rows[-1]))
    if sheet and rows:
        out = Canvas(48 * max(len(r) for r in rows), 48 * len(rows))
        for y, row in enumerate(rows):
            for x, c in enumerate(row):
                out.paste(c, x * 48, y * 48)
        write_png(sheet, out)


if __name__ == "__main__":
    main()
