#!/usr/bin/env python3
"""D6: the pictures of the Steam page, painted with the parts of the main menu (inn_scene.py).

docs/steam/art/*.png. Every format is its own picture: the scene is laid out again at the size it is
seen at, then enlarged by a whole number, so the pixels stay square. Sizes are the ones on
partner.steamgames.com/doc/store/assets as read in December 2026 (docs/steam/README.md).
Run from the repo root:  python3 tools/pixel_art/paint_steam.py [name...]
"""
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import draw_maren_rig as body  # noqa: E402
import inn_scene as S  # noqa: E402
import palette as pal  # noqa: E402
from mine_canvas import Canvas  # noqa: E402

GAME = os.path.join(HERE, "..", "..", "the-last-hearth")
OUT = os.path.join(GAME, "docs", "steam", "art")
MINER = os.path.join(GAME, "assets/enemies/hollow_miner/enm_hollow_miner_v2_%s.png")
FIRE, COLD = (255, 150, 60), (110, 190, 255)


def sprite(path, column, row=2, flip=False):
    sheet = Image.open(path).convert("RGBA")
    size = sheet.height // 3  # D7: Maren's frames are 64 px, feet on the same line
    x, y = column * size + (size - 48) // 2, row * size + size - 48
    cell = sheet.crop((x, y, x + 48, y + 48))
    return cell.transpose(Image.FLIP_LEFT_RIGHT) if flip else cell


def maren_with_lantern(flip):
    """D7.1: Maren of the game (same rig), in the pose of the covers: lantern held out, scarf in the wind."""
    stand = body.pose("side", lean=1.0, head=(0.4, -0.4), m=(-3.0, 8.2), o=(10, -4), fm=(-3.8, 0), fo=(3.6, 0), a=110, wf=False)
    stand["lamp"] = False
    canvas = body.play([dict(stand) for _ in range(6)], 8, (-150, -40), True)[2][0]
    x, y = 42, 38
    canvas.rect(x + 2, y - 1, 2, 2, pal.METAL)
    canvas.rect(x, y + 1, 6, 9, pal.WOOD_DARK)
    canvas.rect(x + 1, y + 2, 4, 6, pal.FIRE_ORANGE)
    canvas.rect(x + 2, y + 3, 2, 4, pal.FIRE_YELLOW)
    canvas.rect(x + 2, y + 4, 1, 2, pal.FIRE_CORE)
    canvas.rect(x, y + 1, 6, 1, pal.METAL)
    cell = Image.new("RGBA", (body.SIZE, body.SIZE))
    for row in range(body.SIZE):
        for col in range(body.SIZE):
            if canvas.px[row][col] is not None:
                cell.putpixel((col, row), tuple(pal.rgba(canvas.px[row][col])))
    return cell.transpose(Image.FLIP_LEFT_RIGHT) if flip else cell


def glow(picture, x, y, radius, colour, strength):
    """Light added on the picture's own pixels, in steps like the game's lamps."""
    a = np.asarray(picture).astype(np.float32)
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    d = np.clip(1.0 - np.hypot(xx - x, yy - y) / radius, 0, 1) ** 1.6
    d = np.round(d * 12) / 12 * strength
    a[..., :3] += d[..., None] * np.array(colour, dtype=np.float32) * (0.35 + a[..., :3] / 255.0)
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")


def ash(picture, seed, count):
    rng = np.random.default_rng(seed)
    px = picture.load()
    for _ in range(count):
        x, y = int(rng.integers(picture.width)), int(rng.integers(picture.height))
        ember = rng.random() < 0.16
        px[x, y] = (242, 141, 60, 255) if ember else (173, 176, 184, 255)
        if rng.random() < 0.2 and x + 1 < picture.width:
            px[x + 1, y] = px[x, y]


def scene(w, h, foot, inn=None, horizon=None, moon=None, maren=None, hollows=(), trees=(), lamp=None, fence=None, seed=4, flakes=60):
    """`inn`: left edge of the house; `maren`: x of her feet; `hollows`: (x, frame, dy)."""
    c = Canvas(w, h)
    horizon = horizon or foot - 26
    S.sky(c, horizon + 6, seed, moon)
    S.hills(c, horizon + 4, min(92, h // 3), 17, 12 + seed, 70)
    S.hills(c, horizon + 14, min(58, h // 4), 18, 21 + seed, 44, 0.16)
    for x, tall, kind in trees:
        S.dead_tree(c, x, foot - 2, tall, kind)
    light = []
    if inn is not None:
        light += [(inn + 92, foot + 14, 70, 36, 1.0), (inn + 30, foot + 6, 40, 13, 0.8), (inn + 140, foot + 6, 42, 13, 0.8)]
    if maren is not None:
        light.append((maren, foot + 22, 46, 18, 0.9))
    if lamp is not None:
        light.append((lamp + 4, foot + 12, 34, 13, 0.8))
    S.ground(c, foot, 8, inn + 94 if inn is not None else None, light)
    if fence:
        S.fence(c, fence[0], fence[1], foot + 3)
    if inn is not None:
        S.inn(c, inn, foot)
    if lamp is not None:
        S.road_lamp(c, lamp, foot + 12, 46)
    picture = c.rgba().convert("RGBA")
    if inn is not None:
        for x, y, ww, wh in S.LIT:
            picture = glow(picture, inn + x + ww / 2, foot + y + wh / 2, 26 + ww, FIRE, 0.5)
    if lamp is not None:
        picture = glow(picture, lamp + 8, foot - 26, 40, FIRE, 0.7)
    for x, frame, dy in hollows:
        cell = sprite(MINER % "walk", frame, 2, maren is not None and x > maren)
        picture.alpha_composite(cell, (x - 24, foot + dy - 46))
        picture = glow(picture, x - 4, foot + dy - 34, 20, COLD, 0.45)
    if maren is not None:
        flip = bool(hollows) and hollows[0][0] < maren
        picture = glow(picture, maren, foot + 6, 60, FIRE, 0.75)
        picture.alpha_composite(maren_with_lantern(flip), (maren - 32, foot + 24 - 62))
        picture = glow(picture, maren + (-13 if flip else 13), foot + 5, 30, FIRE, 0.6).copy()
    ash(picture, seed, flakes)
    return picture


def name_on(picture, x, y, scale):
    w, h = S.title_size(scale)
    c = Canvas(picture.width, picture.height)
    S.title(c, x, y, scale)
    layer = c.rgba().convert("RGBA")
    # Dusk behind the letters, so that they read on any part of the sky.
    dusk = Image.new("L", picture.size, 0)
    dusk.paste(150, (max(x - 6, 0), max(y - 4, 0), min(x + w + 6, picture.width), min(y + h + 4, picture.height)))
    dusk = dusk.filter(ImageFilter.GaussianBlur(12))
    picture.paste(Image.new("RGBA", picture.size, (18, 15, 26, 255)), (0, 0), dusk)
    picture.alpha_composite(layer)
    return picture


def ribbon(picture, scale, margin=2):
    """The demo's own pictures say so: a tag in the corner."""
    word = {"D": ["#####.", ".##.##", ".##.##", ".##.##", ".##.##", "#####."], "E": ["#####", "##...", "####.", "##...", "##...", "#####"],
            "M": ["##.##", "#####", "#####", "#.#.#", "#...#", "#...#"], "O": [".###.", "##.##", "##.##", "##.##", "##.##", ".###."]}
    w = (sum(len(word[ch][0]) for ch in "DEMO") + 3) * scale
    tag = Image.new("RGBA", (w + 6 * scale, 10 * scale), (190, 58, 46, 255))
    px = tag.load()
    x = 3 * scale
    for ch in "DEMO":
        for row, line in enumerate(word[ch]):
            for col, dot in enumerate(line):
                if dot == "#":
                    for dy in range(scale):
                        for dx in range(scale):
                            px[x + col * scale + dx, (row + 2) * scale + dy] = (255, 244, 214, 255)
        x += (len(word[ch][0]) + 1) * scale
    picture.alpha_composite(tag, (picture.width - tag.width, picture.height - tag.height - margin * scale))
    return picture


def save(picture, name, size, by, mode="RGB"):
    big = picture.resize((picture.width * by, picture.height * by), Image.NEAREST).crop((0, 0, *size)).convert(mode)
    assert big.size == size, (name, big.size)
    big.save(os.path.join(OUT, name))
    print(name, size)


def wide(w, h, scale):
    """The long pictures: name on the left, the house on the right, the Hollow come out of the dark."""
    foot = h - 46
    tw, th = S.title_size(scale)
    p = scene(w, h, foot, inn=w - 206, horizon=foot - 20, maren=w - 234, trees=[(26, 90, 14), (w - 236, 110, 23)],
              hollows=[(46, 2, 20), (92, 5, 30), (140, 0, 16)], seed=4, flakes=w * h // 1300)
    return p, tw, th




def header(demo=False):
    p, tw, th = wide(460, 215, 2)
    p = name_on(p, 14, 12, 2)
    return ribbon(p, 3) if demo else p


def small(demo=False):
    """Seen as small as 120x45: the name and nothing else."""
    p = scene(462, 174, 176, horizon=160, seed=4, flakes=40)
    p = glow(p, 231, 170, 260, FIRE, 0.45)
    w, h = S.title_size(4)
    c = Canvas(462, 174)
    S.title(c, (462 - w) // 2 - 6, (174 - h) // 2, 4)
    p.alpha_composite(c.rgba().convert("RGBA"))
    return ribbon(p, 2, 0) if demo else p


def main_capsule(demo=False):
    p = scene(411, 236, 190, inn=208, horizon=172, maren=182, trees=[(20, 120, 14)], hollows=[(40, 2, 18), (84, 5, 34), (132, 0, 14)], seed=4, flakes=90)
    p = name_on(p, 12, 12, 2)
    return ribbon(p, 4) if demo else p


def vertical(demo=False):
    p = scene(250, 299, 246, inn=40, horizon=226, maren=128, trees=[(18, 120, 14)], hollows=[(26, 2, 38), (222, 5, 40)], seed=4, flakes=90)
    p = name_on(p, 14, 10, 2)
    return ribbon(p, 3) if demo else p


def library_capsule():
    p = scene(200, 300, 236, inn=2, horizon=216, maren=100, hollows=[(22, 2, 50), (176, 5, 52)], seed=4, flakes=80)
    c = Canvas(p.width, p.height)   # narrow: both lines as wide as the picture allows
    S.letter(c, "NAMES", 20, 12, 3)
    x = 13
    for word in ("IN", "THE", "ASH"):
        S.letter(c, word, x, 53, 2, 2, hot=False)
        x += S.word_size(word, 2)[0] + 11
    p.alpha_composite(c.rgba().convert("RGBA"))
    return p


def hero():
    return scene(768, 248, 196, inn=290, horizon=176, moon=(640, 40, 13), maren=372, trees=[(60, 130, 14), (250, 110, 23), (540, 116, 31), (720, 140, 41)],
                 hollows=[(110, 2, 20), (170, 5, 34), (230, 0, 14), (600, 3, 26)], fence=(500, 590), lamp=262, seed=4, flakes=150)


def background():
    p = scene(719, 405, 340, horizon=318, moon=(600, 60, 13), trees=[(40, 170, 14), (150, 110, 23), (590, 130, 31), (690, 190, 41)], seed=4, flakes=160)
    dark = Image.new("RGBA", p.size, (12, 10, 18, 110))
    p.alpha_composite(dark)
    return p


def logo():
    w, h = S.title_size(5)
    c = Canvas(640, h + 24)
    S.title(c, (640 - w) // 2, 12, 5)
    return c.rgba().convert("RGBA")


def icon():
    """The sign of the house on its iron ring."""
    c = Canvas(64, 64)
    c.disc(32, 32, 31, 18)
    c.disc(32, 32, 29, 16)
    c.disc(32, 32, 26, 18)
    p = glow(c.rgba().convert("RGBA"), 32, 40, 30, FIRE, 0.9)
    f = Canvas(64, 64)
    S.flame_mark(f, 32, 54, 1.45)
    p.alpha_composite(f.rgba().convert("RGBA"))
    return p


ALL = {
    "header": lambda: save(header(), "store_header_920x430.png", (920, 430), 2),
    "small": lambda: save(small(), "store_small_462x174.png", (462, 174), 1),
    "main": lambda: save(main_capsule(), "store_main_1232x706.png", (1232, 706), 3),
    "vertical": lambda: save(vertical(), "store_vertical_748x896.png", (748, 896), 3),
    "background": lambda: save(background(), "store_page_background_1438x810.png", (1438, 810), 2),
    "capsule": lambda: save(library_capsule(), "library_capsule_600x900.png", (600, 900), 3),
    "lib_header": lambda: save(header(), "library_header_920x430.png", (920, 430), 2),
    "hero": lambda: save(hero(), "library_hero_3840x1240.png", (3840, 1240), 5),
    "logo": lambda: save(logo(), "library_logo_1280.png", (1280, logo().height * 2), 2, "RGBA"),
    "shortcut": lambda: save(icon(), "icon_shortcut_256.png", (256, 256), 4, "RGBA"),
    "app": lambda: icon().resize((192, 192), Image.NEAREST).crop((4, 4, 188, 188)).convert("RGB").save(os.path.join(OUT, "icon_app_184.jpg"), quality=95),
    "demo": lambda: (save(header(True), "demo_header_920x430.png", (920, 430), 2), save(small(True), "demo_small_462x174.png", (462, 174), 1),
                     save(main_capsule(True), "demo_main_1232x706.png", (1232, 706), 3), save(vertical(True), "demo_vertical_748x896.png", (748, 896), 3)),
}

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for key in sys.argv[1:] or ALL:
        ALL[key]()
