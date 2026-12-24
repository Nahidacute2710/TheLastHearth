#!/usr/bin/env python3
"""Adds placeholder sound ids to data/audio/sfx_library.tres and SfxLibrary.IDS (skips known ones).

Run from the repo root after tools/gen_placeholder_sfx.py:  python3 tools/register_sfx.py id [id...]
"""
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "the-last-hearth")


def main(ids):
    tres = os.path.join(ROOT, "data", "audio", "sfx_library.tres")
    text = open(tres).read()
    number = max(int(n) for n in re.findall(r'id="(\d+)_', text))
    for sound in ids:
        if '&"%s":' % sound in text:
            continue
        number += 1
        rid = "%d_%s" % (number, sound)
        last = text.rindex("[ext_resource")
        end = text.index("\n", last) + 1
        text = text[:end] + '[ext_resource type="AudioStream" path="res://assets/audio/sfx/sfx_%s_placeholder.wav" id="%s"]\n' % (sound, rid) + text[end:]
        close = text.index("\n})", text.index("sounds ="))
        text = text[:close] + ',\n&"%s": ExtResource("%s")' % (sound, rid) + text[close:]
    open(tres, "w", newline="\n").write(text)
    script = os.path.join(ROOT, "scripts", "audio", "sfx_library.gd")
    code = open(script).read()
    fresh = [s for s in ids if '&"%s"' % s not in code]
    if fresh:
        at = code.index("\n]\n", code.index("const IDS"))
        code = code[:at] + "\n\t" + ", ".join('&"%s"' % s for s in fresh) + "," + code[at:]
        open(script, "w", newline="\n").write(code)
    print("registered", len(ids))


if __name__ == "__main__":
    main(sys.argv[1:])
