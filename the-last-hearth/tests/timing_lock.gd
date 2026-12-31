class_name TimingLock
extends RefCounted
## D7: every number that decides when and where a blow lands, read from the running game: weapons, the
## moves of every creature, bodies and hurtboxes. tests/fixtures/d7_timing.json is this same reading of
## the game before the new animations (commit 41749b1); test_d7_motion.gd compares the two.
## Written anew only when a batch changes these numbers on purpose:
##   godot --headless --path . -s res://tests/timing_lock_write.gd -- out=res://tests/fixtures/d7_timing.json

const MOVE_PARTS: Array[StringName] = [&"windup", &"active", &"recover", &"reach_min", &"reach_max", &"cooldown", &"max_repeat", &"shape", &"size", &"spread", &"ahead", &"damage", &"knockback", &"track", &"violet", &"feint"]


static func collect(holder: Node) -> Dictionary:
	var out: Dictionary = {}
	for file: String in DirAccess.get_files_at("res://data/items/"):
		var weapon: WeaponData = load("res://data/items/" + file.trim_suffix(".remap")) as WeaponData
		if weapon != null:
			out["weapon %s" % weapon.id] = _exports(weapon, 0)
	for path: String in scenes("res://scenes/enemies/"):
		var node: Node = (load(path) as PackedScene).instantiate()
		if node is Enemy:
			holder.add_child(node)
			out["enemy %s" % path.get_file().get_basename()] = {"moves": _moves(node as Enemy), "body": _shapes(node), "data": _exports((node as Enemy).data, 1)}
			holder.remove_child(node)
		node.free()
	var player: Node = (load("res://scenes/characters/player.tscn") as PackedScene).instantiate()
	out["player"] = {"body": _shapes(player), "data": _exports(player.get(&"data") as Resource, 1)}
	player.free()
	return out


static func scenes(folder: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for file: String in DirAccess.get_files_at(folder):
		if file.trim_suffix(".remap").ends_with(".tscn"):
			out.append(folder + file.trim_suffix(".remap"))
	for sub: String in DirAccess.get_directories_at(folder):
		out.append_array(scenes(folder + sub + "/"))
	return out


static func _moves(enemy: Enemy) -> Dictionary:
	var out: Dictionary = {}
	if enemy.moves != null:
		for move: EnemyMove in enemy.moves.moves:
			var parts: Dictionary = {}
			for part: StringName in MOVE_PARTS:
				parts[String(part)] = _plain(move.get(part))
			out[String(move.id)] = parts
	return out


static func _shapes(node: Node) -> Dictionary:
	var out: Dictionary = {}
	for child: Node in node.find_children("*", "CollisionShape2D", true, false):
		var shape: CollisionShape2D = child as CollisionShape2D
		if shape.shape != null and shape.owner != null:
			out[str(node.get_path_to(shape))] = "%s %s" % [shape.position, shape.shape.get_rect()]
	return out


static func _exports(resource: Resource, depth: int) -> Dictionary:
	var out: Dictionary = {}
	if resource == null:
		return out
	for property: Dictionary in resource.get_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var value: Variant = resource.get(property["name"])
		if value is Array and depth < 2:
			for i: int in (value as Array).size():
				if value[i] is Resource:
					out["%s %d" % [property["name"], i]] = _exports(value[i] as Resource, depth + 1)
		elif value is AttackStep:
			out[property["name"]] = _exports(value as Resource, depth + 1)
		elif value is float or value is int or value is bool or value is Vector2 or value is PackedFloat32Array:
			out[property["name"]] = _plain(value)
	return out


static func _plain(value: Variant) -> Variant:
	if value is float:
		return snappedf(value, 0.0001) if is_finite(value) else 99999.0
	return value if value is int or value is bool else str(value)
