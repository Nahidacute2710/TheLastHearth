extends "res://tests/test_case.gd"
## D2 (COMBAT_V2.md §8.8, playtest bug: the Brood Mother's charge lane stayed on while she laid eggs):
## for EVERY creature, a picture that warns of an attack is gone once that attack ended, was
## interrupted, was followed by another or its owner died.

const DIRS: Array[String] = ["res://scenes/enemies/", "res://scenes/enemies/minibosses/", "res://scenes/enemies/ruins/", "res://scenes/enemies/antler/", "res://scenes/enemies/celebrant/"]
## Moves that need a stage of their own (kegs, furnace, summons in place) are covered in their files.
const SHIPPED_APART: Array[String] = ["training_dummy", "ash_bat_flock", "ash_wolf_pack"]


func _scenes() -> Array[String]:
	var out: Array[String] = []
	for dir: String in DIRS:
		for file: String in DirAccess.get_files_at(dir):
			file = file.trim_suffix(".remap")
			if file.ends_with(".tscn") and not SHIPPED_APART.has(file.get_basename()):
				var node: Node = (load(dir + file) as PackedScene).instantiate()
				if node is Enemy:
					out.append(dir + file)
				node.free()
	return out


func _enter() -> void:
	await start_main()
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.6)
	no_room_lock()
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	(player() as Player).set_god_mode(true)
	await wait_physics(2)


## Warning pictures that belong to `enemy` and can be seen right now.
func _shown(enemy: Enemy) -> PackedStringArray:
	var out: PackedStringArray = []
	for node: Node in enemy.find_children("*", "", true, false):
		var item: CanvasItem = node as CanvasItem
		if item == null or not item.is_visible_in_tree():
			continue
		if item is Line2D and (item as Line2D).get_point_count() > 1 and item.modulate.a > 0.05:
			out.append(item.name)
		elif item is MoveTelegraph and (item as MoveTelegraph).is_showing():
			out.append("%s(%s)" % [item.name, (item as MoveTelegraph).move.id])
		elif item is GroundMarker:
			out.append(item.name)
	for zone: Node in tree.root.find_children("*", "LandingZone", true, false):
		if not zone.is_queued_for_deletion() and zone.get("owner_enemy") == enemy:
			out.append("LandingZone")
	# Strips drawn by the wind-up itself (a finished move may leave one that still lands).
	for node: Node in tree.root.find_children("*", "LaneStrike", true, false):
		var lane: LaneStrike = node as LaneStrike
		if not lane.is_queued_for_deletion() and lane.attacker == enemy and enemy.state != Enemy.State.ATTACK and enemy.state != Enemy.State.RECOVER \
				and lane.tied_to != null and not lane.has_landed():
			out.append("LaneStrike")
	return out


func _place(path: String) -> Enemy:
	var enemy: Enemy = (load(path) as PackedScene).instantiate() as Enemy
	level().call("add_enemy", enemy, player().global_position + Vector2(44, 0))
	await wait_physics(3)
	enemy.get_health().max_health = 9999
	enemy.get_health().current_health = 9999
	return enemy


func test_every_move_takes_its_warning_away() -> void:
	await _enter()
	var home: Vector2 = player().global_position
	for path: String in _scenes():
		var enemy: Enemy = await _place(path)
		if enemy.moves == null:
			enemy.queue_free()
			continue
		var name_of: String = path.get_file().get_basename()
		var previous: EnemyMove = null
		for move: EnemyMove in enemy.moves.moves:
			player().global_position = home
			enemy.global_position = home + Vector2(44, 0)
			enemy.set_target(player())
			# Interrupted in the middle of the wind-up.
			enemy.moves.start(move)
			await wait_physics(4)
			enemy.stun(0.2, true)
			await wait_physics(2)
			var left: PackedStringArray = _shown(enemy)
			check(left.is_empty(), "%s.%s interrupted: %s still shown" % [name_of, move.id, ", ".join(left)])
			# Another move over the last one: only the new one may be announced.
			if previous != null:
				enemy.moves.start(previous)
				await wait_physics(3)
				enemy.moves.start(move)
				await wait_physics(2)
				for shown: String in _shown(enemy):
					check(not shown.contains("(%s)" % previous.id), "%s.%s over %s: %s still shown" % [name_of, move.id, previous.id, shown])
				enemy.moves.cancel()
				await wait_physics(1)
				left = _shown(enemy)
				check(left.is_empty(), "%s.%s cancelled: %s still shown" % [name_of, move.id, ", ".join(left)])
			previous = move
		enemy.queue_free()
		await wait_physics(2)


## Left alone with Maren for a while: whenever it is neither winding up nor striking, nothing is shown.
func test_nothing_is_announced_between_attacks() -> void:
	await _enter()
	var home: Vector2 = player().global_position
	var paths: Array[String] = _scenes()
	for path: String in paths:
		var enemy: Enemy = await _place(path)
		enemy.set_target(player())
		var idle_frames: int = 0
		for frame: int in 240:
			await tree.physics_frame
			if not is_instance_valid(enemy) or enemy.is_dead():
				break
			if frame % 60 == 0:
				player().global_position = home
			var busy: bool = enemy.state in [Enemy.State.WINDUP, Enemy.State.ATTACK]
			idle_frames = 0 if busy else idle_frames + 1
			# A landed shape may glow a few frames longer.
			if idle_frames >= 24:
				var left: PackedStringArray = _shown(enemy)
				if not left.is_empty():
					check(false, "%s in %s: %s shown without an attack" % [path.get_file(), Enemy.State.keys()[enemy.state], ", ".join(left)])
					break
		if is_instance_valid(enemy):
			enemy.queue_free()
		await wait_physics(2)


func test_death_in_the_wind_up_leaves_nothing() -> void:
	await _enter()
	for path: String in _scenes():
		var enemy: Enemy = await _place(path)
		if enemy.moves != null and not enemy.moves.moves.is_empty():
			enemy.set_target(player())
			enemy.moves.start(enemy.moves.moves[0])
			await wait_physics(4)
		enemy.get_health().take_damage(99999)
		await wait_physics(3)
		if is_instance_valid(enemy):
			var left: PackedStringArray = _shown(enemy)
			check(left.is_empty(), "%s dead: %s still shown" % [path.get_file(), ", ".join(left)])
			enemy.queue_free()
		await wait_physics(1)
