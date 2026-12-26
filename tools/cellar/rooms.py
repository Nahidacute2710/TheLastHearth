"""D4: the rooms of the Cellar under the inn, one screen each (40 x 22 tiles, 16 px).

Same words as tools/mine/rooms.py. Read by tools/gen_cellar_floors.py (scenes, floor data,
docs/redesign/CELLAR_ROOMS.md) and tools/pixel_art/paint_cellar_rooms.py (the painted rooms).

Marks: W / O / J / K the ash of a regular (Weary Traveler, Old Miner, Ash Hunter, Ash Courier): it asks
one question over and over, E gives it the dish it misses, or it is relit like anybody else.
E grey ember (drinks light), M hollow miner, B coal beetle, F hollow burner, R hollow root, I wisp,
X living pages, Q one of the townsfolk, V coal vein, G glow moss, Z the Breath.
"""
import importlib.util
import os

_spec = importlib.util.spec_from_file_location("mine_rooms", os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mine", "rooms.py"))
_mine = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_mine)
W, H = _mine.W, _mine.H
size_of, origin_of, door_side, doors_of = _mine.size_of, _mine.origin_of, _mine.door_side, _mine.doors_of
FIGHT, PUZZLE, REST, STORY, REWARD = _mine.FIGHT, _mine.PUZZLE, _mine.REST, _mine.STORY, _mine.REWARD
WARM, COLD, EMBER, MOSS, DAY, SOUL, AMBER = "warm", "cold", "ember", "moss", "day", "soul", "amber"


def rect(x0, y0, x1, y1):
    return ("rect", x0, y0, x1, y1)


def ell(cx, cy, rx, ry):
    return ("ell", cx, cy, rx, ry)


def items(*pairs):
    ids = {"ember": "ember_coal", "honey": "temple_honey", "stew": "mushroom_stew", "tea": "glow_moss_tea"}
    return {"items": ["res://data/items/%s.tres" % ids[k] for k, _ in pairs], "counts": [n for _, n in pairs]}


def room(cell, name, intent, carve, floor, land, marks, why, rough=0, mats=(), solid=(), props=(), traps=(), lights=(), decor=(), pits=(), **more):
    return dict(cell=cell, name=name, intent=intent, carve=carve, floor=floor, land=land, marks=list(marks), why=why, rough=rough, mats=list(mats),
                solid=list(solid), props=list(props), traps=list(traps), lights=list(lights), decor=list(decor), pits=list(pits), **more)


def hint(at, key, look=0, **extra):
    return ("hint", at, dict({"text_key": key, "look": look}, **extra))


def note(at, flag, **extra):
    return ("note", at, dict({"flag_id": flag, "title_key": flag.upper()}, **extra))


def stairs(x, y, target, down):
    return ("stairs", (x, y), {"level_id": "cellar", "target_floor": target, "target_spawn": "entrance" if down else "from_below", "going_down": down})


# Under the Inn: low rooms with thick walls. Everything is a thing she has upstairs, older.
F1 = {
    "H1-01": room((0, 0), "Chân cầu thang", REST, [rect(9, 6, 30, 16)], "cellarstone", ("cellar_stairs", 16, 5, 8, 3), [],
        "Tiếng quán còn nghe rõ trên đầu. Một cái thùng gỗ có dấu quai xách mòn nhẵn: đúng cỡ tay Maren hồi nhỏ.",
        solid=[("barrels", 10, 13, 3, 2)], props=[hint((27, 9), "CELLAR_READ_COATS", 1)], lights=[(20, 8, WARM, 190), (12, 9, WARM, 80)], decor=[("shelf_pots", 26, 6)]),
    "H1-02": room((1, 0), "Hầm rượu", FIGHT, [rect(4, 5, 35, 17)], "cellarstone", ("cellar_racks", 6, 5, 8, 3), [("W", 24, 8), ("E", 29, 14), ("E", 12, 14)],
        "Lữ Khách đứng giữa những thùng rượu, hỏi đường về nhà. Người này không muốn đánh. Mấy đốm xám quanh chân ông thì khác.",
        solid=[("barrels", 29, 6, 3, 2)], lights=[(14, 9, WARM, 130), (30, 9, WARM, 90)], decor=[("puddle", 22, 15)]),
    "H1-03": room((2, 0), "Kho củi", FIGHT, [rect(3, 5, 36, 18)], "earthfloor", ("wood_stack", 22, 5, 11, 3), [("O", 17, 8), ("E", 9, 14), ("E", 28, 14), ("E", 32, 11)],
        "Bài học của Đốm Xám: chúng uống ánh sáng. Đứng cạnh chậu lửa nguội cho chúng lao tới, chúng rơi vào chậu và lửa sáng lại.",
        solid=[("logs", 6, 7, 3, 2), ("logs", 30, 16, 3, 2)], props=[("bowl", (20, 13), {})], lights=[(10, 7, WARM, 110), (28, 9, WARM, 100)], decor=[("chips", 24, 10), ("axe", 13, 6)]),
    "H1-04": room((3, 0), "Bếp cũ", REST, [rect(5, 5, 34, 17)], "brick", ("old_kitchen", 8, 5, 9, 3), [("J", 24, 9)],
        "Bếp đầu tiên của quán, nằm ngay dưới bếp bây giờ. Ống khói thông lên trên, nên đứng đây nghe được cả quán: chỗ của Hồi Âm.",
        solid=[("table", 26, 12, 4, 2)], props=[("echo", (13, 11), {}), hint((22, 6), "CELLAR_READ_RECIPE", 1)], lights=[(12, 8, EMBER, 170), (28, 9, WARM, 100)], decor=[("shelf_pots", 27, 5)]),
    "H1-05": room((3, 1), "Phòng ngủ cũ", STORY, [rect(8, 6, 31, 16)], "planks", ("old_bedroom", 9, 6, 8, 3), [],
        "Cái cũi có khắc vạch đo chiều cao. Vạch cuối ghi đúng ngày tro rơi. Trên bàn là bản nháp của mọi lá thư.",
        mats=[("rug", "rect", 15, 11, 24, 14)], solid=[("shelf_low", 27, 7, 3, 1)], props=[hint((14, 10), "CELLAR_READ_MARKS", 2, grants=["seen_height_marks"]), note((25, 10), "doc_cellar_drafts")],
        lights=[(16, 9, WARM, 150)], decor=[("toys", 22, 9)]),
    "H1-06": room((2, 1), "Phòng ăn cũ", FIGHT, [rect(3, 5, 36, 18)], "planks", ("old_dining", 14, 9, 11, 4), [("K", 30, 8), ("E", 8, 8), ("E", 8, 15), ("E", 31, 15), ("E", 19, 16)],
        "Bàn dài để chạy vòng. Người Đưa Thư hỏi có thư cho mình không, và ở đây chưa ai từng gửi cho người đưa thư lá nào.",
        solid=[("sideboard", 6, 5, 3, 1)], props=[("bowl", (10, 11), {}), ("bowl", (29, 12), {}), ("chest", (34, 6), items(("ember", 8), ("honey", 2)))], lights=[(20, 8, WARM, 140), (33, 8, WARM, 70)], decor=[("washing", 24, 6)]),
    "H1-07": room((1, 1), "Bốn ngọn đèn của quán", PUZZLE, [rect(5, 5, 34, 18)], "cellarstone", ("lamp_board", 8, 5, 7, 2), [],
        "Mỗi tối bà thắp bốn ngọn đèn theo một thứ tự. Bốn vị khách, mỗi người nhớ một ngọn. Thắp sai thì đốm xám chui ra.",
        mats=[("ring", "ell", 19.5, 11.5, 7, 4.6)],
        props=[("lamps", (20, 12), {"mode": 6, "flag_id": "puzzle_h1_07", "reward_flag": "cellar_lamps", "part_offsets": [(-128, 40), (-56, 72), (56, 72), (128, 40)],
            "part_symbols": [2, 3, 0, 1], "solution": [0, 1, 2, 3], "symbol_keys": ["CELLAR_LAMP_DOOR", "CELLAR_LAMP_COUNTER", "CELLAR_LAMP_STOVE", "CELLAR_LAMP_STAIRS"],
            "fail_spawns_trap": True, "trap_scene": "res://scenes/enemies/cellar/grey_ember.tscn", "trap_count": 2, "notes": ["CELLAR_LAMPS_NOTE"]}),
            ("board", (12, 8), {"text_key": "CELLAR_READ_LAMPS", "look": 1})], lights=[(11, 8, WARM, 90), (28, 7, WARM, 80)], decor=[]),
    "H1-08": room((0, 1), "Cửa khóa từ trong", STORY, [rect(8, 6, 31, 16)], "cellarstone", ("locked_door", 12, 5, 8, 3), [],
        "Cửa dày ba lớp gỗ, then cài ở phía bên kia. Bà không nhốt thứ gì ở dưới. Bà nhốt chính mình.",
        props=[stairs(16, 10, 2, True), hint((23, 9), "CELLAR_READ_BOLT", 2)], lights=[(16, 9, EMBER, 130), (24, 8, WARM, 70)], decor=[("cracks", 24, 13)]),
}
F1_LINKS = [
    ("H1-01", "H1-02", "OPEN", "", True), ("H1-02", "H1-03", "OPEN", "", True), ("H1-03", "H1-04", "OPEN", "", True), ("H1-04", "H1-05", "OPEN", "", True),
    ("H1-05", "H1-06", "OPEN", "", True), ("H1-06", "H1-07", "OPEN", "", True), ("H1-07", "H1-08", "FLAG_GATE", "cellar_lamps", True), ("H1-07", "H1-02", "ONE_WAY", "", False),
]

# The Root Coal Road: rock, roots and living coal. The three old places show through the cracks.
F2 = {
    "H2-01": room((0, 0), "Bậc đá ấm", REST, [ell(19.5, 11.5, 13, 6)], "rootrock", ("root_wall", 22, 5, 9, 3), [("G", 11, 13)],
        "Đá ấm như lưng một con vật đang ngủ. Tiếng quán chỉ còn là tiếng bát chạm nhau.",
        rough=1, props=[stairs(14, 9, 1, False)], lights=[(15, 9, WARM, 130), (26, 9, EMBER, 120)], decor=[("roots", 14, 15)]),
    "H2-02": room((1, 0), "Kẽ nứt: đường ray", FIGHT, [ell(19.5, 11.5, 17, 7.6), rect(2, 9, 37, 13)], "rootrock", ("mine_crack", 21, 5, 10, 3), [("M", 14, 8), ("M", 25, 14), ("B", 30, 11), ("V", 8, 15)],
        "Mỏ lộ ra qua vách: đoạn ray treo giữa trời, đèn ca khuya còn cháy. Thợ rơi xuống đây vẫn đào.",
        rough=1, solid=[("boulder", 10, 6, 2, 2)], lights=[(26, 8, COLD, 150), (9, 12, EMBER, 90)], decor=[("rails", 0, 11, 17, 11)]),
    "H2-03": room((2, 0), "Kẽ nứt: rễ rừng", FIGHT, [ell(19.5, 11.5, 17, 7.8), rect(2, 9, 37, 13)], "rootrock", ("forest_crack", 9, 5, 11, 3), [("F", 27, 9), ("R", 12, 14), ("I", 24, 15), ("I", 31, 13)],
        "Rễ cây xuyên trần, sáng ánh đèn lồng. Người Đốt Rừng vẫn đi tìm thứ gì chưa cháy.",
        rough=1, mats=[("moss", "ell", 14, 12, 7, 3.5)], solid=[("stump", 27, 14, 2, 2)], lights=[(15, 8, AMBER, 150), (30, 12, EMBER, 90)], decor=[("roots", 28, 6)]),
    "H2-04": room((3, 0), "Kẽ nứt: những dải tên", STORY, [ell(19.5, 11.5, 16, 7.6), rect(2, 9, 20, 13)], "rootrock", ("vael_crack", 21, 5, 10, 3), [("Q", 24, 12), ("Q", 29, 13)],
        "Dải tên lọt qua kẽ đá, rơi mãi không chạm đất. Hai người dân đứng đọc, đọc tới chỗ tên mình thì ngừng.",
        rough=1, props=[hint((20, 9), "CELLAR_READ_STRIPS", 2)], solid=[("boulder", 11, 14, 2, 2)], lights=[(26, 8, SOUL, 150), (8, 11, EMBER, 80)], decor=[]),
    "H2-05": room((3, 1), "Sông than", FIGHT, [rect(3, 5, 36, 18), ell(19.5, 11.5, 17.5, 7.6)], "rootrock", ("coal_river", 12, 5, 3, 14), [("M", 24, 9), ("I", 31, 8), ("X", 27, 16), ("E", 6, 8), ("V", 33, 16)],
        "Than Gốc chảy như sông. Hai cầu đá: ai cũng phải qua cầu trước mặt người khác. Ba khu cũ đứng chung một phòng, mỗi khu một kẻ.",
        rough=0, land_open=True, pits=[(12, 5, 3, 3), (12, 11, 3, 3), (12, 16, 3, 3)], bridges=[(12, 8, 3, 3), (12, 14, 3, 2)], solid=[("boulder", 20, 13, 2, 2)], props=[("chest", (6, 15), items(("ember", 12), ("stew", 1)))], lights=[(13, 11, EMBER, 220), (30, 9, EMBER, 80)], decor=[]),
    "H2-06": room((2, 1), "Đoạn chỉ còn đèn hông", FIGHT, [ell(19.5, 11.5, 17, 7), rect(2, 9, 37, 13)], "rootrock", ("coal_seam", 9, 5, 9, 3), [("E", 26, 8), ("E", 14, 14), ("E", 24, 15)],
        "Không còn đèn nào ngoài đèn hông của Maren. Tiếng quán tắt hẳn, trừ ở một kẽ nứt nhỏ trên trần. Đốm xám thấy cô trước.",
        rough=1, props=[("bowl", (19, 10), {}), ("echo", (30, 10), {})], lights=[(13, 8, EMBER, 60), (31, 8, WARM, 60)], decor=[("roots", 24, 6)]),
    "H2-07": room((1, 1), "Bàn ăn cho hai người", STORY, [rect(9, 6, 30, 16)], "planks", ("table_for_two", 16, 9, 8, 3), [],
        "Hai cái bát, hai cái thìa, một ghế đã mòn. Bà dọn bàn cho hai người mỗi tối, mười mấy năm.",
        props=[("table", (20, 13), {})], lights=[(20, 10, WARM, 170)], decor=[]),
    "H2-08": room((0, 1), "Phòng Lửa", FIGHT, [rect(2, 4, 37, 19)], "ashfloor", ("keeper_seat", 17, 4, 6, 2), [("Z", 19, 9)],
        "Nơi hai ngọn lửa gặp nhau và một người ngồi giữa. Phòng trống trơn: chỉ có hơi thở của nó để nhìn.",
        mats=[("breath", "ell", 19.5, 11.5, 14, 6.6)], lights=[(20, 6, WARM, 110), (8, 9, COLD, 120), (31, 9, COLD, 120), (20, 16, COLD, 150)], decor=[], boss=True),
}
F2_LINKS = [
    ("H2-01", "H2-02", "OPEN", "", True), ("H2-02", "H2-03", "OPEN", "", True), ("H2-03", "H2-04", "OPEN", "", True), ("H2-04", "H2-05", "OPEN", "", True),
    ("H2-05", "H2-06", "OPEN", "", True), ("H2-06", "H2-07", "OPEN", "", True), ("H2-07", "H2-08", "OPEN", "", True),
]

FLOORS = {
    1: {"title": "Dưới Quán", "entrance": "H1-01", "stairs_down": "H1-08", "rooms": F1, "links": F1_LINKS, "key_sources": {"cellar_lamps": "H1-07"}, "variants": []},
    2: {"title": "Đường Than Gốc", "entrance": "H2-01", "stairs_down": "", "rooms": F2, "links": F2_LINKS, "key_sources": {}, "variants": []},
}

SOLID_NAMES = {"barrels": "thùng rượu", "logs": "đống củi", "table": "bàn", "shelf_low": "kệ thấp", "sideboard": "tủ bát", "boulder": "đá tảng", "stump": "gốc cây"}
LAND_NAMES = {
    "cellar_stairs": "cầu thang lên quán", "cellar_racks": "giá thùng rượu", "wood_stack": "tường củi", "old_kitchen": "bếp cũ và ống khói", "old_bedroom": "giường, cũi có vạch đo chiều cao",
    "old_dining": "bàn ăn dài", "lamp_board": "bảng treo đèn", "locked_door": "cửa ba lớp gỗ", "root_wall": "vách rễ", "mine_crack": "kẽ nứt thấy ray mỏ", "forest_crack": "kẽ nứt thấy rễ và đèn rừng",
    "vael_crack": "kẽ nứt thấy dải tên", "coal_river": "sông than", "coal_seam": "vỉa than cháy ngầm", "table_for_two": "bàn dọn cho hai người", "keeper_seat": "ghế của người canh lửa",
}
