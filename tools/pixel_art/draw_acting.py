#!/usr/bin/env python3
"""Lô D7: every move of every boss, mini-boss and Hollow gets a wind-up, a blow and a breath of its
own; everyone gets "cracked" (Nứt) and "relit" (Thắp lại). Adds these cells to the figure's .pxl
(what is already in it stays) together with the table move -> gesture the game reads (@moves).

    python3 -B tools/pixel_art/draw_acting.py [enemy ...] [--sheet OUT.png]
    python3 -B tools/pixel_art/build_art.py <enemy>

Run it again after a figure's own draw script. The gestures are in acting.py; here is only who does
which, and what each figure's arms and weapon look like. A fake move shares the gesture of the blow
it pretends to be: that is what makes it a fake (the glint tells them apart, as before).
"""
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import palette as pal  # noqa: E402
import acting  # noqa: E402
from acting import Act  # noqa: E402
from canvas import PxlFile  # noqa: E402
import figure_v2 as fv  # noqa: E402
import draw_demo_enemies_v2 as base  # noqa: E402
import draw_hollow_miner_v2 as hm  # noqa: E402
import draw_minibosses_v2 as mine  # noqa: E402
import draw_mine3_bosses as mine3  # noqa: E402
import draw_forest_people as forest  # noqa: E402
import draw_ruins_enemies_v2 as ruins  # noqa: E402
import draw_ruins_minibosses as minis  # noqa: E402
import draw_ruins_people as street  # noqa: E402
import draw_celebrant as order  # noqa: E402
import draw_named_workers as nw  # noqa: E402
import draw_ruins_named as named  # noqa: E402

SRC = os.path.join(os.path.dirname(os.path.dirname(HERE)), "source_art", "pixel", "enemies")
thick = minis.thick
BODY, BODY_D = pal.HOLLOW_LIGHT, pal.HOLLOW_MID
DIRS = ("down", "up", "side")


def limb(w, col, light, fist, hand=3):
    """An arm `w` px thick with a fist at its end."""
    def draw(c, x0, y0, x1, y1):
        thick(c, x0, y0, x1, y1, w, col, light)
        c.rect(x1 - hand // 2, y1 - hand // 2, hand, hand, fist)
    return draw


class Figure:
    """`draw(d, pose, **kw)` draws the body without arms; right / left = shoulders per direction."""

    def __init__(self, asset, draw, foot, right, left, arm, weapon=None, length=40, reach=14, scale=1.0, prop=None,
                 moves=None, extra=None, phases=(1,), still=None, many=None, rags=False, gait=None):
        self.asset, self.draw, self.foot, self.right, self.left = asset, draw, foot, right, left
        self.arm, self.weapon, self.length, self.reach, self.scale, self.prop = arm, weapon, length, reach, scale, prop
        self.moves, self.extra, self.phases, self.still, self.many = moves or {}, extra or {}, phases, still, many
        self.rags, self.gait = rags, gait

    def picture(self, d, pose=None, flash=False, dim=False, prop=None, **kw):
        """The body's own draw function, stopped just before its outline to put the arms on."""
        real, real_fv = base.finish, fv.finish
        prop = prop or self.prop
        dx, dy = kw.get("sway", 0), kw.get("bob", 0)
        right, left = (self.right[d][0] + dx, self.right[d][1] + dy), (self.left[d][0] + dx, self.left[d][1] + dy)
        prop = prop or self.prop
        dx, dy = kw.get("sway", 0), kw.get("bob", 0)
        right, left = (self.right[d][0] + dx, self.right[d][1] + dy), (self.left[d][0] + dx, self.left[d][1] + dy)

        def dress(c):
            if self.many:
                return self.many(self, c, d, pose)
            pose.play(c, d, self.foot, right, left, lambda *a: self.arm(c, *a),
                      (lambda *a: self.weapon(c, *a)) if self.weapon else None, self.length, self.reach, self.scale,
                      draw_prop=(lambda *a: prop(c, *a)) if prop else None)

        def finish(c, *a, **k):
            dress(c)
            return real(c, *a, **k)

        def finish_fv(c, *a, **k):
            if a and a[0] is hm.DARK:
                dress(c)
            return real_fv(c, *a, **k)
        base.finish, fv.finish = finish, finish_fv
        try:
            return self.draw(d, flash=flash, dim=dim, **kw)
        finally:
            base.finish, fv.finish = real, real_fv

    def cells(self, old):
        out = {}
        names = {}
        for gesture in self.moves.values():
            if (f"windup_{gesture}", "side") not in old and gesture not in OWN:
                names.setdefault(gesture, self.extra.get(gesture, {}))
        for ph in self.phases:
            sfx = "" if ph == 1 else f"_p{ph}"
            kw = {} if self.phases == (1,) else {"ph": ph}
            out.update(acting.moves(self.picture, names, sfx=sfx, still=self.still, **kw))
            acting_states(out, old, self.foot, sfx, self.rags)
            for d in DIRS:
                calm = old.get(("idle" + sfx, d))
                if calm and len(calm) < 8:
                    if not getattr(self, "stone", False):            # a statue does not breathe
                        out[("breathe" + sfx, d)] = acting.breathing(calm, self.foot, 3 if self.foot > 70 else 2)
                if self.gait is not None:
                    out[("stride" + sfx, d)] = [self.picture(d, self.stride(i, n), **step, **kw) for n in [len(self.gait(d))] for i, step in enumerate(self.gait(d))]
        return out

    def stride(self, i, n):
        """The arms swing against the legs, the chest goes ahead of the feet."""
        swing = math.cos(i * math.tau / n)
        return Act((0.35 + 0.35 * swing, -0.62, 0.6), (20, 82 + 7 * swing), (0.15 - 0.6 * swing, -0.85, -0.3), 0.52, lean=4, crouch=1.5 * abs(swing), twist=round(1.4 * swing))


OWN = set()


def acting_states(out, old, foot, sfx="", rags=False):
    have = {(a, d): cells for (a, d), cells in old.items()}
    have.update(out)
    acting.states(have, foot, sfx=sfx, rags=rags)
    for action in ("cracked", "relit"):
        for d in [d for d in DIRS + ("-",) if (action + sfx, d) in have]:
            out[(action + sfx, d)] = have[(action + sfx, d)]


def legs_in_px(high=4, bob=1, sway=1):
    """Six frames: a foot lifted, put down, the weight over it."""
    def gait(_d):
        return [{"legs": (0, high), "bob": 0, "sway": sway}, {"legs": (0, high // 2), "bob": bob}, {"legs": (0, 0), "bob": 0},
                {"legs": (high, 0), "bob": 0, "sway": -sway}, {"legs": (high // 2, 0), "bob": bob}, {"legs": (0, 0), "bob": 0}]
    return gait


def named_legs(d):
    """The Mine's two: legs drawn by name, eight frames."""
    if d == "side":
        seq = [(("fwd", "back"), 0), (("fwd", "back"), 2), (("stand", "up"), 1), (("back", "up"), 0), (("back", "fwd"), 0), (("back", "fwd"), 2), (("up", "stand"), 1), (("up", "back"), 0)]
        return [{"legs": legs, "bob": bob} for legs, bob in seq]
    seq = [(("stand", "up"), 0, 1), (("stand", "up"), 2, 2), (("stand", "stand"), 1, 1), (("stand", "stand"), 0, 0), (("up", "stand"), 0, -1), (("up", "stand"), 2, -2), (("stand", "stand"), 1, -1), (("stand", "stand"), 0, 0)]
    return [{"legs": legs, "bob": bob, "sway": sway} for legs, bob, sway in seq]


def gliding(_d):
    """Under a robe: the hem goes, the shoulders roll."""
    return [{"step": i, "bob": b, "sway": s} for i, (b, s) in enumerate(((0, 0), (1, 1), (1, 2), (0, 0), (1, -1), (1, -2)))]


def around(x, y, side=0, out=0, side_right=None, side_left=None):
    """Shoulders for all three directions: x, y = middle of the shoulders seen from the front."""
    right = {"down": (x + out, y), "up": (x + out, y), "side": side_right or (x + side + out // 2, y)}
    left = {"down": (x - out, y), "up": (x - out, y), "side": side_left or (x + side - out // 2, y)}
    return right, left


# ------------------------------------------------------------------------------ what they hold
def whip(c, x0, y0, x1, y1):
    """A short grip and the chain: it follows the hand, the end always falls."""
    n = max(math.hypot(x1 - x0, y1 - y0), 1.0)
    ux, uy = (x1 - x0) / n, (y1 - y0) / n
    gx, gy = x0 + ux * 7, y0 + uy * 7
    thick(c, x0, y0, round(gx), round(gy), 3, pal.WOOD_DARK, pal.WOOD_MID)
    pts = [(round(gx), round(gy))]
    for k in range(1, 6):
        t = k / 5.0
        pts.append((round(gx + (x1 - gx) * t), round(gy + (y1 - gy) * t + 13 * t * t * (1.0 - 0.75 * abs(uy)))))
    mine.chain(c, [p for p in pts if p[0] > 1 and p[1] > 1], 0, True, every=4)
    x, y = pts[-1]
    c.rect(x - 1, y, 3, 3, pal.METAL)


def crook(c, x0, y0, x1, y1):
    thick(c, x0, y0, x1, y1, 2, pal.WOOD_MID, pal.WOOD_LIGHT)
    forest.bell(c, x1 + (3 if x1 >= x0 else -3), y1, math.atan2(y1 - y0, x1 - x0))


def rolling_pin(c, x0, y0, x1, y1):
    thick(c, x0, y0, x1, y1, 4, pal.WOOD_MID, pal.WOOD_LIGHT)
    c.rect(x1 - 1, y1 - 1, 3, 3, pal.WOOD_DARK)
    c.rect(x0 - 1, y0 - 1, 3, 3, pal.WOOD_DARK)


def reading_pole(c, x0, y0, x1, y1):
    thick(c, x0, y0, x1, y1, 2, pal.WOOD_MID, pal.WOOD_LIGHT)
    c.ellipse(x1, y1, 3, 3, pal.GOLD)
    c.set(x1, y1, pal.WOOD_DARK)


def pick(c, x0, y0, x1, y1):
    thick(c, x0, y0, x1, y1, 2, pal.WOOD_MID, pal.WOOD_LIGHT)
    n = max(math.hypot(x1 - x0, y1 - y0), 1.0)
    ux, uy = (x1 - x0) / n, (y1 - y0) / n
    for s in (-1, 1):
        for k in range(1, 7):
            bend = k * k * 0.06
            x, y = x1 - uy * s * k - ux * bend, y1 + ux * s * k - uy * bend
            c.set(round(x), round(y), pal.STONE_LIGHT if s < 0 else pal.SLATE)
            c.set(round(x - ux), round(y - uy), pal.SLATE)


def hand_torch(c, x0, y0, x1, y1):
    forest.small_torch(c, x0, y0, x1, y1, 1, 0.2, 4)


def spear(c, x0, y0, x1, y1):
    thick(c, x0, y0, x1, y1, 2, pal.WOOD_MID, pal.WOOD_LIGHT)
    n = max(math.hypot(x1 - x0, y1 - y0), 1.0)
    ux, uy = (x1 - x0) / n, (y1 - y0) / n
    for k in range(-2, 7):
        w = (6 - k) // 2 if k >= 0 else 2
        for q in range(-w, w + 1):
            c.set(round(x1 + ux * k - uy * q), round(y1 + uy * k + ux * q), pal.ASH_WHITE if q < 0 else pal.STONE_LIGHT)


def lantern_pole(c, x0, y0, x1, y1):
    thick(c, x0, y0, x1, y1, 2, pal.WOOD_MID, pal.WOOD_LIGHT)
    street.pole_lantern(c, x1, y1, True, 1)


def big_torch(c, x0, y0, x1, y1):
    minis.torch(c, x0, y0, x1, y1, 1, ang=0.2)


def candle(c, x0, y0, x1, y1):
    ruins.candle(c, x1, y1)


# ------------------------------------------------------------------------------ what they throw
def keg(c, _kind, x, y):
    mine.barrel(c, x - 5, y - 14, 1)


def dynamite(c, _kind, x, y):
    for k in range(3):
        c.rect(x - 4 + k * 3, y - 8, 2, 8, pal.EMBER_RED)
        c.rect(x - 4 + k * 3, y - 8, 1, 8, pal.BRICK)
    c.rect(x - 5, y - 5, 10, 1, pal.WOOD_LIGHT)
    mine.spark(c, x, y - 11, 1)


def link(c, _kind, x, y):
    mine.coil(c, x, y - 4, True)


def dead_lamp(c, _kind, x, y):
    forest.dead_lantern(c, x - 1, y - 8)
    c.set(x + 1, y - 4, pal.HOLLOW_GLOW)


def coals(c, _kind, x, y):
    for k in range(7):
        c.rect(x - 4 + (k * 3) % 8, y - 6 + (k * 2) % 5, 2, 2, acting.BURN[k % 3])


def flour(c, _kind, x, y):
    for k in range(9):
        c.ellipse(x + (k * 7 % 11 - 5) * 0.9, y - 3 + (k * 5 % 9 - 4) * 0.8, 2, 1.6, pal.ASH_WHITE if k % 3 else pal.ASH_LIGHT)


def cards(c, _kind, x, y):
    for k in range(5):
        c.rect(x - 6 + k * 3, y - 7 - (k * 5) % 4, 3, 5, pal.ASH_WHITE if k % 2 else pal.CLOTH_BLUE)


def oil_flask(c, _kind, x, y):
    forest.flask(c, x - 1, y - 7)


def rock(c, _kind, x, y):
    c.ellipse(x, y - 3, 4, 3.4, pal.STONE_LIGHT)
    c.ellipse(x + 1, y - 2, 3, 2.4, pal.SLATE)
    c.set(x - 2, y - 5, pal.ASH_WHITE)


# --------------------------------------------------------------------------------- who does what
def nude(f, **fixed):
    return lambda d, **kw: f(d, pose="bare", **fixed, **kw)


def miner_body(who=None):
    """The bare Hollow Miner, or one of the named workers who share his body (their gear on)."""
    def draw(d, flash=False, dim=False):
        if who is None:
            return hm.body(d, arms=None, pick=None, flash=flash, dim=dim)
        compose, tilt = fv.compose, hm.tilt
        fv.compose, hm.tilt = nw.dress(who), nw._mark_tilt
        nw._seen["d"] = d
        try:
            return hm.body(d, arms=None, pick=None, flash=flash, dim=dim)
        finally:
            fv.compose, hm.tilt = compose, tilt
    return draw


def captain_body(d, ph=1, **kw):
    return minis.captain(d, pose="bare", shield=ph == 1, **kw)


def foreman_body(d, ph=1, **kw):
    return mine3.foreman(d, ph, pose="bare", **kw)


def statue_body(d, flash=False, dim=False):
    return ruins.statue(d, pose="bare", flash=flash, live=True)


def foreman_arm(c, x0, y0, x1, y1):
    thick(c, x0, y0, x1, y1, 7, mine3.COAT, mine3.COAT_L)
    mx, my = (x0 + x1) // 2, (y0 + y1) // 2
    c.line(mx - 2, my - 2, mx + 1, my + 1, pal.HOLLOW_GLOW_DEEP)
    c.ellipse(x1, y1, 4, 4, BODY)
    c.rect(x1 - 3, y1 + 2, 7, 2, BODY_D)
    c.line(x1 - 1, y1 - 3, x1 + 1, y1 + 1, pal.HOLLOW_GLOW)


def sleeve(c, x0, y0, x1, y1):
    """The Celebrant's: wide, falling open at the wrist."""
    thick(c, x0, y0, x1, y1, 6, pal.WINE, pal.DANGER)
    c.poly([(x1 - 4, y1 - 2), (x1 + 4, y1 - 2), (x1 + 2, y1 + 9), (x1 - 3, y1 + 7)], pal.WINE)
    c.line(x1 - 3, y1 + 7, x1 + 2, y1 + 9, order.GILT)
    c.rect(x1 - 2, y1 - 3, 5, 4, BODY)


def six_arms(figure, c, d, pose):
    """The Name-Scribe: three pairs doing the same thing one after another, a quill in every hand."""
    move = acting.bend_body(c, d, figure.foot, pose.lean, pose.crouch, pose.twist)
    if isinstance(pose.off, tuple):
        other = pose.off
    else:
        other = (pose.hand[0], pose.hand[1], -pose.hand[2] - (0.5 if pose.off == "grip" else 0.0))
    if pose.trail is not None:
        hand = acting.at(move(figure.right[d]), pose.hand, d, figure.reach)
        acting._smear(c, hand, pose.trail, pose.aim, d, 26, figure.foot)
    for i in range(3):
        fan = (i - 1) * 0.42
        for s, hand in ((1, pose.hand), (-1, other)):
            x, y = (figure.right if s > 0 else figure.left)[d]
            root = move((x, y + i * 4 - 2))
            f, u, r = hand
            spread = 0.28 if abs(r) < 0.3 else 0.0
            x1, y1 = acting.at(root, (f * (1.15 - abs(fan) * 0.3), u * (1.0 - i * 0.18) - fan * 0.75, r + s * (0.25 + spread + (0.3 if i == 1 else 0.0))), d, figure.reach)
            x1, y1 = min(max(round(x1), 4), c.w - 6), min(max(round(y1), 9), figure.foot - 2)
            col = pal.SHADOW_PURPLE if s > 0 else pal.CLOTH_BLUE
            mx, my = round((root[0] + x1) / 2 + s * 3), round((root[1] + y1) / 2 + 2)
            thick(c, round(root[0]), round(root[1]), mx, my, 4, col, pal.HOLLOW_MID)
            thick(c, mx, my, x1, y1, 3, col, pal.HOLLOW_MID)
            c.rect(x1 - 1, y1 - 1, 4, 4, BODY)
            minis.quill(c, x1 + (1 if x1 >= mx else -1), y1, 1 if x1 >= mx else -1, wet=pose.prop == "ready")


def pen(c, x0, y0, x1, y1):
    thick(c, x0, y0, x1, y1, 2, pal.ASH_LIGHT, pal.ASH_WHITE)
    c.set(x1, y1, pal.ASH_BLACK)


def axe(c, x0, y0, x1, y1):
    thick(c, x0, y0, x1, y1, 2, pal.WOOD_MID, pal.WOOD_LIGHT)
    n = max(math.hypot(x1 - x0, y1 - y0), 1.0)
    ux, uy = (x1 - x0) / n, (y1 - y0) / n
    for k in range(0, 6):
        for q in range(0, 6 - abs(k - 2)):
            c.set(round(x1 - ux * k + uy * q), round(y1 - uy * k - ux * q), pal.STONE_LIGHT if q < 4 - abs(k - 2) else pal.ASH_WHITE)


def bell_in_hand(c, _kind, x, y):
    street.hand_bell(c, x, y - 7, 2)


def lit_candle(c, _kind, x, y):
    ruins.candle(c, x, y - 7)


R, L = around(32, 23, side=0, out=11)
R2, L2 = around(32, 22, side=0, out=17)
FIGURES = {
    "chain_overseer": Figure("MB-01", nude(mine.overseer), 61, R, L, limb(4, mine.COAT, mine.COAT_L, BODY, 4), whip, 42, 14, prop=link, gait=named_legs, moves={
        "lash": "high", "fake_lash": "high", "two_beat": "cross", "late_beat": "slam", "ring": "spin", "hook": "throw", "elbow": "ram",
        "bind": "lob", "prop": "plant", "yank": "low", "step_back": "step", "drag_chains": "charge", "whirl_out": "sweep", "whirl_in": "sweep",
        "whirl_last": "sweep", "shift_call": "call"}),
    "hollow_demolisher": Figure("MB-02", nude(mine.demolisher), 61, R2, L2, limb(7, BODY_D, BODY, BODY, 8), None, 0, 15, scale=0.8, prop=dynamite, extra={"lob": {"prop": keg}}, gait=named_legs, moves={
        "hammer": "high", "kick_keg": "ram", "dynamite": "throw", "set_keg": "lob", "light_chain": "point", "fake_light": "point",
        "bury_mine": "ground", "blow_wall": "charge", "cave_in": "slam", "last_fuse": "call", "hop_back": "step"}),
    "lamp_snuffer": Figure("MB-10", nude(forest.snuffer), 61, *around(32, 25, side=3, out=6), limb(3, pal.SLATE, pal.ASH, BODY), crook, 46, 14, prop=dead_lamp, gait=legs_in_px(5), moves={
        "sweep": "sweep", "thrust": "thrust", "fake_thrust": "thrust", "crook": "low", "sweep_in": "cross", "snuff": "plant", "oil_lantern": "throw",
        "dark_step": "step", "smother": "slam", "blackout": "call", "long_night": "breath"}),
    "baker_dorrin": Figure("MB-13", nude(street.dorrin), 61, *around(30, 31, side=3, out=11), limb(5, pal.ASH_LIGHT, pal.ASH_WHITE, BODY, 5),
                           lambda c, *a: street.peel(c, *a, True, 0), 42, 14, prop=coals, gait=legs_in_px(5), moves={
        "peel_round": "sweep", "oven_night": "spin", "peel_down": "high", "fake_down": "high", "coals": "throw", "oven_breath": "breath",
        "tray_run": "charge", "hand_in_hand": "call"}),
    "baker_maeve": Figure("MB-13", nude(street.maeve), 61, *around(32, 34, side=3, out=6), limb(3, pal.SLATE, pal.ASH, BODY), rolling_pin, 20, 12,
                          scale=0.8, prop=flour, gait=legs_in_px(3, 2), moves={
        "flour": "throw", "dough": "lob", "pin": "sweep", "fake_pin": "sweep", "pin_back": "cross", "slip": "step"}),
    "blind_librarian": Figure("MB-14", nude(street.librarian), 77, *around(38, 30, side=4, out=9), limb(3, pal.CLOTH_BLUE, pal.HOLLOW_MID, BODY, 4),
                              reading_pole, 56, 18, scale=1.2, prop=cards, moves={
        "stave_round": "sweep", "blind_round": "spin", "stave_thrust": "thrust", "fake_thrust": "thrust", "cards": "throw", "shelves": "slam",
        "rush": "charge", "rush_again": "charge", "rush_last": "charge", "rush_storm": "charge", "to_bell": "point", "tap": "plant", "hush": "lips",
        "call_names": "call"}),
    "guard_captain": Figure("MB-07", captain_body, 77, *around(40, 38, side=-2, out=14, side_right=(37, 38), side_left=(46, 39)),
                            limb(5, pal.STONE_COLD, pal.STONE_LIGHT, BODY, 6), spear, 56, 17, scale=1.2, phases=(1, 2), gait=legs_in_px(6, 2), moves={
        "thrust": "thrust", "fake_thrust": "thrust", "thrust_again": "low", "long_thrust": "charge", "bash": "ram", "shove": "guard", "stamp": "plant",
        "answer": "cross", "throw_gate": "throw", "whirl": "spin", "flurry_1": "sweep", "flurry_2": "cross", "flurry_3": "high", "call": "call"}),
    "name_scribe": Figure("MB-08", nude(minis.name_scribe), 77, *around(40, 38, out=6), limb(3, pal.SHADOW_PURPLE, pal.HOLLOW_MID, BODY, 4), None, 0, 20,
                          many=six_arms, moves={
        "quills": "throw", "letters": "call", "strike_name": "slam", "step_away": "step", "ink_pick": "high", "ink_pick_down": "low", "ink_knives": "guard",
        "ink_cut": "cross", "ink_cut_again": "sweep", "ink_slam": "slam", "ink_spin": "spin", "ink_spin_again": "spin", "ink_step": "charge",
        "ink_burst": "breath", "ink_embers": "lob", "split": "plant"}),
    "torchbearer": Figure("MB-09", nude(minis.torchbearer), 77, *around(40, 43, side=5, out=14), limb(7, pal.METAL, pal.ASH_WHITE, BODY, 7), big_torch,
                          58, 18, scale=1.1, prop=coals, gait=legs_in_px(5), moves={
        "round": "sweep", "fake_round": "sweep", "both_ends": "spin", "both_ends_back": "cross", "down": "high", "march": "charge", "embers": "throw",
        "snatch": "point"}),
    "hollow_foreman": Figure("BOSS-01", foreman_body, 93, *around(48, 51, out=15, side_right=(54, 51), side_left=(45, 51)),
                             foreman_arm, mine3.shovel, 52, 21, scale=1.4, phases=(1, 2, 3), prop=coals, moves={
        "staff": "high", "late_staff": "slam", "shovel": "sweep", "night_shift": "spin", "back_sweep": "cross", "last_staff": "low", "coal_fan": "lob",
        "breath": "breath", "charge": "charge", "fake_charge": "charge", "three_lumps": "throw", "cart": "point", "order_dig": "plant",
        "order_shield": "guard", "order_ring": "call", "bell": "ground", "fake_bell": "ground", "load": "lips"}),
    "hollow_celebrant": Figure("BOSS-03", nude(order.celebrant), 93, *around(48, 49, out=14, side_right=(53, 49), side_left=(45, 49)),
                               sleeve, lambda c, *a: order.staff(c, *a, False, 0, 0), 58, 21, scale=1.3, prop=coals, moves={
        "sweep": "sweep", "sweep_back": "cross", "litany": "point", "litany_two": "call", "smash": "high", "fake_smash": "high", "whirl": "spin",
        "step": "step", "letters": "throw", "blessing": "plant", "drink": "lips", "wave": "slam", "ring_of_names": "breath"}),
    "hollow_burner": Figure("ASSET-160", nude(forest.burner), 45, *around(24, 25, side=3, out=7), limb(3, BODY, pal.HOLLOW_LIGHT, pal.STONE_COLD), hand_torch,
                            15, 10, scale=0.75, prop=oil_flask, gait=legs_in_px(4, 1), moves={
        "sweep": "sweep", "flask": "throw", "brand": "high", "fire_run": "charge", "shove": "ram"}),
    "hollow_watchman": Figure("ASSET-175", nude(street.watchman), 45, *around(24, 22, side=2, out=7), limb(3, pal.STONE_COLD, pal.STONE_LIGHT, BODY),
                              lantern_pole, 34, 11, scale=0.75, prop=bell_in_hand, gait=legs_in_px(4, 1), moves={
        "knock": "high", "sweep": "sweep", "beam": "point", "bell": "throw"}),
    "shield_guard": Figure("ENM-13", nude(ruins.guard), 45, *around(24, 23, out=7, side_right=(22, 23), side_left=(27, 23)), limb(3, pal.STONE_COLD, pal.STONE_LIGHT, BODY, 4),
                           spear, 34, 11, scale=0.75, gait=legs_in_px(4, 1), moves={
        "thrust": "thrust", "thrust_again": "low", "bash": "guard", "run": "charge", "stamp": "plant"}),
    "hollow_keeper": Figure("ENM-16", nude(order.keeper), 45, *around(24, 29, side=1, out=6), limb(4, pal.WINE, pal.DANGER, BODY), spear, 32, 11,
                            scale=0.75, prop=coals, gait=gliding, moves={
        "fire_line": "high", "coals": "throw", "embrace": "call", "bellows": "breath"}),
    "hollow_townsfolk": Figure("ENM-12", nude(ruins.townsfolk), 45, *around(24, 28, side=1, out=6), limb(4, pal.ASH, pal.ASH_LIGHT, BODY), candle, 5, 11,
                               scale=0.75, prop=lit_candle, gait=gliding, moves={
        "candle": "high", "shoulder": "ram", "throw": "throw", "hold": "call"}),
    "lesser_scribe": Figure("ENM-15", nude(ruins.scribe), 45, *around(24, 28, side=1, out=6), limb(3, pal.CLOTH_BLUE, pal.HOLLOW_MID, BODY),
                            pen, 11, 11, scale=0.7, prop=cards, gait=gliding, moves={
        "letter": "point", "ink": "throw", "strike_out": "cross", "ward": "guard"}),
    "hollow_thrower": Figure("ASSET-140", nude(base.thrower), 45, *around(24, 28, out=7, side_right=(25, 29), side_left=(22, 29)), limb(3, BODY, pal.HOLLOW_LIGHT, BODY_D), None, 0, 12,
                             scale=0.75, prop=rock, moves={
        "throw": "throw", "fan": "lob", "lob": "call", "smash": "slam"}, rags=True),
    "watching_statue": Figure("ENM-14", statue_body, 45, *around(24, 20, side=1, out=6), limb(3, ruins.STONE_M, ruins.STONE, ruins.STONE, 4), None, 0, 12,
                              scale=0.5, moves={"slam": "slam", "step": "ram", "turn": "spin", "leap": "charge"}),
}
MINER = {"chop": "high", "late_chop": "slam", "sweep": "sweep", "thrust": "thrust", "shove": "ram"}
for _who in (None, "harl", "wenna", "tam", "ilse", "corr", "runa", "osk"):
    _stones = _who == "wenna"                              # she throws, the others dig
    FIGURES["worker_" + _who if _who else "hollow_miner"] = Figure(
        "ASSET-010", miner_body(_who), 45, *around(24, 24, out=6, side_right=(28, 25), side_left=(24, 25)), limb(3, BODY, pal.HOLLOW_LIGHT, BODY_D),
        None if _stones else axe if _who in ("runa", "osk") else pick, 25, 11, scale=0.75, prop=rock if _stones else None,
        moves=FIGURES["hollow_thrower"].moves if _stones else MINER, rags=True)
for _who, _like in (("edda", "hollow_townsfolk"), ("joss", "hollow_watchman"), ("pell", "lesser_scribe"), ("anselm", "hollow_keeper")):
    _of = FIGURES[_like]
    FIGURES["worker_" + _who] = Figure("ASSET-178", nude(getattr(named, _who)), 45, _of.right, _of.left, _of.arm, _of.weapon, _of.length, _of.reach, _of.scale,
                                       _of.prop, _of.moves, _of.extra, gait=_of.gait)


# ------------------------------------------------------------------------------------- beasts
class Beast:
    """Nothing in its hands: the whole body is the gesture. Starts from pictures the beast already
    has and bends them. `poses`: name -> (wind-up, blow), each a dict:
        of = (action, frame) to start from; turn = degrees nose-down (side view, round `pivot`);
        lean = px the top goes forward; tall / wide = stretch; up = px off the floor; push = px forward;
        fx = "dust" | "mouth" | "sparks" | "gather" | "ring" (small marks of the palette)."""

    def __init__(self, foot, poses, moves, pivot=0.32, spark=(pal.HOLLOW_GLOW, pal.HOLLOW_GLOW_DEEP), mouth=(0.92, 0.45), flies=False):
        self.foot, self.poses, self.moves, self.pivot, self.spark, self.mouth = foot, poses, moves, pivot, spark, mouth
        self.flies = flies

    def cells(self, old):
        out = {}
        dirs = DIRS if ("idle", "down") in old else ("-",)
        for ph in [ph for ph in (1, 2, 3) if ph == 1 or (f"idle_p{ph}", dirs[0]) in old]:
            sfx = "" if ph == 1 else f"_p{ph}"
            for name, (ready, blow) in self.poses.items():
                for d in dirs:
                    out[(f"windup_{name}{sfx}", d)] = [self.bend(old, d, sfx, ready, 0.5), self.bend(old, d, sfx, ready, 1.0),
                                                       self.bend(old, d, sfx, ready, 1.0, 1, True), self.bend(old, d, sfx, ready, 1.0, 2, True)]
                    out[(f"attack_{name}{sfx}", d)] = [self.bend(old, d, sfx, blow, 1.0, 0, True), self.bend(old, d, sfx, blow, 1.0, 1), self.bend(old, d, sfx, blow, 0.8, 2)]
            for d in dirs:
                tired = {"of": ("idle", 0), "turn": 7, "lean": 2, "tall": 0.93}
                out[("recover" + sfx, d)] = [self.bend(old, d, sfx, tired, 0.6), self.bend(old, d, sfx, tired, 1.0), self.bend(old, d, sfx, {**tired, "tall": 0.9}, 1.0)]
                hit = {"of": ("hurt", 0), "lean": -9, "turn": -7, "push": -4}
                out[("reel" + sfx, d)] = [self.bend(old, d, sfx, hit, 1.0, 0, True), self.bend(old, d, sfx, hit, 0.7), self.bend(old, d, sfx, hit, 0.3)]
                if len(old[("idle", d)]) < 8 and not self.flies:
                    out[("breathe" + sfx, d)] = acting.breathing(old.get(("idle" + sfx, d)) or old[("idle", d)], self.foot, 3 if self.foot > 70 else 2)
            acting_states(out, old, self.foot, sfx)
        return out

    def bend(self, old, d, sfx, how, t, beat=0, flash=False):
        action, frame = how["of"]
        frames = old.get((action + sfx, d)) or old.get((action, d)) or old.get((action + sfx, "-")) or old[(action, "-")]
        c = frames[min(frame, len(frames) - 1)].copy()
        shade = [(x, y) for y in range(c.h) for x in range(c.w) if c.px[y][x] == pal.SHADOW]
        floor = round(sum(y for _, y in shade) / len(shade)) - 1 if shade else self.foot
        c.recolor({pal.SHADOW: None})
        box = acting._box(c)
        w, h = box[2] - box[0], box[3] - box[1]
        turn, lean = how.get("turn", 0) * t, how.get("lean", 0) * t
        tall, wide = 1 + (how.get("tall", 1) - 1) * t, 1 + (how.get("wide", 1) - 1) * t
        up, push = how.get("up", 0) * t, how.get("push", 0) * t
        if beat == 1:
            push -= 1
        if d in ("side", "-"):
            cx, cy = box[0] + w * (self.pivot if turn <= 0 else 1 - self.pivot), min(box[3], self.foot)
        else:                                                    # from the front a turn is a change of height
            cx, cy = (box[0] + box[2]) / 2.0, min(box[3], self.foot)
            tall *= 1 - turn * (0.008 if d == "down" else 0.005)
            wide *= 1 + abs(turn) * 0.002
            turn, lean, push = 0, lean * 0.55, 0
            up += how.get("push", 0) * t * (-0.35 if d == "down" else 0.35)
        if self.flies:
            cy = (box[1] + box[3]) / 2.0
        c = self.warp(c, cx, cy, turn, lean, tall, wide, up, push)
        if flash:
            c.recolor(base.CRACK_HOT)
        if how.get("fx"):
            self.marks(c, how["fx"], d, beat, (box[0] + push, box[1], box[2] + push, box[3]), floor)
        if shade:
            xs = [x for x, _ in shade]
            c.shadow((min(xs) + max(xs)) // 2, floor + 1, max((max(xs) - min(xs)) // 2, 3), 1)
        return c

    def warp(self, c, cx, cy, turn, lean, tall, wide, up, push):
        out = c.__class__(c.w, c.h)
        a = math.radians(turn)
        cos, sin = math.cos(a), math.sin(a)
        for y in range(c.h):
            for x in range(c.w):
                votes = {}
                for ox, oy, weight in ((0.5, 0.5, 2), (0.25, 0.25, 1), (0.75, 0.25, 1), (0.25, 0.75, 1), (0.75, 0.75, 1)):
                    dx, dy = x + ox - cx - push, y + oy - cy - 0.5 + up
                    dx -= lean * max(-dy, 0) / max(cy - 8, 1)
                    sx, sy = (dx * cos + dy * sin) / wide, (-dx * sin + dy * cos) / tall
                    v = c.get(int(math.floor(sx + cx)), int(math.floor(sy + cy + 0.5)))
                    votes[v] = votes.get(v, 0) + weight
                out.px[y][x] = max(votes.items(), key=lambda item: item[1])[0]
        return out

    def marks(self, c, kind, d, beat, box, floor):
        hot, warm = self.spark
        w, h = box[2] - box[0], box[3] - box[1]
        mx = box[0] + w * (self.mouth[0] if d in ("side", "-") else 0.5)
        my = box[1] + h * self.mouth[1]
        for k in range(8):
            j = (k * 37 + beat * 19) % 10
            if kind == "dust":
                x = box[0] + w * (0.05 + 0.13 * k) - (j if d in ("side", "-") else 0)
                y = floor - (k * 5 + beat * 2) % 7
                col = pal.ASH_LIGHT if k % 2 else pal.ASH
            elif kind == "mouth":
                r = 2 + k * 0.8 + beat
                x, y, col = mx + (r if d in ("side", "-") else (k % 3 - 1) * 2), my + ((k * 3) % 5 - 2) + (r if d == "down" else 0), hot if k % 2 else warm
            elif kind == "ring":
                a = k * math.tau / 8 + beat * 0.3
                x, y, col = (box[0] + box[2]) / 2 + math.cos(a) * (w * 0.62), floor - 2 + math.sin(a) * 5, hot if k % 2 else warm
            elif kind == "gather":
                a = k * math.tau / 8 + beat * 0.4
                r = 0.75 - beat * 0.14
                x, y, col = (box[0] + box[2]) / 2 + math.cos(a) * w * r, (box[1] + box[3]) / 2 + math.sin(a) * h * r, hot if k % 2 else warm
            else:                                                # sparks thrown up
                x, y, col = box[0] + w * (0.1 + 0.115 * k), box[1] - 1 - j * 0.7, hot if k % 2 else warm
            size = 2 if c.w >= 64 and k % 2 else 1
            x, y = int(round(x)), int(round(y))
            for q in range(size):
                for z in range(size):
                    if c.get(x + q, y + z) is None or kind in ("mouth",):
                        c.set(x + q, y + z, col)


FIRE = (pal.FIRE_YELLOW, pal.FIRE_ORANGE)
ROOTS = {
    "arms": ({"of": ("windup", 2), "tall": 1.04}, {"of": ("attack", 0), "tall": 0.92, "fx": "dust"}),
    "stamp": ({"of": ("attack", 2), "lean": 6, "tall": 0.9, "fx": "dust"}, {"of": ("attack", 0), "lean": 8, "tall": 0.86, "fx": "dust"}),
    "whip": ({"of": ("windup", 2), "lean": -13}, {"of": ("attack", 0), "lean": 13}),
    "cage": ({"of": ("windup", 0), "wide": 0.74, "tall": 1.08, "fx": "ring"}, {"of": ("attack", 2), "wide": 0.82, "fx": "ring"}),
    "spit": ({"of": ("idle", 0), "lean": -9, "tall": 1.08, "fx": "mouth"}, {"of": ("idle", 0), "lean": 9, "tall": 0.94, "fx": "mouth"}),
}
WOLF = {
    "crouch": ({"of": ("windup", 2), "push": -3}, {"of": ("attack", 0)}),
    "jaws": ({"of": ("idle", 0), "turn": -9, "push": -2, "tall": 0.95}, {"of": ("attack", 2), "turn": 8, "tall": 0.9}),
    "circle": ({"of": ("walk", 2), "turn": 5, "tall": 0.8, "wide": 1.06, "fx": "dust"}, {"of": ("attack", 0), "turn": 4, "tall": 0.85, "fx": "dust"}),
    "rear": ({"of": ("idle", 0), "turn": -30}, {"of": ("attack", 0), "turn": 12}),
    "howl": ({"of": ("howl", 3), "tall": 1.02}, {"of": ("howl", 3), "fx": "sparks"}),
}
WISP = {
    "swell": ({"of": ("windup", 2)}, {"of": ("attack", 0)}),
    "dart": ({"of": ("idle", 0), "turn": -24, "push": -4, "wide": 0.85, "tall": 1.12}, {"of": ("idle", 0), "turn": 34, "push": 4, "wide": 0.8, "tall": 1.1}),
    "spit": ({"of": ("windup", 1), "lean": -7, "tall": 1.06, "fx": "gather"}, {"of": ("idle", 0), "lean": 7, "fx": "mouth"}),
    "blink": ({"of": ("idle", 0), "wide": 0.45, "tall": 1.15, "fx": "sparks"}, {"of": ("attack", 2)}),
}
FIGURES.update({
    "ash_wolf": Beast(45, {**{k: WOLF[k] for k in ("crouch", "jaws", "circle")}, "low": ({"of": ("stunned", 0), "push": -2, "fx": "dust"}, {"of": ("windup", 2), "push": 5, "fx": "mouth"}),
                           "howl": ({"of": ("idle", 0), "turn": -24, "tall": 1.08, "fx": "sparks"}, {"of": ("idle", 0), "turn": -20, "fx": "sparks"})},
                      {"pounce": "crouch", "snap": "jaws", "snap_again": "jaws", "side_run": "circle", "heel_bite": "low", "howl": "howl"}),
    "ash_alpha": Beast(77, {**WOLF, "kick": ({"of": ("idle", 0), "turn": 20, "fx": "dust"}, {"of": ("idle", 0), "turn": -10, "fx": "dust"})},
                       {"jaws": "jaws", "jaws_again": "jaws", "side_run": "circle", "leap": "crouch", "fake_pounce": "crouch", "ash_kick": "kick", "throat_bite": "rear",
                        "ring_howl": "howl", "hunt": "howl"}, spark=FIRE),
    "hollow_root": Beast(45, ROOTS, {"burst": "arms", "root_line": "stamp", "whip": "whip", "cage": "cage", "spit_sap": "spit"}, mouth=(0.6, 0.62)),
    "elder_root": Beast(77, {**ROOTS,
                             "sway": ({"of": ("windup", 2), "lean": 11, "tall": 1.02}, {"of": ("attack", 0), "lean": -8, "fx": "dust"}),
                             "wall": ({"of": ("attack", 0), "wide": 1.1, "tall": 0.84, "fx": "ring"}, {"of": ("windup", 2), "tall": 1.06, "fx": "dust"}),
                             "grab": ({"of": ("idle", 0), "lean": -8, "wide": 0.86}, {"of": ("attack", 0), "lean": 14, "tall": 0.88}),
                             "board": ({"of": ("windup", 2), "tall": 1.0, "wide": 0.9, "fx": "gather"}, {"of": ("attack", 0), "tall": 0.84, "fx": "ring"}),
                             "squeeze": ({"of": ("idle", 0), "wide": 0.7, "tall": 1.04, "fx": "gather"}, {"of": ("attack", 0), "wide": 1.05, "fx": "ring"})},
                        {"burst": "arms", "fake_creak": "arms", "root_line": "stamp", "chase_line": "sway", "whip": "whip", "cage": "cage", "wall": "wall", "spit_sap": "spit",
                         "grab": "grab", "chessboard": "board", "squeeze": "squeeze"}, mouth=(0.6, 0.72)),
    "ash_wisp": Beast(40, WISP, {"burst": "swell", "dart": "dart", "spit": "spit", "blink": "blink"}, mouth=(0.6, 0.7), pivot=0.5, flies=True),
    "grey_ember": Beast(40, {**{k: WISP[k] for k in ("swell", "dart")}, "gulp": ({"of": ("idle", 0), "turn": -16, "tall": 1.25, "wide": 0.72, "fx": "gather"}, {"of": ("idle", 0), "turn": 10, "tall": 0.82, "wide": 1.2, "fx": "gather"})},
                        {"dart": "dart", "puff": "swell", "drink": "gulp"}, mouth=(0.6, 0.7), pivot=0.5, flies=True),
    "mother_wisp": Beast(77, {
        "swell": ({"of": ("windup", 2), "wide": 1.16, "tall": 1.02}, {"of": ("attack", 0), "wide": 1.1}),
        "volley": ({"of": ("windup", 1), "lean": -8, "fx": "gather"}, {"of": ("attack", 0), "lean": 5}),
        "spiral": ({"of": ("idle", 0), "lean": 9, "wide": 0.9, "fx": "ring"}, {"of": ("attack", 1), "lean": -7, "fx": "ring"}),
        "dart": ({"of": ("idle", 0), "turn": -20, "push": -5, "wide": 0.86}, {"of": ("attack", 1), "turn": 26, "push": 5, "wide": 0.9}),
        "orbit": ({"of": ("windup", 2), "tall": 0.84, "wide": 1.06, "fx": "ring"}, {"of": ("attack", 2), "fx": "ring"}),
        "call": ({"of": ("attack", 1), "tall": 1.06, "up": 5, "fx": "sparks"}, {"of": ("attack", 0), "up": 3, "fx": "sparks"}),
        "drain": ({"of": ("idle", 0), "turn": 8, "lean": 9, "tall": 0.9, "fx": "gather"}, {"of": ("windup", 2), "tall": 0.95, "fx": "gather"}),
        "blink": ({"of": ("idle", 0), "wide": 0.45, "tall": 1.05, "fx": "sparks"}, {"of": ("stunned", 1), "wide": 0.6, "fx": "sparks"})},
        {"volley": "volley", "spiral": "spiral", "dart": "dart", "orbit": "orbit", "call": "call", "drain": "drain", "swell": "swell", "fake_swell": "swell", "blink": "blink",
         "come_apart": "blink", "storm": "call"}, pivot=0.5, flies=True),
    "brood_mother": Beast(77, {
        "rear": ({"of": ("windup", 0), "turn": -17}, {"of": ("attack", 0), "turn": 4, "fx": "dust"}),
        "spit": ({"of": ("windup", 2), "turn": -9, "push": -3, "fx": "mouth"}, {"of": ("attack", 0), "push": 3, "fx": "mouth"}),
        "charge": ({"of": ("windup", 2), "turn": 7, "push": -5, "tall": 0.9, "fx": "dust"}, {"of": ("walk", 1), "turn": 4, "push": 3, "fx": "dust"}),
        "sweep": ({"of": ("windup", 0), "lean": -12, "wide": 0.95}, {"of": ("attack", 0), "lean": 11, "fx": "dust"}),
        "drop": ({"of": ("idle", 0), "tall": 0.74, "wide": 1.03, "fx": "ring"}, {"of": ("attack", 0), "tall": 0.85, "fx": "dust"})},
        {"drop": "drop", "spit_fan": "spit", "charge": "charge", "sweep": "sweep", "fake_stamp": "rear"}, pivot=0.4, spark=FIRE, mouth=(0.96, 0.7)),
    "ash_antler": Beast(93, {
        "low": ({"of": ("windup", 2)}, {"of": ("attack", 0)}),
        "back": ({"of": ("windup", 2), "lean": -14, "turn": -7}, {"of": ("attack", 1), "lean": 5}),
        "charge": ({"of": ("charge", 0), "turn": 9, "push": -8, "fx": "dust"}, {"of": ("charge", 1), "push": 2, "fx": "dust"}),
        "rear": ({"of": ("roar", 2), "turn": -10}, {"of": ("windup", 0), "turn": 6, "fx": "dust"}),
        "toss": ({"of": ("windup", 1), "turn": 15, "tall": 0.94}, {"of": ("roar", 2), "turn": -6}),
        "kick": ({"of": ("idle", 0), "turn": 14, "tall": 0.92, "fx": "dust"}, {"of": ("windup", 0), "turn": 17, "fx": "dust"}),
        "embers": ({"of": ("idle", 0), "tall": 0.9, "turn": -8, "fx": "sparks"}, {"of": ("windup", 2), "fx": "sparks"}),
        "roar": ({"of": ("roar", 2)}, {"of": ("roar", 2), "tall": 0.96}),
        "trees": ({"of": ("roar", 1), "tall": 0.88, "wide": 1.05, "fx": "ring"}, {"of": ("roar", 2), "tall": 0.9, "fx": "ring"}),
        "blaze": ({"of": ("idle", 0), "tall": 0.84, "fx": "gather"}, {"of": ("roar", 2), "tall": 0.92, "fx": "sparks"})},
        {"sweep": "low", "two_sweeps": "low", "sweep_back": "back", "charge": "charge", "charge_on": "charge", "charge_two": "charge", "charge_three": "charge", "fake_charge": "charge",
         "stomp": "rear", "toss": "toss", "back_kick": "kick", "embers": "embers", "roar": "roar", "call": "roar", "falling_trees": "trees", "burning_ring": "blaze", "ember_rain": "blaze"},
        spark=FIRE),
    "coal_beetle": Beast(45, {
        "charge": ({"of": ("windup", 2), "turn": 12, "push": -3, "fx": "dust"}, {"of": ("walk", 1), "push": 2, "fx": "dust"}),
        "rear": ({"of": ("windup", 2), "turn": -34}, {"of": ("attack", 0), "turn": 6, "fx": "dust"}),
        "spit": ({"of": ("windup", 2), "turn": -13, "tall": 1.15, "fx": "mouth"}, {"of": ("attack", 0), "push": 2, "fx": "mouth"}),
        "curl": ({"of": ("idle", 0), "wide": 0.72, "tall": 1.22}, {"of": ("idle", 0), "wide": 0.76, "tall": 1.12, "fx": "sparks"})},
        {"charge": "charge", "stamp": "rear", "spit": "spit", "curl": "curl"}, spark=FIRE, mouth=(1.0, 0.6)),
    "ash_bat": Beast(40, {
        "dive": ({"of": ("windup", 2), "up": 6, "turn": 18, "wide": 0.86}, {"of": ("attack", 0), "turn": 24, "wide": 0.8}),
        "loop": ({"of": ("windup", 2), "turn": -30, "up": 2}, {"of": ("attack", 0), "turn": -22}),
        "shriek": ({"of": ("walk", 0), "wide": 1.12, "tall": 1.3, "fx": "mouth"}, {"of": ("walk", 0), "wide": 1.1, "tall": 1.15, "fx": "mouth"}),
        "pincer": ({"of": ("windup", 2), "wide": 0.55, "tall": 1.2}, {"of": ("attack", 0), "wide": 1.1})},
        {"dive": "dive", "loop": "loop", "shriek": "shriek", "pincer": "pincer"}, pivot=0.5, spark=FIRE, mouth=(0.6, 0.8), flies=True),
    "drift_lantern": Beast(45, {
        "tip": ({"of": ("windup", 0), "turn": -20}, {"of": ("attack", 0), "turn": 26, "fx": "mouth"}),
        "dive": ({"of": ("idle", 0), "up": 3, "tall": 0.88, "turn": 12}, {"of": ("attack", 0), "turn": 18, "push": 3}),
        "sparks": ({"of": ("windup", 3), "wide": 1.16, "tall": 0.95, "fx": "gather"}, {"of": ("attack", 0), "wide": 1.1, "fx": "sparks"}),
        "thin": ({"of": ("hurt", 1), "wide": 0.68}, {"of": ("hurt", 1), "wide": 0.8, "fx": "sparks"})},
        {"oil": "tip", "dive": "dive", "sparks": "sparks", "flicker": "thin"}, pivot=0.5, spark=FIRE, mouth=(0.6, 0.6), flies=True),
})
FIGURES["watching_statue"].stone = True
for _who in ("courier", "hunter", "miner", "traveler"):
    FIGURES["ash_guest_" + _who] = Beast(45, {
        "hold": ({"of": ("windup", 0), "lean": 9, "tall": 0.95}, {"of": ("attack", 0), "lean": 11, "tall": 0.92}),
        "question": ({"of": ("windup", 0), "lean": -6, "tall": 1.05, "fx": "sparks"}, {"of": ("attack", 0), "lean": 3, "fx": "sparks"})},
        {"hold": "hold", "question": "question"})


def main():
    only = [a for a in sys.argv[1:] if not a.startswith("--")]
    if "--sheet" in sys.argv:
        only.remove(sys.argv[sys.argv.index("--sheet") + 1])
    for name, figure in FIGURES.items():
        if only and name not in only:
            continue
        path = os.path.join(SRC, f"enm_{name}_v2.pxl")
        with open(path, encoding="utf-8") as f:
            header = f.readline()[2:].strip()
        pxl = PxlFile.load(path)
        old, kept = {}, []
        for cell, canvas in pxl.cells:
            action, d, _frame = cell.split()
            if made_here(action):
                continue
            kept.append((cell, canvas))
            old.setdefault((action, d), []).append(canvas)
        cells = figure.cells(old)
        pxl.cells = kept
        for (action, d), frames in cells.items():
            for i, c in enumerate(frames):
                pxl.add(f"{action} {d} {i}", c)
        pxl.moves = figure.moves
        pxl.save(path, header)
        print(f"{name}: {len(set(figure.moves.values()))} gestures for {len(figure.moves)} moves")
        if "--sheet" in sys.argv:
            sheet(cells, sys.argv[sys.argv.index("--sheet") + 1])


MADE = ("windup_", "attack_", "recover", "cracked", "relit", "reel", "breathe", "stride")


def made_here(action):
    """Cells this script owns (the plain "windup", "attack" and their phase looks are the figure's)."""
    return action.startswith(MADE) and not re.fullmatch(r"(windup|attack)_p\d", action)


def sheet(cells, path):
    """Every gesture once: the held wind-up and the blow, side and front (for the eye only)."""
    from PIL import Image, ImageDraw
    names = [n for n in dict.fromkeys(a for a, _ in cells) if not re.search(r"_p\d$", n)]
    first = next(iter(cells.values()))[0]
    k, w, h, cols = 2, first.w, first.h, 8 if first.w < 80 else 6
    tiles = [(n, d) for n in names for d in ("side", "down", "-") if (n, d) in cells]
    out = Image.new("RGB", (cols * w * k, ((len(tiles) + cols - 1) // cols) * (h * k + 12)), (62, 66, 80))
    draw = ImageDraw.Draw(out)
    for i, (n, d) in enumerate(tiles):
        frames = cells[(n, d)]
        c = frames[1 if n.startswith(("attack", "stride")) else 0 if n.startswith("reel") else -2 if n.startswith("relit") else -1]
        x0, y0 = (i % cols) * w * k, (i // cols) * (h * k + 12)
        draw.text((x0 + 2, y0), f"{n} {d}", fill="white")
        for y in range(h):
            for x in range(w):
                v = c.px[y][x]
                if v is not None:
                    draw.rectangle([x0 + x * k, y0 + 12 + y * k, x0 + x * k + k - 1, y0 + 12 + y * k + k - 1], fill=pal.rgba(v)[:3] if v != pal.SHADOW else (40, 42, 52))
    out.save(path)


if __name__ == "__main__":
    main()
