#!/usr/bin/env python3
"""D6: the main menu, painted: night, the road, The Last Hearth with its windows lit.

assets/ui/menu/ui_menu_sky.png (sky and hills), _inn.png (ground, house, trees), _front.png (what is
close to the eye), ui_logo.png (the name). scenes/ui/menu_backdrop.gd puts them together and makes
them live: windows, smoke, ash, lamps, and the far hearths once the game is finished.
Run from the repo root:  python3 tools/pixel_art/paint_menu.py
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import inn_scene as S  # noqa: E402
from mine_canvas import Canvas  # noqa: E402

OUT = os.path.join(HERE, "..", "..", "the-last-hearth", "assets", "ui", "menu")
W, H = 640, 360
INN_X, FOOT = 392, 294


def main():
    os.makedirs(OUT, exist_ok=True)
    c = Canvas(W, H)
    S.sky(c, 262, 4, (604, 60, 13))
    S.hills(c, 262, 92, 17, 12, 70)
    S.hills(c, 272, 58, 18, 21, 44, 0.16)
    c.save(os.path.join(OUT, "ui_menu_sky.png"))

    c = Canvas(W, H)
    S.dead_tree(c, 616, FOOT - 1, 130, 14)
    S.dead_tree(c, 336, FOOT - 4, 104, 23)
    S.ground(c, FOOT, 8, INN_X + 94, [(INN_X + 92, FOOT + 14, 62, 34, 1.0), (INN_X + 30, FOOT + 6, 40, 13, 0.8), (INN_X + 140, FOOT + 6, 42, 13, 0.8), (304, FOOT + 12, 34, 13, 0.8)])
    S.fence(c, 176, 292, FOOT + 3)
    S.fence(c, 584, 640, FOOT + 5, 9)
    S.inn(c, INN_X, FOOT)
    S.road_lamp(c, 300, FOOT + 12, 46)
    c.save(os.path.join(OUT, "ui_menu_inn.png"))

    c = Canvas(W, H)
    S.dead_tree(c, 22, 372, 250, 5, (18, 18, 18))
    S.dead_tree(c, 644, 372, 120, 41, (18, 18, 18), 0.1)
    c.save(os.path.join(OUT, "ui_menu_front.png"))

    w, h = S.title_size(5)
    c = Canvas(w + 12, h + 16)
    S.title(c, 6, 6, 5)
    c.save(os.path.join(OUT, "ui_logo.png"))
    print("menu painted, logo", c.w, c.h)


if __name__ == "__main__":
    main()
