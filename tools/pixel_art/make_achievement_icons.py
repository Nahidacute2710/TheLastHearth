#!/usr/bin/env python3
"""D6: the 25 achievement icons for Steamworks (256x256, colour and grey) and the table that goes with
them, out of data/achievements/achievements.tres. usage: python3 tools/pixel_art/make_achievement_icons.py"""
import csv
import pathlib
import re

from PIL import Image, ImageDraw, ImageOps

GAME = pathlib.Path(__file__).resolve().parents[2] / "the-last-hearth"
OUT = GAME / "docs/steam/achievements"
SIZE = 64  # drawn at this size, then four times bigger


def plate(secret):
    image = Image.new("RGB", (SIZE, SIZE), (24, 20, 30))
    draw = ImageDraw.Draw(image)
    for step in range(22):  # a warm glow in rings, as the lamps of the game
        shade = step / 21
        warm = (int(38 + 74 * shade), int(26 + 32 * shade), int(34 + 4 * shade))
        size = 31 - step
        draw.ellipse((32 - size, 34 - size, 31 + size, 33 + size), fill=warm)
    edge = (150, 120, 190) if secret else (222, 142, 62)
    draw.rectangle((0, 0, 63, 63), outline=(12, 10, 16))
    draw.rectangle((1, 1, 62, 62), outline=edge)
    draw.rectangle((2, 2, 61, 61), outline=(70, 44, 36))
    for x, y in ((1, 1), (62, 1), (1, 62), (62, 62)):
        draw.point((x, y), (12, 10, 16))
    return image


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    text = (GAME / "data/achievements/achievements.tres").read_text()
    icons = dict(re.findall(r'path="res://([^"]+\.png)" id="(i_\w+)"', text))
    icons = {ident: path for path, ident in icons.items()}
    with open(GAME / "localization/translations.csv", encoding="utf-8", newline="") as file:
        words = {row[0]: row[1:] for row in csv.reader(file) if row}
    rows = []
    for block in text.split("[sub_resource")[1:]:
        ident = re.search(r'^id = &"(\w+)"', block, re.M).group(1)
        secret = "secret = true" in block
        demo = "in_demo = true" in block
        art = Image.open(GAME / icons["i_" + ident]).convert("RGBA")
        art = art.crop(art.getbbox())
        times = max(1, 44 // max(art.size))
        art = art.resize((art.width * times, art.height * times), Image.NEAREST)
        image = plate(secret)
        spot = ((SIZE - art.width) // 2, (SIZE - art.height) // 2)
        shadow = Image.new("RGBA", art.size, (10, 8, 14, 255))
        image.paste(shadow, (spot[0] + 2, spot[1] + 2), art.getchannel("A"))
        image.paste(art, spot, art)
        image = image.resize((256, 256), Image.NEAREST)
        name = "ACH_" + ident.upper()
        image.save(OUT / f"{name}.png")
        ImageOps.grayscale(image).point(lambda v: int(v * 0.6)).convert("RGB").save(OUT / f"{name}_locked.png")
        rows.append((name, words[f"{name}_NAME"], words[f"{name}_TEXT"], demo, secret))
    lines = ["# Thành tựu trên Steam", "",
        "Sinh bởi `tools/pixel_art/make_achievement_icons.py`, đừng sửa tay. Icon 256x256: `achievements/<tên API>.png` và `<tên API>_locked.png`.",
        "Cột \"Ẩn\" = tick **Hidden** trong Steamworks. Không cái nào phải cày, không tên nào lộ cốt truyện.", "",
        "| Tên API | Tên (EN) | Tên (VI) | Mô tả (EN) | Mô tả (VI) | Có trong demo | Ẩn |", "|---|---|---|---|---|---|---|"]
    for name, title, body, demo, secret in rows:
        lines.append(f"| `{name}` | {title[0]} | {title[1]} | {body[0]} | {body[1]} | {'có' if demo else ''} | {'ẩn' if secret else ''} |")
    (GAME / "docs/steam/ACHIEVEMENTS.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(len(rows), "icons")


main()
