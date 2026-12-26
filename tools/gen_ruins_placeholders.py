#!/usr/bin/env python3
"""Draws the "Tạm" placeholders of the Vael Ruins (C6). The Ruins are drawn straight in Phong cách
v2 (tools/pixel_art/); these simple shapes are only what "Đồ họa: Tạm" shows and the texture keys
ArtStyle swaps. Same canvas helpers and palette as tools/gen_forest_placeholders.py.

Run from the repo root:  python3 tools/gen_ruins_placeholders.py
"""
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_forest_placeholders import Canvas, rgba  # noqa: E402


def tiles():
    c = Canvas(32, 16)
    c.rect(0, 0, 15, 15, rgba(14))
    c.rect(0, 0, 15, 0, rgba(16))
    c.rect(0, 0, 0, 15, rgba(16))
    c.rect(16, 0, 31, 15, rgba(12))
    c.rect(16, 0, 31, 2, rgba(10))
    c.rect(16, 13, 31, 15, rgba(16))
    return c.save("tilesets/tls_ruins_placeholder.png")


def exit_arch():
    c = Canvas(32, 32)
    c.rect(4, 4, 27, 31, rgba(12))
    c.rect(9, 10, 22, 31, rgba(19))
    c.outline(rgba(19))
    return c.save("environments/ruins/env_ruins_exit_placeholder.png")


def person(name, w, h, body, head, extra=None):
    """A plain figure, feet at the bottom centre of a w x w canvas."""
    c = Canvas(w, w)
    cx, foot = w // 2, w - 2
    c.rect(cx - h // 5, foot - h * 2 // 3, cx + h // 5, foot, rgba(body))
    c.disc(cx, foot - h * 5 // 6, h // 6, rgba(head))
    if extra:
        extra(c, cx, foot)
    c.outline(rgba(19))
    return c.save("enemies/%s/enm_%s_placeholder.png" % (name, name))


ENEMIES = [
    lambda: person("hollow_townsfolk", 32, 24, 13, 11),
    lambda: person("shield_guard", 32, 26, 16, 12, lambda c, x, f: c.rect(x - 9, f - 18, x - 3, f - 3, rgba(12))),
    lambda: person("drift_lantern", 32, 16, 2, 1),
    lambda: person("lesser_scribe", 32, 24, 18, 11, lambda c, x, f: c.rect(x + 3, f - 14, x + 8, f - 9, rgba(10))),
    lambda: person("watching_statue", 32, 28, 10, 10),
    lambda: person("guard_captain", 48, 38, 16, 12, lambda c, x, f: c.rect(x - 15, f - 28, x - 5, f - 3, rgba(12))),
    lambda: person("name_scribe", 48, 36, 18, 11, lambda c, x, f: c.rect(x + 5, f - 22, x + 15, f - 14, rgba(10))),
    lambda: person("torchbearer", 48, 40, 6, 11, lambda c, x, f: c.rect(x + 10, f - 42, x + 13, f, rgba(3))),
    lambda: person("hollow_watchman", 32, 26, 13, 11, lambda c, x, f: c.rect(x + 7, f - 28, x + 8, f, rgba(3))),
    lambda: person("living_pages", 32, 16, 10, 10),
    lambda: person("baker_dorrin", 48, 38, 10, 11, lambda c, x, f: c.rect(x + 9, f - 34, x + 11, f, rgba(3))),
    lambda: person("baker_maeve", 48, 32, 13, 11),
    lambda: person("blind_librarian", 48, 40, 18, 11),
    lambda: person("grey_ember", 32, 14, 12, 10),
    lambda: person("the_breath", 64, 58, 12, 10),
    lambda: person("hollow_celebrant", 64, 52, 10, 12, lambda c, x, f: c.rect(x + 14, f - 54, x + 16, f, rgba(31))),
]


if __name__ == "__main__":
    for draw in [tiles, exit_arch] + ENEMIES:
        print("wrote", draw())
