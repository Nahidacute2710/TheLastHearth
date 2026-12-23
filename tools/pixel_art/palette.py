"""The 32-colour palette of ART_BIBLE section 10.2 and the characters used in .pxl grids.

Grid characters: '.' = transparent, ',' = foot shadow (#19 at 50 % alpha, ART_BIBLE 10.5),
'0'..'9' then 'A'..'V' = palette colours #1..#32 in order (so '0' = #1, 'I' = #19).
"""

HEX = [
    "FFE9A8", "F7B54A", "E07B2E", "A9432A", "C98E5A", "8A5A3B", "6E4A3A", "5A3626", "33201A",
    "E3E1DA", "C9C6C0", "9AA3AD", "8E8C8A", "5F6670", "4A5A5E", "3E4452", "24303A", "2E2838",
    "16141C", "E8B796", "B07A5A", "7A2E35", "4E5B3A", "3B4E6B", "B9C2C9", "C23B3B", "6FA35A",
    "9FD67A", "8FB8D9", "CFE6F2", "FFD35C", "FFF4D6",
]
CHARS = "0123456789ABCDEFGHIJKLMNOPQRSTUV"
SHADOW = -2  # index used for the half-transparent foot shadow
SHADOW_ALPHA = 128

# Readable names (index into HEX, 0-based).
FIRE_CORE, FIRE_YELLOW, FIRE_ORANGE, EMBER_RED, WOOD_LIGHT, WOOD_MID, BRICK, WOOD_DARK, WARM_SHADOW = range(9)
ASH_WHITE, ASH_LIGHT, STONE_LIGHT, ASH, SLATE, MOSS_STONE, STONE_COLD, NIGHT, SHADOW_PURPLE, ASH_BLACK = range(9, 19)
SKIN_LIGHT, SKIN_DARK, WINE, CLOTH_MOSS, CLOTH_BLUE, METAL = range(19, 25)
DANGER, HEAL, GLOW_MOSS, HUSH_MAGIC, HUSH_BRIGHT, GOLD, INTERACT = range(25, 32)

RGB = [tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) for h in HEX]


def char_of(index):
    if index is None:
        return "."
    if index == SHADOW:
        return ","
    return CHARS[index]


def index_of(char):
    if char == ".":
        return None
    if char == ",":
        return SHADOW
    pos = CHARS.find(char)
    if pos < 0:
        raise ValueError(f"unknown grid character {char!r}")
    return pos


def rgba(index):
    if index is None:
        return (0, 0, 0, 0)
    if index == SHADOW:
        return RGB[ASH_BLACK] + (SHADOW_ALPHA,)
    return RGB[index] + (255,)


def gpl():
    lines = ["GIMP Palette", "Name: The Last Hearth (ART_BIBLE 10.2)", "Columns: 8", "#"]
    for i, (r, g, b) in enumerate(RGB):
        lines.append(f"{r:3d} {g:3d} {b:3d}\t#{i + 1:02d} {HEX[i]}")
    return "\n".join(lines) + "\n"
