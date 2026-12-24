extends "res://tests/test_case.gd"
## C6.2: the Ruins have their own look: a tileset per floor, dressing without collision, drawn props
## at the paths the code asks for, v2 frames for every new creature; "Tạm" still works.

const DIR: String = "res://scenes/enemies/ruins/"
const PROPS: PackedStringArray = [
	"lamp_lit", "lamp_dark", "book", "board", "carving", "root_coal", "warm_wall", "statue_side", "statue_front",
	"statue_back", "furnace_lit", "furnace_dark", "stele", "eye_open", "eye_shut", "pillar", "cradle", "banner",
	"banner_torn", "column_fallen", "column_drums", "brazier", "exit",
]


func _enter(floor_index: int) -> Node2D:
	if main == null:
		await start_main()  # a second Main would stay behind and take the next tests' input
	tree.root.get_node("GameState").call("unlock_area", &"ruins")
	MineTravel.next_ruins_floor = floor_index
	router().call("go_to", &"ruins", &"entrance")
	await wait(0.8)
	return level()


func test_every_prop_the_code_asks_for_is_drawn() -> void:
	for prop: String in PROPS:
		check(ResourceLoader.exists("res://assets/environments/ruins/env_ruins_%s.png" % prop), prop + " exists")


func test_each_floor_has_its_own_tiles_and_dressing() -> void:
	for floor_index: int in [1, 2, 3]:
		var ruins: Node2D = await _enter(floor_index)
		var walls: TileMapLayer = ruins.call("get_walls") as TileMapLayer
		var art: TileMapLayer = walls.get_node_or_null(^"ArtTiles") as TileMapLayer
		var wanted: String = ["tls_ruins.tres", "tls_ruins_f2.tres", "tls_ruins_f3.tres"][floor_index - 1]
		check(art != null and art.tile_set.resource_path.ends_with(wanted), "floor %d paints %s" % [floor_index, wanted])
		var dressing: RuinsDressing = ruins.find_child("RuinsDressing", true, false) as RuinsDressing
		check(dressing != null and dressing.visible, "floor %d is dressed" % floor_index)
		check(dressing.find_children("*", "CollisionObject2D", true, false).is_empty(), "nothing to bump into")
		check(dressing.stamps.size() > 10, "banners, braziers, stones")
		check(dressing.circles.size() == ((ruins.get("rooms") as Array).size() if floor_index == 3 else 0), "rite circles only in the Temple")
	tree.root.get_node("SaveManager").call("set_new_art", false)
	var bare: RuinsDressing = level().find_child("RuinsDressing", true, false) as RuinsDressing
	check(not bare.visible, "hidden with the placeholder look")
	tree.root.get_node("SaveManager").call("set_new_art", true)


func test_creatures_have_full_v2_frames() -> void:
	await _enter(1)
	for file: String in ["hollow_townsfolk", "shield_guard", "drift_lantern", "lesser_scribe", "watching_statue"]:
		var enemy: Enemy = (load(DIR + file + ".tscn") as PackedScene).instantiate() as Enemy
		level().call("add_enemy", enemy, player().global_position + Vector2(40, 0))
		await tree.process_frame
		await tree.process_frame
		var art: SpriteAnimator = enemy.get_node(^"%Sprite").get_node_or_null(^"ArtSprite") as SpriteAnimator
		check(art != null and art.sprite_frames.resource_path.contains(file + "_v2"), file + " shows its own art")
		if art != null:
			for action: StringName in [&"idle", &"walk", &"windup", &"attack", &"hurt", &"death"]:
				check(String(art.resolve(action, &"side")).begins_with(String(action)), "%s: %s is drawn" % [file, action])
		enemy.free()
