#!/usr/bin/env python3
"""D6: all pictures of a take on one sheet, each with its second. usage: contact.py TAKE [columns] [width] [every]"""
import glob
import os
import sys

from PIL import Image, ImageDraw

FILM = os.environ.get("FILM", "/tmp/film")
take, columns, width, every = (sys.argv[1:] + ["6", "320", "1"][len(sys.argv) - 2:])[:4]
columns, width, height = int(columns), int(width), int(width) * 9 // 16
files = sorted(glob.glob(f"{FILM}/{take}/*.jpg"))
files = [f for f in files if int(f[-10:-4]) % int(every) == 0]
sheet = Image.new("RGB", (columns * width, -(-len(files) // columns) * height))
draw = ImageDraw.Draw(sheet)
for i, name in enumerate(files):
    x, y = i % columns * width, i // columns * height
    with Image.open(name) as picture:
        picture.draft("RGB", (width, height))
        sheet.paste(picture.resize((width, height)), (x, y))
    draw.text((x + width // 2 - 10, y + 2), f"{int(name[-10:-4]) / 60:.1f}", fill=(255, 255, 0))
sheet.save(f"{FILM}/{take}.png")
print(take, len(files), sheet.size)
