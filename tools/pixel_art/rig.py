"""D7 (2026-12-31): a small pixel rig for bodies that need many poses (Maren).

The head and torso stay the hand-drawn grids; arms and legs are two bones (IK) painted as thick
pixel limbs; scarf, ponytail and lantern are chains that follow the body with a delay, so cloth and
hair move by themselves in every animation. Weapons are separate pictures turned to 32 directions
(turned()), held in the hand by the game (HeldWeapon). Palette indices only, like canvas.py.
"""
import math

from canvas import Canvas


def lerp(a, b, t):
    return a + (b - a) * t


def ease(t):
    return t * t * (3.0 - 2.0 * t)


# --- limbs ----------------------------------------------------------------------------------------
def bend(root, goal, upper, lower, sign):
    """Two-bone IK: (joint, end). `sign` picks the side the elbow/knee points to."""
    dx, dy = goal[0] - root[0], goal[1] - root[1]
    far = max(math.hypot(dx, dy), 0.001)
    reach = min(far, upper + lower - 0.05)
    reach = max(reach, abs(upper - lower) + 0.05)
    ux, uy = dx / far, dy / far
    end = (root[0] + ux * reach, root[1] + uy * reach)
    along = (upper * upper - lower * lower + reach * reach) / (2.0 * reach)
    out = math.sqrt(max(upper * upper - along * along, 0.0)) * sign
    return (root[0] + ux * along - uy * out, root[1] + uy * along + ux * out), end


def _distance(px, py, a, b):
    vx, vy = b[0] - a[0], b[1] - a[1]
    size = vx * vx + vy * vy
    t = 0.0 if size == 0 else min(max(((px - a[0]) * vx + (py - a[1]) * vy) / size, 0.0), 1.0)
    return math.hypot(px - a[0] - vx * t, py - a[1] - vy * t), t


def stroke(points, widths):
    """Set of pixels of a line through `points`; `widths` = thickness at each point (px)."""
    out = set()
    for i in range(len(points) - 1):
        a, b, wa, wb = points[i], points[i + 1], widths[i], widths[i + 1]
        edge = max(wa, wb)
        for y in range(int(min(a[1], b[1]) - edge) - 1, int(max(a[1], b[1]) + edge) + 2):
            for x in range(int(min(a[0], b[0]) - edge) - 1, int(max(a[0], b[0]) + edge) + 2):
                d, t = _distance(x + 0.5, y + 0.5, a, b)
                if d <= lerp(wa, wb, t) * 0.5:
                    out.add((x, y))
    return out


def paint(c, pixels, light, mid, dark):
    """Three tones by the edge a pixel lies on: light from the upper left."""
    for x, y in pixels:
        if (x + 1, y) not in pixels or (x, y + 1) not in pixels and (x + 1, y + 1) not in pixels:
            c.set(x, y, dark)
        elif (x - 1, y) not in pixels:
            c.set(x, y, light)
        else:
            c.set(x, y, mid)


def contour(c, pixels, tone, over):
    """Dark line on the lower right of a limb where it lies over `over` colours (a sleeve on a coat)."""
    for x, y in pixels:
        for nx, ny in ((x + 1, y), (x, y + 1), (x - 1, y)):
            if (nx, ny) not in pixels and c.get(nx, ny) in over:
                c.set(nx, ny, tone)


# --- cloth ----------------------------------------------------------------------------------------
class Chain:
    """A hanging strip simulated in screen pixels. wind = air speed past the body (px/s)."""

    def __init__(self, nodes, segment, gravity=260.0, drag=9.0, flutter=0.0, stiff=0.0):
        self.n, self.seg, self.g, self.drag = nodes, segment, gravity, drag
        self.flutter, self.stiff = flutter, stiff
        self.p, self.v, self.time = None, None, 0.0

    def rest(self, anchor, wind=(0, 0)):
        self.p = [(anchor[0] + 0.02 * i, anchor[1] + self.seg * i) for i in range(self.n)]
        self.v = [(0.0, 0.0)] * self.n
        self.time = 0.0
        for _ in range(60):
            self.step(anchor, wind, 1 / 30.0)

    def step(self, anchor, wind, dt):
        sub = 6
        h = dt / sub
        start = self.p[0]
        for k in range(sub):
            self.time += h
            t = (k + 1) / sub
            old = self.p[:]
            self.p[0] = (lerp(start[0], anchor[0], t), lerp(start[1], anchor[1], t))
            speed = math.hypot(*wind)
            for i in range(1, self.n):
                along = i / (self.n - 1)
                wave = self.flutter * speed * math.sin(self.time * 21.0 - i * 1.15) * along
                wx, wy = wind
                if speed > 0:
                    wx, wy = wx - wind[1] / speed * wave, wy + wind[0] / speed * wave
                vx, vy = self.v[i]
                vx += (wx - vx) * self.drag * h
                vy += (wy - vy) * self.drag * h + self.g * h
                self.p[i] = (old[i][0] + vx * h, old[i][1] + vy * h)
            for _ in range(5):
                for i in range(1, self.n):
                    a, b = self.p[i - 1], self.p[i]
                    dx, dy = b[0] - a[0], b[1] - a[1]
                    d = max(math.hypot(dx, dy), 0.001)
                    self.p[i] = (a[0] + dx / d * self.seg, a[1] + dy / d * self.seg)
            for i in range(1, self.n):
                self.v[i] = ((self.p[i][0] - old[i][0]) / h, (self.p[i][1] - old[i][1]) / h)


# --- turned weapons -------------------------------------------------------------------------------
def _scale2x(c):
    out = Canvas(c.w * 2, c.h * 2)
    for y in range(c.h):
        for x in range(c.w):
            p = c.px[y][x]
            a, b, l, d = c.get(x, y - 1), c.get(x + 1, y), c.get(x - 1, y), c.get(x, y + 1)
            q = [p, p, p, p]
            if l == a and l != d and a != b:
                q[0] = a
            if a == b and a != l and b != d:
                q[1] = b
            if d == l and d != b and l != a:
                q[2] = l
            if b == d and b != a and d != l:
                q[3] = d
            out.px[2 * y][2 * x], out.px[2 * y][2 * x + 1] = q[0], q[1]
            out.px[2 * y + 1][2 * x], out.px[2 * y + 1][2 * x + 1] = q[2], q[3]
    return out


def turned(c, pivot, size, angle):
    """`c` (drawn pointing right) turned `angle` radians round `pivot`, on a size x size canvas."""
    big = c if hasattr(c, "_big") else c
    if not hasattr(c, "_big"):
        c._big = _scale2x(_scale2x(_scale2x(c)))
    big = c._big
    out = Canvas(size, size)
    cos, sin = math.cos(-angle), math.sin(-angle)
    half = size / 2.0
    for y in range(size):
        for x in range(size):
            votes = {}
            for ox, oy in ((0.5, 0.5), (0.25, 0.25), (0.75, 0.25), (0.25, 0.75), (0.75, 0.75)):
                dx, dy = x + ox - half, y + oy - half
                sx = (dx * cos - dy * sin + pivot[0] + 0.5) * 8
                sy = (dx * sin + dy * cos + pivot[1] + 0.5) * 8
                v = big.get(int(math.floor(sx)), int(math.floor(sy)))
                votes[v] = votes.get(v, 0) + (2 if ox == 0.5 else 1)
            best = max(votes.items(), key=lambda item: item[1])[0]
            out.px[y][x] = best
    return out
