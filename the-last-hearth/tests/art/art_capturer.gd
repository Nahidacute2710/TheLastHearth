extends Node
## Drives tests/art/capture_art.gd: walks Maren to each review scene and saves two screenshots.

var out_dir: String = "user://art_shots"
## "s1": the Mine floor 1 review shots (Tạm | v1 | v2). "s2": the S2 scenes (tavern day and dark,
## room 1-02, the Overseer and Demolisher rooms), v2 only next to the placeholder.
var shot_set: String = "s1"
## "s3" runs the S2 scenes without the placeholder shots, plus floor 1 and floor 2 rooms side by side.
var _s3: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	await _wait(1.0)
	var router: Node = get_tree().root.get_node("SceneRouter")
	var state: Node = get_tree().root.get_node("GameState")
	var settings: Node = get_tree().root.get_node("SaveManager")
	settings.call(&"set_show_hints", false)
	state.call(&"equip_weapon", load("res://data/items/rusty_pickaxe.tres"))
	if shot_set == "s2" or shot_set == "s3":
		_s3 = shot_set == "s3"
		await _run_s2(router)
		return
	router.call(&"go_to", &"dungeon")
	await _wait(1.5)
	var level: Node2D = router.call(&"get_current_level") as Node2D
	var player: Node2D = level.find_child("Player", true, false) as Node2D
	for scene: String in ["1_01_entrance", "1_02_fight", "1_03_chest", "1_04_lamps"]:
		await _stage(scene, level, player)
		# Phong cách v2: three columns, Tạm | v1 | v2.
		await _shoot(scene + "_placeholder", false, 1)
		await _shoot(scene + "_v1", true, 1)
		await _shoot(scene + "_v2", true, 2)
		player.process_mode = Node.PROCESS_MODE_INHERIT
		_maren_pose = []
	settings.call(&"set_new_art", true)
	print("ART_CAPTURE done -> ", ProjectSettings.globalize_path(out_dir))
	get_tree().quit(0)


func _run_s2(router: Node) -> void:
	# Tavern, as it is by day, then darkened by hand: the game has no night yet, so "tối" is staged.
	router.call(&"go_to", &"tavern")
	await _wait(1.5)
	var hall: Node2D = router.call(&"get_current_level") as Node2D
	var maren: Node2D = hall.find_child("Player", true, false) as Node2D
	# Two framings: A holds the bar, the windows, the stove and the hearth; B the tables, the door,
	# the forge and the cellar hatch.
	var night: CanvasModulate = null
	for node: Node in hall.find_children("*", "CanvasModulate", true, false):
		night = node as CanvasModulate
	var day_color: Color = night.color if night != null else Color.WHITE
	for view: Array in [["a", Vector2(330, 170)], ["b", Vector2(470, 330)]]:
		maren.process_mode = Node.PROCESS_MODE_INHERIT
		maren.global_position = view[1]
		maren.reset_physics_interpolation()
		await _wait(0.6)
		maren.process_mode = Node.PROCESS_MODE_DISABLED
		if night != null:
			night.color = day_color
		if not _s3:
			await _shoot("tavern_%s_day_placeholder" % view[0], false, 1)
		await _shoot("tavern_%s_day_v2" % view[0], true, 2)
		if night != null:
			night.color = Color(0.42, 0.36, 0.46)
		await _shoot("tavern_%s_dark_v2" % view[0], true, 2, false)
	if night != null:
		night.color = day_color
	# Mine floor 1: room 1-02 fight and the Chain Overseer's room.
	MineTravel.next_floor = 1
	router.call(&"go_to", &"dungeon", &"entrance")
	await _wait(1.5)
	var level: Node2D = router.call(&"get_current_level") as Node2D
	var player: Node2D = level.find_child("Player", true, false) as Node2D
	if _s3:
		await _shoot_room(level, player, &"1-03", "floor1_room_v2")
	await _stage("1_02_fight", level, player)
	if not _s3:
		await _shoot("1_02_fight_placeholder", false, 1)
	await _shoot("1_02_fight_v2", true, 2)
	player.process_mode = Node.PROCESS_MODE_INHERIT
	_maren_pose = []
	await _stage_mini_boss(level, player, &"1-10", false)
	if not _s3:
		await _shoot("overseer_fight_placeholder", false, 1)
	await _shoot("overseer_fight_v2", true, 2)
	# Mine floor 2 (its own tileset in v2): the Demolisher's room with the barrels laid.
	MineTravel.next_floor = 2
	router.call(&"go_to", &"dungeon", &"entrance")
	await _wait(1.5)
	level = router.call(&"get_current_level") as Node2D
	player = level.find_child("Player", true, false) as Node2D
	if _s3:
		await _shoot_room(level, player, &"2-03", "floor2_room_v2")
	await _stage_mini_boss(level, player, &"2-11", true)
	if not _s3:
		await _shoot("demolisher_barrels_placeholder", false, 1)
	await _shoot("demolisher_barrels_v2", true, 2)
	get_tree().root.get_node("SaveManager").call(&"set_new_art", true)
	print("ART_CAPTURE done -> ", ProjectSettings.globalize_path(out_dir))
	get_tree().quit(0)


## Art S3: Maren in the middle of a room, enemies frozen, for the floor 1 / floor 2 comparison.
func _shoot_room(level: Node2D, player: Node2D, room: StringName, shot: String) -> void:
	var rect: Rect2 = level.call(&"get_room_rect_global", level.call(&"room_index_of", room))
	player.process_mode = Node.PROCESS_MODE_INHERIT
	player.call(&"set_god_mode", true)
	player.global_position = rect.get_center()
	player.reset_physics_interpolation()
	await _wait(0.8)
	await _shoot(shot, true, 2)


## Lets the room's mini-boss notice Maren and fight for a moment, then freezes both for the shot.
func _stage_mini_boss(level: Node2D, player: Node2D, room: StringName, barrels: bool) -> void:
	var rect: Rect2 = level.call(&"get_room_rect_global", level.call(&"room_index_of", room))
	var boss: Node2D = null
	for node: Node in level.find_children("*", "Enemy", true, false):
		if rect.has_point((node as Node2D).global_position) and (node as Node).has_meta(&"mini_boss"):
			boss = node as Node2D
	if boss == null:
		push_warning("No mini-boss in room %s." % room)
		return
	player.global_position = boss.global_position + Vector2(-70, 10)
	player.reset_physics_interpolation()
	player.call(&"set_god_mode", true)
	if barrels and boss.has_method(&"_lay_fuse"):
		await _wait(0.6)
		boss.call(&"_lay_fuse")
		await _wait(0.5)
	else:
		await _wait(1.6)
	boss.process_mode = Node.PROCESS_MODE_DISABLED
	player.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait(0.2)


func _stage(scene: String, level: Node2D, player: Node2D) -> void:
	match scene:
		"1_01_entrance":
			pass
		"1_02_fight":
			var rect: Rect2 = level.call(&"get_room_rect_global", level.call(&"room_index_of", &"1-02"))
			var miner: Node2D = _nearest_enemy(level, rect)
			player.global_position = miner.global_position + Vector2(-30, 2) if miner != null else rect.get_center()
			player.reset_physics_interpolation()
			# Staged pose: the miner frozen at the top of its wind-up (facing Maren), Maren mid-swing.
			if miner != null:
				miner.process_mode = Node.PROCESS_MODE_DISABLED
				miner.set(&"state", Enemy.State.WINDUP)
				miner.set(&"target", player)
			await _wait(0.2)
			# Maren posed mid-swing (pickaxe combo step 1, strike frame) for the shot.
			player.process_mode = Node.PROCESS_MODE_DISABLED
			_maren_pose = [&"pick1_side", 1]
			if miner != null:
				var art: AnimatedSprite2D = miner.get_node("Sprite").get_node_or_null(^"ArtSprite") as AnimatedSprite2D
				if art != null:
					art.call(&"refresh")
					art.frame = art.sprite_frames.get_frame_count(art.animation) - 1
					art.pause()
		"1_03_chest":
			var rect: Rect2 = level.call(&"get_room_rect_global", level.call(&"room_index_of", &"1-03"))
			var chest: Node2D = null
			for node: Node in level.find_children("*", "Chest", true, false):
				if rect.has_point((node as Node2D).global_position):
					chest = node as Node2D
			player.global_position = (chest.global_position + Vector2(-28, 14)) if chest != null else rect.get_center()
			player.reset_physics_interpolation()
			for enemy: Node in level.find_children("*", "Enemy", true, false):
				if rect.has_point((enemy as Node2D).global_position):
					enemy.queue_free()
			# Staged for the review only: Mine floor 1 has no furnace, cart or altar, so this shot
			# borrows the floor-3 furnace, the floor-2 cart and the tavern altar beside the chest.
			if chest != null:
				var furnace: Node2D = (load("res://scenes/enemies/foreman/foreman_furnace.gd") as GDScript).new() as Node2D
				furnace.position = level.to_local(chest.global_position + Vector2(56, 4))
				level.add_child(furnace)
				_stage_sprite(level, "res://assets/environments/mine/env_mine_cart.png", chest.global_position + Vector2(140, 2))
				_stage_sprite(level, "res://assets/environments/tavern/env_fire_altar.png", chest.global_position + Vector2(100, 0))
		"1_04_lamps":
			var rect: Rect2 = level.call(&"get_room_rect_global", level.call(&"room_index_of", &"1-04"))
			for node: Node in level.find_children("*", "SequencePuzzle", true, false):
				var puzzle: Node2D = node as Node2D
				if rect.has_point(puzzle.global_position):
					player.global_position = puzzle.global_position + Vector2(0, 40)
					player.reset_physics_interpolation()
					var first: int = (puzzle.get(&"solution") as PackedInt32Array)[0]
					var symbols: PackedInt32Array = puzzle.get(&"part_symbols")
					puzzle.call(&"use_part", symbols.find(first))
	await _wait(0.6)


func _stage_sprite(level: Node2D, path: String, at: Vector2) -> void:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = load(path) as Texture2D
	sprite.offset = Vector2(0, -sprite.texture.get_height() * 0.5)
	sprite.position = level.to_local(at)
	level.add_child(sprite)
	# A staged sprite has no placeholder: hide it in the "Tạm" shot.
	EventBus.art_style_changed.connect(func(on: bool) -> void: sprite.visible = on)


func _nearest_enemy(level: Node2D, rect: Rect2) -> Node2D:
	for node: Node in level.find_children("*", "Enemy", true, false):
		if rect.has_point((node as Node2D).global_position):
			return node as Node2D
	return null


## [animation, frame] Maren's art is posed in for the next shots (empty: as the game draws her).
var _maren_pose: Array = []


func _shoot(file: String, new_art: bool, version: int = ArtStyle.LATEST_VERSION, restyle: bool = true) -> void:
	if restyle:
		ArtStyle.set_version(version)
		get_tree().root.get_node("SaveManager").call(&"set_new_art", new_art)
	var paused: bool = get_tree().paused
	get_tree().paused = true
	await _frames(1)
	# Posed after the swapper's own refresh, which would put the game's state back.
	var maren: Node = get_tree().root.find_child("Player", true, false)
	var maren_art: AnimatedSprite2D = maren.get_node("Sprite").get_node_or_null(^"ArtSprite") as AnimatedSprite2D if maren != null else null
	if maren_art != null and not _maren_pose.is_empty():
		maren_art.play(_maren_pose[0])
		maren_art.frame = mini(_maren_pose[1] + (1 if version >= 2 else 0), maren_art.sprite_frames.get_frame_count(_maren_pose[0]) - 1)
		maren_art.flip_h = false
		maren_art.pause()
	await _frames(3)
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png(out_dir.path_join(file + ".png"))
	get_tree().paused = paused


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _frames(count: int) -> void:
	for i: int in count:
		await RenderingServer.frame_post_draw
