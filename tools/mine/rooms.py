"""D1 (F): the rooms of the Abandoned Mine, one screen each (40 x 22 tiles, 16 px).

One dictionary per room. Read by tools/gen_mine_floors.py (scenes, floor data, docs/redesign/
MINE_ROOMS.md) and by tools/pixel_art/paint_mine_rooms.py (the painted background of the room).

A room starts as solid rock; `carve` opens floor, `rock` puts rock back:
  ("rect", x0, y0, x1, y1)  tiles, both ends included     ("ell", cx, cy, rx, ry)
`rough` = how ragged the edges are (0 = built by people, 2 = a natural cave).
`solid` = things one cannot walk through: (kind, x, y, w, h). Every one has a reason in `why`.
`pits`  = holes: nobody walks there, bats and stones fly over: (x, y, w, h).
`marks` = enemies and things to gather: (letter, x, y). `props` = doors, chests, puzzles...
`traps` = things both sides can use: (kind, x, y, {values}).
`floor` = ground material, `mats` = patches of others: (material, shape...).
`land`  = the one big thing the room is remembered by: (kind, x, y, w, h), its footprint is solid
          unless `land_open`. `lights` = (x, y, colour, radius px).
`intent` is one of FIGHT, PUZZLE, REST, STORY, REWARD.
"""
W, H = 40, 22
FIGHT, PUZZLE, REST, STORY, REWARD = "Chiến đấu", "Câu đố", "Nghỉ", "Kể chuyện", "Thưởng"

HALL = [("rect", 2, 4, 37, 19)]
CAVE = [("ell", 19.5, 11.5, 18, 8.4)]
WARM, COLD, EMBER, MOSS, DAY, SOUL = "warm", "cold", "ember", "moss", "day", "soul"


def items(*pairs):
    ids = {"ember": "ember_coal", "mushroom": "cave_mushroom", "moss": "glow_moss", "wing": "bat_wing"}
    return {"items": ["res://data/items/%s.tres" % ids[k] for k, _ in pairs], "counts": [n for _, n in pairs]}


F1 = {
    "1-01": dict(cell=(0, 0), name="Cửa mỏ", intent=REST, carve=HALL, rough=1, floor="gravel",
        mats=[("planks", "rect", 9, 5, 16, 9)], land=("headframe", 24, 4, 7, 4),
        solid=[("crates", 33, 5, 3, 2), ("cart_old", 6, 16, 3, 2)],
        marks=[("M", 30, 15)], props=[("lift", (12, 5), {"floor_number": 1})], traps=[],
        lights=[(4, 6, DAY, 150), (12, 5, WARM, 90), (27, 8, WARM, 100)], decor=[("sign", 17, 5), ("rails", 9, 11, 39, 11), ("helmets", 32, 4)],
        why="Chỗ thở đầu tiên: ánh ngày rọi từ giếng thang, tháp nâng đứng im. Xe hỏng và thùng gỗ dồn vào góc, giữa phòng để trống."),
    "1-02": dict(cell=(1, 0), name="Sân xe goòng", intent=FIGHT, carve=HALL, rough=0, floor="gravel",
        mats=[("planks", "rect", 2, 9, 37, 13)], land=("crane", 25, 4, 8, 3),
        solid=[("ore_heap", 9, 6, 3, 2), ("crates", 30, 15, 3, 2), ("cart_old", 11, 16, 3, 2)],
        marks=[("V", 5, 6), ("V", 35, 17), ("E", 20, 7), ("E", 13, 15), ("E", 28, 10)], props=[],
        traps=[("cart", 6, 11, {"run": 27})], lights=[(14, 5, WARM, 90), (29, 6, WARM, 110), (6, 17, WARM, 70)],
        decor=[("rails", 0, 11, 39, 11), ("bucket", 29, 10)],
        why="Bài học về xe goòng: đường ray cắt ngang giữa phòng, đẩy xe khi thợ đứng trên ray. Đống quặng và thùng gỗ chia hai lối hai bên ray."),
    "1-03": dict(cell=(0, 1), name="Lán thợ", intent=STORY, carve=[("rect", 2, 5, 37, 18)], rough=0, floor="planks",
        mats=[("rug", "rect", 14, 10, 24, 14)], land=("bunkhouse", 24, 4, 12, 3),
        solid=[("bunk", 3, 14, 2, 3), ("bunk", 7, 14, 2, 3), ("table", 17, 11, 4, 2), ("stove", 14, 5, 2, 2)],
        marks=[("E", 28, 11), ("E", 11, 9), ("V", 34, 16)], props=[("chest", (4, 7), items(("ember", 3)))], traps=[],
        lights=[(15, 7, EMBER, 90), (29, 7, WARM, 100), (19, 11, WARM, 80)], decor=[("clothesline", 5, 6), ("boots", 10, 17), ("bowls", 18, 11)],
        why="Giường, áo phơi, bát còn trên bàn: những người ở đây từng là người. Bàn giữa phòng để chạy vòng khi hai thợ cùng tới."),
    "1-04": dict(cell=(2, 1), name="Bốn ngọn đèn", intent=PUZZLE, carve=[("ell", 19.5, 11.5, 16, 8)], rough=0, floor="slab",
        mats=[("emblem", "ell", 19.5, 11.5, 6, 4)], land=("guild_arch", 7, 4, 6, 4), solid=[], marks=[],
        props=[("lamps", (19, 11), {"flag_id": "puzzle_1_04", "reward_flag": "key_small_copper", "grants": ["skill:calling"], "notes": ["SKILL_CALLING"],
            "part_offsets": [(8, -84), (152, 0), (8, 84), (-136, 0)], "part_symbols": [2, 0, 3, 1],
            "solution": [0, 1, 2, 3], "fail_spawns_trap": True, "trap_scene": "res://scenes/enemies/hollow_miner.tscn"})], traps=[],
        lights=[(9, 7, WARM, 80), (30, 7, COLD, 70)], decor=[],
        why="Phòng tròn trống để nhìn rõ bốn đèn quanh huy hiệu hội thợ. Tên khắc dưới mỗi đèn dạy Maren Tiếng Gọi."),
    "1-05": dict(cell=(2, 0), name="Vườn nấm", intent=REWARD, carve=CAVE + [("rect", 2, 9, 37, 13)], rough=2, floor="mud",
        mats=[("moss", "ell", 11, 13, 7, 4), ("moss", "ell", 29, 8, 6, 3)], land=("mushrooms", 23, 4, 9, 3),
        solid=[("roots", 9, 6, 2, 2), ("boulder", 29, 13, 3, 2)],
        marks=[("M", 6, 9), ("M", 10, 14), ("M", 31, 8), ("M", 26, 17), ("E", 22, 13), ("E", 30, 11)],
        props=[("chest", (33, 7), {"grants": ["recipe_bat_skewer"], "notes": ["ITEM_RECIPE_BAT_SKEWER"]})],
        traps=[("pool", 16, 16, {"extent": (56, 22)})], lights=[(27, 7, MOSS, 130), (9, 13, MOSS, 80)], decor=[("spores", 27, 9)],
        why="Nấm khổng lồ phát sáng, thợ lang thang hái nấm. Vũng nước cho biết nước dập lửa và làm chậm; tảng đá để dụ thợ vòng qua."),
    "1-06": dict(cell=(3, 0), name="Giếng dơi", intent=FIGHT, carve=CAVE + [("rect", 2, 9, 20, 13)], rough=2, floor="rock",
        mats=[], land=("deep_well", 16, 8, 8, 6), land_pit=True, solid=[("boulder", 31, 6, 2, 2)],
        marks=[("B", 20, 7), ("B", 28, 14), ("V", 34, 10), ("G", 6, 15), ("T", 31, 10)], props=[], traps=[],
        lights=[(20, 11, COLD, 130), (6, 8, WARM, 70)], decor=[("bridge_rope", 16, 8), ("chains", 27, 5)],
        why="Giếng sâu nhiều lớp giữa phòng: dơi và đá bay qua được, chân thì không. Phải chạy vòng để tới kẻ ném đá."),
    "1-07": dict(cell=(3, 1), name="Nhà cân than", intent=REWARD, carve=[("rect", 4, 5, 35, 18)], rough=0, floor="planks",
        mats=[("metal", "rect", 15, 9, 24, 14)], land=("scale", 7, 5, 8, 3), solid=[("sacks", 7, 15, 3, 2), ("sacks", 30, 15, 3, 2)],
        marks=[("E", 20, 12), ("E", 28, 9)],
        props=[("chest", (32, 7), {"key": "key_small_copper", "grants": ["blueprint_kitchen_cleaver"], "notes": ["ITEM_BLUEPRINT_CLEAVER"]})], traps=[("prop", 26, 13, {})],
        lights=[(12, 6, WARM, 100), (31, 7, WARM, 80)], decor=[("weights", 13, 8), ("ledger", 9, 8)],
        why="Harl vẫn canh cái cân. Rương khóa sau lưng ông. Giàn chống nứt cạnh bàn cân: đánh hai lần là sập."),
    "1-08": dict(cell=(1, 1), name="Bảng điểm danh", intent=FIGHT, carve=HALL, rough=0, floor="rock",
        mats=[("planks", "rect", 24, 15, 37, 19), ("gravel", "rect", 2, 9, 37, 13)], land=("shift_board", 5, 4, 9, 2),
        solid=[("crates", 27, 14, 3, 2), ("ore_heap", 10, 14, 3, 2)],
        marks=[("T", 33, 17), ("T", 5, 17), ("E", 14, 10), ("E", 26, 10)],
        props=[("note", (16, 7), {"flag_id": "doc_shift_log_1", "title_key": "DOC_SHIFT_LOG_1"})], quest=True,
        traps=[("prop", 20, 16, {}), ("prop", 30, 7, {})], lights=[(9, 6, WARM, 110), (31, 6, WARM, 80), (20, 17, WARM, 70)], decor=[("lockers", 31, 5)],
        why="Wenna ném đá theo nhịp sau đống quặng. Thùng và đống quặng là chỗ nấp của cả hai bên; hai giàn chống sập được."),
    "1-09": dict(cell=(1, 2), name="Trạm nghỉ của Người Giữ Lửa", intent=REST, carve=[("ell", 19.5, 11.5, 15, 7.6), ("rect", 2, 9, 37, 13)], rough=1, floor="slab",
        mats=[("rug", "rect", 16, 9, 23, 13)], land=("keeper_statue", 25, 4, 5, 4), solid=[("bench", 11, 7, 3, 1), ("bench", 11, 15, 3, 1)],
        marks=[("G", 30, 15), ("V", 9, 13)], props=[("altar", (20, 7), {})], traps=[],
        lights=[(20, 7, WARM, 140), (27, 8, WARM, 90)], decor=[("candles", 23, 7), ("candles", 16, 7)],
        why="Phòng tròn yên tĩnh trước Đốc Công Xích: bàn thờ, tượng người giữ lửa cầm đèn, hai ghế đá. Không có quái."),
    "1-10": dict(cell=(2, 2), name="Sảnh tời xích", intent=FIGHT, carve=HALL, rough=0, floor="slab",
        mats=[("metal", "ell", 19.5, 11.5, 9, 5)], land=("winch", 14, 4, 12, 2), solid=[], marks=[],
        props=[("miniboss", (20, 11), {"enemy_scene": "res://scenes/enemies/minibosses/chain_overseer.tscn", "flag_id": "miniboss_1_10", "first_gold": 40, "health_factor": 1.0, "size_factor": 1.25,
            "name_key": "MINIBOSS_CHAIN_OVERSEER", "grants": ["key_copper", "skill:ash_step", "doc_shift_log_2"], "notes": ["ITEM_KEY_COPPER", "SKILL_ASH_STEP", "DOC_SHIFT_LOG_2"]})],
        traps=[], lights=[(20, 6, WARM, 120), (5, 6, COLD, 80), (34, 6, COLD, 80)], decor=[("chains", 5, 5), ("chains", 33, 5), ("chain_pile", 8, 16)],
        why="Sàn trống để khoảng cách là tất cả. Xích của hắn chạy vào cái tời khổng lồ trên tường. Cột chống do hắn tự quật đổ."),
    "1-11": dict(cell=(0, 2), name="Kho bỏ quên", intent=REWARD, carve=[("rect", 10, 7, 37, 15)], rough=1, floor="planks", mats=[], land=("shelves", 14, 6, 10, 2),
        solid=[("crates", 29, 13, 3, 2)], marks=[], props=[("chest", (17, 11), items(("ember", 5), ("wing", 2)))], traps=[],
        lights=[(17, 9, WARM, 90)], decor=[("cobweb", 11, 7), ("cobweb", 34, 7)], why="Kho nhỏ sau màn tro: phần thưởng cho Bước Tro."),
    "1-12": dict(cell=(3, 2), name="Đầu dốc", intent=FIGHT, carve=HALL, rough=1, floor="gravel", mats=[("planks", "rect", 26, 7, 37, 15)], land=("incline", 28, 4, 8, 4),
        solid=[("boulder", 13, 7, 3, 2), ("cart_old", 17, 15, 3, 2)], marks=[("E", 14, 12), ("E", 22, 9), ("C", 24, 14), ("V", 5, 17)],
        props=[("stairs", (32, 10), {"target_floor": 2, "target_spawn": "entrance", "going_down": True})], traps=[("gas", 9, 9, {})],
        lights=[(32, 9, COLD, 130), (8, 6, WARM, 80)], decor=[("rails", 20, 11, 34, 11)],
        why="Bọ Giáp Than đầu tiên, có vỉa khí để nổ tung giáp của nó. Dốc kéo quặng chìm vào hơi lạnh của tầng dưới."),
    "1-S": dict(cell=(2, -1), name="Tượng Vael", intent=STORY, carve=[("ell", 19.5, 12, 12, 6.5)], rough=1, floor="slab", mats=[], land=("vael_statue", 16, 5, 8, 5),
        solid=[], marks=[], props=[("note", (20, 13), {"flag_id": "doc_vael_carving_1", "title_key": "DOC_VAEL_CARVING_1", "grants": ["skill:fire_eye"]})], traps=[],
        lights=[(20, 9, EMBER, 130)], decor=[("candles", 14, 11), ("candles", 25, 11)], secret=True, why="Tượng Vael mắt than sau vách nứt, nơi nhận Mắt Lửa."),
}
F1_LINKS = [
    ("1-01", "1-02", "OPEN", "", True), ("1-02", "1-05", "OPEN", "", True), ("1-05", "1-06", "OPEN", "", False),
    ("1-06", "1-07", "OPEN", "", False), ("1-05", "1-04", "OPEN", "", True), ("1-04", "1-08", "OPEN", "", True),
    ("1-08", "1-02", "ONE_WAY", "", False), ("1-01", "1-03", "OPEN", "", False), ("1-08", "1-09", "OPEN", "", True),
    ("1-09", "1-10", "OPEN", "", True), ("1-10", "1-12", "KEY_GATE", "key_copper", True),
    ("1-09", "1-11", "SKILL", "ash_veil", False), ("1-05", "1-S", "SKILL", "cracked_wall", False),
]

F2 = {
    "2-01": dict(cell=(0, 1), name="Trạm nâng hai", intent=REST, carve=HALL, rough=1, floor="wetrock", mats=[("metal", "rect", 9, 5, 16, 9)], land=("lift_wheel", 21, 4, 7, 3),
        solid=[("pipes", 31, 5, 5, 1)], marks=[], props=[("lift", (12, 5), {"floor_number": 2, "flag_id": "lift_2"}),
            ("stairs", (6, 16), {"target_floor": 1, "target_spawn": "from_below", "going_down": False})], traps=[],
        lights=[(12, 6, WARM, 100), (24, 7, COLD, 90)], decor=[("puddle", 25, 15), ("rails", 8, 11, 39, 11)],
        why="Chỗ thở: cần gạt thang máy và lối về tầng trên. Nước nhỏ giọt báo tầng này ướt và lạnh."),
    "2-02": dict(cell=(1, 0), name="Guồng nước", intent=FIGHT, carve=HALL, rough=1, floor="wetrock", mats=[("metal", "rect", 24, 8, 37, 13)], land=("waterwheel", 4, 4, 10, 6),
        solid=[("pump", 31, 15, 3, 2)], marks=[("V", 17, 6), ("C", 26, 10), ("E", 21, 15)], props=[],
        traps=[("pool", 10, 13, {"extent": (56, 22)}), ("prop", 23, 7, {})], lights=[(9, 7, COLD, 130), (30, 7, WARM, 90)], decor=[("channel", 4, 11), ("pipes_wall", 27, 4)],
        why="Guồng nước còn quay, đổ thành hồ nông: làm chậm, dập cháy, và bốc hơi nóng khi gặp lửa. Bọ trốn ở nửa khô."),
    "2-03": dict(cell=(2, 0), name="Rừng gỗ chống", intent=FIGHT, carve=HALL, rough=1, floor="gravel", mats=[("planks", "rect", 16, 8, 23, 19)], land=("timber_vault", 6, 4, 9, 2),
        solid=[("logs", 5, 15, 4, 2), ("logs", 30, 6, 4, 2)], marks=[("E", 12, 11), ("E", 26, 15), ("B", 24, 9)],
        props=[("chest", (5, 8), {"grants": ["recipe_moss_tea"], "notes": ["ITEM_RECIPE_MOSS_TEA"]})],
        traps=[("prop", 13, 8, {}), ("prop", 20, 12, {}), ("prop", 28, 9, {})], lights=[(10, 6, WARM, 100), (32, 7, WARM, 80), (20, 16, COLD, 70)], decor=[("chains", 24, 4)],
        why="Ba giàn chống xếp chéo phòng: dụ chúng vào rồi đánh sập từng cái. Đống gỗ che được đá ném."),
    "2-04": dict(cell=(3, 0), name="Hành lang ống hơi", intent=STORY, carve=[("rect", 2, 5, 37, 18)], rough=0, floor="metal", mats=[("wetrock", "rect", 2, 14, 37, 18)], land=("boiler", 21, 4, 8, 3),
        solid=[("crates", 13, 13, 2, 2), ("crates", 26, 13, 2, 2)], marks=[("E", 24, 10), ("T", 6, 8), ("T", 34, 16)], props=[],
        traps=[("steam", 11, 7, {"way": (0, 1)}), ("steam", 31, 7, {"way": (0, 1)})], lights=[(25, 7, EMBER, 110), (8, 6, COLD, 80), (34, 14, COLD, 70)], decor=[("pipes_wall", 5, 4), ("pipes_wall", 30, 4), ("puddle", 18, 16)],
        why="Tam vẫn canh nồi hơi, hai kẻ ném đá đứng ở góc. Mở van cho hơi phụt cắt ngang phòng để đuổi chúng; hai chồng thùng để áp sát."),
    "2-05": dict(cell=(1, 1), name="Bãi chuyển ray", intent=PUZZLE, carve=HALL, rough=0, floor="gravel", mats=[("planks", "rect", 9, 8, 28, 12)], land=("crane", 27, 4, 8, 3),
        solid=[], marks=[("E", 32, 14), ("E", 6, 16)], props=[("cart", (13, 9), {"flag_id": "fence_2_05", "lever_offsets": [(-48, 40), (32, 40)], "fence_offset": (112, 144), "dead_end_offset": (200, 0)})], traps=[],
        lights=[(13, 7, WARM, 100), (31, 7, WARM, 90), (20, 17, COLD, 80)], decor=[("signal", 9, 7), ("puddle", 30, 16)],
        why="Hai cần gạt chọn đường ray, xe goòng phá rào phía Nam. Sàn trống để thấy trọn đường ray."),
    "2-06": dict(cell=(2, 1), name="Hồ ngầm", intent=REST, carve=CAVE + [("rect", 17, 3, 22, 19), ("rect", 2, 9, 37, 13)], rough=2, floor="wetrock", mats=[("slab", "rect", 15, 9, 24, 13)], land=("lake", 26, 12, 8, 5), land_pit=True,
        solid=[], marks=[("G", 8, 14)], props=[("altar", (14, 7), {})], traps=[], lights=[(14, 7, WARM, 120), (30, 14, COLD, 130)], decor=[("boat", 27, 12), ("drips", 30, 6)],
        why="Mặt hồ soi ngược ánh đèn bàn thờ. Không có quái."),
    "2-07": dict(cell=(3, 1), name="Vỉa than lấp lánh", intent=FIGHT, carve=CAVE + [("rect", 2, 9, 37, 13), ("rect", 17, 2, 22, 19)], rough=2, floor="coal", mats=[("wetrock", "ell", 30, 15, 5, 3)], land=("coal_seam", 25, 4, 9, 4),
        solid=[("boulder", 12, 15, 3, 2)], marks=[("V", 11, 8), ("V", 28, 9), ("G", 25, 16), ("E", 16, 10), ("E", 26, 13), ("C", 31, 12)], props=[],
        traps=[("gas", 14, 11, {}), ("gas", 23, 14, {})], lights=[(29, 7, COLD, 130), (9, 9, WARM, 80)], decor=[("sparkle", 29, 6), ("rails", 0, 11, 15, 11)],
        why="Hai túi khí giữa phòng: một mồi lửa là nổ. Bọ và thợ cùng đứng canh vỉa; tảng đá chặn đường húc của bọ."),
    "2-08": dict(cell=(1, 2), name="Ngăn van", intent=REWARD, carve=[("rect", 8, 6, 31, 16)], rough=0, floor="metal", mats=[], land=("tank", 9, 5, 7, 3),
        solid=[("pump", 27, 7, 2, 2)], marks=[], props=[("chest", (20, 11), {"key": "key_valve", "grants": ["recipe_moss_cake", "skill:coal_leap"], "notes": ["ITEM_RECIPE_MOSS_CAKE", "SKILL_COAL_LEAP"], **items(("ember", 10))})], traps=[],
        lights=[(20, 10, EMBER, 110), (12, 8, COLD, 70)], decor=[("pipes_wall", 18, 5)], why="Rương sau van: Bật Than nằm trong lò nhỏ còn ấm."),
    "2-09": dict(cell=(3, 2), name="Kho thuốc nổ", intent=FIGHT, carve=HALL, rough=0, floor="planks", mats=[("gravel", "rect", 2, 14, 37, 19), ("slab", "rect", 17, 2, 22, 19)], land=("powder_racks", 25, 4, 11, 2),
        solid=[("shelf", 10, 7, 1, 5), ("shelf", 28, 10, 1, 4), ("sacks", 14, 12, 3, 2), ("sacks", 23, 8, 3, 2)], marks=[("E", 7, 10), ("C", 33, 12), ("T", 34, 17)],
        props=[("note", (13, 6), {"flag_id": "doc_shift_log_3", "title_key": "DOC_SHIFT_LOG_3"})], traps=[("keg", 8, 16, {}), ("keg", 32, 8, {}), ("keg", 28, 16, {})],
        lights=[(7, 6, WARM, 90), (30, 7, WARM, 90), (19, 6, COLD, 80), (19, 15, COLD, 80)], decor=[("maps", 5, 5)],
        why="Lối đá giữa phòng là đường an toàn của thợ: không thùng nào đặt trong tầm nổ, hai chồng bao cát chắn đường húc và đá ném. Ba thùng thuốc nằm hai bên, xa nhau nên không nổ dây chuyền: muốn dùng thì bước ra khỏi lối đá. Ilse ngồi giữa bản đồ cuộn."),
    "2-10": dict(cell=(1, 3), name="Máy bơm lớn", intent=PUZZLE, carve=HALL, rough=0, floor="metal", mats=[("wetrock", "rect", 2, 14, 37, 19)], land=("big_pump", 23, 4, 13, 3),
        solid=[], marks=[("E", 6, 15), ("E", 33, 15)], props=[("valves", (20, 13), {"flag_id": "puzzle_2_10", "reward_flag": "key_valve"})], traps=[("steam", 8, 7, {"way": (0, 1)})],
        lights=[(29, 7, EMBER, 130), (6, 7, COLD, 80)], decor=[("pipes_wall", 4, 4), ("pipes_wall", 12, 4), ("puddle", 9, 17)],
        why="Ba van trước mặt máy bơm, đồng hồ đo ngay trên máy. Một ống hơi thừa để tự học cách dùng."),
    "2-11": dict(cell=(2, 3), name="Gương nổ mìn", intent=FIGHT, carve=HALL + [("rect", 3, 3, 36, 19)], rough=1, floor="gravel", mats=[("coal", "ell", 20, 8, 12, 4)], land=("blast_face", 12, 3, 16, 2), solid=[], marks=[],
        props=[("miniboss", (20, 10), {"enemy_scene": "res://scenes/enemies/minibosses/hollow_demolisher.tscn", "flag_id": "miniboss_2_11", "health_factor": 1.0, "size_factor": 1.25,
            "name_key": "MINIBOSS_DEMOLITION", "grants": ["key_iron", "blueprint_smith_hammer", "skill:ash_pull"], "notes": ["ITEM_KEY_IRON", "ITEM_BLUEPRINT_HAMMER", "SKILL_ASH_PULL"]})], traps=[],
        lights=[(20, 6, EMBER, 130), (5, 6, WARM, 80), (34, 6, WARM, 80)], decor=[("fuse_rolls", 5, 16), ("rubble", 32, 16)],
        why="Gương đá khoan dở, lỗ mìn còn cắm ngòi. Phòng trống vì chính hắn bày trận bằng thùng và đá sập."),
    "2-12": dict(cell=(3, 3), name="Bếp ăn của thợ", intent=STORY, carve=[("rect", 2, 4, 37, 18)], rough=0, floor="planks", mats=[("slab", "rect", 3, 4, 12, 7)], land=("kitchen", 5, 4, 8, 2),
        solid=[("long_table", 15, 8, 8, 2), ("long_table", 15, 14, 8, 2)], marks=[("E", 12, 11), ("E", 26, 9), ("B", 30, 13)], props=[("chest", (34, 7), items(("mushroom", 4), ("wing", 3)))], traps=[],
        lights=[(8, 7, EMBER, 110), (19, 9, WARM, 90), (33, 6, WARM, 70)], decor=[("bowls", 17, 8), ("bowls", 19, 14), ("pots", 7, 4), ("clothesline", 26, 5)],
        why="Hai bàn dài chia phòng thành ba lối; thợ ngồi chờ bữa cơm không tới. Đánh vòng quanh bàn."),
    "2-13": dict(cell=(3, 4), name="Giếng Sâu", intent=STORY, carve=HALL, rough=1, floor="wetrock", mats=[("metal", "rect", 14, 13, 26, 17)], land=("great_shaft", 12, 6, 16, 6), land_pit=True,
        solid=[], marks=[], props=[("stairs", (20, 15), {"target_floor": 3, "target_spawn": "entrance", "going_down": True})], traps=[],
        lights=[(20, 9, EMBER, 150), (6, 7, COLD, 80), (34, 7, COLD, 80)], decor=[("chains", 13, 4), ("chains", 27, 4)],
        why="Giếng nhiều tầng, dưới đáy có ánh lửa và tiếng quát. Chỗ kết demo: chỉ đứng nhìn xuống."),
    "2-S": dict(cell=(2, 2), name="Phòng sắc lệnh", intent=STORY, carve=[("rect", 9, 6, 30, 16)], rough=0, floor="slab", mats=[("rug", "rect", 18, 7, 21, 16)], land=("archive", 11, 5, 6, 3),
        solid=[("desk", 24, 8, 3, 2)], marks=[], props=[("note", (20, 11), {"flag_id": "doc_vael_decree", "title_key": "DOC_VAEL_DECREE", "grants": ["skill:chain_hook"]})], traps=[],
        lights=[(20, 9, WARM, 110), (13, 8, WARM, 60)], decor=[("candles", 25, 8)], secret=True, why="Phòng giấy kín của hội: sắc lệnh và Móc Xích."),
}
F2_LINKS = [
    ("2-01", "2-05", "OPEN", "", True), ("2-05", "2-02", "OPEN", "", True), ("2-02", "2-03", "OPEN", "", True),
    ("2-03", "2-04", "OPEN", "", True), ("2-03", "2-06", "OPEN", "", False), ("2-04", "2-07", "OPEN", "", True),
    ("2-06", "2-07", "OPEN", "", False), ("2-07", "2-09", "OPEN", "", True), ("2-09", "2-12", "OPEN", "", True),
    ("2-12", "2-11", "OPEN", "", True), ("2-11", "2-10", "OPEN", "", False), ("2-12", "2-13", "OPEN", "", True),
    ("2-05", "2-08", "FLAG_GATE", "fence_2_05", False), ("2-10", "2-08", "ONE_WAY", "", False),
    ("2-06", "2-S", "SKILL", "illusory_wall", False),
]

F3 = {
    "3-01": dict(cell=(0, 0), name="Cổng lò", intent=REST, carve=HALL, rough=1, floor="ash", mats=[("slab", "rect", 9, 5, 16, 9)], land=("forge_gate", 23, 4, 9, 4), solid=[("boulder", 34, 15, 2, 2)], marks=[],
        props=[("lift", (12, 5), {"floor_number": 3, "flag_id": "lift_3"}), ("stairs", (6, 16), {"target_floor": 2, "target_spawn": "from_below", "going_down": False})], traps=[],
        lights=[(12, 6, WARM, 90), (27, 8, EMBER, 140)], decor=[("rubble", 30, 17), ("cracks", 25, 14)], why="Cổng sắt còn đỏ hơi than: từ đây là nơi mỏ tự cháy."),
    "3-02": dict(cell=(1, 0), name="Mạch than cháy", intent=FIGHT, carve=HALL, rough=2, floor="ash", mats=[("coal", "rect", 2, 14, 37, 19)], land=("burning_seam", 23, 4, 12, 4),
        solid=[("boulder", 10, 7, 3, 2), ("boulder", 24, 15, 3, 2)], marks=[("V", 6, 7), ("V", 34, 10), ("C", 28, 12), ("E", 16, 10), ("E", 30, 16)], props=[],
        traps=[("gas", 20, 14, {}), ("gas", 30, 9, {})], lights=[(28, 8, EMBER, 160), (7, 16, EMBER, 70)], decor=[("cracks", 14, 12), ("cracks", 31, 13)],
        why="Mạch than cháy cả bức tường; khí rỉ ra hai chỗ. Đá tảng chặn đường húc và che lúc khí nổ."),
    "3-03": dict(cell=(2, 0), name="Hào chống", intent=STORY, carve=HALL, rough=1, floor="ash", mats=[("planks", "rect", 2, 9, 37, 13)], land=("timber_vault", 25, 4, 9, 2),
        solid=[("logs", 7, 6, 4, 2), ("logs", 28, 15, 4, 2)], marks=[("E", 20, 11), ("E", 13, 14), ("T", 34, 8)], props=[("chest", (4, 7), items(("ember", 6), ("moss", 3)))],
        traps=[("prop", 13, 10, {}), ("prop", 25, 11, {})], lights=[(30, 6, WARM, 90), (6, 8, WARM, 70), (17, 17, EMBER, 70)], decor=[("cracks", 16, 16)],
        why="Corr đỡ trần bằng chính vai mình. Hai giàn chống yếu: sập trúng ai người đó chịu."),
    "3-04": dict(cell=(3, 0), name="Cầu xích", intent=FIGHT, carve=HALL, rough=1, floor="slab", mats=[], land=("chasm", 11, 4, 18, 5), land_pit=True, solid=[("boulder", 9, 15, 2, 2)], marks=[("T", 33, 10), ("T", 33, 17), ("B", 20, 13), ("E", 24, 15)], props=[], traps=[("steam", 20, 18, {"way": (0, -1)})],
        lights=[(20, 7, EMBER, 150), (35, 7, COLD, 70)], decor=[("chains", 12, 4), ("chains", 27, 4), ("bridge_rope", 11, 6)],
        why="Vực cháy phía trên, lối hẹp phía dưới: đá và dơi băng qua vực. Mạch hơi cắt lối hẹp, dùng để mở đường."),
    "3-05": dict(cell=(0, 1), name="Hang nấm trắng", intent=FIGHT, carve=CAVE + [("rect", 17, 2, 22, 19), ("rect", 2, 9, 37, 13)], rough=2, floor="ash", mats=[("moss", "ell", 10, 14, 6, 4)], land=("pale_mushrooms", 26, 4, 7, 4), solid=[("roots", 9, 6, 2, 2)],
        marks=[("G", 7, 13), ("M", 30, 9), ("V", 26, 16), ("E", 24, 12), ("E", 13, 9), ("B", 20, 8)], props=[], traps=[("pool", 13, 16, {"extent": (44, 18)})], lights=[(29, 7, SOUL, 120), (10, 13, MOSS, 80)], decor=[("spores", 28, 9)],
        why="Nấm bạc màu mọc trên tro: thứ duy nhất còn sống ở tầng này. Vũng nước cuối cùng trước lửa."),
    "3-06": dict(cell=(2, 1), name="Tổ Bọ Mẹ Than", intent=FIGHT, carve=[("ell", 19.5, 11.5, 18, 8.6), ("rect", 17, 2, 22, 20)], rough=2, floor="coal", mats=[("ash", "ell", 19.5, 12, 8, 4)], land=("nest", 5, 5, 7, 4), solid=[], marks=[],
        props=[("miniboss", (20, 11), {"enemy_scene": "res://scenes/enemies/minibosses/brood_mother.tscn", "flag_id": "miniboss_3_06", "first_gold": 80, "health_factor": 1.0, "size_factor": 1.25,
            "name_key": "MINIBOSS_BROOD_MOTHER", "grants": ["mem_mine_2", "skill:fire_chain"], "notes": ["MEM_MINE_2", "SKILL_FIRE_CHAIN"], **items(("ember", 8))}), ("warmth", (32, 8), {"look": "coals"})], traps=[],
        lights=[(8, 8, SOUL, 110), (20, 11, EMBER, 120), (32, 7, EMBER, 90)], decor=[("keepsakes", 6, 10), ("eggs_old", 30, 16), ("cracks", 26, 9)],
        why="Trứng xếp quanh mũ, đèn và ủng của thợ: nó ăn than còn giữ ký ức. Hang tròn để thấy nó trồi lên từ đâu."),
    "3-07": dict(cell=(1, 1), name="Tượng người giữ lửa", intent=REST, carve=[("ell", 19.5, 11.5, 15, 7.6), ("rect", 2, 9, 37, 13), ("rect", 17, 3, 22, 19)], rough=0, floor="slab", mats=[("rug", "rect", 14, 9, 25, 13)], land=("keeper_statue", 9, 5, 5, 4), solid=[("bench", 26, 15, 3, 1)],
        marks=[], props=[("altar", (26, 7), {}), ("note", (29, 13), {"flag_id": "doc_vael_carving_2", "title_key": "DOC_VAEL_CARVING_2"}),
            ("carving", (15, 7), {"flag_id": "doc_hearthkeeper_carving_1", "text_key": "DOC_HEARTHKEEPER_CARVING_1"})], traps=[],
        lights=[(26, 7, WARM, 130), (11, 8, WARM, 100)], decor=[("candles", 8, 10), ("candles", 14, 10)], why="Chỗ nghỉ của tầng ba. Tượng mang đèn giống đèn của Maren."),
    "3-08": dict(cell=(2, 2), name="Sàn huy hiệu", intent=PUZZLE, carve=HALL, rough=0, floor="slab", mats=[("emblem", "ell", 19.5, 11.5, 10, 5)], land=("guild_arch", 5, 4, 6, 4), solid=[], marks=[("E", 33, 6), ("E", 7, 17)],
        props=[("plates", (20, 11), {"mode": 1, "flag_id": "puzzle_3_08", "reward_flag": "key_stone", "part_offsets": [(-136, -40), (-72, 48), (-4, -48), (64, 48), (128, -40)], "part_symbols": [0, 1, 2, 3, 4],
            "solution": [2, 0, 1, 4], "trap_symbol": 3, "trap_count": 2, "trap_scene": "res://scenes/enemies/ash_bat.tscn"})], traps=[], lights=[(8, 7, WARM, 90), (31, 7, EMBER, 90)], decor=[("banner", 30, 4)],
        why="Năm phiến huy hiệu trên sàn trống, phiến mắt là bẫy."),
    "3-09": dict(cell=(0, 2), name="Két của hội", intent=REWARD, carve=[("rect", 6, 6, 33, 17), ("rect", 17, 3, 22, 19)], rough=0, floor="tile", mats=[], land=("vault", 23, 5, 8, 4), solid=[("coins", 8, 7, 2, 2)], marks=[],
        props=[("chest", (20, 11), {"key": "key_stone", "grants": ["charm_reroll", "skill:memory_shade"], "notes": ["ITEM_CHARM_REROLL", "SKILL_MEMORY_SHADE"], **items(("ember", 12))})], traps=[], lights=[(20, 10, WARM, 120), (27, 8, WARM, 90)], decor=[("candles", 24, 10)],
        why="Két mở toang, tiền còn nguyên: không ai kịp quay lại lấy."),
    "3-10": dict(cell=(2, 3), shift=(16, 0), name="Dãy lò", intent=FIGHT, carve=HALL, rough=0, floor="metal", mats=[("coal", "rect", 2, 14, 37, 19)], land=("furnaces", 20, 4, 16, 3), solid=[("coal_heap", 9, 13, 3, 2), ("coal_heap", 26, 13, 3, 2)],
        marks=[("E", 14, 9), ("E", 24, 10), ("E", 33, 14), ("T", 6, 17), ("B", 20, 16), ("C", 17, 15)], props=[], traps=[("cart", 5, 11, {"run": 29}), ("steam", 23, 8, {"way": (0, 1)})], lights=[(23, 8, EMBER, 120), (32, 8, EMBER, 120), (6, 7, WARM, 70)], decor=[("rails", 4, 11, 36, 11), ("shovels", 14, 4)],
        why="Trận đông nhất Mỏ: xe goòng chạy dọc dãy lò, hơi phụt cắt ngang. Đống than che đá ném."),
    "3-11": dict(cell=(1, 2), name="Văn phòng sổ ca", intent=STORY, carve=HALL, rough=0, floor="planks", mats=[("rug", "rect", 14, 13, 25, 17)], land=("office", 24, 4, 12, 3), solid=[("desk", 9, 6, 4, 2), ("shelf_low", 5, 15, 5, 1)], marks=[("E", 14, 12), ("E", 27, 13)],
        props=[("note", (14, 8), {"flag_id": "mem_mine_1", "title_key": "MEM_MINE_1"})], traps=[], lights=[(11, 6, WARM, 100), (30, 7, WARM, 100)], decor=[("papers", 17, 14), ("papers", 23, 11), ("clock", 21, 4)],
        why="Bàn của Quản Đốc, sổ ca vương khắp sàn, đồng hồ dừng ở giờ đổi ca."),
    "3-12": dict(cell=(1, 3), size=(56, 32), name="Lò của Quản Đốc", intent=FIGHT, carve=[("rect", 2, 4, 53, 29)], rough=0, floor="slab", mats=[("metal", "rect", 14, 9, 41, 22), ("ash", "rect", 2, 23, 53, 29)], land=("great_furnace", 6, 2, 12, 3), solid=[], marks=[("F", 28, 14)],
        props=[("warmth", (18, 26), {"look": "coals"}), ("warmth", (45, 26), {"look": "coals"})], traps=[], lights=[(12, 6, EMBER, 170), (28, 14, WARM, 120), (46, 7, EMBER, 120), (8, 26, EMBER, 80), (48, 26, EMBER, 80)], decor=[("chains", 38, 4), ("chains", 47, 4), ("banner", 33, 2)], boss=True,
        why="Đại sảnh rộng hơn một màn hình: lò, ray, cửa thợ và bảng ca do Quản Đốc điều khiển."),
    "3-S": dict(cell=(3, 1), name="Móc của Y.", intent=STORY, carve=[("ell", 19.5, 12, 11, 6)], rough=2, floor="ash", mats=[], land=("old_camp", 22, 7, 5, 3), solid=[], marks=[], props=[("note", (18, 12), {"flag_id": "relic_ysolde_hook", "title_key": "RELIC_YSOLDE_HOOK"})], traps=[],
        lights=[(18, 11, WARM, 100)], decor=[("bones", 13, 14)], secret=True, why="Một trại nhỏ cũ, tro bếp còn xếp vòng như ở quán."),
    "3-P": dict(cell=(0, 3), name="Hốc sau hố tro", intent=REWARD, carve=[("ell", 19.5, 12, 11, 6)], rough=2, floor="ash", mats=[], land=("burning_seam", 23, 6, 7, 3), solid=[], marks=[], props=[("chest", (20, 12), items(("ember", 15), ("moss", 4)))], traps=[], lights=[(20, 8, EMBER, 120)], decor=[], secret=True, why="Quay lại sau khi học Cầu Than."),
    "3-R": dict(cell=(3, 2), name="Hốc rễ khô", intent=STORY, carve=[("ell", 19.5, 12, 11, 6)], rough=2, floor="mud", mats=[], land=("root_wall", 14, 5, 11, 3), solid=[], marks=[], props=[("note", (20, 12), {"flag_id": "relic_ysolde_note", "title_key": "RELIC_YSOLDE_NOTE"})], traps=[], lights=[(20, 10, WARM, 100)], decor=[], secret=True, why="Quay lại sau khi có Đuốc Gốc."),
    "3-V": dict(cell=(-1, 1), name="Kho Than Gốc", intent=STORY, carve=[("rect", 7, 6, 32, 16)], rough=0, floor="tile", mats=[], land=("root_coal_crates", 18, 5, 12, 3), solid=[], marks=[], props=[("note", (20, 11), {"flag_id": "doc_root_coal_shipment", "title_key": "DOC_ROOT_COAL_SHIPMENT"}), ("chest", (11, 11), items(("ember", 10)))], traps=[],
        lights=[(24, 8, EMBER, 130)], decor=[], why="Sau cửa Ấn Hội: những thùng Than Gốc chưa kịp chở lên."),
    "3-C": dict(cell=(3, 3), shift=(16, 0), name="Toa mắc kẹt", intent=REWARD, carve=[("rect", 8, 7, 31, 15)], rough=1, floor="gravel", mats=[], land=("shelves", 13, 6, 10, 2), solid=[], marks=[], props=[("chest", (20, 11), items(("ember", 12)))], traps=[], lights=[(20, 9, WARM, 100)], decor=[], secret=True, why="Phần thưởng cho Móc Xích đã Thức Tỉnh."),
}
F3_LINKS = [
    ("3-01", "3-02", "OPEN", "", True), ("3-02", "3-03", "OPEN", "", True), ("3-03", "3-04", "OPEN", "", False),
    ("3-04", "3-S", "SKILL", "hook_chasm", False), ("3-01", "3-05", "OPEN", "", False), ("3-05", "3-07", "OPEN", "", False),
    ("3-07", "3-02", "OPEN", "", False), ("3-03", "3-06", "OPEN", "", True), ("3-06", "3-08", "OPEN", "", True),
    ("3-08", "3-10", "OPEN", "", False), ("3-08", "3-11", "OPEN", "", True), ("3-07", "3-11", "OPEN", "", False),
    ("3-05", "3-09", "OPEN", "", False), ("3-09", "3-11", "SKILL", "ash_veil", False),
    ("3-11", "3-12", "KEY_GATE", "key_iron", True),
    ("3-09", "3-P", "SKILL", "ash_pit", False), ("3-08", "3-R", "SKILL", "dry_roots", False),
    ("3-05", "3-V", "KEY_GATE", "key_guild_seal", False), ("3-10", "3-C", "SKILL", "stuck_cart", False),
]

FLOORS = {
    1: {"title": "Mỏ của thợ", "entrance": "1-01", "stairs_down": "1-12", "stairs_hearth": 3, "rooms": F1, "links": F1_LINKS,
        "key_sources": {"key_copper": "1-10", "key_small_copper": "1-04"}, "variants": ["collapse 1-05>1-06", "bats 1-03", "vein 1-11", "bats 1-12"]},
    2: {"title": "Mạch sâu", "entrance": "2-01", "stairs_down": "2-13", "stairs_hearth": 5, "rooms": F2, "links": F2_LINKS,
        "key_sources": {"fence_2_05": "2-05", "key_valve": "2-10", "key_iron": "2-11"}, "variants": ["collapse 2-03>2-06", "bats 2-07", "vein 2-12", "collapse 2-06>2-07"]},
    3: {"title": "Than cháy", "entrance": "3-01", "stairs_down": "", "rooms": F3, "links": F3_LINKS,
        "key_sources": {"key_stone": "3-08"}, "variants": ["collapse 3-08>3-10", "bats 3-05", "vein 3-03", "collapse 3-05>3-07"]},
}


def size_of(room):
    return room.get("size", (W, H))


def origin_of(room):
    sx, sy = room.get("shift", (0, 0))
    return room["cell"][0] * W + sx, room["cell"][1] * H + sy


def door_side(floor, a, b):
    """Door of room a towards room b: (side, tile along that side) in room a's own tiles."""
    ra, rb = floor["rooms"][a], floor["rooms"][b]
    (ax, ay), (bx, by) = origin_of(ra), origin_of(rb)
    (aw, ah), (bw, bh) = size_of(ra), size_of(rb)
    if ax + aw == bx or bx + bw == ax:
        top, bottom = max(ay, by), min(ay + ah, by + bh)
        return ("E" if ax + aw == bx else "W"), (top + bottom) // 2 - ay
    left, right = max(ax, bx), min(ax + aw, bx + bw)
    assert ay + ah == by or by + bh == ay, (a, b, "rooms do not touch")
    return ("S" if ay + ah == by else "N"), (left + right) // 2 - ax


def doors_of(floor, room_id):
    found = []
    for (a, b, kind, key, _main) in floor["links"]:
        if room_id in (a, b):
            side, at = door_side(floor, room_id, b if a == room_id else a)
            found.append((side, at, kind))
    return found


SOLID_NAMES = {
    "crates": "thùng gỗ", "cart_old": "xe hỏng", "ore_heap": "đống quặng", "bunk": "giường tầng", "table": "bàn", "stove": "bếp lò",
    "roots": "rễ cây", "boulder": "đá tảng", "sacks": "bao than", "bench": "ghế đá", "pipes": "ống", "pump": "bơm nhỏ", "logs": "đống gỗ chống",
    "shelf": "kệ cao", "shelf_low": "kệ thấp", "long_table": "bàn dài", "desk": "bàn giấy", "coal_heap": "đống than", "coins": "rương tiền",
}
LAND_NAMES = {
    "headframe": "tháp nâng dưới ánh ngày", "crane": "cần trục", "bunkhouse": "dãy giường và lán thợ", "guild_arch": "cổng vòm huy hiệu", "mushrooms": "cụm nấm khổng lồ",
    "deep_well": "giếng sâu nhiều lớp", "scale": "cân than khổng lồ", "shift_board": "bảng điểm danh", "keeper_statue": "tượng người giữ lửa", "winch": "tời xích khổng lồ",
    "shelves": "giá kho", "incline": "dốc kéo quặng", "vael_statue": "tượng Vael", "lift_wheel": "bánh xe thang nâng", "waterwheel": "guồng nước", "timber_vault": "vòm gỗ chống",
    "boiler": "nồi hơi", "lake": "hồ ngầm", "coal_seam": "vỉa than lấp lánh", "tank": "bồn áp lực", "powder_racks": "giá thuốc nổ", "big_pump": "máy bơm lớn",
    "blast_face": "gương đá cắm mìn", "kitchen": "bếp ăn", "great_shaft": "giếng sâu có lửa dưới đáy", "archive": "tủ hồ sơ", "forge_gate": "cổng lò đỏ", "burning_seam": "mạch than cháy",
    "chasm": "vực lửa và cầu xích", "pale_mushrooms": "nấm trắng", "nest": "tổ trứng quanh đồ thợ", "vault": "cửa két", "furnaces": "dãy lò nung", "office": "văn phòng và đồng hồ ca",
    "great_furnace": "lò lớn", "old_camp": "trại cũ", "root_wall": "vách rễ", "root_coal_crates": "thùng Than Gốc",
}
