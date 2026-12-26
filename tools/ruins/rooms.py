"""D3: the rooms of the Vael Ruins, one screen each (40 x 22 tiles, 16 px).

Same words as tools/mine/rooms.py (carve, rock, rough, solid, pits, marks, props, traps, floor, mats,
land, lights, decor, intent, why). Read by tools/gen_ruins_floors.py (scenes, floor data,
docs/redesign/RUINS_ROOMS.md) and tools/pixel_art/paint_ruins_rooms.py (the painted rooms).

Ids start with V (Vael): the three floors of C6 used T, and what those rooms remembered must not be
read as doors of these. Chests, puzzles, lamps and keys keep the flags they had (flag_id given by hand).

Marks: P procession, Q one of the townsfolk, G shield guard, D drifting lantern, C lesser scribe,
U watching statue, N hollow watchman, X living pages, H hollow keeper, V cold brazier with coal in it,
R ash rye, Y temple honey, L a street lamp (soothes the drifting lanterns), B the Hollow Celebrant.
"""
import importlib.util
import os

_spec = importlib.util.spec_from_file_location("mine_rooms", os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mine", "rooms.py"))
_mine = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_mine)
W, H = _mine.W, _mine.H
size_of, origin_of, door_side, doors_of = _mine.size_of, _mine.origin_of, _mine.door_side, _mine.doors_of
FIGHT, PUZZLE, REST, STORY, REWARD = _mine.FIGHT, _mine.PUZZLE, _mine.REST, _mine.STORY, _mine.REWARD
WARM, COLD, EMBER, MOSS, DAY, SOUL, AMBER, MOON = "warm", "cold", "ember", "moss", "day", "soul", "amber", "moon"
ITEM_IDS = {"ember": "ember_coal", "berry": "night_berry", "wood": "ash_wood", "sap": "tree_sap", "rye": "ash_rye", "honey": "temple_honey"}


def items(*pairs):
    return {"items": ["res://data/items/%s.tres" % ITEM_IDS[k] for k, _ in pairs], "counts": [n for _, n in pairs]}


def rect(x0, y0, x1, y1):
    return ("rect", x0, y0, x1, y1)


def ell(cx, cy, rx, ry):
    return ("ell", cx, cy, rx, ry)


# Plans. A city: straight streets with set-back fronts, halls with aisles, round chapels, galleries.
AVENUE = [rect(1, 5, 38, 18)]
AVENUE_BAY = [rect(1, 7, 38, 16), rect(4, 4, 15, 19), rect(22, 5, 35, 18)]
SQUARE = [rect(3, 4, 36, 19)]
OCTAGON = [rect(8, 4, 31, 19), rect(5, 6, 34, 17), rect(3, 8, 36, 15)]
STREET = [rect(1, 7, 38, 16)]
STREET_YARD = [rect(1, 8, 38, 14), rect(5, 5, 17, 18), rect(23, 6, 35, 18)]
CORNER = [rect(1, 7, 38, 13), rect(10, 5, 28, 19)]
HOUSE = [rect(6, 5, 33, 17)]
SMALL = [rect(9, 5, 30, 17)]
HALL = [rect(2, 4, 37, 19)]
NAVE = [rect(2, 5, 37, 18)]
CROSS = [rect(2, 7, 37, 15), rect(11, 4, 28, 19)]
APSE = [rect(4, 8, 35, 18), ell(19.5, 9, 12, 5)]
ROTUNDA = [ell(19.5, 11.5, 17, 8.2)]
GALLERY = [rect(2, 6, 37, 17)]
ARENA = [rect(3, 4, 36, 19)]


def lamp(floor, room_id, order, flag="", at=(12, 7)):
    values = {"floor_number": floor, "room_id": room_id, "order": order}
    if flag:
        values["flag_id"] = flag
    return ("lamp", at, values)


def stairs(x, y, target, down):
    return ("stairs", (x, y), {"level_id": "ruins", "target_floor": target, "target_spawn": "entrance" if down else "from_below", "going_down": down})


def hint(at, key, look, **extra):
    return ("hint", at, dict({"text_key": key, "look": look}, **extra))


def note(at, flag, **extra):
    return ("note", at, dict({"flag_id": flag, "title_key": flag.upper()}, **extra))


def chest(at, flag, **values):
    return ("chest", at, dict({"flag_id": flag}, **values))


def miniboss(kind, flag, key, grants, notes, at=(20, 10), **extra):
    values = {"enemy_scene": "res://scenes/enemies/ruins/%s.tscn" % kind, "flag_id": flag, "health_factor": 1.0, "size_factor": 1.0,
              "name_key": key, "grants": grants, "notes": notes}
    values.update(extra)
    return ("miniboss", at, values)


def room(cell, name, intent, carve, floor, land, marks, why, rough=0, mats=(), solid=(), props=(), traps=(), lights=(), decor=(), pits=(), bridges=(), rock=(), **more):
    return dict(more, cell=cell, name=name, intent=intent, carve=list(carve), rock=list(rock), rough=rough, floor=floor, land=land, marks=list(marks), why=why,
                mats=list(mats), solid=list(solid), props=list(props), traps=list(traps), lights=list(lights), decor=list(decor), pits=list(pits), bridges=list(bridges))


PILLAR, DUST, WAX, OIL, VENT = "prop", "gas", "pool", "keg", "steam"
CRACKED = {"look": "column"}
SHELF = {"look": "shelf"}
FLOUR = {"look": "flour"}
INCENSE = {"look": "incense"}


def wax(w, h):
    return {"look": "wax", "extent": (w, h)}


# --- 1. Đường Rước Lửa: a wide paved road at night, strings of amber lanterns, red banners -----------

F1 = {
    "V1-01": room((0, 0), "Cổng thành Vael", REST, AVENUE, "cobble", ("city_gate", 24, 4, 9, 3), [],
        "Cổng thành mở toang, không ai canh. Đèn rước đầu tiên vẫn cháy: đường về quán ở ngay sau lưng.",
        mats=[("inlay", "rect", 0, 10, 39, 11)], solid=[("banner", 7, 15, 1, 1), ("column_drums", 31, 14, 3, 2)],
        props=[lamp(1, "V1-01", 1), hint((19, 7), "RUINS_READ_GATE", 1)], lights=[(12, 6, AMBER, 130), (28, 8, AMBER, 120), (5, 15, COLD, 80)], decor=[("garland", 3, 4, 20), ("ash", 30, 17)]),
    "V1-02": room((1, 0), "Chỗ đoàn rước nghỉ chân", FIGHT, AVENUE_BAY, "cobble", ("lantern_float", 24, 5, 9, 3), [("P", 13, 12), ("L", 6, 6), ("V", 36, 8)],
        "Đoàn rước đầu tiên. Họ đi vòng quanh kiệu đèn hình ngọn lửa, đều như đồng hồ. Đứng trong hốc cửa thì cả hàng đi qua mà không thấy Maren.",
        mats=[("inlay", "rect", 0, 10, 39, 11)], solid=[("bench", 6, 17, 4, 1), ("handcart", 27, 16, 3, 2)],
        lights=[(28, 8, AMBER, 150), (6, 7, AMBER, 80)], decor=[("garland", 3, 3, 14), ("petals", 20, 12)]),
    "V1-03": room((2, 0), "Dưới giàn đèn lồng", FIGHT, AVENUE, "cobble", ("lantern_arch", 23, 4, 10, 3), [("D", 14, 8), ("D", 26, 13), ("Q", 9, 13), ("L", 33, 8)],
        "Hàng trăm đèn lồng giấy treo ngang đường, vài chiếc đã rời dây. Thắp cột đèn thì chúng dịu lại và bay về đậu quanh cột.",
        mats=[("inlay", "rect", 0, 10, 39, 11)], solid=[("column", 12, 15, 2, 2), ("column", 27, 15, 2, 2)], traps=[(OIL, 20, 7, {})],
        lights=[(27, 7, AMBER, 170), (10, 7, AMBER, 90)], decor=[("garland", 2, 3, 18), ("garland", 20, 3, 18), ("petals", 28, 12)]),
    "V1-04": room((3, 0), "Vòng tượng hướng lửa", PUZZLE, OCTAGON, "flag", ("dry_basin", 6, 9, 3, 3), [],
        "Bốn người rước đuốc bằng đá trên bệ xoay, quanh một lò lạnh. Sân tám cạnh để trống cho thấy rõ ai đang quay lưng với lửa.",
        mats=[("ring", "ell", 19.5, 11.5, 8, 6)], props=[("statues", (20, 11), {"flag_id": "puzzle_t1_04", "reward_flag": "key_statue_box", "second_flag": "key_hearthkeepers"}),
            chest((30, 7), "chest_t1_04_1", key="key_statue_box", grants=["blueprint3_rusty_pickaxe"], notes=["ITEM_BLUEPRINT3_PICKAXE"], **items(("ember", 4)))],
        lights=[(20, 11, AMBER, 120), (30, 7, AMBER, 80), (9, 7, COLD, 80)], decor=[("banners", 13, 4), ("banners", 25, 4)]),
    "V1-05": room((0, 1), "Trạm phát đuốc", REWARD, SQUARE, "flag", ("torch_racks", 25, 4, 9, 3), [("Q", 26, 11), ("V", 6, 6)],
        "Giá đuốc chưa ai lấy. Người phát đuốc vẫn đứng ở bàn, đưa tay vào khoảng không cho từng người trong hàng.",
        solid=[("table", 23, 13, 4, 2), ("crates", 6, 14, 3, 2)], props=[chest((13, 7), "chest_t1_05_1", **items(("ember", 4), ("sap", 2)))], traps=[(OIL, 31, 10, {})],
        lights=[(29, 8, AMBER, 130), (9, 8, AMBER, 80)], decor=[("banners", 9, 4), ("ash", 15, 16)]),
    "V1-06": room((1, 1), "Đài phun cạn", STORY, CROSS, "cobble", ("dry_fountain", 17, 10, 6, 4), [("G", 28, 12), ("L", 13, 6), ("V", 34, 8)],
        "Đài phun cạn đầy đồng xu ước. Một lính khiên đứng gác điều ước của người khác. Đài ở giữa để dụ lính chạy vòng, hở lưng.",
        mats=[("ring", "ell", 19.5, 11.5, 8, 6)], props=[hint((25, 8), "RUINS_READ_FOUNTAIN", 1)], lights=[(20, 12, COLD, 110), (13, 7, AMBER, 90), (32, 9, AMBER, 90)], decor=[("garland", 11, 3, 17), ("ash", 24, 16)]),
    "V1-07": room((2, 1), "Am thờ ven đường", REST, SMALL, "flag", ("road_shrine", 23, 5, 5, 3), [],
        "Am nhỏ cho người đi lễ dừng chân. Nến người ta thắp cho nhau vẫn cháy, không cháy cho ai to lớn cả.",
        solid=[("bench", 12, 15, 4, 1)], props=[("altar", (15, 8), {})], lights=[(25, 8, AMBER, 130), (15, 9, WARM, 90)], decor=[("candles", 28, 8), ("candles", 13, 7)]),
    "V1-08": room((3, 1), "Khán đài nhà quyền quý", FIGHT, HALL, "flag", ("grandstand", 23, 4, 12, 4), [("U", 8, 8), ("G", 27, 12), ("Q", 14, 14), ("V", 34, 17)],
        "Ghế đá phủ nhung đỏ cho người xem lễ. Một bức tượng trong số tượng quanh sân quay đầu theo Maren.",
        solid=[("statue", 5, 14, 2, 2), ("statue", 14, 6, 2, 2)], props=[chest((35, 11), "chest_v1_08_1", grants=["recipe_lantern_bread"], notes=["ITEM_RECIPE_LANTERN_BREAD"], **items(("ember", 3), ("rye", 4)))], traps=[(PILLAR, 21, 12, CRACKED)],
        lights=[(29, 8, AMBER, 140), (8, 9, COLD, 90)], decor=[("banners", 6, 4), ("banners", 11, 4)]),
    "V1-09": room((4, 1), "Kho cờ lễ", REWARD, HOUSE, "planks", ("banner_store", 10, 5, 10, 3), [("Q", 26, 13), ("V", 31, 7)],
        "Cờ đỏ cuộn thành bó cao tới trần. Sau bó cuối cùng là rương của Hội, khóa bằng chìa người giữ lửa.",
        solid=[("banner_rolls", 24, 8, 3, 2), ("crates", 8, 14, 3, 2)], props=[chest((29, 7), "chest_t1_09_1", key="key_hearthkeepers", grants=["blueprint3_kitchen_cleaver"], notes=["ITEM_BLUEPRINT3_CLEAVER"], **items(("ember", 4), ("wood", 4)))],
        lights=[(15, 8, WARM, 110), (29, 8, WARM, 90)], decor=[("petals", 18, 12)]),
    "V1-10": room((0, 2), "Kiệu đổ", STORY, AVENUE_BAY, "cobble", ("fallen_litter", 24, 5, 8, 3), [("D", 12, 9), ("L", 8, 5), ("K", 28, 14)],
        "Kiệu của Chủ Lễ đổ giữa đường, rèm cháy dở. Bản tin Hội dán trên cột: đêm nay mọi bếp lửa trong thành đều tắt.",
        solid=[("handcart", 9, 15, 3, 2)], props=[note((20, 8), "doc_ruins_proclamation")], lights=[(27, 8, AMBER, 120), (8, 7, AMBER, 80)], decor=[("petals", 26, 11), ("ash", 13, 14)]),
    "V1-11": room((1, 2), "Hàng đèn của Edda", FIGHT, AVENUE, "cobble", ("lamp_ladder", 6, 5, 5, 3), [("P", 22, 11), ("Q", 28, 8), ("L", 14, 6), ("V", 34, 6)],
        "Edda đi sau đoàn rước, thắp lại từng chiếc đèn không còn dầu. Thắp lại một người thì cả hàng chậm bước và ngoái nhìn.",
        mats=[("inlay", "rect", 0, 10, 39, 11)], solid=[("column", 26, 15, 2, 2), ("bench", 8, 17, 4, 1)], traps=[(OIL, 17, 14, {})],
        lights=[(8, 7, AMBER, 110), (30, 7, AMBER, 100), (20, 15, AMBER, 70)], decor=[("garland", 22, 3, 16)]),
    "V1-12": room((2, 2), "Sân duyệt lễ", FIGHT, ARENA, "flag", ("guard_statue", 5, 4, 4, 3), [],
        "Sân vuông trống. Đội Trưởng vẫn duyệt hàng lính không còn ai. Hai hàng cột sát tường chỉ để trang nghiêm: khiên không kẹt vào đâu cả. Hai chậu lửa của lính gác còn ấm: mỗi pha đứng cạnh được hồi máu một lần.",
        mats=[("inlay", "rect", 8, 6, 31, 17)], solid=[("banner", 11, 5, 1, 1), ("banner", 28, 5, 1, 1), ("banner", 11, 18, 1, 1), ("banner", 28, 18, 1, 1)],
        props=[miniboss("guard_captain", "miniboss_t1_12", "MINIBOSS_GUARD_CAPTAIN", ["key_guild_seal", "awakening_1"], ["ITEM_KEY_GUILD_SEAL", "ITEM_AWAKENING"], **items(("ember", 6))), ("warmth", (6, 9), {}), ("warmth", (33, 14), {})],
        lights=[(7, 8, AMBER, 110), (20, 11, AMBER, 170), (32, 8, AMBER, 110)], decor=[("banners", 12, 4), ("banners", 24, 4), ("banners", 31, 4)]),
    "V1-13": room((3, 2), "Doanh trại cấm vệ", REWARD, HALL, "planks", ("shield_wall", 23, 4, 10, 3), [("G", 12, 10), ("G", 26, 14), ("C", 30, 9), ("V", 6, 6)],
        "Giường gấp vuông góc, khiên treo thẳng hàng. Hai lính khiên và một kẻ chép nhỏ còn điểm danh.",
        solid=[("bunk", 5, 14, 2, 3), ("bunk", 9, 14, 2, 3), ("table", 20, 9, 4, 2)], props=[chest((35, 16), "chest_v1_13_1", **items(("ember", 3), ("sap", 1)))],
        lights=[(28, 8, WARM, 130), (8, 8, WARM, 90)], decor=[("banners", 11, 4)]),
    "V1-14": room((2, 3), "Đèn rước cuối đường", REST, AVENUE, "cobble", ("lamp_monument", 6, 4, 6, 4), [("V", 34, 7)],
        "Ngọn đèn rước thứ hai, cao gấp ba người. Thắp nó thì lần sau tới đây không phải đi bộ cả con đường.",
        mats=[("inlay", "rect", 0, 10, 39, 11)], solid=[("bench", 24, 16, 4, 1)], props=[lamp(1, "V1-14", 2, "lamp_t1_11", (15, 7))], lights=[(9, 8, AMBER, 140), (30, 8, AMBER, 90)], decor=[("garland", 23, 3, 14)]),
    "V1-15": room((3, 3), "Cổng trong", STORY, SQUARE, "flag", ("inner_gate", 24, 4, 10, 4), [("G", 15, 9), ("G", 15, 14)],
        "Hai lính khiên cuối cùng đứng hai bên cổng vào phố. Trên cổng khắc: Mang tên mình theo.",
        solid=[("statue", 8, 6, 2, 2), ("statue", 8, 15, 2, 2)], props=[stairs(29, 10, 2, True)], lights=[(29, 9, AMBER, 150), (9, 10, COLD, 90)], decor=[("banners", 13, 4)]),
    "V1-S": room((4, 0), "Hầm đèn cũ", STORY, SMALL, "flag", ("broken_lantern_pile", 11, 5, 7, 3), [],
        "Dưới chân tường thành, qua vực móc: đèn của những đoàn rước nhiều năm trước, khi người ta rước lửa đi chia chứ không phải gom lại.",
        props=[note((21, 9), "relic_ruins_lamphook"), chest((26, 11), "chest_t1_s_1", **items(("ember", 6)))], lights=[(15, 9, AMBER, 130)], decor=[("candles", 23, 7)], secret=True),
}
F1_LINKS = [
    ("V1-01", "V1-02", "OPEN", "", True), ("V1-02", "V1-03", "OPEN", "", False), ("V1-03", "V1-04", "OPEN", "", False), ("V1-01", "V1-05", "OPEN", "", False),
    ("V1-02", "V1-06", "OPEN", "", True), ("V1-05", "V1-06", "OPEN", "", False), ("V1-03", "V1-07", "OPEN", "", False), ("V1-06", "V1-07", "OPEN", "", False),
    ("V1-07", "V1-08", "OPEN", "", False), ("V1-04", "V1-08", "OPEN", "", False), ("V1-08", "V1-09", "OPEN", "", False), ("V1-05", "V1-10", "OPEN", "", False),
    ("V1-06", "V1-11", "OPEN", "", True), ("V1-10", "V1-11", "OPEN", "", False), ("V1-11", "V1-12", "OPEN", "", True), ("V1-12", "V1-13", "OPEN", "", False),
    ("V1-13", "V1-08", "ONE_WAY", "", False), ("V1-12", "V1-14", "OPEN", "", True), ("V1-14", "V1-15", "KEY_GATE", "key_guild_seal", True), ("V1-04", "V1-S", "SKILL", "hook_chasm", False),
]

# --- 2. Phố Tro: homes, a market, a well; ochre plaster, dark timber, washing still on the line --------

F2 = {
    "V2-01": room((0, 0), "Đầu phố", REST, STREET_YARD, "setts", ("street_sign_house", 24, 6, 9, 3), [("V", 34, 12)],
        "Hết đường lớn, vào nơi người ta ở thật. Rèm cửa còn kéo một nửa, như thể ai đó vừa ngó ra.",
        solid=[("flowerbox", 7, 16, 3, 1)], props=[lamp(2, "V2-01", 3, "lamp_v2_01")], lights=[(12, 7, AMBER, 130), (28, 9, WARM, 90)], decor=[("washing", 6, 4), ("cat", 30, 11)]),
    "V2-02": room((1, 0), "Dãy nhà còn treo áo", FIGHT, STREET, "setts", ("row_houses", 22, 7, 14, 2), [("Q", 12, 11), ("Q", 20, 14), ("N", 28, 12), ("V", 5, 8)],
        "Phu Canh Rỗng đầu tiên: ông vẫn gõ chuông báo giờ đi ngủ. Tiếng chuông gọi hàng xóm ra, nên cắt được chuông thì trận nhẹ hẳn.",
        solid=[("barrels", 8, 15, 3, 1), ("flowerbox", 17, 7, 3, 1)], lights=[(26, 9, WARM, 120), (8, 9, AMBER, 80)], decor=[("washing", 6, 6), ("washing", 13, 6), ("shoes", 27, 9)]),
    "V2-03": room((2, 0), "Chợ cháy dở", FIGHT, HALL, "setts", ("market_hall", 23, 4, 12, 3), [("P", 13, 12), ("D", 27, 11), ("L", 7, 5), ("R", 34, 14), ("R", 33, 15), ("K", 34, 8)],
        "Quầy hàng thành hai lối đi hẹp. Đoàn người đi quanh các quầy như ngày phiên, tay không cầm gì.",
        solid=[("stall", 9, 8, 4, 2), ("stall", 17, 14, 4, 2), ("stall", 28, 14, 4, 2)], traps=[(DUST, 22, 9, FLOUR)],
        lights=[(29, 8, EMBER, 130), (8, 7, AMBER, 90), (18, 13, EMBER, 70)], decor=[("vegetables", 15, 9), ("ash", 25, 17)]),
    "V2-04": room((3, 0), "Đêm từng nhà tắt đèn", PUZZLE, STREET_YARD, "setts", ("quiet_houses", 7, 5, 10, 2), [],
        "Bốn cửa nhà, bốn chiếc đèn cửa. Người canh phố ghi lại nhà nào tắt đèn trước trong đêm lễ: thắp lại theo đúng thứ tự ấy.",
        props=[("windows", (20, 11), {"mode": 4, "flag_id": "puzzle_v2_04", "reward_flag": "key_lantern_shop", "part_offsets": [(-184, -52), (-104, 76), (72, -52), (168, 76)],
            "part_symbols": [2, 0, 3, 1], "solution": [0, 1, 2, 3], "symbol_keys": ["RUINS_HOUSE_BOOT", "RUINS_HOUSE_TWINS", "RUINS_HOUSE_CAT", "RUINS_HOUSE_NOBODY"], "notes": ["ITEM_KEY_LANTERN_SHOP"]})],
        lights=[(20, 11, COLD, 120)], decor=[("washing", 24, 5)]),
    "V2-05": room((0, 1), "Bữa tối còn nguyên", STORY, HOUSE, "planks", ("supper_table", 23, 9, 7, 3), [("Q", 12, 13)],
        "Bốn cái bát, súp đã thành tro. Họ định về ăn sau lễ. Có một cái ghế cao cho trẻ nhỏ.",
        mats=[("rug", "rect", 21, 8, 31, 13)], solid=[("stove", 9, 5, 2, 2)], props=[note((18, 8), "doc_street_supper")], lights=[(26, 9, WARM, 130), (10, 8, EMBER, 80)], decor=[("toys", 14, 15), ("shelf_pots", 27, 5)]),
    "V2-06": room((1, 1), "Vòng tuần của Joss", STORY, CORNER, "setts", ("watch_post", 11, 5, 5, 3), [("N", 24, 14), ("Q", 14, 16), ("L", 25, 6), ("V", 34, 8)],
        "Joss gác phố này ba mươi năm. Chòi canh của ông vẫn dán bảng giờ, và cuốn sổ nói rõ nhà nào tắt đèn trước.",
        solid=[("barrels", 24, 17, 3, 1)], props=[hint((17, 9), "RUINS_READ_WATCHLOG", 0)], lights=[(13, 8, WARM, 110), (26, 8, AMBER, 90), (5, 10, COLD, 70)], decor=[("ash", 20, 15)]),
    "V2-07": room((2, 1), "Giếng phố", REST, OCTAGON, "setts", ("street_well", 22, 9, 4, 3), [("R", 9, 15)],
        "Giếng nước chung, chỗ cả phố đứng nói chuyện. Bàn thờ nhỏ cạnh giếng là của ai đó, không phải của Hội.",
        mats=[("ring", "ell", 23.5, 10.5, 5, 4)], solid=[("bench", 10, 9, 4, 1)], props=[("altar", (13, 13), {})], lights=[(23, 10, WARM, 140), (13, 13, WARM, 80)], decor=[("cat", 27, 13), ("washing", 9, 4)]),
    "V2-08": room((3, 1), "Kho bột mì", FIGHT, HALL, "planks", ("flour_loft", 23, 4, 12, 3), [("Q", 13, 13), ("N", 27, 13), ("D", 30, 9), ("V", 5, 6), ("R", 35, 17)],
        "Bao bột chất tới xà nhà. Bụi bột gặp lửa là nổ, Đèn Rước Bay thì cháy: để chúng tự làm việc.",
        solid=[("flour_sacks", 6, 14, 3, 2), ("flour_sacks", 20, 8, 3, 2)], traps=[(DUST, 17, 11, FLOUR), (DUST, 30, 15, FLOUR)], lights=[(28, 8, WARM, 120), (8, 8, WARM, 80)], decor=[("ash", 12, 16)]),
    "V2-09": room((4, 1), "Tiệm đèn lồng", REWARD, HOUSE, "planks", ("lantern_shop", 9, 5, 12, 3), [("D", 25, 13)],
        "Đèn giấy treo kín trần, chiếc nào cũng ghi tên người đặt. Rương của chủ tiệm khóa bằng chìa treo ở cửa nhà không người.",
        solid=[("table", 24, 9, 4, 2)], props=[chest((29, 7), "chest_v2_09_1", key="key_lantern_shop", **items(("ember", 5), ("wood", 4), ("honey", 2)))],
        lights=[(15, 8, AMBER, 150), (28, 8, AMBER, 90)], decor=[("garland", 8, 4, 22)]),
    "V2-10": room((0, 2), "Mảnh vườn sau nhà", REWARD, STREET_YARD, "earth", ("ash_garden", 24, 7, 9, 5), [("R", 9, 7), ("R", 12, 9), ("R", 9, 12), ("R", 13, 13), ("Q", 20, 12)],
        "Lúa mạch mọc xuyên qua lớp tro. Người trồng đã đi rước đèn, lúa thì ở lại.",
        solid=[("fence", 6, 17, 4, 1)], lights=[(28, 9, MOON, 140), (11, 9, MOON, 90)], decor=[("washing", 7, 5)]),
    "V2-11": room((1, 2), "Ngõ chắn", FIGHT, STREET, "setts", ("barricade", 23, 7, 6, 3), [("G", 27, 13), ("N", 13, 10), ("Q", 17, 14), ("V", 36, 8), ("L", 7, 8)],
        "Lính Hội dựng chắn để không ai rời phố đêm đó. Lính khiên giữ chỗ hẹp, Phu Canh đứng sau gọi thêm người.",
        solid=[("handcart", 9, 14, 3, 2)], traps=[(OIL, 20, 9, {})], lights=[(25, 9, EMBER, 120), (8, 9, AMBER, 80)], decor=[("ash", 30, 15), ("shoes", 21, 13)]),
    "V2-12": room((2, 2), "Quảng trường Lò Bánh", FIGHT, ARENA, "setts", ("great_oven", 5, 4, 8, 3), [],
        "Lò bánh chung của cả phố, lửa đã tắt mà lò còn ấm. Dorrin và Maeve vẫn làm mẻ bánh cho lễ. Sân trống để thấy bụi bột rơi ở đâu. Miệng lò và chậu than ở góc còn sưởi được, mỗi pha một lần.",
        mats=[("flourdust", "ell", 12, 9, 6, 3)], solid=[("flour_sacks", 32, 5, 3, 2)],
        props=[miniboss("baker_couple", "miniboss_v2_12", "MINIBOSS_BAKER_COUPLE", ["key_street_gate"], ["ITEM_KEY_STREET_GATE"], **items(("ember", 6), ("rye", 3))), ("warmth", (9, 8), {"look": ""}), ("warmth", (32, 14), {})],
        lights=[(9, 8, EMBER, 170), (30, 9, WARM, 120), (20, 15, WARM, 90)], decor=[("washing", 24, 4)]),
    "V2-13": room((3, 2), "Phòng trọ của người chép thuê", STORY, HOUSE, "planks", ("writer_room", 9, 5, 9, 3), [("C", 26, 12), ("X", 21, 13)],
        "Một người chép thuê đã ngồi viết tên cho cả phố, từng nhà một, trả công bằng bánh. Bản nháp còn đầy bàn.",
        solid=[("table", 24, 8, 4, 2)], props=[note((20, 8), "doc_street_names")], lights=[(13, 8, WARM, 120), (27, 9, SOUL, 70)], decor=[("papers", 23, 14), ("papers", 14, 13)]),
    "V2-14": room((2, 3), "Bậc lên Sảnh Hội", STORY, AVENUE, "flag", ("guild_steps", 24, 4, 10, 4), [("G", 14, 9), ("D", 20, 14), ("L", 8, 6)],
        "Phố hết ở chân bậc đá trắng. Trên kia là nơi người ta quyết định thay cho cả phố.",
        solid=[("statue", 10, 15, 2, 2)], props=[stairs(29, 10, 3, True)], lights=[(29, 9, AMBER, 150), (9, 8, AMBER, 80)], decor=[("banners", 14, 4)]),
    "V2-S": room((4, 0), "Hầm rượu của một nhà", STORY, SMALL, "planks", ("cellar_racks", 11, 5, 8, 3), [],
        "Sau bức tường giả: chăn, nước, bánh khô cho mười người. Có người đã bảo cả nhà đừng đi lễ. Họ trốn ở đây tới sáng rồi ra khỏi thành.",
        props=[note((21, 9), "doc_hidden_cellar"), chest((26, 11), "chest_v2_s_1", **items(("ember", 6), ("rye", 2)))], lights=[(15, 8, WARM, 130)], decor=[("candles", 23, 7), ("toys", 14, 13)], secret=True),
}
F2_LINKS = [
    ("V2-01", "V2-02", "OPEN", "", True), ("V2-02", "V2-03", "OPEN", "", False), ("V2-03", "V2-04", "OPEN", "", False), ("V2-01", "V2-05", "OPEN", "", False),
    ("V2-02", "V2-06", "OPEN", "", True), ("V2-05", "V2-06", "OPEN", "", False), ("V2-06", "V2-07", "OPEN", "", True), ("V2-03", "V2-07", "OPEN", "", False),
    ("V2-07", "V2-08", "OPEN", "", False), ("V2-04", "V2-08", "OPEN", "", False), ("V2-08", "V2-09", "OPEN", "", False), ("V2-05", "V2-10", "OPEN", "", False),
    ("V2-10", "V2-11", "OPEN", "", False), ("V2-06", "V2-11", "OPEN", "", False), ("V2-11", "V2-12", "OPEN", "", False), ("V2-07", "V2-12", "OPEN", "", True),
    ("V2-12", "V2-13", "OPEN", "", False), ("V2-13", "V2-08", "ONE_WAY", "", False), ("V2-12", "V2-14", "KEY_GATE", "key_street_gate", True), ("V2-04", "V2-S", "SKILL", "illusory_wall", False),
]

# --- 3. Sảnh Hội Người Giữ Lửa: wine carpets, gold, dark panelling, portraits --------------------------

F3 = {
    "V3-01": room((0, 0), "Tiền sảnh", REST, NAVE, "checker", ("grand_doors", 23, 5, 9, 2), [("V", 34, 7)],
        "Nền đá ca rô bóng lạnh, thảm đỏ chạy thẳng vào trong. Nơi này được xây để người bước vào thấy mình nhỏ.",
        mats=[("carpet", "rect", 0, 9, 39, 12)], solid=[("column", 7, 14, 2, 2), ("column", 30, 14, 2, 2)], props=[lamp(3, "V3-01", 4, "lamp_t2_01")], lights=[(12, 7, WARM, 130), (27, 8, WARM, 110)], decor=[("banners", 5, 5), ("banners", 34, 5)]),
    "V3-02": room((1, 0), "Hành lang chân dung", STORY, GALLERY, "parquet", ("portrait_wall", 22, 6, 13, 2), [("U", 7, 9), ("C", 28, 13), ("V", 36, 9)],
        "Chân dung những người giữ lửa, tro phủ kín mặt. Chữ ký bên dưới chỉ hiện khi nhìn bằng Mắt Lửa.",
        mats=[("carpet", "rect", 0, 9, 39, 12)], solid=[("statue", 10, 15, 2, 2), ("statue", 30, 15, 2, 2)], props=[hint((28, 9), "RUINS_READ_PORTRAITS", 1, needs_fire_eye=True)], lights=[(28, 8, WARM, 140), (8, 9, COLD, 80)], decor=[("candles", 15, 8)]),
    "V3-03": room((2, 0), "Phòng ăn dài", FIGHT, HALL, "parquet", ("dining_hearth", 23, 4, 8, 3), [("Q", 9, 8), ("G", 30, 12), ("U", 34, 7), ("V", 5, 17)],
        "Bàn dài chia phòng làm hai. Ghế của từng người còn khắc tên, ghế cuối bàn bị đục mất chữ.",
        solid=[("long_table", 11, 11, 7, 2), ("long_table", 23, 15, 7, 2)], props=[chest((13, 6), "chest_t2_03_1", **items(("ember", 5), ("wood", 3))), hint((21, 8), "RUINS_READ_ROLLCALL", 0)],
        traps=[(PILLAR, 20, 17, CRACKED)], lights=[(27, 8, EMBER, 150), (10, 9, WARM, 90)], decor=[("banners", 5, 4), ("plates", 26, 14)]),
    "V3-04": room((3, 0), "Sổ Tên", PUZZLE, APSE, "checker", ("name_banner", 5, 8, 3, 3), [],
        "Bia sáu cái tên bị tro liếm mất chữ đầu. Tên đúng nằm rải rác khắp tầng này: ở chân dung, sổ điểm danh, bảng học trò.",
        props=[("names", (20, 11), {"flag_id": "puzzle_t2_04", "reward_flag": "doc_hearthkeeper_roster"})], lights=[(20, 9, WARM, 150)], decor=[("candles", 10, 9), ("candles", 29, 9)]),
    "V3-05": room((0, 1), "Phòng áo choàng", REST, SMALL, "parquet", ("robe_rack", 22, 5, 7, 3), [],
        "Mười ba móc áo, mười hai áo. Nơi người giữ lửa cởi bỏ chức vị trước khi về nhà.",
        mats=[("rug", "rect", 12, 9, 20, 13)], props=[("altar", (14, 8), {})], lights=[(25, 8, WARM, 120), (14, 9, WARM, 90)], decor=[("candles", 11, 7)]),
    "V3-06": room((1, 1), "Lớp tập việc", STORY, HOUSE, "parquet", ("blackboard", 22, 5, 8, 2), [("C", 26, 13), ("X", 12, 12)],
        "Lớp dạy trẻ con cách nuôi lửa: ít thôi, và ngày nào cũng nuôi. Góc bảng có một chữ Y nhỏ của người dạy.",
        solid=[("pupil_desk", 11, 9, 3, 1), ("pupil_desk", 15, 14, 3, 1), ("pupil_desk", 24, 10, 3, 1)], props=[note((17, 7), "mem_ruins_1"), hint((27, 8), "RUINS_READ_SCHOOL", 1)], lights=[(26, 8, WARM, 130), (12, 8, WARM, 80)], decor=[("papers", 19, 15)]),
    "V3-07": room((2, 1), "Cầu thang lớn", FIGHT, CROSS, "checker", ("grand_stair", 22, 4, 6, 5), [("G", 26, 12), ("G", 13, 13), ("D", 20, 14), ("V", 5, 8), ("L", 13, 6)],
        "Cầu thang đôi dẫn lên tầng đã sập. Hai lính khiên giữ hai nhánh, Maren chọn đánh bên nào trước.",
        mats=[("carpet", "rect", 0, 9, 39, 12)], solid=[("column", 8, 13, 2, 2), ("column", 30, 13, 2, 2)], lights=[(25, 9, WARM, 150), (12, 8, WARM, 80)], decor=[("banners", 14, 4)]),
    "V3-08": room((3, 1), "Kho của Hội", REWARD, HOUSE, "planks", ("guild_vault", 22, 5, 8, 3), [("G", 13, 12), ("V", 31, 14)],
        "Của để dành cho mùa đông của cả thành: than, bản vẽ, áo ấm. Không ai kịp đem chia.",
        solid=[("crates", 8, 7, 3, 2), ("crates", 14, 15, 3, 2)], props=[chest((26, 10), "chest_t2_08_1", key="key_storeroom", grants=["blueprint3_smith_hammer"], notes=["ITEM_BLUEPRINT3_HAMMER"], **items(("ember", 4), ("wood", 4)))], lights=[(26, 9, WARM, 130), (10, 9, WARM, 70)], decor=[("coal", 29, 10)]),
    "V3-09": room((1, 2), "Phòng gương lửa", PUZZLE, HALL, "checker", ("mirror_frame", 3, 16, 4, 2), [],
        "Bốn gương đồng và một tia lửa. Phòng để trống vì tia sáng phải đi được khắp phòng.",
        props=[("mirrors", (20, 11), {"flag_id": "puzzle_t2_07", "reward_flag": "mirror_door", "second_flag": "key_storeroom"})], lights=[(11, 8, EMBER, 120), (28, 9, WARM, 90)], decor=[("banners", 8, 4), ("banners", 29, 4)]),
    "V3-10": room((2, 2), "Phòng tranh luận", STORY, ROTUNDA, "parquet", ("debate_seats", 22, 5, 11, 3), [],
        "Mười ba ghế xếp vòng. Mười hai ghế quay vào, một ghế xô ngược ra cửa. Biên bản đêm đó còn trên bục: ai đó đã nói không.",
        mats=[("ring", "ell", 19.5, 12, 7, 4.4)], solid=[("pulpit", 19, 13, 2, 1)], props=[note((16, 11), "doc_debate_minutes")], lights=[(27, 9, WARM, 140), (12, 11, COLD, 80)], decor=[("papers", 23, 14), ("fallen_chair", 9, 12)]),
    "V3-11": room((3, 2), "Bếp của Hội", FIGHT, HOUSE, "tiles", ("guild_kitchen", 10, 5, 8, 3), [("H", 25, 12), ("Q", 14, 13), ("Y", 31, 7), ("V", 31, 15), ("K", 17, 15)],
        "Người Giữ Lửa Rỗng đầu tiên, vẫn trông bếp. Ông thổi lửa thành đường: đứng xéo với ông.",
        solid=[("table", 20, 9, 4, 2)], props=[chest((8, 14), "chest_v3_11_1", grants=["recipe_honey_wine"], notes=["ITEM_RECIPE_HONEY_WINE"], **items(("honey", 2)))], traps=[(OIL, 27, 8, {})], lights=[(14, 8, EMBER, 150), (28, 9, WARM, 80)], decor=[("shelf_pots", 24, 5)]),
    "V3-12": room((0, 2), "Nhà nguyện nhỏ", FIGHT, APSE, "checker", ("small_altar", 23, 5, 6, 3), [("P", 14, 13), ("D", 27, 13), ("L", 9, 9), ("V", 34, 10)],
        "Đoàn rước vào tới đây rồi quên mất đường ra, cứ đi quanh hai hàng ghế.",
        mats=[("carpet", "rect", 18, 8, 21, 18)], solid=[("pew", 10, 15, 5, 1), ("pew", 25, 15, 5, 1)], lights=[(26, 8, WARM, 140), (9, 10, WARM, 80)], decor=[("candles", 22, 8), ("candles", 30, 9)]),
    "V3-13": room((1, 3), "Phòng phán quyết", FIGHT, HALL, "checker", ("judge_bench", 23, 4, 10, 4), [("G", 12, 10), ("C", 28, 11), ("X", 20, 14), ("U", 6, 7), ("V", 35, 17)],
        "Nơi Hội xử người không chịu nộp tên. Tượng ở đây có dáng của những người đã bị gạch khỏi sổ.",
        mats=[("carpet", "rect", 0, 9, 39, 12)], solid=[("column", 9, 15, 2, 2), ("column", 29, 15, 2, 2)], props=[hint((21, 8), "RUINS_READ_STATUE_RULE", 1)], lights=[(28, 9, WARM, 140), (7, 9, COLD, 90)], decor=[("banners", 13, 4)]),
    "V3-14": room((2, 3), "Bàn chép dài", FIGHT, ARENA, "parquet", ("ink_desk", 5, 4, 10, 3), [],
        "Bàn chép tên của cả thành. Kẻ Chép Tên nhìn Maren đánh rồi viết lại đúng thứ cô vừa làm.",
        mats=[("carpet", "rect", 10, 7, 29, 16)], props=[miniboss("name_scribe", "miniboss_t2_12", "MINIBOSS_NAME_SCRIBE", ["key_temple", "doc_scribe_last_page", "awakening_2"],
            ["ITEM_KEY_TEMPLE", "DOC_SCRIBE_LAST_PAGE", "ITEM_AWAKENING"], **items(("ember", 6))), ("warmth", (32, 9), {})], lights=[(10, 8, SOUL, 120), (20, 12, WARM, 170), (32, 8, WARM, 110)], decor=[("papers", 13, 15), ("papers", 28, 9), ("banners", 31, 4)]),
    "V3-15": room((3, 3), "Cửa sắt xuống kho", STORY, SMALL, "flag", ("iron_door", 21, 5, 7, 3), [("X", 14, 13)],
        "Cầu thang xoắn xuống lòng đất. Trên cửa: Tên đã vào thì không ra.",
        props=[stairs(24, 11, 4, True)], lights=[(24, 9, SOUL, 130), (12, 8, WARM, 80)], decor=[("papers", 18, 14)]),
    "V3-S": room((4, 0), "Phòng của một người", STORY, SMALL, "parquet", ("plain_room", 11, 5, 9, 3), [],
        "Sau bức tường giả: một phòng ngủ giản dị, giường gấp gọn, móc đèn trống. Huy hiệu để lại trên gối.",
        mats=[("rug", "rect", 12, 10, 19, 13)], props=[note((22, 9), "relic_ruins_badge"), chest((27, 11), "chest_t2_s_1", **items(("ember", 8)))], lights=[(15, 8, WARM, 130)], decor=[("candles", 24, 7)], secret=True),
}
F3_LINKS = [
    ("V3-01", "V3-02", "OPEN", "", True), ("V3-02", "V3-03", "OPEN", "", False), ("V3-03", "V3-04", "OPEN", "", False), ("V3-01", "V3-05", "OPEN", "", False),
    ("V3-02", "V3-06", "OPEN", "", True), ("V3-05", "V3-06", "OPEN", "", False), ("V3-06", "V3-07", "OPEN", "", False), ("V3-03", "V3-07", "OPEN", "", False),
    ("V3-07", "V3-08", "OPEN", "", False), ("V3-08", "V3-04", "ONE_WAY", "", False), ("V3-06", "V3-09", "OPEN", "", True), ("V3-05", "V3-12", "OPEN", "", False),
    ("V3-12", "V3-09", "OPEN", "", False), ("V3-07", "V3-10", "OPEN", "", False), ("V3-09", "V3-10", "OPEN", "", False), ("V3-10", "V3-11", "OPEN", "", False),
    ("V3-09", "V3-13", "FLAG_GATE", "mirror_door", True), ("V3-13", "V3-14", "OPEN", "", True), ("V3-14", "V3-15", "FLAG_GATE", "miniboss_t2_12", True), ("V3-04", "V3-S", "SKILL", "illusory_wall", False),
]

# --- 4. Kho Tên: walls of drawers, pale paper, blue ink light -----------------------------------------

F4 = {
    "V4-01": room((0, 0), "Quầy nhận tên", REST, NAVE, "slate", ("name_counter", 22, 5, 11, 3), [("V", 34, 11)],
        "Một ô cửa nhỏ để đưa giấy vào. Phía ngoài có ghế chờ. Người ta đã xếp hàng để tới đây.",
        solid=[("bench", 6, 16, 4, 1), ("bench", 14, 16, 4, 1)], props=[lamp(4, "V4-01", 5, "lamp_v4_01")], lights=[(12, 7, WARM, 120), (27, 8, SOUL, 120)], decor=[("papers", 25, 12), ("strips", 5, 5)]),
    "V4-02": room((1, 0), "Hành lang ngăn kéo", FIGHT, GALLERY, "slate", ("drawer_wall", 22, 6, 14, 2), [("X", 15, 10), ("X", 27, 14), ("C", 32, 11), ("V", 5, 8)],
        "Trang Sống đầu tiên: giấy bay thành bầy, xếp lại thành hình người khi thấy Maren. Kệ sách nghiêng đổ được lên chúng.",
        solid=[("bookcase", 9, 14, 2, 3)], traps=[(PILLAR, 20, 13, SHELF)], lights=[(29, 9, SOUL, 140), (7, 9, WARM, 80)], decor=[("papers", 14, 15), ("strips", 12, 6)]),
    "V4-03": room((2, 0), "Giếng sách", FIGHT, HALL, "slate", ("book_well", 15, 8, 10, 7), [("X", 8, 8), ("C", 31, 9), ("X", 30, 16), ("V", 35, 5)],
        "Giếng sâu nhiều tầng kệ, đáy phát sáng xanh. Giấy bay qua được, chân thì không: phải chạy vòng.",
        land_pit=True, solid=[("bookcase", 5, 14, 2, 3), ("bookcase", 33, 13, 2, 3)], lights=[(20, 11, SOUL, 190), (7, 7, WARM, 70)], decor=[("strips", 9, 4), ("strips", 28, 4)]),
    "V4-04": room((3, 0), "Bốn cuốn biên niên", PUZZLE, OCTAGON, "slate", ("chronicle_stand", 6, 9, 3, 4), [],
        "Bốn cuốn sách trên bốn giá kể một chuyện. Mở theo đúng thứ tự thì hiểu Tro Lặng từ đâu mà ra.",
        mats=[("ring", "ell", 19.5, 11.5, 7, 5)], props=[("books", (20, 11), {"mode": 5, "flag_id": "puzzle_v4_04", "reward_flag": "key_name_drawer", "part_offsets": [(-96, -40), (96, -40), (-96, 56), (96, 56)],
            "part_symbols": [2, 0, 1, 3], "solution": [0, 1, 2, 3], "symbol_keys": ["CHRONICLE_1", "CHRONICLE_2", "CHRONICLE_3", "CHRONICLE_4"], "grants": ["doc_chronicle"], "notes": ["ITEM_KEY_NAME_DRAWER", "DOC_CHRONICLE"]})],
        lights=[(20, 11, SOUL, 150), (12, 7, WARM, 70), (28, 7, WARM, 70)], decor=[("strips", 14, 4), ("strips", 23, 4)]),
    "V4-05": room((0, 1), "Xưởng đóng sổ", FIGHT, HOUSE, "planks", ("binding_press", 23, 5, 7, 3), [("C", 13, 9), ("C", 27, 13), ("X", 18, 14), ("V", 8, 7)],
        "Kìm, chỉ, hồ dán, và hai kẻ chép vẫn đóng những cuốn sổ trống. Hồ dán đổ ra sàn làm chậm bước.",
        solid=[("table", 12, 13, 4, 2)], traps=[(WAX, 21, 12, wax(56, 24))], lights=[(26, 8, WARM, 130), (11, 8, WARM, 80)], decor=[("papers", 17, 9), ("papers", 28, 15)]),
    "V4-06": room((1, 1), "Bàn của Pell", STORY, CROSS, "slate", ("tall_desk", 12, 4, 5, 4), [("C", 24, 12), ("X", 14, 14), ("G", 31, 11), ("V", 25, 6)],
        "Pell là học việc, tay còn dính mực. Cậu chép lại một cái tên hàng nghìn lần để nó khỏi mất.",
        solid=[("bookcase", 7, 13, 2, 3), ("bookcase", 31, 13, 2, 3)], lights=[(14, 8, WARM, 120), (26, 9, SOUL, 90)], decor=[("papers", 18, 10), ("papers", 24, 16)]),
    "V4-07": room((2, 1), "Phòng đọc", REST, SMALL, "parquet", ("reading_hearth", 22, 5, 6, 3), [],
        "Ghế bành, lò sưởi nhỏ, đèn đọc sách. Phòng duy nhất trong Kho được làm cho người sống.",
        mats=[("rug", "rect", 13, 9, 25, 14)], solid=[("armchair", 13, 13, 2, 1)], props=[("altar", (14, 8), {})], lights=[(25, 8, EMBER, 140), (14, 9, WARM, 80)], decor=[("books", 27, 13)]),
    "V4-08": room((3, 1), "Ngăn kéo để trống", STORY, GALLERY, "slate", ("open_drawer", 22, 6, 9, 2), [("X", 12, 10), ("U", 7, 8), ("V", 36, 7)],
        "Hàng nghìn ngăn kéo đóng kín, một ngăn mở và trống không. Nhãn ngăn còn đúng một chữ cái.",
        solid=[("ladder", 32, 14, 2, 1)], props=[hint((26, 9), "RUINS_READ_DRAWER_Y", 0)], lights=[(26, 9, SOUL, 130), (8, 9, COLD, 80)], decor=[("strips", 12, 6), ("papers", 24, 13)]),
    "V4-09": room((4, 1), "Tủ của người trông kho", REWARD, SMALL, "parquet", ("curator_cabinet", 10, 5, 9, 3), [("C", 24, 13)],
        "Những thứ người trông kho không nỡ cho vào ngăn: đồ chơi, thư tình, một bó lúa khô.",
        props=[chest((24, 8), "chest_v4_09_1", key="key_name_drawer", grants=["recipe_name_soup"], notes=["ITEM_RECIPE_NAME_SOUP"], **items(("ember", 6), ("honey", 2)))], lights=[(15, 8, WARM, 120), (25, 9, SOUL, 80)], decor=[("toys", 13, 12)]),
    "V4-10": room((0, 2), "Máy đóng dấu", REWARD, HALL, "slate", ("stamp_machine", 23, 4, 8, 4), [("G", 28, 13), ("H", 12, 9), ("X", 18, 15), ("V", 35, 6)],
        "Máy đóng dấu ĐÃ NỘP vẫn chạy, hơi nóng phụt ra theo nhịp. Đứng sao cho lính khiên ở giữa luồng hơi.",
        solid=[("crates", 6, 14, 3, 2)], props=[chest((35, 12), "chest_v4_10_1", **items(("ember", 5)))], traps=[(VENT, 21, 13, {"look": "bellows"})], lights=[(27, 9, EMBER, 130), (9, 8, WARM, 90)], decor=[("papers", 15, 11)]),
    "V4-11": room((1, 2), "Rừng dải tên", FIGHT, HALL, "slate", ("strip_forest", 22, 4, 13, 3), [("D", 14, 9), ("D", 27, 11), ("X", 21, 14), ("L", 8, 6), ("V", 35, 16)],
        "Tên viết trên dải giấy treo từ trần xuống, đi qua thì chúng thì thầm. Đèn lạc vào đây từ đêm lễ, chưa tìm được đường về.",
        solid=[("bookcase", 11, 14, 2, 3), ("bookcase", 27, 14, 2, 3)], lights=[(28, 9, SOUL, 150), (8, 8, AMBER, 80)], decor=[("strips", 4, 4), ("strips", 11, 4), ("strips", 15, 4)]),
    "V4-12": room((2, 2), "Gian chuông im", FIGHT, ARENA, "slate", ("bell_frame", 5, 4, 6, 3), [],
        "Thủ Thư Mù giữ yên lặng bằng tai. Năm quả chuông treo quanh gian: chuông nào kêu thì bà lao về phía đó.",
        mats=[("ring", "ell", 19.5, 11.5, 9, 6)], props=[miniboss("blind_librarian", "miniboss_v4_12", "MINIBOSS_BLIND_LIBRARIAN", ["key_name_vault", "doc_librarian_card"], ["ITEM_KEY_NAME_VAULT", "DOC_LIBRARIAN_CARD"], **items(("ember", 7), ("honey", 2))), ("warmth", (32, 9), {})],
        lights=[(8, 8, SOUL, 120), (20, 11, SOUL, 190), (32, 8, WARM, 90)], decor=[("strips", 13, 4), ("strips", 24, 4), ("strips", 31, 4)]),
    "V4-13": room((3, 2), "Tủ tên trẻ con", STORY, HOUSE, "parquet", ("small_drawers", 10, 5, 8, 3), [("Q", 25, 13)],
        "Ngăn kéo thấp, vừa tầm tay trẻ nhỏ. Nhiều ngăn chỉ có một cái tên và một hình vẽ.",
        solid=[("low_shelf", 21, 8, 4, 1)], props=[note((19, 11), "mem_ruins_4")], lights=[(14, 8, WARM, 120), (27, 9, SOUL, 80)], decor=[("toys", 27, 9), ("papers", 13, 13)]),
    "V4-14": room((2, 3), "Thang xuống Đền", STORY, NAVE, "blackstone", ("temple_descent", 23, 5, 10, 3), [("H", 14, 9), ("X", 13, 15)],
        "Kệ sách dừng lại, đá đen bắt đầu. Hơi nóng từ dưới thổi lên làm giấy bay ngược.",
        solid=[("column", 8, 14, 2, 2)], props=[stairs(28, 10, 5, True)], lights=[(28, 9, EMBER, 170), (10, 8, SOUL, 80)], decor=[("papers", 20, 13)]),
    "V4-15": room((3, 3), "Lò đốt bản thảo", REWARD, HOUSE, "blackstone", ("book_furnace", 10, 5, 8, 3), [("H", 26, 9), ("C", 20, 14), ("V", 31, 7)],
        "Nơi đốt sổ sau khi đã đọc tên vào lửa. Người Giữ Lửa Rỗng vẫn xúc giấy vào lò.",
        solid=[("book_heap", 9, 14, 4, 2)], props=[chest((29, 13), "chest_v4_15_1", **items(("ember", 6), ("sap", 2)))], traps=[(VENT, 22, 10, {"look": "bellows"})], lights=[(14, 8, EMBER, 160), (28, 9, EMBER, 80)], decor=[("ash", 18, 15), ("papers", 25, 15)]),
    "V4-S": room((4, 0), "Kệ sách cấm", STORY, SMALL, "parquet", ("banned_shelf", 11, 5, 8, 3), [],
        "Sau hố tro: những cuốn Hội không cho đọc. Một cuốn dạy cách chia lửa ra nhiều bếp nhỏ.",
        props=[note((21, 9), "doc_many_hearths"), chest((26, 11), "chest_v4_s_1", **items(("ember", 8)))], lights=[(15, 8, WARM, 130)], decor=[("candles", 23, 7)], secret=True),
}
F4_LINKS = [
    ("V4-01", "V4-02", "OPEN", "", True), ("V4-02", "V4-03", "OPEN", "", False), ("V4-03", "V4-04", "OPEN", "", False), ("V4-01", "V4-05", "OPEN", "", False),
    ("V4-02", "V4-06", "OPEN", "", True), ("V4-05", "V4-06", "OPEN", "", False), ("V4-06", "V4-07", "OPEN", "", False), ("V4-03", "V4-07", "OPEN", "", False),
    ("V4-07", "V4-08", "OPEN", "", False), ("V4-04", "V4-08", "OPEN", "", False), ("V4-08", "V4-09", "OPEN", "", False), ("V4-05", "V4-10", "OPEN", "", False),
    ("V4-10", "V4-11", "OPEN", "", False), ("V4-06", "V4-11", "OPEN", "", True), ("V4-11", "V4-12", "OPEN", "", True), ("V4-12", "V4-13", "OPEN", "", False),
    ("V4-13", "V4-08", "ONE_WAY", "", False), ("V4-13", "V4-15", "OPEN", "", False), ("V4-12", "V4-14", "KEY_GATE", "key_name_vault", True), ("V4-14", "V4-15", "ONE_WAY", "", False),
    ("V4-04", "V4-S", "SKILL", "ash_pit", False),
]

# --- 5. Đền Không Tắt: black stone, channels of molten orange, furnaces ---------------------------------

F5 = {
    "V5-01": room((0, 0), "Cửa đền", REST, NAVE, "blackstone", ("temple_doors", 22, 5, 11, 2), [("V", 5, 8)],
        "Đá đen ấm dưới chân. Từ đây xuống, không ngọn lửa nào được thắp bằng tay người nữa.",
        mats=[("channel", "rect", 0, 9, 39, 9), ("channel", "rect", 0, 12, 39, 12)], solid=[("fire_bowl", 8, 15, 2, 2), ("fire_bowl", 30, 15, 2, 2)], props=[lamp(5, "V5-01", 6, "lamp_t3_01")], lights=[(12, 7, WARM, 110), (27, 8, EMBER, 130), (20, 11, EMBER, 90)], decor=[]),
    "V5-02": room((1, 0), "Hành lang rãnh lửa", FIGHT, GALLERY, "blackstone", ("fire_channel_wall", 22, 6, 13, 2), [("H", 14, 9), ("H", 28, 14), ("Q", 20, 13), ("V", 27, 9)],
        "Hai Người Giữ Lửa canh hai rãnh. Đường lửa của họ chạy theo rãnh: nhìn rãnh là biết chỗ đứng.",
        mats=[("channel", "rect", 0, 9, 39, 9), ("channel", "rect", 0, 12, 39, 12)], solid=[("column", 9, 14, 2, 2), ("column", 31, 9, 2, 2)], lights=[(28, 9, EMBER, 150), (8, 9, EMBER, 90)], decor=[]),
    "V5-03": room((2, 0), "Phòng lò phụ", REWARD, HALL, "blackstone", ("twin_furnaces", 22, 4, 12, 3), [("H", 27, 12), ("G", 14, 12), ("U", 7, 7), ("V", 35, 17)],
        "Hai lò phụ thở luân phiên. Lính khiên cố đứng giữa luồng hơi mà không lùi.",
        solid=[("coal_heap", 5, 15, 4, 2)], props=[chest((12, 6), "chest_t3_03_1", **items(("ember", 4), ("wood", 4), ("sap", 2)))], traps=[(VENT, 24, 9, {"look": "bellows"}), (VENT, 32, 14, {"look": "bellows"})], lights=[(28, 8, EMBER, 170), (8, 9, COLD, 70)], decor=[("cracks", 18, 15)]),
    "V5-04": room((0, 1), "Cái nôi", PUZZLE, ROTUNDA, "blackstone", ("cradle_niche", 6, 8, 3, 3), [],
        "Một cái nôi đá giữa bốn cột biểu tượng, và bài đếm trẻ con là thứ tự của nghi lễ.",
        mats=[("ring", "ell", 19.5, 11.5, 8, 5.4)], props=[("chant", (20, 11), {"flag_id": "puzzle_t3_04", "reward_flag": "key_temple_store"}), note((32, 9), "mem_ruins_2", needs_flag="puzzle_t3_04")], lights=[(20, 11, EMBER, 140), (8, 9, WARM, 80)], decor=[("candles", 9, 11)]),
    "V5-05": room((1, 1), "Khối Than Gốc", REST, SMALL, "blackstone", ("root_coal", 23, 5, 6, 4), [],
        "Một khối Than Gốc nứt đôi, ấm như lưng một con vật đang ngủ. Bàn thờ dựa vào nó.",
        props=[("altar", (14, 8), {}), hint((22, 11), "RUINS_READ_ROOT_COAL", 3)], lights=[(26, 8, EMBER, 150), (14, 9, WARM, 80)], decor=[("candles", 11, 7)]),
    "V5-06": room((2, 1), "Cầu qua hồ lửa", FIGHT, ARENA, "blackstone", ("fire_lake_gate", 5, 4, 8, 3), [],
        "Người Rước Đuốc đứng đợi ở đây với ngọn lửa cuối cùng còn được cầm bằng tay. Ông không chặn đường ai, ông chỉ không biết đưa nó cho ai.",
        mats=[("ring", "ell", 19.5, 11.5, 11, 6.4)], props=[miniboss("torchbearer", "miniboss_t3_06", "MINIBOSS_TORCHBEARER", ["doc_rite_order", "awakening_3", "relic_last_torch"], ["DOC_RITE_ORDER", "ITEM_AWAKENING", "RELIC_LAST_TORCH"], **items(("ember", 8))), ("warmth", (32, 14), {})],
        lights=[(9, 8, EMBER, 130), (20, 11, EMBER, 180), (32, 15, EMBER, 90)], decor=[("cracks", 30, 7)]),
    "V5-07": room((0, 2), "Kho đền", REWARD, HOUSE, "blackstone", ("offering_racks", 22, 5, 9, 3), [("U", 27, 13), ("G", 13, 13), ("V", 8, 7), ("K", 23, 15)],
        "Đồ người ta mang tới dâng: xẻng, dao, nhẫn cưới. Không món nào được đốt, chỉ có tên là được đốt.",
        solid=[("crates", 16, 7, 3, 2)], props=[chest((29, 10), "chest_t3_09_1", key="key_temple_store", grants=["blueprint3_woodcutter_axe"], notes=["ITEM_BLUEPRINT3_AXE"], **items(("ember", 8)))], lights=[(26, 8, WARM, 130), (10, 8, EMBER, 80)], decor=[("keepsakes", 20, 12)]),
    "V5-08": room((1, 2), "Vách tên bị cào", STORY, GALLERY, "blackstone", ("scratched_wall", 22, 6, 12, 2), [("H", 13, 13), ("X", 30, 13), ("V", 36, 8)],
        "Tên khắc từ sàn tới trần, tất cả đều bị cào nát từ phía ngoài vào.",
        props=[hint((28, 9), "RUINS_READ_SCRATCHED", 2)], solid=[("column", 9, 15, 2, 2)], lights=[(28, 9, COLD, 130), (8, 9, EMBER, 90)], decor=[("cracks", 17, 15)]),
    "V5-09": room((2, 2), "Vách ong lễ", REWARD, HOUSE, "blackstone", ("honey_wall", 9, 5, 9, 3), [("Y", 22, 8), ("Y", 25, 9), ("H", 26, 13), ("V", 31, 7)],
        "Ong xây tổ sau lưng tượng lễ, nơi đá luôn ấm. Chúng là thứ duy nhất ở đây làm ra được cái gì đó ngọt.",
        solid=[("fire_bowl", 14, 13, 2, 2)], lights=[(13, 8, AMBER, 150), (28, 9, EMBER, 80)], decor=[("petals", 20, 10)]),
    "V5-10": room((3, 1), "Phòng rửa tay của Anselm", STORY, OCTAGON, "blackstone", ("wash_basin", 22, 5, 6, 3), [("H", 24, 12), ("Q", 13, 13), ("V", 32, 9)],
        "Anselm già nhất trong những người giữ lửa. Ông rửa tay mãi mà tro không sạch.",
        solid=[("fire_bowl", 14, 8, 2, 2)], traps=[(DUST, 28, 14, INCENSE)], lights=[(25, 8, WARM, 130), (12, 9, EMBER, 90)], decor=[("ash", 18, 15)]),
    "V5-11": room((3, 2), "Hầm bễ gió", FIGHT, HALL, "blackstone", ("great_bellows", 22, 4, 11, 4), [("H", 13, 10), ("G", 27, 12), ("D", 20, 15), ("L", 8, 6), ("V", 35, 17)],
        "Bễ gió khổng lồ thổi lửa lên lễ đài. Mỗi nhịp thở đẩy cả người lẫn quái dạt đi.",
        solid=[("pipes", 6, 13, 5, 1)], traps=[(VENT, 17, 7, {"look": "bellows"}), (VENT, 31, 15, {"look": "bellows"})], props=[chest((36, 10), "chest_v5_11_1", **items(("ember", 5), ("honey", 2)))], lights=[(27, 9, EMBER, 150), (8, 8, AMBER, 80)], decor=[("cracks", 14, 16)]),
    "V5-12": room((1, 3), "Ngọn đèn trước lễ đài", REST, AVENUE, "blackstone", ("last_lamp", 22, 5, 6, 3), [],
        "Đèn rước cuối cùng. Nhật ký của người canh đêm lễ để lại dưới chân đèn kể nốt chuyện đã xảy ra.",
        mats=[("channel", "rect", 18, 5, 18, 21), ("channel", "rect", 21, 5, 21, 21)], props=[lamp(5, "V5-12", 7, "lamp_t3_10", (13, 8)), note((30, 9), "doc_night_of_ash"), ("altar", (8, 12), {})], lights=[(13, 8, WARM, 120), (25, 8, WARM, 120), (20, 17, EMBER, 120)], decor=[("candles", 30, 6)]),
    "V5-13": room((1, 4), "Lễ đài Không Tắt", FIGHT, [rect(4, 4, 51, 28)], "blackstone", ("unfading_altar", 34, 4, 12, 4), [("B", 28, 12)],
        "Vòng lễ. Sáu người giữ lửa vẫn đứng quanh, giữ một ngọn lửa không còn ai cần. Gọi họ về từng người thì ông yếu đi.",
        size=(56, 32), shift=(-8, 0), mats=[("rite", "ell", 27.5, 16.5, 15, 9.5)], lights=[(28, 17, EMBER, 200), (12, 9, EMBER, 130), (43, 9, EMBER, 150), (12, 25, EMBER, 120), (43, 25, EMBER, 120)], decor=[("cracks", 16, 25), ("cracks", 40, 24)], boss=True),
    "V5-14": room((1, 5), "Đường Than Gốc", STORY, SMALL, "rootrock", ("warm_wall", 22, 6, 6, 3), [],
        "Đường hầm xuyên qua rễ và than, chạy rất xa. Bức vách cuối đường ấm như lò sưởi ở quán.",
        shift=(0, 10), props=[hint((24, 11), "RUINS_READ_WARM_WALL", 4, grants=["seen_warm_wall"])], lights=[(25, 9, WARM, 150), (13, 9, EMBER, 80)], decor=[]),
    "V5-S": room((3, 0), "Góc của Y.", STORY, SMALL, "blackstone", ("unlit_hearth", 11, 5, 7, 3), [],
        "Một bếp nhỏ xây bằng tay, giấu sau hố tro, ngay dưới mũi Chủ Lễ. Bếp trống: ngọn lửa đã được mang đi.",
        props=[note((21, 9), "doc_ruins_letter_y"), chest((26, 11), "chest_t3_s_1", **items(("ember", 10)))], lights=[(15, 8, WARM, 140)], decor=[("candles", 23, 7)], secret=True),
}
F5_LINKS = [
    ("V5-01", "V5-02", "OPEN", "", True), ("V5-02", "V5-03", "OPEN", "", False), ("V5-01", "V5-04", "OPEN", "", False), ("V5-02", "V5-05", "OPEN", "", True),
    ("V5-04", "V5-05", "OPEN", "", False), ("V5-03", "V5-06", "OPEN", "", False), ("V5-05", "V5-06", "OPEN", "", False), ("V5-06", "V5-10", "OPEN", "", False),
    ("V5-10", "V5-11", "OPEN", "", False), ("V5-05", "V5-08", "OPEN", "", True), ("V5-07", "V5-08", "OPEN", "", False), ("V5-07", "V5-04", "ONE_WAY", "", False),
    ("V5-08", "V5-09", "OPEN", "", False), ("V5-06", "V5-09", "OPEN", "", False), ("V5-09", "V5-11", "OPEN", "", False), ("V5-08", "V5-12", "OPEN", "", True),
    ("V5-12", "V5-13", "KEY_GATE", "key_temple", True), ("V5-13", "V5-14", "FLAG_GATE", "celebrant_down", True), ("V5-03", "V5-S", "SKILL", "ash_pit", False),
]

FLOORS = {
    1: {"title": "Đường Rước Lửa", "entrance": "V1-01", "stairs_down": "V1-15", "rooms": F1, "links": F1_LINKS,
        "key_sources": {"key_statue_box": "V1-04", "key_hearthkeepers": "V1-04", "key_guild_seal": "V1-12"}, "variants": ["collapse V1-05>V1-10", "procession V1-10", "lantern V1-05", "statue V1-13"]},
    2: {"title": "Phố Tro", "entrance": "V2-01", "stairs_down": "V2-14", "rooms": F2, "links": F2_LINKS,
        "key_sources": {"key_lantern_shop": "V2-04", "key_street_gate": "V2-12"}, "variants": ["collapse V2-03>V2-07", "procession V2-11", "lantern V2-10", "statue V2-14"]},
    3: {"title": "Sảnh Hội Người Giữ Lửa", "entrance": "V3-01", "stairs_down": "V3-15", "rooms": F3, "links": F3_LINKS,
        "key_sources": {"mirror_door": "V3-09", "key_storeroom": "V3-09", "miniboss_t2_12": "V3-14"}, "variants": ["collapse V3-05>V3-12", "procession V3-07", "lantern V3-10", "statue V3-11"]},
    4: {"title": "Kho Tên", "entrance": "V4-01", "stairs_down": "V4-14", "rooms": F4, "links": F4_LINKS,
        "key_sources": {"key_name_drawer": "V4-04", "key_name_vault": "V4-12"}, "variants": ["collapse V4-05>V4-10", "procession V4-13", "lantern V4-08", "statue V4-06"]},
    5: {"title": "Đền Không Tắt", "entrance": "V5-01", "stairs_down": "", "rooms": F5, "links": F5_LINKS,
        "key_sources": {"key_temple_store": "V5-04", "celebrant_down": "V5-13"}, "variants": ["collapse V5-05>V5-06", "procession V5-08", "lantern V5-10", "statue V5-09"]},
}

SOLID_NAMES = {
    "banner": "cọc cờ", "column_drums": "cột đổ", "column": "cột đá", "bench": "ghế đá", "handcart": "xe kéo lễ", "table": "bàn", "crates": "thùng gỗ", "statue": "tượng", "banner_rolls": "bó cờ",
    "bunk": "giường tầng", "flowerbox": "chậu hoa", "barrels": "thùng nước", "stall": "quầy chợ", "stove": "bếp lò", "flour_sacks": "bao bột", "fence": "hàng rào", "long_table": "bàn ăn dài",
    "pupil_desk": "bàn học", "pulpit": "bục", "pew": "ghế nguyện", "bookcase": "kệ sách", "ladder": "thang kệ", "armchair": "ghế bành", "low_shelf": "kệ thấp", "book_heap": "đống sách",
    "fire_bowl": "chậu lửa", "coal_heap": "đống than", "pipes": "ống gió",
}
LAND_NAMES = {
    "city_gate": "cổng thành", "lantern_float": "kiệu đèn hình ngọn lửa", "lantern_arch": "giàn đèn lồng", "dry_basin": "chậu đá", "torch_racks": "giá đuốc", "dry_fountain": "đài phun cạn",
    "road_shrine": "am thờ", "grandstand": "khán đài", "banner_store": "kho cờ", "fallen_litter": "kiệu đổ", "lamp_ladder": "thang thắp đèn", "guard_statue": "tượng lính", "shield_wall": "tường khiên",
    "lamp_monument": "tháp đèn rước", "inner_gate": "cổng trong", "broken_lantern_pile": "núi đèn cũ", "street_sign_house": "nhà đầu phố", "row_houses": "dãy nhà", "market_hall": "mái chợ cháy",
    "quiet_houses": "bốn cửa nhà", "supper_table": "bàn ăn tối", "watch_post": "chòi canh phố", "street_well": "giếng phố", "flour_loft": "gác bột", "lantern_shop": "tiệm đèn lồng",
    "ash_garden": "luống lúa trong tro", "barricade": "hàng chắn", "great_oven": "lò bánh chung", "writer_room": "góc người chép thuê", "guild_steps": "bậc đá trắng", "cellar_racks": "hầm rượu",
    "grand_doors": "cửa lớn", "portrait_wall": "tường chân dung", "dining_hearth": "lò sưởi phòng ăn", "name_banner": "phướn tên", "robe_rack": "mười ba móc áo", "blackboard": "bảng đen",
    "grand_stair": "cầu thang đôi", "guild_vault": "kho mùa đông", "mirror_frame": "khung gương vỡ", "debate_seats": "mười ba ghế", "guild_kitchen": "bếp lớn", "small_altar": "bàn lễ nhỏ",
    "judge_bench": "bục phán quyết", "ink_desk": "bàn chép dài", "iron_door": "cửa sắt", "plain_room": "phòng ngủ giản dị", "name_counter": "quầy nhận tên", "drawer_wall": "tường ngăn kéo",
    "book_well": "giếng sách", "chronicle_stand": "giá biên niên", "binding_press": "máy ép sổ", "tall_desk": "bàn chép cao", "reading_hearth": "lò sưởi nhỏ", "open_drawer": "ngăn kéo trống",
    "curator_cabinet": "tủ người trông kho", "stamp_machine": "máy đóng dấu", "strip_forest": "rừng dải tên", "bell_frame": "giá chuông", "small_drawers": "tủ tên trẻ con", "temple_descent": "thang xuống đền",
    "book_furnace": "lò đốt sách", "banned_shelf": "kệ sách cấm", "temple_doors": "cửa đền", "fire_channel_wall": "vách rãnh lửa", "twin_furnaces": "hai lò phụ", "cradle_niche": "hốc nôi",
    "root_coal": "khối Than Gốc", "fire_lake_gate": "cửa hồ lửa", "offering_racks": "giá đồ dâng", "scratched_wall": "vách tên bị cào", "honey_wall": "vách ong", "wash_basin": "chậu rửa tay",
    "great_bellows": "bễ gió khổng lồ", "last_lamp": "đèn rước cuối", "unfading_altar": "lễ đài", "warm_wall": "vách ấm", "unlit_hearth": "bếp nhỏ",
}
