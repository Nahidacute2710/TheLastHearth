#!/usr/bin/env python3
"""Builds a Godot SpriteFrames (.tres) from sprite sheets, for SpriteAnimator (VS-B).

Usage (from the repo root):
    python tools/build_sprite_frames.py the-last-hearth/assets/enemies/hollow_miner \
        --prefix enm_hollow_miner --frame 32x32 [--fps attack=14] [--out <file.tres>]

Sheets: every "<prefix>_<action>.png" in the folder (files ending in _placeholder are skipped).
- Columns = frames, left to right, all the same size (--frame), no padding.
- Rows = directions: 1 row -> animation "<action>"; 3 rows -> "<action>_down", "_up", "_side"
  (side faces right; SpriteAnimator flips it for left).
Frame rate and loop per action come from DEFAULTS (ART_BIBLE section 10.6), --fps overrides the
rate. Output: "<prefix>_frames.tres" next to the sheets. Only the Python standard library.
"""
import argparse
import json
import os
import re
import struct
import sys

# action: (frames per second, loops) -- ART_BIBLE section 10.6.
DEFAULTS = {
    "idle": (6, True),
    "walk": (10, True),
    "fly": (10, True),
    "charge": (8, True),
    "attack": (15, False),
    "windup": (8, False),
    "throw": (12, False),
    "slam": (12, False),
    "summon": (8, False),
    "roar": (10, False),
    "dodge": (22, False),
    "hurt": (12, False),
    "stunned": (8, True),
    "death": (10, False),
    "spin": (12, True),
    "burn": (8, True),
    # D2: the Brood Mother eats the vein and kicks on her back for as long as it takes.
    "chew": (9, True),
    "flipped": (6, True),
    # D4: the Breath once it is only hungry; Ysolde by the fire and at the table.
    "small": (8, True),
    "sit": (4, True),
    "eat": (5, True),
    "sit_side": (6, True),
    "eat_side": (5, True),
    "gaze": (5, True),
    "rise": (5, False),
    # C6: Ruins mini-boss and boss moves (SpriteAnimator.art_action).
    "brace": (5, False),
    "stuck": (6, True),
    "read": (6, True),
    "plant": (5, True),
    "rite": (6, True),
    # D7: the breath after a blow, the ash broken open, the fire coming back (acting.py).
    "recover": (5, False),
    "cracked": (6, True),
    "relit": (7, False),
    "reel": (12, False),
    "breathe": (5, True),
    "stride": (10, True),
    # D7: Maren's held moves (MarenArt); her blows are frame by phase, never by time.
    "guard": (5, True),
    # D7: the people of the inn (draw_folk.py).
    "chat": (4, True),
    "talk": (4, True),
    "habit": (3, True),
    "taste": (4, True),
    "chop": (7, True),
    "wipe": (7, True),
    "serve": (8, False),
    "stack": (4, True),
    "stretch": (3, True),
    "guardwalk": (10, True),
    "charge1": (10, True),
    "charge2": (13, True),
    "charge3": (18, True),
    "spinning": (20, True),
}
DIRECTIONS = {1: [""], 3: ["_down", "_up", "_side"]}


def png_size(path):
    with open(path, "rb") as f:
        head = f.read(24)
    if head[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError(f"{path}: not a PNG")
    return struct.unpack(">II", head[16:24])


def res_path(path):
    """res:// path of a file inside the Godot project (folder with project.godot)."""
    folder = os.path.dirname(os.path.abspath(path))
    while not os.path.exists(os.path.join(folder, "project.godot")):
        parent = os.path.dirname(folder)
        if parent == folder:
            raise ValueError(f"{path} is not inside a Godot project")
        folder = parent
    return "res://" + os.path.relpath(os.path.abspath(path), folder).replace(os.sep, "/")


def build(folder, prefix, frame_w, frame_h, fps_overrides, packed=()):
    sheets = []
    for name in sorted(os.listdir(folder)):
        if not (name.startswith(prefix + "_") and name.endswith(".png")) or name.endswith("_placeholder.png"):
            continue
        action = name[len(prefix) + 1:-4]
        if action in ("frames", "acting") or action.startswith("v2_"):    # v2_...: another figure's sheets
            continue
        sheets.append((action, os.path.join(folder, name)))
    if not sheets:
        raise ValueError(f"no {prefix}_<action>.png sheets in {folder}")
    ext, subs, anims = [], [], []
    for action, path in sheets:
        width, height = png_size(path)
        if width % frame_w or height % frame_h:
            raise ValueError(f"{path}: {width}x{height} is not a grid of {frame_w}x{frame_h} frames")
        columns, rows = width // frame_w, height // frame_h
        if rows not in DIRECTIONS:
            raise ValueError(f"{path}: {rows} rows; use 1 (one direction) or 3 (down, up, side)")
        # "walk_p2" (a boss in phase 2) runs and loops like "walk" unless told otherwise.
        base = re.sub(r"_p\d+$", "", action)
        fps, loop = DEFAULTS.get(base, (10, False))
        fps = fps_overrides.get(action, fps_overrides.get(base, fps))
        ext.append(res_path(path))
        ext_id = len(ext)
        for row, suffix in enumerate(DIRECTIONS[rows]):
            frames = []
            for column in range(columns):
                subs.append((ext_id, column * frame_w, row * frame_h))
                frames.append(len(subs))
            anims.append((action + suffix, frames, fps, loop))
    if packed:
        ext.append(res_path(os.path.join(folder, prefix + "_acting.png")))
    for name, column, row, count in packed:
        frames = []
        for i in range(count):
            subs.append((len(ext), (column + i) * frame_w, row * frame_h))
            frames.append(len(subs))
        fps, loop = DEFAULTS.get(re.split(r"_", name)[0], (10, False))
        anims.append((name, frames, fps, loop))
    lines = [f'[gd_resource type="SpriteFrames" load_steps={len(ext) + len(subs) + 1} format=3]', ""]
    for i, path in enumerate(ext, 1):
        lines.append(f'[ext_resource type="Texture2D" path="{path}" id="{i}_sheet"]')
    lines.append("")
    for i, (ext_id, x, y) in enumerate(subs, 1):
        lines += [f'[sub_resource type="AtlasTexture" id="AtlasTexture_{i}"]', f'atlas = ExtResource("{ext_id}_sheet")',
                  f"region = Rect2({x}, {y}, {frame_w}, {frame_h})", ""]
    entries = []
    for name, frames, fps, loop in anims:
        frame_list = ", ".join(f'{{\n"duration": 1.0,\n"texture": SubResource("AtlasTexture_{f}")\n}}' for f in frames)
        entries.append(f'{{\n"frames": [{frame_list}],\n"loop": {"true" if loop else "false"},\n'
                       f'"name": &"{name}",\n"speed": {float(fps)}\n}}')
    lines += ["[resource]", "animations = [" + ", ".join(entries) + "]", ""]
    return "\n".join(lines), [a[0] for a in anims]


def main(argv):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("folder")
    parser.add_argument("--prefix", required=True, help="e.g. chr_innkeeper, enm_hollow_miner")
    parser.add_argument("--frame", required=True, help="frame size WxH, e.g. 32x32")
    parser.add_argument("--fps", action="append", default=[], help="action=N, repeatable")
    parser.add_argument("--packed", default="[]", help="JSON [[animation, column, row, frames], ...] inside <prefix>_acting.png")
    parser.add_argument("--out", help="output .tres (default <folder>/<prefix>_frames.tres)")
    args = parser.parse_args(argv)
    frame_w, frame_h = (int(v) for v in args.frame.lower().split("x"))
    overrides = {k: float(v) for k, v in (item.split("=") for item in args.fps)}
    text, names = build(args.folder, args.prefix, frame_w, frame_h, overrides, json.loads(args.packed))
    out = args.out or os.path.join(args.folder, f"{args.prefix}_frames.tres")
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print(f"{out}: {len(names)} animations: {', '.join(names)}")


if __name__ == "__main__":
    try:
        main(sys.argv[1:])
    except ValueError as error:
        sys.exit(f"build_sprite_frames: {error}")
