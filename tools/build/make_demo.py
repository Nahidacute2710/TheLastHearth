#!/usr/bin/env python3
"""D6.1: makes the project the demo is exported from: the game without what comes after Mine floor 2.

    python3 -B tools/build/make_demo.py STAGE        (STAGE: a new folder outside the repo)

The repo is only read. In STAGE: scenes, data, pictures and sounds of the later parts are gone, the
tables no longer list them, their texts are out of the translation file, and a class of a later part
that kept code still names is an empty shell with the same outside. Then export STAGE with the preset
"windows_demo" and open the result with tools/build/audit_demo.py.
"""
import collections
import csv
import os
import re
import shutil
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GAME = os.path.join(ROOT, "the-last-hearth")

# Tree sap stays: the Forge names it as the price of the last level.
# Corr is found on Mine floor 3, but his place on the Name Wall shows from the start.
LATER_PEOPLE = "runa|osk|linnet|edda|joss|pell|anselm|dorrin|maeve|halden|hunter"
LATER_ITEMS = ("ash_rye|ash_wolf_meat|honey_wine|lantern_bread|name_soup|night_berry|night_berry_tart|sap_glazed_meat|"
               "smoked_wolf_stew|temple_honey|woodcutter_axe|ash_road_tin|wind_axe|beat_axe")
LATER_ENEMIES = ("ash_alpha|ash_antler|ash_guest|ash_wisp|ash_wolf|baker_\\w+|baker_couple|blind_librarian|brood_mother|drift_lantern|"
                 "elder_root|grey_ember|guard_captain|hollow_burner|hollow_celebrant|hollow_foreman|hollow_keeper|hollow_root|"
                 "hollow_townsfolk|hollow_watchman|lamp_snuffer|lesser_scribe|living_pages|mother_wisp|name_scribe|shield_guard|"
                 "the_breath|torchbearer|watching_statue")
LATER = re.compile(r"""^(
 scenes/dungeon/(forest|ruins|cellar)/ | scenes/dungeon/(ash_forest|ruins|hearth_cellar|ash_fog|lantern|street_lamp|berry_bush|ash_trunk|test_room|sound_page|forest_\w+|ruins_\w+)\. |
 scenes/dungeon/mine/floor_3/ | data/floors/(forest|ruins|cellar|mine_floor_3) |
 scenes/dungeon/world/(campfire|chant|lamp_board|mirror|moonlight|name_stele|procession|sap_flow|statue|supper|wall_read|ysolde|cold_bowl|guild_carv|name_pillar|echo_altar) |
 scenes/enemies/(antler|celebrant|cellar|ruins|foreman/foreman\w*|foreman/hollow\w*)[/.] |
 scenes/enemies/(ash_antler|hollow_foreman|ash_wisp|ash_wolf\w*|hollow_burner|hollow_root|kneel_mark|fire_brand|root_burst|sap_glob|oil_flask)\. |
 scenes/enemies/minibosses/(ash_alpha|brood_mother|coal_egg|coal_hatchling|elder_root|heart_root|lamp_\w+|mother_wisp|pack_ring|root_line|wisp_spark|furrow)\. |
 scenes/interactions/(cellar_\w+|hiring_\w+)\. | scenes/tavern/(dorrin|tavern_after|last_torch)\. |
 scenes/ui/ending/ | scenes/ui/(cellar_panel|fire_postcard|fire_share_row)\. | scenes/main/\w*debug_tools\. | scenes/main/bot_watch\w*\. | scenes/debug/ | scripts/debug/economy_sim\. |
 scripts/world/ending\. | scripts/data/(antler|celebrant|breath)_data\. | resources/tilesets/(tls_)?(forest|ruins)\w*\. | resources/tilesets/tls_mine_f3\. | resources/shaders/ash_fog_trees | data/areas/(ash_forest|ashen_ruins)\. | data/staff/unused |
 assets/environments/(forest|ruins|cellar)/ | assets/environments/mine/rooms/env_mine_room_3_ | assets/environments/mine/solids/\w+_3\.png |
 assets/environments/mine/(env_coal_egg|env_foreman_furnace|env_boss_brazier) | assets/environments/tavern/env_cellar | assets/environments/tavern/env_tavern_(hall_[678]|hall_front_[678]|strings)\.png | assets/tilesets/tls_(forest|ruins|cellar|ash|mine_f3)\w* |
 assets/characters/(ysolde|staff|innkeeper_sit)/ | assets/characters/customers/chr_(ash_hunter|hunter|dorrin|maeve|halden)_ | assets/(characters|enemies)/workers/\w+_worker_(%(people)s)_ |
 assets/enemies/(%(enemies)s)/ | assets/items/itm_(%(items)s)(_placeholder)?\.png | assets/items/held/held_(%(items)s)_\d\.png |
 assets/audio/(music|ambience)/story/ | data/audio/music/(music|ambience)_story\. |
  assets/audio/music/version_b/ | data/audio/music/music_version_b\. |
 data/(items|recipes)/(%(items)s)\. | data/enemies/(%(enemies)s)\. | data/workers/(%(people)s)\. |
 data/customers/(worker_)?(%(people)s)\. | data/dialogue/(customer|bond|worker)_(worker_)?(%(people)s)(_\w+)?\. | data/quests/ash_road\.
)""" % {"people": LATER_PEOPLE, "items": LATER_ITEMS, "enemies": LATER_ENEMIES}, re.X)

## Words that must not be left anywhere: used here to drop texts, and by audit_demo.py.
SPOILERS = re.compile(r"Ysolde|Hơi Thở|Tầng Hầm|Chủ Lễ|The Breath|The Cellar|Celebrant|Hollow Foreman|Quản Đốc Rỗng|Lão Gạc|Ash Antler")
## Texts of the demo itself that hold one of these words: the letter at the end of the mail bag quest is
## signed by her, and one whisper is called "Last Breath".
OF_THE_DEMO = {"LETTER_MAIL_BAG", "QUEST_LOST_MAIL_BAG_RETURN_3", "BLESSING_LAST_BREATH_NAME"}
## Texts only code for a later part asks for, although that code sits in a file of the demo.
NOT_OF_THE_DEMO = {"COOK_LOCKED", "LETTER_FOREMAN", "LETTER_ASH_ROAD", "LETTER_ANTLER", "LETTER_RUINS_OPEN", "BOSS_FIRST_KILL", "BOSS_KILL"}
## Names left in shared code (signals, save keys nobody writes in the demo) get plain ones.
PLAIN = [("celebrant", "area_end_3"), ("Celebrant", "AreaEnd3"), ("CELEBRANT", "AREA_END_3"), ("ysolde", "first_keeper"), ("Ysolde(?=[A-Z])", "FirstKeeper")]
CLASS = re.compile(r"^class_name (\w+)", re.M)
WORD = re.compile(r"\w+")

files, text = [], {}


def rel_files(top):
    for folder, dirs, names in os.walk(top):
        dirs[:] = [d for d in dirs if d not in (".godot", "docs", "__pycache__")]
        for name in names:
            yield os.path.relpath(os.path.join(folder, name), top).replace(os.sep, "/")


def is_later(path):
    return bool(LATER.match(path))


def read(path):
    with open(path, encoding="utf-8") as handle:
        return handle.read()


def write(path, body):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as handle:
        handle.write(body)


def without_comments(code):
    return "\n".join(re.sub(r"(^|\s)#.*", "", line) for line in code.split("\n"))


# --- empty shells of later classes ----------------------------------------------------------------------

def default_for(kind):
    kind = kind.strip()
    table = {"void": "pass", "bool": "return false", "int": "return 0", "float": "return 0.0", "String": 'return ""',
             "StringName": 'return &""', "Vector2": "return Vector2.ZERO", "Vector2i": "return Vector2i.ZERO", "Color": "return Color.WHITE",
             "Rect2": "return Rect2()", "NodePath": 'return NodePath("")', "PackedStringArray": "return PackedStringArray()", "Callable": "return Callable()"}
    if kind in table:
        return table[kind]
    if kind.startswith("Packed"):
        return "return %s()" % kind
    if kind.startswith("Array"):
        return "return []"
    if kind.startswith("Dictionary"):
        return "return {}"
    if "." in kind:
        return "return 0 as " + kind
    return "return null"


def shell_of(code, wanted):
    """The outside of a script: its class, signals, enums and the members whose names are in `wanted`."""
    lines, out, i = without_comments(code).split("\n"), [], 0
    base = re.search(r"^extends (.+)$", code, re.M)
    name = CLASS.search(code)
    if name:
        out.append("class_name " + name.group(1))
    out.append("extends " + (base.group(1).strip() if base else "RefCounted"))
    out.append("## Not in the demo.")
    while i < len(lines):
        line = lines[i]
        i += 1
        if line.startswith("signal "):
            out.append(line)
        elif line.startswith("enum "):
            while "}" not in line:
                line += " " + lines[i].strip()
                i += 1
            out.append(line)
        elif re.match(r"(static )?func ", line):
            while not line.rstrip().endswith(":"):
                line += " " + lines[i].strip()
                i += 1
            fn = re.match(r"(static )?func (\w+)\(", line).group(2)
            if fn in wanted and not fn.startswith("_"):
                kind = re.search(r"->\s*(.+):\s*$", line)
                line = re.sub(r"([(,]\s*)_*([A-Za-z]\w*)(?=\s*:)", r"\1_\2", line)
                out += ["", "", line.rstrip(), "\t" + default_for(kind.group(1) if kind else "void")]
        else:
            var = re.match(r"(?:@export\S*(?:\([^)]*\))? |@onready )?((?:static )?var|const) (\w+)(\s*:\s*([\w\[\], .]+?))?\s*(:?=.*)?$", line)
            if var and var.group(2) in wanted:
                word, member, _, kind, value = var.groups()
                simple = value and re.match(r":?=\s*(-?[\d.]+|true|false|&?\"[\w ]*\"|Vector2\([-\d., ]+\)|Color\([^)]*\)|\[\]|\{\})\s*$", value)
                if simple:
                    out.append("%s %s%s %s" % (word, member, ": " + kind if kind else "", value.strip()))
                elif word == "const":
                    out.append("const %s: Variant = null" % member if not kind else "static var %s: %s" % (member, kind))
                else:
                    out.append("%s %s%s" % (word, member, ": " + kind if kind else ": Variant"))
    if base and base.group(1).strip() == "Control":
        out += ["", "", "func _ready() -> void:", "\thide()  # an open one would take every click"]
    return "\n".join(out) + "\n"


# --- scenes and tables ------------------------------------------------------------------------------------

def sections(body):
    return re.split(r"\n(?=\[(?:ext_resource|sub_resource|resource|node|connection|editable))", body)


def cut_scene(body, gone):
    """Takes `gone` (res:// paths) out of a .tscn / .tres: its lines, the nodes made of it, list entries."""
    ids = {m.group(2) for m in re.finditer(r'\[ext_resource [^\n]*path="res://([^"]+)"[^\n]*? id="([^"]+)"', body) if m.group(1) in gone}
    if not ids:
        return body
    uses = lambda s: any('ExtResource("%s")' % i in s for i in ids)
    dead_nodes, dead_subs, out = [], set(), []
    for part in sections(body):
        head = part.split("\n", 1)[0]
        if head.startswith("[ext_resource") and any('id="%s"' % i in head for i in ids):
            continue
        if head.startswith("[node"):
            parent = re.search(r'parent="([^"]*)"', head)
            name = re.search(r'name="([^"]*)"', head).group(1)
            path = None if parent is None else name if parent.group(1) == "." else parent.group(1) + "/" + name
            made_of_it = uses(head) or any(uses(l) for l in part.split("\n") if l.startswith("script = "))
            if path and (made_of_it or any(path.startswith(d + "/") for d in dead_nodes)):
                dead_nodes.append(path)
                continue
        if head.startswith("[connection") and any('from="%s"' % d in head or 'to="%s"' % d in head for d in dead_nodes):
            continue
        out.append(part)
    body = "\n".join(out)
    for i in ids:
        body = re.sub(r'(, )?ExtResource\("%s"\)(?=[\],])' % re.escape(i), "", body)
        body = re.sub(r"\(\[, ", "([", body)
        body = re.sub(r'\n[^\n]*ExtResource\("%s"\)[^\n]*' % re.escape(i), "", body)
    return body


def keep_subs(body, keep, list_name):
    """Keeps only the sub resources for which keep(section) is true, in the list and in the file."""
    out, dropped = [], []
    for part in sections(body):
        head = part.split("\n", 1)[0]
        if head.startswith("[sub_resource") and not keep(part):
            dropped.append(re.search(r'id="([^"]+)"', head).group(1))
            continue
        out.append(part)
    body = "\n".join(out)
    for i in dropped:
        body = re.sub(r'(, )?SubResource\("%s"\)' % re.escape(i), "", body)
    return re.sub(r"\(\[, ", "([", body), dropped


# --- the whole ---------------------------------------------------------------------------------------------

def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    stage = os.path.abspath(sys.argv[1])
    if stage.startswith(ROOT + os.sep) or (os.path.exists(stage) and os.listdir(stage)):
        sys.exit("STAGE must be a new folder outside the repo: " + stage)
    names = sorted(rel_files(GAME))
    gone = {f for f in names if is_later(re.sub(r"\.(import|uid)$", "", f))}
    # Of the tests only the bots stay: they play STAGE before it is exported (tests/ is never in the pack).
    kept = [f for f in names if f not in gone and (not f.startswith("tests/") or f.startswith(("tests/bot/", "tests/fixtures/")))]
    source = {f: read(os.path.join(GAME, f)) for f in names if f.endswith((".gd", ".tscn", ".tres"))}
    classes = {CLASS.search(b).group(1): f for f, b in source.items() if f.endswith(".gd") and CLASS.search(b)}
    by_file = {f: c for c, f in classes.items()}
    for f in kept:
        target = os.path.join(stage, f)
        os.makedirs(os.path.dirname(target), exist_ok=True)
        shutil.copyfile(os.path.join(GAME, f), target)

    body = {f: source[f] for f in kept if f in source}

    # Tables first, so that what they no longer list needs no shell.
    book = "data/story/story_book.tres"
    body[book], pages = keep_subs(body[book], lambda s: re.search(r'\nid = &"([^"]+)"', s).group(1) in DEMO_PAGES(source), "entries")
    ach = "data/achievements/achievements.tres"
    body[ach], medals = keep_subs(body[ach], lambda s: "in_demo = true" in s, "entries")
    hearth = "data/hearth/hearth_levels.tres"
    body[hearth], _ = keep_subs(body[hearth], lambda s: int(re.search(r"\nlevel = (\d+)", s).group(1)) <= 5, "levels")
    talks = "data/story/tavern_talks.tres"
    body[talks], _ = keep_subs(body[talks], lambda s: not re.search(r'&"(%s)"|requires_flag' % LATER_PEOPLE, s), "talks")

    # Sounds only later code asks for: out of the library, and their files with them.
    library = "data/audio/sfx_library.tres"
    asked = set(re.findall(r'&"(\w+)"', "\n".join(b for f, b in body.items() if not f.startswith("tests/") and f not in (library, "scripts/audio/sfx_library.gd"))))
    asked_later = set(re.findall(r'&"(\w+)"', "\n".join(source[f] for f in source if f in gone)))
    mute = asked_later - asked
    body[library], mute = keep_subs(body[library], lambda s: re.search(r'id="([^"]+)"', s).group(1) not in mute, "sounds")
    body[library] = re.sub(r'\n&"(%s)": [^\n]*' % "|".join(mute), "", body[library])
    body[library] = re.sub(r'&"(%s)"(, )?' % "|".join(mute), "", body[library])
    body["scripts/audio/sfx_library.gd"] = re.sub(r'&"(%s)",?[ ]?' % "|".join(mute), "", body["scripts/audio/sfx_library.gd"])
    for m in list(re.finditer(r'\[ext_resource [^\n]*path="res://([^"]+)" id="([^"]+)"\]\n', body[library])):
        if m.group(1).endswith((".wav", ".ogg")) and 'ExtResource("%s")' % m.group(2) not in body[library]:
            body[library] = body[library].replace(m.group(0), "")
            for end in ("", ".import"):
                if os.path.exists(os.path.join(stage, m.group(1) + end)):
                    os.remove(os.path.join(stage, m.group(1) + end))
            gone.add(m.group(1))

    # What is still named: later classes in kept code, and scripts of later nodes the code talks to.
    needed, shells = set(), {}
    talk_to = {f: without_comments(body[f]) for f in body if f.endswith(".gd")}
    def named_in(code):
        code = re.sub(r'"[^"\n]*"', '""', code)
        return {w for w in WORD.findall(code) if w in classes and classes[w] in gone}
    todo = collections.deque()
    for f, code in talk_to.items():
        for c in named_in(code):
            todo.append((c, f))
        for m in re.finditer(r'(?:preload\(|extends )"res://([^"]+\.gd)"', code):
            if m.group(1) in gone:
                todo.append((m.group(1), f))
    words = set(WORD.findall("\n".join(talk_to.values())))
    from_game = set()
    while todo:
        what, by = todo.popleft()
        path = classes.get(what, what)
        first = path not in shells
        in_game = by in from_game or (by in body and not by.startswith("tests/"))
        if in_game and path not in from_game:
            from_game.add(path)
            first = True
        if not first:
            continue
        first_try = shell_of(source[path], words)
        shells[path] = shell_of(source[path], words | set(WORD.findall(first_try)))
        for c in named_in(shells[path]):
            todo.append((c, path))
    for path, code in shells.items():
        target = path if path in from_game else "tests/shells/" + os.path.basename(path)
        write(os.path.join(stage, target), code)
        gone.discard(path) if target == path else None

    for f in list(body):
        if f.endswith(".gd"):
            if f.startswith("tests/"):
                body[f] = re.sub(r"res://([\w/]+\.gd)", lambda m: "res://tests/shells/" + os.path.basename(m.group(1)) if m.group(1) in gone and m.group(1) in shells else m.group(0), body[f])
            body[f] = cut_code(f, body[f], gone)
        else:
            body[f] = cut_scene(body[f], gone)
    for f in body:
        body[f] = in_plain_words(body[f])
    for path in shells:
        target = os.path.join(stage, path if path in from_game else "tests/shells/" + os.path.basename(path))
        write(target, in_plain_words(read(target)))
    for f, b in body.items():
        if b != source.get(f):
            write(os.path.join(stage, f), b)

    dropped_texts = cut_texts(stage, body, {f: source[f] for f in source if f in gone or f in shells} , source)
    print("files left out: %d   shells in the game: %d   shells for the bots only: %d" % (len([f for f in gone if not f.endswith((".import", ".uid"))]), len(from_game), len(shells) - len(from_game)))
    print("sounds out: %d   " % len(mute), end="")
    print("pages out: %d   medals out: %d   texts out: %d" % (len(pages), len(medals), dropped_texts))


def DEMO_PAGES(source):
    """Pages somebody can find on Mine floors 1 and 2 or in the tavern before that."""
    rooms = "\n".join(b for f, b in source.items() if re.match(r"scenes/dungeon/mine/floor_[12]/|scenes/tavern/|data/(quests|dialogue|enemies)/", f) and not is_later(f))
    return set(WORD.findall(rooms))


def in_plain_words(code):
    for old, new in PLAIN:
        code = re.sub(old, new, code)
    return code


def cut_code(path, code, gone):
    out = []
    for line in code.split("\n"):
        paths = re.findall(r'"res://([^"%]+)"', line)
        lost = [p for p in paths if p in gone]
        if lost:
            if re.match(r'\s*(&?"[^"]*"|[A-Z_]+)\s*:.*,?\s*$', line) and not re.match(r"\s*(const|var|@)", line):
                continue  # one entry of a table
            if not re.match(r"\s*(static |@onready )?(const|var|func)\b", line):
                line = re.sub(r'preload\("res://(%s)"\),? ?' % "|".join(map(re.escape, lost)), "", line).rstrip()
                if not line:
                    continue
            line = re.sub(r'preload\("res://(%s)"\)' % "|".join(map(re.escape, lost)), "null", line)
        out.append(line)
    code = "\n".join(out)
    if path == "scripts/data/worker_db.gd":
        code = re.sub(r'&"(%s)",?[ ]?' % LATER_PEOPLE, "", code)
    return code


def cut_texts(stage, body, later, source):
    path = os.path.join(stage, "localization/translations.csv")
    with open(path, encoding="utf-8", newline="") as handle:
        rows = list(csv.reader(handle))
    used = set(WORD.findall("\n".join(b for f, b in body.items() if not f.startswith("tests/"))))
    later_words = set(WORD.findall("\n".join(later.values()))) | set(WORD.findall("\n".join(source[f] for f in ("data/story/story_book.tres", "data/achievements/achievements.tres", "data/hearth/hearth_levels.tres", "data/story/tavern_talks.tres"))))
    enemies = "|".join(LATER_ENEMIES.replace("baker_\\\\w+", "baker").split("|")).upper()
    people = LATER_PEOPLE.upper()
    made = re.compile(r"^(ADVICE_(%s|FOREST|RUINS|CELLAR)|(ECHO|CALL|ENDING_DO|NAME_WALL)_(%s|PAGES)\w*|(ECHO|CALL|ENDING_DO)_\w+|SHARE_\d|YSOLDE_\w+|CELEBRANT_\w+|CELLAR_\w+|DOC_CELLAR_\w+|SNUFFER_\w+|ANTLER_\w+|CAPTAIN_\w+|TORCH_POLE_\w+|MOTHER_CORE_\w+|MAREN_HINT_(CORE|TREES|FIRE_RING|TORCH)|BOSS_LOOP_(TREES|FIRE_RING|SHARE)|RUINS_\w+|SKILL_\w+_AWAKE|BRANCH_(WIND|BEAT)_AXE\w*)$" % (enemies, people))
    medals = set(re.findall(r'\nid = &"(\w+)"', body["data/achievements/achievements.tres"]))
    keep, dropped = [rows[0]], []
    for row in rows[1:]:
        key = row[0] if row else ""
        medal = re.match(r"ACH_(\w+)_(NAME|TEXT)$", key)
        lose = bool(made.match(key)) or (medal and medal.group(1).lower() not in medals) or (key not in used and key in later_words)
        if key in NOT_OF_THE_DEMO:
            lose = True
        elif key in used and not made.match(key):
            lose = False
        if not lose and key not in OF_THE_DEMO and SPOILERS.search(" ".join(row)):
            lose = True
            print("  text still used but about a later part:", key, "|", row[1][:70])
        (dropped if lose else keep).append(row)
    with open(path, "w", encoding="utf-8", newline="") as handle:
        csv.writer(handle, lineterminator="\n").writerows(keep)
    return len(dropped)


if __name__ == "__main__":
    main()
