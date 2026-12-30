#!/usr/bin/env python3
"""D6.1: opens an exported game (.exe with the pack inside, or .pck) and looks for words in it.

    python3 -B tools/build/audit_demo.py GAME.exe GODOT [word,word...]

Every file of the pack is unpacked (scripts and resources are zstd-compressed in there) and searched, its
path as well. The translation files cannot be read as text: GODOT (the editor's console program) opens
the pack and is asked for every key of the full game. Needs `pip install zstandard`. Exit code 1 = found.
"""
import csv
import os
import re
import struct
import subprocess
import sys
import tempfile

import zstandard

from make_demo import OF_THE_DEMO

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WORDS = ["Ysolde", "Hơi Thở", "The Breath", "Tầng Hầm", "The Cellar", "Chủ Lễ", "Celebrant"]
ASK = """extends SceneTree
func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	ProjectSettings.load_resource_pack(a[0])
	for lang: String in ["en", "vi"]:
		var t: Translation = load("res://localization/translations.%s.translation" % lang)
		for key: String in FileAccess.get_file_as_string(a[1]).split("\\n", false):
			var s: String = t.get_message(key)
			if s != "":
				print("TEXT\\t%s\\t%s\\t%s" % [lang, key, s.replace("\\n", " ")])
	quit()
"""


def find_pack(data):
    if data[:4] == b"GDPC":
        return 0
    size = struct.unpack("<Q", data[-12:-4])[0]
    assert data[-4:] == b"GDPC", "no pack inside"
    return len(data) - 12 - size


def pack_files(data):
    at = find_pack(data)
    start = at
    version = struct.unpack("<I", data[at + 4:at + 8])[0]
    flags, base = struct.unpack("<IQ", data[at + 20:at + 32])
    pos = at + 32
    if version >= 3:
        pos = start + struct.unpack("<Q", data[pos:pos + 8])[0]
    else:
        pos += 64
    if flags & 2:
        base += start
    count = struct.unpack("<I", data[pos:pos + 4])[0]
    pos += 4
    for _ in range(count):
        length = struct.unpack("<I", data[pos:pos + 4])[0]
        name = data[pos + 4:pos + 4 + length].rstrip(b"\0").decode()
        pos += 4 + length
        offset, size = struct.unpack("<QQ", data[pos:pos + 16])
        pos += 16 + 16 + 4
        yield name, data[base + offset:base + offset + size]


def unpack(body):
    """Everything readable in one file of the pack."""
    if body[:4] == b"GDSC":
        size = struct.unpack("<I", body[8:12])[0]
        raw = body[12:] if size == 0 else zstandard.ZstdDecompressor().decompress(body[12:], max_output_size=size)
        # Names in scripts are kept as 32-bit letters, each byte turned with 0xb6.
        turned = bytes(b ^ 0xB6 for b in raw)
        names = b"".join(bytes(m[::4]) + b"\n" for m in re.findall(rb"(?:[\x20-\x7e]\0\0\0){3,}", turned))
        return raw + b"\n" + names
    if body[:4] == b"RSCC":
        _, block, total = struct.unpack("<III", body[4:16])
        sizes = struct.unpack("<%dI" % (total // block + 1), body[16:16 + 4 * (total // block + 1)])
        pos, out = 16 + 4 * len(sizes), b""
        for size in sizes:
            out += zstandard.ZstdDecompressor().decompress(body[pos:pos + size], max_output_size=block)
            pos += size
        return out
    return body


def main():
    game, godot = sys.argv[1:3]
    words = sys.argv[3].split(",") if len(sys.argv) > 3 else WORDS
    # Names as they are written on screen, and the way code writes them (hollow_celebrant).
    code_words = [w for w in words if " " not in w]
    look = re.compile("|".join([re.escape(w) for w in words] + [re.escape(f(w)) for w in code_words for f in (str.lower, str.upper)]).encode())
    data = open(game, "rb").read()
    hits, count, codes = [], 0, set()
    for name, body in pack_files(data):
        count += 1
        for m in look.finditer(name.encode()):
            hits.append(("path", name, m.group(0).decode()))
        plain = unpack(body)
        for m in look.finditer(plain):
            left = max(plain.rfind(b"\0", 0, m.start()), plain.rfind(b"\n", 0, m.start()), m.start() - 40) + 1
            around = re.split(rb"[\0\n]", plain[left:m.end() + 40])[0].decode("utf-8", "replace")
            hits.append(("code" if body[:4] == b"GDSC" else "data", name, around))
    with tempfile.TemporaryDirectory() as folder:
        pack = os.path.join(folder, "demo.pck")
        open(pack, "wb").write(data[find_pack(data):] if data[:4] != b"GDPC" else data)
        open(os.path.join(folder, "project.godot"), "w").write("config_version=5\n")
        open(os.path.join(folder, "ask.gd"), "w").write(ASK)
        with open(os.path.join(ROOT, "the-last-hearth/localization/translations.csv"), encoding="utf-8", newline="") as handle:
            keys = [row[0] for row in csv.reader(handle) if row]
        open(os.path.join(folder, "keys.txt"), "w").write("\n".join(keys))
        out = subprocess.run([godot, "--headless", "--path", folder, "-s", "res://ask.gd", "--", pack, os.path.join(folder, "keys.txt")], capture_output=True, text=True).stdout
    texts = [line.split("\t") for line in out.split("\n") if line.startswith("TEXT\t")]
    assert texts, "the translations did not open:\n" + out[-800:]
    own = [t for t in texts if t[2] in OF_THE_DEMO and look.search(t[3].encode())]
    hits += [("text " + lang, key, said) for _, lang, key, said in texts if key not in OF_THE_DEMO and look.search(said.encode())]
    # What the raw translation file shows is one of the texts read above.
    hits = [h for h in hits if not h[1].endswith(".translation")]
    print("%d files, %d texts read; %d hits" % (count, len(texts), len(hits)))
    for _, lang, key, said in own:
        print("  belongs to the demo: %s %s | %s" % (lang, key, said[:150]))
    for hit in sorted(set(hits)):
        print("  %-8s %s | %s" % (hit[0], hit[1], hit[2][:150]))
    sys.exit(1 if hits else 0)


if __name__ == "__main__":
    main()
