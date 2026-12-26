"""D2 (E): the rooms of the Ash Forest, one screen each (40 x 22 tiles, 16 px).

Same words as tools/mine/rooms.py (carve, rock, rough, solid, pits, marks, props, traps, floor, mats,
land, lights, decor, intent, why). Read by tools/gen_forest_floors.py (scenes, floor data,
docs/redesign/FOREST_ROOMS.md) and tools/pixel_art/paint_forest_rooms.py (the painted rooms).

What is not carved open is thicket: trees. `pits` are streams of sap, ravines and the pond: nobody
walks there, wisps and sparks fly over; the gap between two of them is a bridge, named in `bridges`
(x, y, w, h). Marks: W wolf pack, w one wolf, O ash root, S ash wisp, B hollow burner, K fallen trunk,
Y night berries, M mushrooms at the foot of a tree, L lantern post, A the Ash Antler.
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mine"))
import importlib.util  # noqa: E402

_spec = importlib.util.spec_from_file_location("mine_rooms", os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mine", "rooms.py"))
_mine = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_mine)
W, H = _mine.W, _mine.H
size_of, origin_of, door_side, doors_of = _mine.size_of, _mine.origin_of, _mine.door_side, _mine.doors_of
FIGHT, PUZZLE, REST, STORY, REWARD = _mine.FIGHT, _mine.PUZZLE, _mine.REST, _mine.STORY, _mine.REWARD
WARM, COLD, EMBER, MOSS, DAY, SOUL = "warm", "cold", "ember", "moss", "day", "soul"
AMBER, MOON = "amber", "moon"
ITEM_IDS = {"ember": "ember_coal", "berry": "night_berry", "wood": "ash_wood", "sap": "tree_sap", "meat": "ash_wolf_meat"}


def items(*pairs):
    return {"items": ["res://data/items/%s.tres" % ITEM_IDS[k] for k, _ in pairs], "counts": [n for _, n in pairs]}


def ell(cx, cy, rx, ry):
    return ("ell", cx, cy, rx, ry)


# Clearings. Never a box: a glade, a bend, a road with bays, a ring around a copse.
GLADE = [ell(19.5, 11.5, 17, 8.4)]
ROUND = [ell(19.5, 11.5, 13, 8.2)]
BEND = [ell(11, 8.6, 10, 5.4), ell(28, 14, 10.5, 5.4), ell(19.5, 11.5, 9, 6.4)]
BEND_UP = [ell(11, 14, 10, 5.4), ell(28, 8.8, 10.5, 5.4), ell(19.5, 11.5, 9, 6.4)]
ROAD = [("rect", 1, 8, 38, 14), ell(9.5, 8, 7, 4), ell(29.5, 14.5, 8, 4.4), ell(20, 12, 9, 6.6)]
ROAD_B = [("rect", 1, 8, 38, 14), ell(9.5, 14.5, 7, 4), ell(29.5, 8, 8, 4), ell(20, 11, 9, 6.6)]
THREE = [ell(9.5, 11.5, 8, 6.6), ell(20.5, 8.8, 8, 5.4), ell(30, 13, 8.4, 6.2)]
NOOK = [ell(19.5, 12, 12, 6.6)]
ARENA = [ell(19.5, 11.5, 18, 8.8), ("rect", 5, 5, 34, 18)]


def stairs(x, y, target, down):
    return ("stairs", (x, y), {"level_id": "forest", "target_floor": target, "target_spawn": "entrance" if down else "from_below", "going_down": down})


def miniboss(kind, flag, key, grants, notes, **extra):
    values = {"enemy_scene": "res://scenes/enemies/minibosses/%s.tscn" % kind, "flag_id": flag, "health_factor": 1.0, "size_factor": 1.25,
              "name_key": key, "grants": grants, "notes": notes}
    values.update(extra)
    return ("miniboss", (20, 11), values)


def room(cell, name, intent, carve, floor, land, marks, why, rough=2, mats=(), solid=(), props=(), traps=(), lights=(), decor=(), pits=(), bridges=(), rock=(), **more):
    return dict(more, cell=cell, name=name, intent=intent, carve=list(carve), rock=list(rock), rough=rough, floor=floor, land=land, marks=list(marks), why=why,
                mats=list(mats), solid=list(solid), props=list(props), traps=list(traps), lights=list(lights), decor=list(decor), pits=list(pits), bridges=list(bridges))


TREE, SPORE, SAP, OIL = "prop", "gas", "pool", "keg"
DEAD = {"look": "tree"}
PUFF = {"look": "spore"}


def sap(w, h):
    return {"look": "sap", "extent": (w, h)}


F1 = {
    "R1-01": room((0, 0), "Cổng rừng", REST, ROAD, "ash", ("forest_gate", 24, 3, 8, 4), [("Y", 32, 16)],
        "Cổng gỗ của người giữ rừng còn đứng, tấm biển cháy mất một nửa. Lối về quán ở sau lưng.",
        mats=[("path", "rect", 0, 9, 39, 13)], solid=[("fence", 6, 16, 4, 1), ("stump", 13, 5, 2, 2)], props=[("camp", (16, 7), {"floor_number": 1})],
        lights=[(4, 6, DAY, 150), (16, 7, WARM, 120), (28, 8, WARM, 80)], decor=[("sign", 21, 6), ("embers", 30, 15)]),
    "R1-02": room((1, 0), "Hàng cây cháy", FIGHT, BEND, "char", ("burnt_oak", 24, 4, 6, 4), [("W", 25, 14), ("K", 8, 7), ("L", 13, 5)],
        "Bầy sói đầu tiên. Hai khoảng trống nối nhau bằng một chỗ thắt: đứng ở đó thì chỉ một con vào được mỗi lần.",
        mats=[("ash", "ell", 27, 14, 8, 3.6)], solid=[("tree", 18, 14, 2, 1), ("boulder", 32, 14, 2, 2)], traps=[(TREE, 16, 9, DEAD)],
        lights=[(27, 7, EMBER, 120), (9, 9, EMBER, 70)], decor=[("embers", 26, 16), ("embers", 12, 10)]),
    "R1-03": room((2, 0), "Đường của người đưa thư", STORY, ROAD_B, "ash", ("mail_wagon", 24, 4, 7, 3), [("S", 12, 12), ("Y", 7, 16), ("K", 33, 6), ("L", 20, 5), ("M", 27, 14)],
        "Xe thư đổ bên đường, thư từ rải trong tro. Đốm Tro đầu tiên lượn quanh cột đèn: thắp đèn thì nó dịu lại.",
        mats=[("path", "rect", 0, 9, 39, 13)], solid=[("crates", 32, 14, 3, 2)], lights=[(27, 7, WARM, 110), (8, 13, EMBER, 70)],
        decor=[("letters", 23, 9), ("letters", 28, 12)], quest=True),
    "R1-04": room((3, 0), "Vòng đèn của Y.", PUZZLE, ROUND, "ash", ("star_stone", 17, 3, 6, 3), [],
        "Khoảng tròn trống để nhìn rõ năm cột đèn quanh tảng đá có ngôi sao. Cột mang dấu gạch chéo là bẫy.", rough=1,
        mats=[("grass", "ell", 19.5, 11.5, 8, 4.6)], props=[("lanterns", (20, 11), {"mode": 2, "flag_id": "puzzle_r1_04", "reward_flag": "key_lantern_mark",
            "part_offsets": [(-136, -24), (-72, 64), (0, -56), (72, 64), (136, -24)], "part_symbols": [2, 0, 4, 3, 1],
            "solution": [1, 2, 3, 4], "trap_symbol": 0, "trap_count": 2, "trap_scene": "res://scenes/enemies/ash_wolf.tscn"}),
            ("chest", (25, 6), {"key": "key_lantern_mark", "grants": ["blueprint_woodcutter_axe"], "notes": ["ITEM_BLUEPRINT_AXE"], **items(("ember", 4))})],
        lights=[(20, 7, MOON, 120)], decor=[("candles", 16, 7), ("candles", 24, 7)]),
    "R1-05": room((0, 1), "Bãi gỗ đốn", FIGHT, GLADE, "char", ("log_pile", 7, 4, 8, 3), [("B", 26, 9), ("w", 13, 14), ("Y", 33, 14), ("L", 23, 4), ("K", 9, 9)],
        "Người Đốt Rừng đầu tiên, giữa những khúc gỗ chưa kịp chở đi. Gốc cây chắn được luồng dầu.",
        mats=[("ash", "ell", 26, 11, 8, 4)], solid=[("stump", 17, 9, 2, 2), ("stump", 27, 14, 2, 2), ("log", 8, 13, 4, 1)],
        props=[("chest", (33, 8), items(("ember", 3), ("berry", 2)))], traps=[(OIL, 20, 15, {})], lights=[(11, 8, EMBER, 90), (31, 7, WARM, 80)], decor=[("embers", 22, 12), ("axe", 16, 7)]),
    "R1-06": room((1, 1), "Hang sói", FIGHT, [ell(19.5, 12, 17, 7.6), ell(20, 7, 6, 4)], "ash", ("wolf_rock", 24, 4, 9, 4), [("W", 27, 12), ("O", 10, 8), ("L", 7, 11), ("M", 8, 14), ("M", 20, 15)],
        "Mỏm đá có hang và xương thú. Rễ canh lối hẹp bên trái, sói tới từ bên phải.",
        solid=[("boulder", 15, 14, 3, 2), ("tree", 31, 14, 2, 1)], traps=[(TREE, 19, 8, DEAD)], lights=[(28, 9, COLD, 110), (9, 13, EMBER, 80)], decor=[("bones", 26, 9), ("bones", 22, 15)]),
    "R1-07": room((2, 1), "Bia người giữ rừng", REST, NOOK, "ash", ("ranger_cairn", 24, 5, 5, 3), [("K", 27, 16), ("M", 13, 11)],
        "Đống đá xếp tay, trên cùng là một ngọn đèn nhỏ vẫn cháy. Bàn thờ và chỗ ngồi, không có quái.", rough=1,
        mats=[("grass", "ell", 19.5, 11.5, 8, 4)], solid=[("log", 12, 14, 4, 1)], props=[("altar", (20, 7), {})],
        lights=[(20, 8, WARM, 140), (27, 7, WARM, 80)], decor=[("candles", 17, 7), ("candles", 23, 7)]),
    "R1-08": room((3, 1), "Xe dầu nhà Vael", FIGHT, BEND_UP, "char", ("oil_cart", 24, 4, 8, 3), [("B", 28, 10), ("B", 13, 15), ("Y", 6, 14), ("L", 20, 6)],
        "Xe dầu mang dấu lửa trong vòng tròn. Hai Người Đốt Rừng và nhiều thùng: chỗ dạy rằng lửa của họ đốt được cả họ.",
        solid=[("barrels", 33, 11, 3, 2), ("tree", 18, 13, 2, 1)], props=[("chest", (8, 11), items(("wood", 3), ("ember", 2)))],
        traps=[(OIL, 24, 9, {}), (OIL, 16, 12, {})], lights=[(28, 7, EMBER, 120), (9, 13, EMBER, 80)], decor=[("oil", 25, 12), ("oil", 12, 13), ("banner", 33, 6)]),
    "R1-09": room((2, 2), "Bầy hươu hóa tro", STORY, GLADE, "ash", ("stag_bones", 23, 4, 9, 3), [("O", 26, 12), ("S", 12, 13), ("K", 8, 8), ("L", 14, 5), ("M", 25, 8)],
        "Những con hươu chết đứng thành tượng tro, đầu quay về phía lõi rừng.",
        mats=[("drift", "ell", 14, 14, 7, 3)], solid=[("ash_deer", 9, 14, 2, 1), ("ash_deer", 30, 14, 2, 1), ("ash_deer", 21, 14, 2, 1)],
        traps=[(SPORE, 18, 11, PUFF)], lights=[(19, 7, COLD, 120), (31, 9, EMBER, 80)], decor=[("embers", 11, 15)]),
    "R1-10": room((1, 2), "Đỉnh Tru", FIGHT, ARENA, "ash", ("howl_rock", 15, 3, 10, 3), [("L", 6, 7)],
        "Sàn trống dưới mỏm đá nơi Sói Đầu Đàn tru. Bốn góc rừng thưa là chỗ bầy của nó chạy ra.", rough=1,
        mats=[("char", "ell", 19.5, 12, 12, 5)], props=[miniboss("ash_alpha", "miniboss_r1_10", "MINIBOSS_ASH_ALPHA", ["key_ash_bark", "skill:orbit_lantern"],
            ["ITEM_KEY_ASH_BARK", "SKILL_ORBIT_LANTERN"], **items(("meat", 2))), ("warmth", (6, 15), {"look": "coals"})], lights=[(20, 6, MOON, 150), (6, 15, EMBER, 80), (34, 14, EMBER, 80)], decor=[("bones", 9, 16), ("bones", 31, 6)]),
    "R1-11": room((0, 2), "Tuần của Runa", FIGHT, ROAD, "char", ("watch_tower", 24, 2, 5, 5), [("B", 24, 11), ("w", 15, 13), ("Y", 7, 7), ("L", 14, 5), ("K", 29, 14)],
        "Chòi canh cháy dở. Runa vẫn đi tuần đúng lối mòn dưới chân chòi, thổi còi gọi sói như ngày trước gọi chó.",
        mats=[("path", "rect", 0, 9, 39, 13)], solid=[("fence", 8, 16, 4, 1), ("stump", 31, 15, 2, 2)], traps=[(TREE, 20, 15, DEAD)],
        lights=[(26, 8, WARM, 100), (10, 8, EMBER, 80)], decor=[("embers", 30, 13)]),
    "R1-12": room((1, 3), "Bậc rễ xuống dốc", FIGHT, BEND, "ash", ("root_steps", 25, 9, 8, 4), [("B", 12, 9), ("O", 20, 13), ("K", 7, 7), ("L", 17, 6), ("M", 29, 16)],
        "Rễ cây thành bậc thang dẫn xuống Đường Tro. Ánh vàng của hàng đèn hắt lên từ dưới.",
        solid=[("boulder", 20, 16, 2, 2)], props=[stairs(29, 14, 2, True)], lights=[(29, 13, WARM, 130), (9, 8, EMBER, 80)], decor=[("embers", 13, 11)]),
    "R1-13": room((2, -1), "Nhà cháy", STORY, NOOK, "char", ("burnt_house", 12, 4, 13, 4), [("S", 27, 13), ("L", 9, 12)],
        "Khung nhà cháy đen, bậc cửa còn đôi giày trẻ con. Đốm Tro lượn trong khung cửa sổ.", rough=1,
        solid=[("well", 27, 14, 2, 2)], props=[("note", (19, 10), {"flag_id": "doc_burnt_doorstep", "title_key": "DOC_BURNT_DOORSTEP"})],
        lights=[(18, 9, EMBER, 120), (27, 9, COLD, 70)], decor=[("shoes", 21, 9), ("embers", 14, 10)]),
    "R1-S": room((0, 3), "Bàn của người chép lệnh", STORY, NOOK, "ash", ("vael_tent", 22, 5, 8, 3), [],
        "Lều của người ghi biên bản đốt rừng, sau vách rễ khô.", rough=1, props=[("note", (17, 11), {"flag_id": "doc_forest_burning", "title_key": "DOC_FOREST_BURNING"}),
            ("chest", (25, 11), items(("ember", 6)))], lights=[(24, 9, WARM, 120)], decor=[("banner", 14, 6)], secret=True),
    "R1-G": room((4, 1), "Mỏm sau vực", REWARD, NOOK, "ash", ("fallen_giant", 12, 5, 12, 2), [],
        "Cây đổ bắc qua mép vực: phần thưởng cho Bước Tro đã Thức Tỉnh.", props=[("chest", (21, 11), items(("ember", 6), ("wood", 8), ("berry", 3)))],
        lights=[(20, 9, DAY, 130)], decor=[("embers", 25, 13)], secret=True),
}
F1_LINKS = [
    ("R1-01", "R1-02", "OPEN", "", True), ("R1-02", "R1-03", "OPEN", "", False), ("R1-03", "R1-04", "OPEN", "", False),
    ("R1-04", "R1-08", "OPEN", "", False), ("R1-08", "R1-07", "OPEN", "", False), ("R1-01", "R1-05", "OPEN", "", False),
    ("R1-02", "R1-06", "OPEN", "", True), ("R1-06", "R1-07", "OPEN", "", True), ("R1-07", "R1-09", "OPEN", "", True),
    ("R1-09", "R1-10", "OPEN", "", True), ("R1-10", "R1-11", "OPEN", "", False), ("R1-11", "R1-05", "ONE_WAY", "", False),
    ("R1-10", "R1-12", "KEY_GATE", "key_ash_bark", True), ("R1-03", "R1-13", "OPEN", "", False),
    ("R1-11", "R1-S", "SKILL", "dry_roots", False), ("R1-08", "R1-G", "SKILL", "wide_chasm", False),
]

F2 = {
    "R2-01": room((0, 0), "Trạm đèn đầu đường", REST, ROAD, "ashsnow", ("road_gate", 24, 3, 8, 4), [],
        "Hai trụ đá và hàng đèn đầu tiên. Tro rơi như tuyết. Từ đây đèn cách đều nhau, đếm được.",
        mats=[("cobble", "rect", 0, 9, 39, 13)], props=[("camp", (18, 7), {"floor_number": 2, "flag_id": "camp_2"}), stairs(8, 8, 1, False)],
        lights=[(18, 8, WARM, 130), (31, 8, WARM, 90)], decor=[("post", 13, 7), ("post", 34, 15)]),
    "R2-02": room((1, 0), "Đèn thứ nhất", FIGHT, ROAD_B, "ashsnow", ("milestone", 9, 4, 4, 3), [("W", 26, 11), ("K", 33, 6), ("L", 20, 6)],
        "Đường thẳng, ít chỗ nấp: bầy sói chạy hai bên lề. Cột mốc khắc số 1.",
        mats=[("cobble", "rect", 0, 9, 39, 13)], solid=[("fence", 24, 15, 4, 1), ("boulder", 14, 15, 2, 2)], lights=[(20, 8, WARM, 90), (11, 8, COLD, 80)], decor=[("post", 30, 7), ("post", 7, 16)]),
    "R2-03": room((2, 0), "Cầu trên khe tro", FIGHT, GLADE, "ashsnow", ("ravine", 23, 3, 5, 6), [("B", 31, 9), ("S", 11, 8), ("S", 31, 13), ("L", 8, 13)],
        "Khe sâu cắt ngang đường, chỉ một cây cầu gỗ. Dụ Người Đốt Rừng lên cầu hay để họ châm dầu ở đầu cầu.", land_pit=True, pits=[(23, 14, 5, 6)], bridges=[(23, 9, 5, 5)],
        mats=[("cobble", "rect", 0, 9, 39, 13)], lights=[(10, 9, WARM, 80), (29, 10, WARM, 100), (20, 6, COLD, 90)], decor=[("post", 15, 8), ("post", 30, 15)]),
    "R2-04": room((3, 0), "Đếm đèn", PUZZLE, ROUND, "ashsnow", ("lamp_tree", 16, 3, 8, 3), [],
        "Bốn phiến đá quanh cây treo đèn, mỗi phiến có một, hai, ba, bốn vạch. Đi theo thứ tự đứa nhỏ từng đếm.", rough=1,
        mats=[("cobble", "ell", 19.5, 12, 7, 4.4)], props=[("plates", (20, 12), {"mode": 3, "flag_id": "puzzle_road_lamps", "reward_flag": "key_road_bell",
            "part_offsets": [(88, -28), (-88, 34), (-88, -28), (88, 34)], "part_symbols": [3, 1, 4, 2], "solution": [1, 2, 3, 4], "fail_spawns_trap": True,
            "trap_scene": "res://scenes/enemies/ash_wisp.tscn"}), ("chest", (26, 6), {"key": "key_road_bell", "flag_id": "chest_road_bell", "grants": ["mem_forest_1"], "notes": ["MEM_FOREST_1"], **items(("ember", 5), ("wood", 3))})],
        lights=[(20, 7, WARM, 150)], decor=[("post", 11, 15), ("post", 29, 15)]),
    "R2-05": room((1, 1), "Lều người vá đường", FIGHT, BEND_UP, "ashsnow", ("road_works", 24, 4, 8, 3), [("B", 27, 10), ("O", 12, 14), ("L", 19, 6), ("K", 31, 9), ("M", 8, 15)],
        "Osk vẫn vá con đường, viên này rồi viên kia. Đá lát xếp thành đống là chỗ nấp, và là thứ ông ném.",
        mats=[("cobble", "ell", 26, 11, 9, 3.4)], solid=[("stones", 15, 12, 3, 2), ("stones", 31, 12, 3, 2)], lights=[(28, 7, WARM, 110), (11, 13, WARM, 70)], decor=[("shovel", 23, 8), ("post", 7, 12)]),
    "R2-06": room((2, 1), "Chuông sương", FIGHT, THREE, "ashsnow", ("bell_post", 23, 3, 5, 4), [("B", 21, 9), ("W", 30, 13), ("L", 6, 11)],
        "Tháp chuông gọi người lạc trong sương. Ba khoảng trống nối nhau: chọn chỗ đánh trước khi sói vòng ra sau.",
        solid=[("tree", 15, 13, 2, 1), ("tree", 24, 11, 2, 1)], traps=[(TREE, 12, 9, DEAD)], lights=[(20, 7, WARM, 100), (30, 11, WARM, 80), (8, 12, WARM, 70)], decor=[("post", 11, 15), ("post", 33, 9)]),
    "R2-07": room((3, 1), "Trạm thu phí bỏ hoang", FIGHT, BEND, "ashsnow", ("toll_house", 24, 3, 9, 4), [("B", 28, 13), ("B", 11, 9), ("Y", 34, 14), ("L", 17, 7), ("K", 7, 8)],
        "Trạm gác của nhà Vael chắn ngang đường. Lính đốt rừng còn ngồi đó, chờ lệnh.",
        mats=[("cobble", "rect", 0, 9, 39, 13)], solid=[("barrels", 20, 14, 3, 2), ("fence", 7, 12, 4, 1)], traps=[(OIL, 24, 11, {})], lights=[(28, 8, WARM, 110), (9, 9, EMBER, 70)], decor=[("banner", 22, 6), ("post", 34, 11)]),
    "R2-08": room((0, 1), "Cây đèn cuối vườn", REWARD, ROUND, "ashsnow", ("orchard", 8, 4, 9, 3), [("Y", 12, 9), ("Y", 27, 9), ("Y", 14, 15), ("S", 24, 13), ("L", 30, 11), ("M", 20, 14)],
        "Vườn quả mọng mọc hoang bên đường. Đốm Tro ngủ giữa các bụi.", lights=[(19, 8, MOSS, 120), (28, 13, WARM, 70)], decor=[("post", 9, 12)]),
    "R2-09": room((2, 2), "Quán nghỉ dưới cây", REST, NOOK, "ashsnow", ("shelter", 8, 5, 9, 3), [("K", 28, 15), ("M", 13, 13), ("M", 24, 14)],
        "Mái che nhỏ cho người đi đường: ghế, ấm nước nguội, bàn thờ. Chỗ thở trước Kẻ Tắt Đèn.", rough=1,
        mats=[("cobble", "ell", 19.5, 12, 7, 3.6)], solid=[("log", 14, 15, 4, 1)], props=[("altar", (25, 8), {})], lights=[(16, 8, WARM, 130), (25, 9, WARM, 90)], decor=[("candles", 23, 8), ("post", 30, 10)]),
    "R2-10": room((1, 2), "Bùng binh bốn đèn", FIGHT, ARENA, "ashsnow", ("lamp_column", 17, 3, 6, 3), [],
        "Bốn cột đèn ở bốn góc sân lát đá. Đèn nào tắt thì góc đó là của hắn. Thắp lại cả bốn để hắn lộ ra.", rough=1,
        mats=[("cobble", "ell", 19.5, 12, 14, 6)], props=[miniboss("lamp_snuffer", "miniboss_snuffer", "MINIBOSS_LAMP_SNUFFER", ["key_lamp_hook"], ["ITEM_KEY_LAMP_HOOK"], **items(("wood", 3)))],
        lights=[(20, 7, COLD, 130)], decor=[]),
    "R2-11": room((0, 2), "Hố bánh xe", FIGHT, GLADE, "ashsnow", ("sunk_wagon", 23, 5, 7, 4), [("W", 13, 12), ("O", 26, 13), ("K", 8, 8), ("L", 20, 5)],
        "Xe chở đèn sụp xuống đường, đèn vỡ lăn khắp nơi. Vũng nước tro làm cả hai bên chậm lại.",
        solid=[("boulder", 17, 14, 3, 2)], traps=[(SAP, 14, 15, {"look": "water", "extent": (46, 18)})], lights=[(26, 9, WARM, 100), (10, 10, COLD, 80)], decor=[("post", 33, 12), ("glass", 22, 11)]),
    "R2-12": room((1, 3), "Ngã ba xuống đầm", FIGHT, ROAD_B, "ashsnow", ("root_steps", 25, 9, 8, 4), [("O", 12, 13), ("S", 20, 14), ("S", 20, 8), ("L", 6, 13), ("M", 26, 8)],
        "Hết đường lát. Đất mềm dần, mùi nhựa cây bay lên từ dưới.",
        mats=[("cobble", "rect", 0, 9, 18, 13), ("mud", "ell", 28, 14, 9, 4)], props=[stairs(29, 14, 3, True)], lights=[(29, 13, AMBER, 130), (9, 9, WARM, 80)], decor=[("post", 15, 7)]),
    "R2-13": room((4, 0), "Sổ của người thắp đèn", STORY, NOOK, "ashsnow", ("lamp_shed", 13, 4, 10, 4), [("K", 28, 14)],
        "Kho của người thắp đèn: thang, can dầu, chụp đồng treo trên vách. Cuốn sổ ghi từng ngọn, và một cái bóng nhỏ hay đi cùng.", rough=1,
        props=[("note", (18, 11), {"flag_id": "doc_lamplighter_log", "title_key": "DOC_LAMPLIGHTER_LOG"}), ("chest", (26, 10), items(("ember", 4), ("berry", 2)))], lights=[(18, 9, WARM, 120)], decor=[("ladder", 25, 7), ("post", 11, 13)]),
    "R2-V": room((4, 1), "Trại lính đốt rừng", STORY, NOOK, "char", ("vael_tent", 14, 4, 10, 4), [],
        "Sau cổng Ấn Hội: lều chỉ huy, bản lệnh còn dấu sáp.", rough=1, props=[("note", (19, 11), {"flag_id": "doc_forest_order", "title_key": "DOC_FOREST_ORDER"}), ("chest", (25, 11), items(("wood", 6)))],
        solid=[("barrels", 11, 13, 3, 2)], lights=[(19, 9, EMBER, 120)], decor=[("banner", 12, 6), ("oil", 16, 14)]),
    "R2-S": room((3, 2), "Chiếc đèn của Y.", STORY, NOOK, "ashsnow", ("lamp_grave", 10, 5, 7, 3), [],
        "Cột đèn thứ mười ba, đứng một mình. Dưới chân có một cây đèn xách tay.", rough=1, props=[("note", (19, 11), {"flag_id": "relic_ysolde_lantern", "title_key": "RELIC_YSOLDE_LANTERN"}),
            ("chest", (26, 11), items(("ember", 6)))], lights=[(19, 8, WARM, 140)], decor=[("candles", 16, 9), ("candles", 23, 9)], secret=True),
}
F2_LINKS = [
    ("R2-01", "R2-02", "OPEN", "", True), ("R2-02", "R2-03", "OPEN", "", False), ("R2-03", "R2-04", "OPEN", "", False), ("R2-02", "R2-05", "OPEN", "", True),
    ("R2-05", "R2-06", "OPEN", "", True), ("R2-03", "R2-06", "OPEN", "", False), ("R2-04", "R2-07", "OPEN", "", False), ("R2-07", "R2-06", "OPEN", "", False),
    ("R2-06", "R2-09", "OPEN", "", True), ("R2-09", "R2-10", "OPEN", "", True), ("R2-10", "R2-12", "KEY_GATE", "key_lamp_hook", True),
    ("R2-10", "R2-11", "OPEN", "", False), ("R2-11", "R2-08", "OPEN", "", False), ("R2-08", "R2-01", "ONE_WAY", "", False), ("R2-04", "R2-13", "OPEN", "", False),
    ("R2-07", "R2-V", "KEY_GATE", "key_guild_seal", False), ("R2-07", "R2-S", "SKILL", "ash_pit", False),
]

F3 = {
    "R3-01": room((0, 0), "Bến đầm", REST, ROAD, "moss", ("boat_landing", 24, 4, 8, 3), [],
        "Sàn gỗ nổi trên đầm nhựa, chiếc thuyền con mắc trong hổ phách. Lửa trại sưởi được một góc.",
        mats=[("boards", "rect", 8, 8, 21, 14)], props=[("camp", (20, 7), {"floor_number": 3, "flag_id": "camp_3"}), stairs(8, 8, 2, False)],
        solid=[("ferns", 33, 14, 3, 1)], lights=[(20, 8, WARM, 120), (28, 8, AMBER, 110)], decor=[("reeds", 29, 16), ("drip", 14, 5)]),
    "R3-02": room((1, 0), "Suối nhựa", FIGHT, GLADE, "moss", ("sap_stream", 13, 2, 4, 7), [("O", 24, 9), ("w", 29, 14), ("K", 7, 9), ("L", 8, 13), ("M", 30, 8)],
        "Suối nhựa đặc chảy qua giữa, một cầu gỗ. Rễ Tro mọc bên kia cầu.", land_pit=True, pits=[(13, 14, 4, 6)], bridges=[(13, 9, 4, 5)],
        props=[("carving", (31, 7), {"flag_id": "doc_hearthkeeper_carving_2", "text_key": "DOC_HEARTHKEEPER_CARVING_2"})], solid=[("roots", 21, 14, 3, 2)],
        lights=[(15, 6, AMBER, 120), (28, 10, AMBER, 80)], decor=[("reeds", 11, 15), ("glow_caps", 33, 13)]),
    "R3-03": room((2, 0), "Vòm rễ", FIGHT, BEND, "mud", ("root_arch", 23, 3, 10, 4), [("W", 27, 13), ("S", 9, 8), ("Y", 34, 15), ("L", 17, 6), ("K", 11, 10)],
        "Rễ khổng lồ uốn thành vòm qua đầu. Sói chạy dưới vòm, đốm sáng treo ở trên.",
        mats=[("moss", "ell", 10, 9, 7, 3.6)], solid=[("roots", 15, 13, 3, 2)], traps=[(SPORE, 21, 10, PUFF)], lights=[(28, 9, AMBER, 110), (9, 9, MOSS, 90)], decor=[("drip", 12, 5), ("glow_caps", 32, 16)]),
    "R3-04": room((0, 1), "Ba dòng nhựa", PUZZLE, ROUND, "mud", ("sap_tree", 9, 3, 8, 3), [],
        "Cây chảy nhựa và ba máng gỗ. Xoay máng cho nhựa về khuôn để đúc chìa.", rough=1,
        mats=[("boards", "ell", 19.5, 12, 8, 4.4)], props=[("sap", (20, 12), {"flag_id": "puzzle_r2_04", "reward_flag": "key_sap_mold"}),
            ("chest", (28, 8), {"key": "key_sap_mold", "flag_id": "chest_r2_04_1", "grants": ["recipe_sap_glazed"], "notes": ["ITEM_RECIPE_SAP_GLAZED"], **items(("ember", 5), ("sap", 2))})],
        lights=[(20, 7, AMBER, 140)], decor=[("drip", 14, 5), ("reeds", 9, 14)]),
    "R3-05": room((1, 1), "Bàn thờ trên gò", REST, NOOK, "moss", ("amber_shrine", 12, 5, 6, 3), [("Y", 28, 14), ("M", 14, 13)],
        "Gò khô giữa đầm. Ánh lửa nằm im trong khối hổ phách.", rough=1, props=[("altar", (21, 8), {})], solid=[("log", 22, 15, 4, 1)],
        lights=[(21, 9, WARM, 130), (15, 8, AMBER, 90)], decor=[("candles", 19, 8), ("candles", 23, 8), ("glow_caps", 28, 9)]),
    "R3-06": room((2, 1), "Hai cây cầu", FIGHT, [ell(19.5, 11.5, 18, 8.6)], "moss", ("sap_pond", 13, 7, 5, 8), [("O", 20, 11), ("S", 32, 8), ("S", 7, 14), ("K", 33, 14), ("L", 8, 8)],
        "Hai vũng nhựa lớn chừa một dải đất và hai lối vòng. Rễ Tro giữ dải đất ở giữa.", land_pit=True, pits=[(23, 7, 5, 8)], bridges=[],
        solid=[("ferns", 18, 5, 4, 1)], lights=[(15, 11, AMBER, 110), (25, 11, AMBER, 110)], decor=[("reeds", 12, 16), ("reeds", 28, 6)]),
    "R3-07": room((1, 2), "Sói trong hổ phách", STORY, THREE, "mud", ("amber_block", 22, 3, 7, 4), [("W", 28, 13), ("Y", 7, 14), ("L", 12, 6)],
        "Con sói bị nhựa nuốt từ lâu, vẫn còn đang chạy. Bầy của nó không rời chỗ này.",
        solid=[("tree", 15, 13, 2, 1), ("roots", 23, 14, 3, 2)], lights=[(20, 8, AMBER, 130), (9, 12, MOSS, 80)], decor=[("drip", 26, 5), ("glow_caps", 32, 10)]),
    "R3-08": room((2, 2), "Xưởng lấy nhựa", FIGHT, BEND_UP, "mud", ("sap_works", 23, 4, 10, 3), [("B", 28, 10), ("O", 12, 14), ("w", 19, 12), ("L", 17, 7), ("K", 30, 12)],
        "Thùng hứng nhựa và giàn gỗ. Nhựa bắt lửa: Người Đốt Rừng châm một cái là cả vũng cháy.",
        mats=[("boards", "ell", 27, 10, 8, 3)], solid=[("barrels", 32, 12, 3, 2)], traps=[(SAP, 16, 15, sap(44, 18)), (OIL, 23, 12, {})], lights=[(28, 7, AMBER, 120), (10, 13, WARM, 70)], decor=[("drip", 20, 5)]),
    "R3-09": room((3, 2), "Kho hái lượm", REWARD, NOOK, "moss", ("mushrooms", 11, 4, 9, 3), [("S", 26, 13), ("Y", 13, 13), ("L", 9, 11), ("M", 17, 14), ("M", 22, 10), ("M", 25, 15)],
        "Nấm phát sáng và rương của người hái nhựa. Một Đốm Tro canh.", props=[("chest", (26, 9), items(("wood", 4), ("berry", 3)))],
        lights=[(15, 8, MOSS, 130)], decor=[("glow_caps", 22, 15), ("glow_caps", 28, 11)]),
    "R3-10": room((2, 3), "Ngai rễ", FIGHT, ARENA, "mud", ("root_throne", 22, 3, 11, 3), [("L", 6, 7)],
        "Rễ bện thành ngai, giữa ngai có một người. Mỗi lần rễ co lại, chị thở được một chút.", rough=1,
        mats=[("moss", "ell", 19.5, 12, 13, 5.4)], props=[miniboss("elder_root", "miniboss_r2_10", "MINIBOSS_ELDER_ROOT", ["key_antler"], ["ITEM_KEY_ANTLER"], **items(("sap", 3)))],
        lights=[(20, 7, AMBER, 150), (6, 15, MOSS, 80), (34, 14, MOSS, 80)], decor=[("drip", 9, 4), ("drip", 31, 4)]),
    "R3-11": room((0, 2), "Bãi lầy", FIGHT, GLADE, "mud", ("drowned_tree", 23, 4, 7, 3), [("O", 27, 12), ("S", 14, 8), ("K", 7, 11), ("L", 19, 5)],
        "Đất lún và vũng nhựa. Đi chậm trong nhựa, nhưng quái cũng vậy.",
        solid=[("boulder", 31, 14, 2, 2)], traps=[(SAP, 14, 14, sap(52, 20)), (SPORE, 21, 9, PUFF)], lights=[(26, 8, AMBER, 100), (9, 12, MOSS, 80)], decor=[("reeds", 11, 16), ("reeds", 24, 16)]),
    "R3-12": room((3, 3), "Cửa hang rễ", FIGHT, BEND, "moss", ("root_steps", 25, 9, 8, 4), [("W", 14, 11), ("O", 20, 14), ("Y", 7, 8), ("L", 17, 6), ("M", 29, 13)],
        "Rễ cổ thụ mở thành cửa. Phía dưới tối nhưng có ánh bạc.",
        props=[stairs(29, 14, 4, True)], lights=[(29, 13, MOON, 140), (9, 8, AMBER, 80)], decor=[("glow_caps", 24, 16), ("drip", 12, 4)]),
    "R3-13": room((1, 3), "Nhà sàn của Linnet", STORY, NOOK, "moss", ("stilt_house", 22, 4, 11, 4), [("L", 28, 13)],
        "Giỏ lá thuốc, bản đồ đầm vẽ tay, giường gấp gọn. Chủ nhà đi hái nhựa một sáng rồi không về.", rough=1,
        props=[("note", (18, 11), {"flag_id": "doc_linnet_map", "title_key": "DOC_LINNET_MAP"}), ("chest", (11, 10), items(("sap", 2), ("ember", 3)))], lights=[(18, 9, WARM, 120)], decor=[("reeds", 10, 14), ("glow_caps", 25, 15)]),
    "R3-S": room((3, 1), "Hầm nhựa kín", REWARD, NOOK, "moss", ("amber_block", 16, 4, 7, 4), [],
        "Sau màn sương tro: khối hổ phách lớn nhất đầm, trong đó là một bông hoa còn nguyên.", rough=1, props=[("chest", (20, 12), {"flag_id": "chest_amber_vault", **items(("ember", 8), ("sap", 3))})],
        lights=[(19, 9, AMBER, 150)], decor=[("glow_caps", 12, 13)], secret=True),
    "R3-W": room((4, 2), "Đảo giữa đầm", REWARD, NOOK, "moss", ("sap_tree", 15, 3, 8, 4), [],
        "Chỉ Cầu Than đã Thức Tỉnh mới bắc tới.", props=[("chest", (20, 11), {"flag_id": "chest_r2_w_1", **items(("ember", 8), ("sap", 4), ("berry", 4))})], lights=[(19, 9, AMBER, 140)], decor=[("reeds", 26, 13)], secret=True),
}
F3_LINKS = [
    ("R3-01", "R3-02", "OPEN", "", True), ("R3-02", "R3-03", "OPEN", "", True), ("R3-03", "R3-06", "OPEN", "", True),
    ("R3-06", "R3-08", "OPEN", "", True), ("R3-08", "R3-10", "OPEN", "", True), ("R3-10", "R3-12", "OPEN", "", True),
    ("R3-02", "R3-05", "OPEN", "", False), ("R3-05", "R3-06", "OPEN", "", False), ("R3-05", "R3-07", "OPEN", "", False),
    ("R3-07", "R3-11", "OPEN", "", False), ("R3-11", "R3-04", "ONE_WAY", "", False), ("R3-04", "R3-01", "OPEN", "", False),
    ("R3-08", "R3-09", "OPEN", "", False), ("R3-07", "R3-13", "OPEN", "", False), ("R3-06", "R3-S", "SKILL", "ash_veil", False), ("R3-09", "R3-W", "SKILL", "wide_pit", False),
]

F4 = {
    "R4-01": room((0, 0), "Cửa Lõi Rừng", REST, ROAD, "moonmoss", ("moon_gate", 24, 3, 8, 4), [],
        "Hai cây cổ thụ tựa đầu vào nhau thành cửa. Trong này không có tro. Trại lửa cuối cùng.",
        props=[("camp", (18, 7), {"floor_number": 4, "flag_id": "camp_4"}), stairs(8, 8, 3, False)], lights=[(18, 8, WARM, 110), (28, 9, MOON, 130)], decor=[("motes", 30, 14), ("moon_ferns", 14, 15)]),
    "R4-02": room((1, 0), "Trảng trăng", FIGHT, GLADE, "moonmoss", ("moon_pool", 16, 9, 8, 5), [("W", 29, 12), ("S", 9, 9), ("K", 33, 9), ("L", 10, 15)],
        "Hồ nhỏ soi trăng ở giữa: sói phải chạy vòng, đốm sáng thì không.", land_pit=True, lights=[(20, 11, MOON, 150)], decor=[("moon_ferns", 8, 12), ("moon_ferns", 28, 16), ("motes", 20, 10)]),
    "R4-03": room((2, 0), "Vách khắc hươu", STORY, BEND, "moonmoss", ("stag_relief", 22, 3, 11, 4), [("O", 12, 9), ("S", 27, 13), ("Y", 34, 14), ("L", 18, 7)],
        "Vách đá khắc một con hươu và một người cầm đèn, mặt người bị mài mất.",
        solid=[("stone", 17, 13, 1, 2), ("stone", 23, 12, 1, 2)], lights=[(27, 8, MOON, 130), (10, 9, MOON, 70)], decor=[("motes", 27, 8), ("moon_ferns", 30, 16)]),
    "R4-04": room((0, 1), "Đá dưới trăng", PUZZLE, ROUND, "moonmoss", ("standing_stones", 22, 4, 9, 2), [],
        "Chặt cành để ánh trăng rọi xuống những hòn đá, hòn nào có dấu thì sáng.", rough=1,
        props=[("moon", (20, 11), {"flag_id": "puzzle_r3_04", "reward_flag": "key_moonstone"}), ("chest", (20, 17), {"key": "key_moonstone", "flag_id": "chest_r3_04_1", "grants": ["mem_forest_3"], "notes": ["MEM_FOREST_3"], **items(("ember", 6))})],
        lights=[(20, 9, MOON, 150)], decor=[("motes", 20, 14)]),
    "R4-05": room((1, 1), "Bàn thờ trong gốc cây", REST, NOOK, "moonmoss", ("hollow_tree", 8, 4, 9, 4), [("Y", 28, 14), ("M", 14, 13)],
        "Một gốc cây rỗng đủ rộng cho cả nhà ngồi. Có người từng ngồi ở đây, nhiều lần.", rough=1, props=[("altar", (23, 8), {})], lights=[(23, 9, WARM, 120), (15, 8, MOON, 100)], decor=[("candles", 21, 8), ("candles", 25, 8), ("motes", 15, 10)]),
    "R4-06": room((2, 1), "Tổ đốm sáng", FIGHT, ARENA, "moonmoss", ("light_nest", 22, 3, 10, 3), [("L", 7, 7), ("L", 33, 8), ("L", 12, 16)],
        "Ba cột đèn quanh tổ. Dẫn từng đốm con về đèn thì mẹ của chúng thôi giận.", rough=1,
        props=[miniboss("mother_wisp", "miniboss_r3_06", "MINIBOSS_MOTHER_WISP", ["mem_forest_2"], ["MEM_FOREST_2"], **items(("ember", 5))), ("warmth", (6, 12), {"look": "coals"})],
        lights=[(20, 7, SOUL, 150), (6, 12, EMBER, 80), (8, 14, MOON, 80), (32, 14, MOON, 80)], decor=[("motes", 12, 10), ("motes", 28, 10)]),
    "R4-07": room((3, 1), "Trũng dương xỉ", REWARD, NOOK, "moonmoss", ("great_ferns", 11, 4, 11, 3), [("Y", 13, 12), ("Y", 24, 14), ("K", 28, 10), ("M", 18, 14), ("M", 20, 10)],
        "Dương xỉ cao quá đầu, chỗ thú nhỏ trốn. Yên.", rough=1, props=[("chest", (19, 11), {"flag_id": "chest_fern_hollow", **items(("berry", 3), ("ember", 3))})], lights=[(18, 9, MOSS, 120)], decor=[("motes", 22, 10)]),
    "R4-08": room((2, 2), "Những cây biết đi", FIGHT, THREE, "moonmoss", ("walking_trees", 22, 3, 7, 4), [("O", 21, 10), ("O", 10, 13), ("w", 30, 11), ("w", 31, 15), ("L", 7, 9), ("K", 27, 14)],
        "Rễ Tro đứng giữa cây thật, chỉ khác ở chỗ chúng thở.",
        solid=[("tree", 15, 13, 2, 1), ("tree", 26, 12, 2, 1)], traps=[(SPORE, 23, 13, PUFF)], lights=[(20, 8, MOON, 120), (30, 12, MOON, 80)], decor=[("moon_ferns", 12, 16)]),
    "R4-09": room((1, 2), "Khe suối bạc", FIGHT, GLADE, "moonmoss", ("silver_brook", 22, 2, 4, 7), [("W", 12, 12), ("S", 30, 9), ("K", 33, 13), ("L", 28, 15)],
        "Suối trong, một cây cầu thân gỗ. Bầy sói cuối cùng canh đầu cầu.", land_pit=True, pits=[(22, 14, 4, 6)], bridges=[(22, 9, 4, 5)],
        props=[("chest", (32, 7), items(("wood", 4), ("ember", 3)))], lights=[(24, 8, MOON, 130), (10, 12, MOON, 70)], decor=[("moon_ferns", 8, 8), ("motes", 24, 12)]),
    "R4-10": room((0, 2), "Bẫy của người đốt rừng", FIGHT, BEND_UP, "moonmoss", ("snare_line", 23, 4, 9, 3), [("B", 27, 10), ("B", 12, 14), ("S", 20, 12), ("L", 14, 7), ("K", 9, 13)],
        "Lính đốt rừng tới được tận đây rồi hóa Rỗng. Thùng dầu chưa mở.",
        solid=[("barrels", 31, 11, 3, 2)], traps=[(OIL, 23, 9, {}), (OIL, 15, 15, {})], lights=[(27, 8, EMBER, 100), (9, 14, MOON, 80)], decor=[("oil", 25, 12), ("banner", 33, 7)]),
    "R4-11": room((2, 3), "Lối của hươu", FIGHT, [("rect", 13, 1, 26, 20), ell(19.5, 11.5, 13, 6.6)], "moonmoss", ("antler_arch", 24, 6, 6, 3), [("W", 19, 12), ("S", 12, 11), ("S", 27, 13), ("L", 15, 7)],
        "Lối mòn dài thẳng tới trảng cuối, hai bên treo gạc rụng của nhiều năm.",
        solid=[("stone", 14, 15, 1, 2), ("stone", 25, 15, 1, 2)], lights=[(20, 6, MOON, 100), (20, 17, WARM, 90)], decor=[("motes", 20, 15)]),
    "R4-12": room((2, 4), "Trảng của Lão Gạc", FIGHT, [ell(27.5, 16, 25, 13.6), ("rect", 10, 5, 45, 27)], "moonmoss", ("heart_tree", 21, 1, 14, 4), [("A", 28, 14)],
        "Khoảng trống lớn dưới cây tim của rừng. Bốn cột đèn cũ đứng quanh, cái còn cháy cái không.", rough=1, size=(56, 32), shift=(-20, 0),
        mats=[("grass", "ell", 27.5, 16, 14, 7)], lights=[(28, 9, MOON, 200), (12, 22, MOON, 110), (44, 22, MOON, 110)], decor=[("motes", 18, 12), ("motes", 38, 18)], boss=True),
    "R4-13": room((3, 2), "Cây khắc tên", STORY, NOOK, "moonmoss", ("name_tree", 14, 3, 8, 4), [("K", 28, 13), ("M", 13, 12)],
        "Tên khắc lên vỏ cây, từng cặp. Có một cặp còn mới hơn chữ xung quanh, và một chữ bị lửa liếm mất.", rough=1,
        props=[("note", (19, 11), {"flag_id": "doc_carved_names", "title_key": "DOC_CARVED_NAMES"}), ("altar", (23, 8), {})], lights=[(18, 9, MOON, 130), (23, 9, WARM, 90)], decor=[("moon_ferns", 25, 9), ("motes", 18, 12)]),
    "R4-S": room((3, 0), "Lời thề", STORY, NOOK, "moonmoss", ("oath_stone", 16, 4, 7, 4), [],
        "Tảng đá nơi người giữ rừng đọc lời thề, bên kia vực móc.", rough=1, props=[("note", (19, 11), {"flag_id": "doc_ranger_oath", "title_key": "DOC_RANGER_OATH"}), ("chest", (26, 11), {"flag_id": "chest_r3_s_1", **items(("ember", 8))})],
        lights=[(19, 9, MOON, 140)], decor=[("candles", 16, 9), ("candles", 22, 9)], secret=True),
    "R4-V": room((1, 3), "Trại sau Ấn Hội", REST, NOOK, "moonmoss", ("old_camp", 23, 7, 5, 3), [],
        "Một bếp lửa thứ hai gần trảng cuối, vòng đá xếp giống ở quán.", rough=1, props=[("camp", (19, 11), {"floor_number": 4, "flag_id": "camp_seal", "room_id": "R4-V"})], lights=[(19, 11, WARM, 130)], decor=[("moon_ferns", 13, 14)]),
}
F4_LINKS = [
    ("R4-01", "R4-02", "OPEN", "", True), ("R4-02", "R4-03", "OPEN", "", True), ("R4-03", "R4-06", "OPEN", "", True),
    ("R4-06", "R4-08", "OPEN", "", True), ("R4-08", "R4-11", "OPEN", "", True), ("R4-11", "R4-12", "KEY_GATE", "key_antler", True),
    ("R4-01", "R4-04", "OPEN", "", False), ("R4-02", "R4-05", "OPEN", "", False), ("R4-05", "R4-09", "OPEN", "", False),
    ("R4-09", "R4-10", "OPEN", "", False), ("R4-10", "R4-04", "ONE_WAY", "", False), ("R4-09", "R4-08", "OPEN", "", False),
    ("R4-06", "R4-07", "OPEN", "", False), ("R4-08", "R4-13", "OPEN", "", False),
    ("R4-03", "R4-S", "SKILL", "hook_chasm", False), ("R4-09", "R4-V", "KEY_GATE", "key_guild_seal", False),
]

FLOORS = {
    1: {"title": "Bìa Rừng Cháy", "entrance": "R1-01", "stairs_down": "R1-12", "rooms": F1, "links": F1_LINKS,
        "key_sources": {"key_lantern_mark": "R1-04", "key_ash_bark": "R1-10"}, "variants": ["collapse R1-04>R1-08", "wolves R1-05", "trunk R1-11", "wisp R1-08"]},
    2: {"title": "Đường Tro", "entrance": "R2-01", "stairs_down": "R2-12", "rooms": F2, "links": F2_LINKS,
        "key_sources": {"key_road_bell": "R2-04", "key_lamp_hook": "R2-10"}, "variants": ["collapse R2-03>R2-06", "wolves R2-07", "trunk R2-08", "wisp R2-05"]},
    3: {"title": "Đầm Nhựa", "entrance": "R3-01", "stairs_down": "R3-12", "rooms": F3, "links": F3_LINKS,
        "key_sources": {"key_sap_mold": "R3-04", "key_antler": "R3-10"}, "variants": ["collapse R3-05>R3-06", "wolves R3-09", "trunk R3-09", "collapse R3-05>R3-07"]},
    4: {"title": "Lõi Rừng", "entrance": "R4-01", "stairs_down": "", "rooms": F4, "links": F4_LINKS,
        "key_sources": {"key_moonstone": "R4-04"}, "variants": ["collapse R4-05>R4-09", "wolves R4-10", "trunk R4-02", "wisp R4-08"]},
}

SOLID_NAMES = {
    "tree": "cây", "stump": "gốc cây", "boulder": "đá tảng", "log": "thân gỗ", "fence": "hàng rào", "crates": "thùng thư", "barrels": "thùng dầu", "ash_deer": "hươu hóa tro",
    "well": "giếng", "stones": "đống đá lát", "ferns": "dương xỉ", "roots": "rễ nổi", "stone": "đá đứng",
}
LAND_NAMES = {
    "forest_gate": "cổng rừng cháy dở", "burnt_oak": "cây sồi cháy còn than đỏ", "mail_wagon": "xe thư đổ", "star_stone": "đá khắc ngôi sao", "log_pile": "đống gỗ đốn", "wolf_rock": "hang sói",
    "ranger_cairn": "bia đá xếp", "oil_cart": "xe dầu nhà Vael", "stag_bones": "hươu chúa hóa tro", "howl_rock": "mỏm đá tru", "watch_tower": "chòi canh", "root_steps": "bậc rễ xuống dốc",
    "burnt_house": "nhà cháy", "vael_tent": "lều nhà Vael", "fallen_giant": "cây khổng lồ đổ", "road_gate": "hai trụ đầu đường", "milestone": "cột mốc", "ravine": "khe tro và cầu",
    "lamp_tree": "cây treo đèn", "road_works": "bãi đá lát dở", "bell_post": "tháp chuông", "toll_house": "trạm thu phí", "orchard": "vườn quả mọng", "shelter": "mái nghỉ",
    "lamp_column": "cột đèn lớn", "sunk_wagon": "xe đèn sụp", "lamp_shed": "kho thắp đèn", "lamp_grave": "cột đèn thứ mười ba", "boat_landing": "bến thuyền", "sap_stream": "suối nhựa và cầu",
    "root_arch": "vòm rễ", "sap_tree": "cây chảy nhựa", "amber_shrine": "khối hổ phách", "sap_pond": "hai vũng nhựa", "amber_block": "khối hổ phách lớn", "sap_works": "giàn hứng nhựa",
    "mushrooms": "nấm phát sáng", "root_throne": "ngai rễ", "drowned_tree": "cây chìm", "stilt_house": "nhà sàn", "moon_gate": "cửa hai cây", "moon_pool": "hồ soi trăng", "stag_relief": "vách khắc hươu",
    "standing_stones": "vòng đá đứng", "hollow_tree": "gốc cây rỗng", "light_nest": "tổ đốm sáng", "great_ferns": "dương xỉ khổng lồ", "walking_trees": "cụm cây biết đi", "silver_brook": "suối bạc và cầu",
    "snare_line": "hàng bẫy", "antler_arch": "vòm gạc rụng", "heart_tree": "cây tim của rừng", "name_tree": "cây khắc tên", "oath_stone": "đá lời thề", "old_camp": "trại cũ",
}
