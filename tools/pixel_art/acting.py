"""D7: acting for everyone who holds something. One table of gestures (GESTURES) says how a blow is
prepared and how it lands; the draw function of each figure says only what its arms and its weapon
look like. So every move gets a wind-up of its own that can be read from the silhouette, and the
Chain Overseer, the Lamp Snuffer and the Guard-Captain do it each with their own body.

How a figure takes part:
    in its draw function, after `arm`, `weapon`, `sh` (right shoulder) and `sl` (left) are known:
        if isinstance(pose, Act):
            pose.play(c, d, foot, sh, sl, arm, weapon, length)
        elif ...
    in its anims:
        out.update(moves(f, {"high": {}, "sweep": {}}, ...))
    in write_all's table: which move of the game uses which gesture (`@moves` in the .pxl).

Space: f = forward (towards Maren), u = up, r = the figure's weapon side. Hands are given in arm
lengths from the shoulder, a weapon by yaw (0 forward, 90 weapon side, 180 behind) and pitch.
"""
import math

import palette as pal

GLOW, GLOW_D = pal.HOLLOW_GLOW, pal.HOLLOW_GLOW_DEEP


class Act:
    """One moment of a gesture. `hand` holds the weapon, `off` the other hand ("grip" = on the
    shaft too, None = hangs). lean/crouch/twist in px at the size of a 64 px figure."""

    def __init__(self, hand=(0.1, -0.7, 0.35), aim=(0, 80), off=None, grip=0.45, lean=0, crouch=0, twist=0,
                 prop=None, trail=None, planted=False, weapon=True):
        self.hand, self.aim, self.off, self.grip = hand, aim, off, grip
        self.lean, self.crouch, self.twist = lean, crouch, twist
        self.prop, self.trail, self.planted, self.weapon = prop, trail, planted, weapon

    def but(self, **kw):
        out = Act()
        out.__dict__.update(self.__dict__)
        out.__dict__.update(kw)
        return out

    def play(self, c, d, foot, sh, sl, arm, weapon=None, length=40, reach=14, scale=1.0, draw_prop=None, bend=True, two=True):
        """Bends the body already on `c`, then puts arms and weapon on it (behind it where they are)."""
        lean, crouch, twist = self.lean * scale, self.crouch * scale, self.twist * scale
        move = bend_body(c, d, foot, lean, crouch, twist) if bend else (lambda p: p)
        sh, sl = move(sh), move(sl)
        body = [row[:] for row in c.px]
        front, behind = _blank(c), _blank(c)

        def layer(depth):
            """Things on the far side of the body go under it."""
            far = depth < -0.15 if d == "down" else depth > 0.0 if d == "up" else False
            return behind if far else front

        def on(which, draw):
            c.px = which
            draw()

        hand = at(sh, self.hand, d, reach)
        way = direction(self.aim, d)
        off = None
        if self.weapon and weapon is not None:
            grip = self.grip
            butt = (hand[0] - way[0] * length * grip, hand[1] - way[1] * length * grip)
            tip = (hand[0] + way[0] * length * (1 - grip), hand[1] + way[1] * length * (1 - grip))
            tip = _inside(c, hand, tip, foot)
            butt = _inside(c, hand, butt, foot)
            if self.trail is not None:
                on(front if d != "up" else behind, lambda: _smear(c, hand, self.trail, self.aim, d, length * (1 - grip), foot))
            depth = self.hand[0] + math.cos(math.radians(self.aim[0])) * math.cos(math.radians(self.aim[1])) * 0.8
            on(layer(depth), lambda: weapon(*_r(butt), *_r(tip)))
            if self.off == "grip":
                k = 0.30 * length
                off = (hand[0] - way[0] * k, hand[1] - way[1] * k) if two is True else (hand[0] + way[0] * k, hand[1] + way[1] * k)
                off = _inside(c, hand, off, foot)
        if off is None and self.off == "grip":                   # bare hands: both fists together
            off = at(sl, (self.hand[0], self.hand[1], -self.hand[2] * 0.6), d, reach)
        if off is None and self.off is not None:
            off = at(sl, self.off, d, reach)
        elif off is None:
            off = at(sl, (0.1, -0.95, -0.15), d, reach)
        # A short arm cannot leave the body: the hand slides along the shaft instead.
        off = _within(sl, off, reach * 1.55)
        if d != "side" or self.off is not None:
            on(layer(self.off[0] if isinstance(self.off, tuple) else self.hand[0]), lambda: arm(*_r(sl), *_r(off)))
        on(layer(self.hand[0]), lambda: arm(*_r(sh), *_r(hand)))
        if self.prop is not None and draw_prop is not None:
            on(front if d != "up" else behind, lambda: draw_prop(self.prop, *_prop_spot(hand if self.prop_in_hand() else off)))
        c.px = behind
        _over(c, body)
        _over(c, front)

    def prop_in_hand(self):
        return not self.weapon


def at(shoulder, hand, d, reach):
    f, u, r = hand
    x, y = _project(f, u, r, d)
    return shoulder[0] + x * reach, shoulder[1] + y * reach


def direction(aim, d):
    yaw, pitch = math.radians(aim[0]), math.radians(aim[1])
    f, r, u = math.cos(yaw) * math.cos(pitch), math.sin(yaw) * math.cos(pitch), math.sin(pitch)
    return _project(f, u, r, d)


def _project(f, u, r, d):
    if d == "side":
        return f + r * 0.18, -u + r * 0.30
    if d == "down":
        return r - 0.12 * f, -u + f * 0.62
    return r + 0.12 * f, -u - f * 0.62


def bend_body(c, d, foot, lean, crouch, twist):
    """Shears and lowers what stands on `foot`; the legs fold. Returns the same move for points."""
    rows = [y for y in range(c.h) if any(v is not None for v in c.px[y])]
    if not rows:
        return lambda p: p
    top = rows[0]
    height = foot - top
    hip = foot - height * 0.34
    side = d == "side"
    # Seen from the front a lean brings the head down (or up): the trunk gets shorter.
    dive = 0.0 if side else (lean * 0.45 if d == "down" else lean * 0.25)
    if crouch < 0:
        crouch = max(crouch, 1 - top)
    new_hip, new_top = hip + crouch, top + crouch + dive
    new_top = max(new_top, 1)

    def shift(k):
        return (lean * k if side else 0.0) + twist * (k if not side else 0.35 * k)

    old, px = c.px, [[None] * c.w for _ in range(c.h)]
    for y in range(c.h):
        if y >= new_hip:
            k = 0.0
            src = hip + (y - new_hip) * (foot - hip) / max(foot - new_hip, 1.0) if y <= foot else y
        else:
            k = (new_hip - y) / max(new_hip - new_top, 1.0)
            src = hip - k * (hip - top)
        src = int(round(src))
        if not 0 <= src < c.h:
            continue
        s = int(round(shift(min(k, 1.15))))
        for x in range(c.w):
            if 0 <= x - s < c.w:
                px[y][x] = old[src][x - s]
    c.px = px

    def move(p):
        x, y = p
        if y >= hip:
            return x, new_hip + (y - hip) * (foot - new_hip) / max(foot - hip, 1.0)
        k = (hip - y) / max(hip - top, 1.0)
        return x + shift(k), new_hip - k * (new_hip - new_top)
    return move


def _smear(c, hand, start, end, d, length, foot):
    """The path the head of the weapon has just taken."""
    n = 26
    for k in range(n):
        t = k / (n - 1.0)
        yaw = start[0] + (end[0] - start[0]) * t
        pitch = start[1] + (end[1] - start[1]) * t
        x, y = direction((yaw, pitch), d)
        px, py = hand[0] + x * length * 1.02, hand[1] + y * length * 1.02
        if py > foot + 1:
            py = foot + 1
        w = 1 + int(t * 2.4)
        c.rect(int(round(px)), int(round(py)), w, w, GLOW_D if t < 0.45 else GLOW)


def _inside(c, start, end, foot):
    """`end` kept in the picture and above the floor; what no longer fits bends along the edge."""
    x, y = min(max(end[0], 3), c.w - 4), min(max(end[1], 4), foot)
    cut = math.hypot(end[0] - x, end[1] - y)
    if cut < 1:
        return x, y
    # The lost length goes into the free direction, so a long shaft stays long.
    if x != end[0] and y == end[1]:
        y = y - cut * 0.5 if end[1] <= start[1] else y + cut * 0.5
    elif y != end[1] and x == end[0]:
        x = x - cut * 0.5 if end[0] < start[0] else x + cut * 0.5
    return min(max(x, 3), c.w - 4), min(max(y, 4), foot)


def _within(shoulder, hand, reach):
    dx, dy = hand[0] - shoulder[0], hand[1] - shoulder[1]
    n = math.hypot(dx, dy)
    return hand if n <= reach else (shoulder[0] + dx * reach / n, shoulder[1] + dy * reach / n)


def _r(p):
    return int(round(p[0])), int(round(p[1]))


def _prop_spot(p):
    x, y = _r(p)
    return max(x, 6), max(y, 15)


def _blank(c):
    return [[None] * c.w for _ in range(c.h)]


def _over(c, px):
    for y, row in enumerate(px):
        for x, v in enumerate(row):
            if v is not None:
                c.px[y][x] = v


def between(a, b, t):
    """Half way into a gesture (numbers mix, words come from the nearer one)."""
    mix = lambda p, q: tuple(m + (n - m) * t for m, n in zip(p, q))  # noqa: E731
    out = (b if t >= 0.5 else a).but()
    out.hand, out.aim = mix(a.hand, b.hand), mix(a.aim, b.aim)
    if isinstance(a.off, tuple) and isinstance(b.off, tuple):
        out.off = mix(a.off, b.off)
    out.lean, out.crouch, out.twist, out.grip = (getattr(a, n) + (getattr(b, n) - getattr(a, n)) * t for n in ("lean", "crouch", "twist", "grip"))
    out.trail = None
    return out


REST = Act(hand=(0.3, -0.6, 0.6), aim=(20, 84), grip=0.55)

# name: (wind-up, the blow, where it ends). Each wind-up is another silhouette.
GESTURES = {
    # over the head, both hands: comes straight down
    "high": (Act((-0.25, 1.05, 0.1), (180, 38), "grip", 0.3, lean=-6, crouch=-2),
             Act((0.85, -0.35, 0.0), (0, -28), "grip", 0.25, lean=8, crouch=5, trail=(180, 95)),
             Act((0.75, -0.75, 0.0), (0, -38), "grip", 0.25, lean=9, crouch=7)),
    # drawn far back on the weapon side, low knees: a wide sweep
    "sweep": (Act((-0.65, -0.15, 0.85), (150, 8), (0.5, 0.15, 0.2), 0.25, lean=3, crouch=5, twist=4),
              Act((0.7, -0.1, -0.1), (-40, -4), (-0.5, -0.1, -0.7), 0.2, lean=5, crouch=5, twist=-4, trail=(120, 2)),
              Act((0.3, -0.15, -0.7), (-100, -6), (-0.6, -0.3, -0.7), 0.2, lean=4, crouch=5, twist=-5)),
    # wound up across the body: the back-handed answer
    "cross": (Act((0.25, 0.25, -1.15), (-125, 22), (0.1, 0.1, -0.1), 0.25, lean=-3, crouch=3, twist=-5),
              Act((0.6, 0.05, 0.9), (50, 2), (-0.4, -0.5, -0.5), 0.2, lean=4, crouch=3, twist=4, trail=(-110, 6)),
              Act((-0.1, 0.05, 1.05), (110, 6), (-0.4, -0.6, -0.5), 0.2, lean=3, crouch=3, twist=5)),
    # level at the hip, elbow behind the back: a thrust
    "thrust": (Act((-0.95, -0.35, 0.35), (0, 2), (0.45, -0.2, 0.3), 0.42, lean=-5, crouch=6, twist=2),
               Act((1.1, -0.05, 0.1), (0, 0), (-0.6, -0.3, -0.5), 0.3, lean=10, crouch=6),
               Act((0.85, -0.1, 0.1), (0, -4), (-0.4, -0.5, -0.4), 0.3, lean=8, crouch=6)),
    # the head of the weapon on the floor behind: scooped up
    "low": (Act((-0.45, -0.95, 0.45), (180, -24), (0.2, -0.75, 0.3), 0.2, lean=9, crouch=8, twist=3),
            Act((0.8, 0.5, 0.1), (0, 48), "grip", 0.25, lean=-3, crouch=0, trail=(0, -60)),
            Act((0.4, 0.95, 0.1), (0, 100), "grip", 0.25, lean=-5, crouch=-1)),
    # straight up in both hands, on his toes: down with everything he has
    "slam": (Act((0.1, 1.25, -0.2), (0, 92), "grip", 0.18, lean=-1, crouch=-3),
             Act((0.8, -0.6, -0.1), (0, -30), "grip", 0.2, lean=10, crouch=10, trail=(0, 70)),
             Act((0.7, -0.8, -0.1), (0, -34), "grip", 0.2, lean=11, crouch=12)),
    # the weapon stands, the empty hand points
    "point": (Act((0.0, -0.45, 0.8), (90, 88), (-0.5, 0.75, -0.75), 0.5, lean=-4),
              Act((0.0, -0.45, 0.8), (90, 88), (1.25, 0.3, -0.25), 0.5, lean=5, crouch=1),
              Act((0.0, -0.45, 0.8), (90, 88), (1.1, 0.2, -0.25), 0.5, lean=4, crouch=1)),
    # both arms wide to the sky
    "call": (Act((-0.1, 1.0, 0.75), (60, 78), (-0.1, 1.15, -0.75), 0.3, lean=-10, crouch=-5),
             Act((0.5, 0.5, 0.9), (40, 40), (0.5, 0.5, -0.9), 0.3, lean=4, crouch=2),
             Act((0.3, 0.0, 0.9), (40, 20), (0.3, 0.0, -0.9), 0.3, lean=3, crouch=2)),
    # chest full, both hands drawn in
    "breath": (Act((-0.75, -0.1, 0.55), (180, -62), (-0.75, -0.1, -0.55), 0.2, lean=-9, crouch=1),
               Act((-0.6, -0.6, 0.6), (180, -40), (-0.6, -0.6, -0.6), 0.2, lean=12, crouch=5),
               Act((-0.5, -0.7, 0.6), (180, -40), (-0.5, -0.7, -0.6), 0.2, lean=9, crouch=5)),
    # folded over himself, about to run
    "charge": (Act((-0.3, -0.55, 0.45), (180, 6), (0.75, -0.7, -0.25), 0.55, lean=12, crouch=11),
               Act((-0.55, -0.1, 0.5), (180, 14), (0.95, 0.1, -0.2), 0.55, lean=13, crouch=6),
               Act((-0.6, -0.2, 0.5), (180, 8), (0.9, 0.0, -0.2), 0.55, lean=13, crouch=7)),
    # point down in front of him, both hands on top
    "plant": (Act((0.65, 0.75, -0.1), (0, -88), "grip", 0.12, lean=2, crouch=-2),
              Act((0.7, -0.1, -0.1), (0, -88), "grip", 0.2, lean=6, crouch=7),
              Act((0.7, -0.15, -0.1), (0, -88), "grip", 0.2, lean=5, crouch=7)),
    # something in the other hand, far behind the shoulder
    "throw": (Act((0.35, -0.55, 0.65), (70, 80), (-0.95, 0.85, -0.35), 0.5, lean=-8, crouch=2, twist=-2, prop="ready"),
              Act((-0.2, -0.6, 0.65), (110, 80), (1.2, 0.15, -0.1), 0.5, lean=9, crouch=2, twist=2),
              Act((-0.2, -0.6, 0.65), (110, 80), (0.9, -0.5, -0.1), 0.5, lean=8, crouch=3)),
    # under the arm, near the floor
    "lob": (Act((0.35, -0.4, 0.7), (70, 82), (-0.8, -0.85, -0.3), 0.5, lean=8, crouch=8, prop="ready"),
            Act((0.2, -0.4, 0.7), (70, 82), (0.95, 0.75, -0.1), 0.5, lean=-2, crouch=0),
            Act((0.2, -0.4, 0.7), (70, 82), (0.7, 1.0, -0.1), 0.5, lean=-3, crouch=0)),
    # arms out like a scarecrow, turning
    "spin": (Act((-0.35, 0.12, 1.2), (110, 0), (0.35, 0.12, -1.2), 0.15, lean=0, crouch=6, twist=6),
             Act((0.4, 0.1, 1.1), (35, 0), (-0.4, 0.1, -1.1), 0.15, lean=2, crouch=5, twist=-3, trail=(150, 0)),
             Act((0.8, 0.1, -0.5), (-60, 0), (-0.8, 0.1, 0.5), 0.15, lean=2, crouch=5, twist=-5, trail=(60, 0))),
    # on one knee, a palm on the floor
    "ground": (Act((-0.6, 0.6, 0.5), (180, 60), (0.55, -0.6, -0.2), 0.3, lean=8, crouch=13),
               Act((-0.4, 0.4, 0.5), (180, 40), (0.7, -0.95, -0.2), 0.3, lean=11, crouch=16),
               Act((-0.4, 0.3, 0.5), (180, 40), (0.7, -0.95, -0.2), 0.3, lean=11, crouch=16)),
    # weight on the back foot, about to be somewhere else
    "step": (Act((0.55, 0.1, 0.3), (180, 74), (0.75, 0.25, -0.3), 0.6, lean=-10, crouch=9),
             Act((0.8, -0.2, 0.3), (180, 40), (0.9, 0.0, -0.3), 0.6, lean=-7, crouch=4),
             Act((0.5, -0.4, 0.4), (180, 60), (0.6, -0.3, -0.3), 0.6, lean=-3, crouch=3)),
    # hands before the face, the weapon barred
    "guard": (Act((0.6, 0.15, 0.55), (-90, 14), (0.7, 0.2, -0.5), 0.35, lean=-4, crouch=7),
              Act((0.95, 0.1, 0.55), (-90, 6), (1.0, 0.1, -0.5), 0.35, lean=8, crouch=5),
              Act((0.8, 0.0, 0.55), (-90, 6), (0.9, 0.0, -0.5), 0.35, lean=6, crouch=5)),
    # shoulder first, the weapon hanging
    "ram": (Act((-0.75, -0.6, 0.6), (180, -30), (0.35, 0.45, 0.1), 0.3, lean=-7, crouch=7, twist=5),
            Act((-0.7, -0.4, 0.5), (180, -10), (0.8, 0.35, 0.2), 0.3, lean=13, crouch=5, twist=-4),
            Act((-0.6, -0.5, 0.5), (180, -20), (0.7, 0.2, 0.2), 0.3, lean=11, crouch=5, twist=-4)),
    # one hand to the lips
    "lips": (Act((-0.2, -0.5, 0.8), (100, 70), (0.3, 0.42, 0.55), 0.45, lean=7, crouch=7),
             Act((-0.2, -0.5, 0.8), (100, 70), (0.9, 0.2, 0.2), 0.45, lean=7, crouch=2),
             Act((-0.2, -0.5, 0.8), (100, 70), (0.6, -0.2, 0.1), 0.45, lean=5, crouch=2)),
}
# Spent: the weapon's head on the floor, the back round.
SPENT = Act((0.45, -0.95, 0.3), (12, -18), (0.3, -1.0, -0.2), 0.3, lean=9, crouch=7)


def moves(f, names, dirs=("down", "up", "side"), sfx="", recover=True, still=None, **kw):
    """Cells of the wind-up (4) and the blow (3) of every gesture in `names` ({name: extra arguments
    of f}), and of the breath after a blow. `f(d, pose=Act, ...)` draws one frame."""
    out = {}
    start = still or REST
    for name, more in names.items():
        gesture = GESTURES[name.split("-")[0]]
        ready, blow, end = gesture
        tremble = ready.but(twist=ready.twist - 1, lean=ready.lean + (0.8 if ready.lean < 0 else -0.8))
        for d in dirs:
            k = {**kw, **more}
            out[(f"windup_{name}{sfx}", d)] = [f(d, pose=between(start, ready, 0.55), **k), f(d, pose=ready, **k),
                                               f(d, pose=tremble, flash=True, **k), f(d, pose=ready, flash=True, **k)]
            out[(f"attack_{name}{sfx}", d)] = [f(d, pose=blow, flash=True, **k), f(d, pose=end, flash=True, **k), f(d, pose=end.but(crouch=end.crouch + 1), **k)]
    if recover:
        for d in dirs:
            out[("reel" + sfx, d)] = [f(d, pose=act, flash=i == 0, **kw) for i, act in enumerate(REEL)]
            out[("recover" + sfx, d)] = [f(d, pose=SPENT, **kw), f(d, pose=SPENT.but(crouch=SPENT.crouch + 1), dim=True, **kw),
                                         f(d, pose=SPENT.but(lean=SPENT.lean + 1, crouch=SPENT.crouch + 2), dim=True, **kw)]
    return out


# ------------------------------------------------------------------ the ash broken open, the fire back
BURN = (pal.EMBER_RED, pal.FIRE_ORANGE, pal.FIRE_YELLOW)
SOFT = {pal.SHADOW, pal.NIGHT, pal.ASH_BLACK}


def cracked(pictures, foot, seed=0):
    """Nứt: the figure sags open, its ash split from the chest outward, embers showing through."""
    out = []
    for i, c in enumerate(pictures):
        c = c.copy()
        box = _box(c)
        cx, cy = _heart(c)
        size = max(box[2] - box[0], box[3] - box[1])
        for k in range(7):
            angle = seed * 0.7 + k * math.tau / 7.0
            x, y = cx, cy
            for step in range(int(size * 0.62)):
                turn = math.sin(step * 0.9 + k * 2.3 + seed) * 0.95
                x += math.cos(angle + turn)
                y += math.sin(angle + turn)
                px, py = int(round(x)), int(round(y))
                if c.get(px, py) in (None, pal.SHADOW):
                    break
                near = step < size * 0.18
                hot = (step + k + i) % 4
                c.set(px, py, BURN[2] if near and hot == 0 else BURN[1] if near or hot == 0 else BURN[0])
                if near:
                    c.set(px + 1, py, BURN[1] if hot % 2 else BURN[0])
        for q in range(4):                                       # flakes let go
            x = int(cx + (q * 13 % 11 - 5) * size * 0.09)
            y = int(cy - size * 0.2 + (q * 7 + i * 3) % max(int(size * 0.6), 1))
            if c.get(x, y) is None:
                c.set(x, y, pal.ASH_LIGHT if q % 2 else pal.EMBER_RED)
        out.append(c)
    return out


WARMED = {
    pal.HOLLOW_LIGHT: pal.SKIN_LIGHT, pal.HOLLOW_MID: pal.SKIN_DARK, pal.HOLLOW_GLOW: pal.FIRE_YELLOW, pal.HOLLOW_GLOW_DEEP: pal.FIRE_ORANGE,
    pal.STONE_COLD: pal.WOOD_DARK, pal.STONE_LIGHT: pal.ASH_LIGHT, pal.CLOTH_BLUE: pal.SLATE, pal.SHADOW_PURPLE: pal.WINE,
}

RAGS = {**WARMED, pal.HOLLOW_LIGHT: pal.WOOD_MID, pal.HOLLOW_MID: pal.WOOD_DARK, pal.STONE_COLD: pal.WARM_SHADOW}


def relit(standing, foot, rags=False):
    """Thắp lại: the fire takes in the chest and runs outward; cold turns warm, he straightens up.
    `rags`: a body that is all ash gets its clothes back, skin only on the face and hands."""
    box = _box(standing)
    cx, cy = (box[0] + box[2]) / 2.0, box[1] + (box[3] - box[1]) * 0.4
    size = math.hypot(box[2] - box[0], box[3] - box[1]) * 0.62
    neck = box[1] + (box[3] - box[1]) * 0.3
    out = []
    for i, part in enumerate((0.16, 0.42, 0.75, 1.1, 1.1)):
        c = standing.copy()
        r = size * part
        for y in range(c.h):
            for x in range(c.w):
                v = c.px[y][x]
                if v is None or v in SOFT:
                    continue
                far = math.hypot(x - cx, (y - cy) * 0.9)
                if far <= r - 2.5:
                    lit = standing.get(x + 1, y) in (None, pal.SHADOW, pal.NIGHT) or standing.get(x, y - 1) in (None, pal.NIGHT)
                    c.px[y][x] = pal.FIRE_ORANGE if lit and (x + y) % 3 else (RAGS if rags and y > neck else WARMED).get(v, v)
                elif far <= r:
                    c.px[y][x] = BURN[(x * 3 + y * 5) % 3]
        if i < 4:
            bend_body(c, "down", foot, 0, (4, 2, 0, -1)[i], 0)
        else:
            bend_body(c, "down", foot, 0, -1, 0)
        out.append(c)
    return out


def _heart(c):
    """The middle of what is drawn, a little above it: always on the body."""
    spots = [(x, y) for y, row in enumerate(c.px) for x, v in enumerate(row) if v not in (None, pal.SHADOW, pal.NIGHT)]
    mx, my = sum(x for x, _ in spots) / len(spots), sum(y for _, y in spots) / len(spots) - 3
    return min(spots, key=lambda p: (p[0] - mx) ** 2 + (p[1] - my) ** 2)


def breathing(cells, foot, deep=2):
    """Idle: the chest sinks and fills, the head follows a moment later (the feet never move)."""
    out = []
    for i, (crouch, lean) in enumerate(((0, 0), (0.6, 0.4), (1, 1), (1, 1.4), (0.6, 1), (0, 0.4))):
        c = cells[i % len(cells)].copy()
        shade = [(x, y) for y in range(c.h) for x in range(c.w) if c.px[y][x] == pal.SHADOW]
        c.recolor({pal.SHADOW: None})
        bend_body(c, "side", foot, lean * deep * 0.5, crouch * deep, 0)
        for x, y in shade:
            if c.px[y][x] is None:
                c.px[y][x] = pal.SHADOW
        out.append(c)
    return out


# Thrown back by a blow: the chest open, the arms left behind; then caught on the back foot.
REEL = (Act((0.75, 0.55, 0.7), (60, 55), (0.85, 0.6, -0.7), 0.4, lean=-13, crouch=3, twist=-3),
        Act((0.5, 0.2, 0.8), (70, 40), (0.6, 0.25, -0.8), 0.4, lean=-9, crouch=5, twist=-2),
        Act((0.3, -0.4, 0.6), (40, 62), (0.3, -0.5, -0.5), 0.45, lean=-3, crouch=4))
STEP = ((0.0, 0.0), (0.5, 0.5), (1.0, 0.0), (0.0, 0.0), (-0.5, 0.5), (-1.0, 0.0))


def _box(c):
    xs = [x for row in c.px for x, v in enumerate(row) if v not in (None, pal.SHADOW)]
    ys = [y for y, row in enumerate(c.px) if any(v not in (None, pal.SHADOW) for v in row)]
    return min(xs), ys[0], max(xs), ys[-1]


def states(out, foot, standing=None, broken=None, sfx="", rags=False):
    """Adds `cracked` and `relit` made from what a figure already has (its stunned and idle pictures)."""
    for d in ("down", "up", "side") if ("idle", "down") in out else ("-",):
        low = broken(d) if broken is not None else out.get(("stunned" + sfx, d)) or out[("hurt" + sfx, d)]
        low = (list(low) * 4)[:4]
        out[("cracked" + sfx, d)] = cracked(low, foot, seed=len(d))
        out[("relit" + sfx, d)] = relit(standing(d) if standing is not None else out[("idle" + sfx, d)][0], foot, rags)
    return out
