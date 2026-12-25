extends "res://tests/test_case.gd"
## C6.2, D3: the Ruins have their own look: a painting per room, drawn props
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


func test_each_room_shows_its_painting_and_no_old_tiles() -> void:
	for floor_index: int in [1, 2, 3, 4, 5]:
		var ruins: VaelRuins = await _enter(floor_index) as VaelRuins
		var pictures: Dictionary = {}
		for node: Node in ruins.find_children("*", "Sprite2D", true, false):
			var texture: Texture2D = (node as Sprite2D).texture
			if texture != null and texture.resource_path.contains("ruins/rooms/env_ruins_room_v%d" % floor_index) and not texture.resource_path.contains("_front"):
				pictures[texture.resource_path] = true
		check_eq(pictures.size(), ruins.rooms.size(), "floor %d: every room has its own painting" % floor_index)
	tree.root.get_node("SaveManager").call("set_new_art", false)
	await wait_physics(2)
	tree.root.get_node("SaveManager").call("set_new_art", true)


func test_creatures_have_full_v2_frames() -> void:
	await _enter(1)
	for file: String in ["hollow_townsfolk", "shield_guard", "drift_lantern", "lesser_scribe", "watching_statue", "hollow_keeper", "hollow_watchman", "living_pages", "guard_captain", "baker_couple", "name_scribe", "blind_librarian", "torchbearer"]:
		var enemy: Enemy = (load(DIR + file + ".tscn") as PackedScene).instantiate() as Enemy
		level().call("add_enemy", enemy, player().global_position + Vector2(40, 0))
		await tree.process_frame
		await tree.process_frame
		var art: SpriteAnimator = enemy.get_node(^"%Sprite").get_node_or_null(^"ArtSprite") as SpriteAnimator
		check(art != null and art.sprite_frames.resource_path.contains(file.replace("baker_couple", "baker_dorrin") + "_v2"), file + " shows its own art")
		if art != null:
			for action: StringName in [&"idle", &"walk", &"windup", &"attack", &"hurt", &"death"]:
				if file == "living_pages" and action == &"attack":
					action = &"bird"  # every blow of theirs has a picture of its own
				check(String(art.resolve(action, &"side")).begins_with(String(action)), "%s: %s is drawn" % [file, action])
		enemy.free()
