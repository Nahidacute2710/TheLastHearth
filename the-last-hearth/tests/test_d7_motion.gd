extends "res://tests/test_case.gd"
## D7 part 2: new animation, same fight. The first test holds every number of the game's blows; the rest
## hold that each move, state and forge level shows its own picture.

## Moves without a gesture of their own that show the plain crouch: every one of them is the same leap.
const PLAIN: Dictionary[String, String] = {"ash_alpha": "pounce triple_1 triple_2 triple_3 storm_1 storm_2 storm_3 storm_4"}
## Share of the outline (of both shapes together) two wind-ups must differ by to be told apart.
const APART: float = 0.10


func _spawn(path: String) -> Enemy:
	var node: Node = (load(path) as PackedScene).instantiate()
	if not node is Enemy:
		node.free()
		return null
	(level() as Level).add_enemy(node as Enemy, player().global_position + Vector2(900, 0))
	(node as Enemy).set_physics_process(false)
	return node as Enemy


func _art(enemy: Enemy) -> SpriteAnimator:
	return enemy.get_node("Sprite").get_node_or_null(NodePath(ArtSwapper.ART_CHILD)) as SpriteAnimator


func test_blows_land_when_and_where_they_did() -> void:
	await start_main()
	var before: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/d7_timing.json"))
	var holder: Node2D = Node2D.new()
	tree.root.add_child(holder)
	# Through text, so whole numbers read alike on both sides.
	var now: Dictionary = JSON.parse_string(JSON.stringify(TimingLock.collect(holder)))
	holder.free()
	check(before.size() > 40, "the reading of the old game is there (%d)" % before.size())
	for who: String in before:
		check(now.has(who), "%s is still there" % who)
		for part: String in before[who]:
			if (now.get(who, {}) as Dictionary).get(part) != before[who][part]:
				check(false, "%s %s: %s -> %s" % [who, part, before[who][part], now.get(who, {}).get(part)])
	check_eq(now.size(), before.size(), "nobody new")


func test_every_move_has_its_own_wind_up() -> void:
	await start_main()
	for path: String in TimingLock.scenes("res://scenes/enemies/"):
		var enemy: Enemy = _spawn(path)
		if enemy == null or enemy.moves == null or enemy.moves.moves.is_empty():
			if enemy != null:
				enemy.free()
			continue
		await tree.process_frame
		var who: String = path.get_file().get_basename()
		var art: SpriteAnimator = _art(enemy)
		if art == null:
			enemy.free()
			continue
		var pictures: Dictionary[StringName, Image] = {}
		for move: EnemyMove in enemy.moves.moves:
			var gesture: StringName = (art.sprite_frames.get_meta(EnemyArt.MOVES, {}) as Dictionary).get(move.id, &"")
			enemy.moves.current = move
			enemy.state = Enemy.State.WINDUP
			enemy._state_time = 0.6  # the statue stands like any other for the first half second
			art.refresh()
			var shown: String = String(art.animation)
			if gesture == &"":
				# Digging, reading, taking wing...: the creature names the picture itself (art_action).
				if shown.begins_with("windup"):
					check(not pictures.has(&"plain") or PLAIN.get(who, "").split(" ").has(String(move.id)), "%s: %s has no picture of its own (%s)" % [who, move.id, shown])
					pictures[&"plain"] = art.sprite_frames.get_frame_texture(art.animation, art.sprite_frames.get_frame_count(art.animation) - 1).get_image()
				enemy.state = Enemy.State.IDLE
				continue
			check(shown.begins_with("windup_%s" % gesture), "%s %s winds up as %s, not %s" % [who, move.id, gesture, shown])
			var natural: float = art.sprite_frames.get_frame_count(art.animation) / art.sprite_frames.get_animation_speed(art.animation)
			check(absf(natural / art.speed_scale - enemy.get_windup_time()) < 0.02, "%s %s: the picture lasts as long as the wind-up" % [who, move.id])
			pictures[gesture] = art.sprite_frames.get_frame_texture(art.animation, art.sprite_frames.get_frame_count(art.animation) - 1).get_image()
			enemy.state = Enemy.State.ATTACK
			art.refresh()
			check(String(art.animation).begins_with("attack_%s" % gesture) or EnemyArt.own_action(enemy, art.sprite_frames, enemy.call(&"art_action") if enemy.has_method(&"art_action") else &"") != &"", "%s %s strikes as %s, not %s" % [who, move.id, gesture, art.animation])
			enemy.state = Enemy.State.IDLE
		enemy.moves.current = null
		var names: Array = pictures.keys()
		for i: int in names.size():
			for j: int in range(i + 1, names.size()):
				var gap: float = _apart(pictures[names[i]], pictures[names[j]])
				check(gap >= APART, "%s: %s and %s look alike (%.2f)" % [who, names[i], names[j], gap])
		enemy.free()


## How much of the two outlines together only one of them covers.
func _apart(one: Image, other: Image) -> float:
	var both: int = 0
	var single: int = 0
	for y: int in one.get_height():
		for x: int in one.get_width():
			var a: bool = one.get_pixel(x, y).a > 0.6
			var b: bool = other.get_pixel(x, y).a > 0.6
			if a and b:
				both += 1
			elif a or b:
				single += 1
	return float(single) / maxf(both + single, 1.0)


func test_a_feint_looks_like_the_blow_it_fakes() -> void:
	await start_main()
	for path: String in TimingLock.scenes("res://scenes/enemies/"):
		var enemy: Enemy = _spawn(path)
		if enemy == null:
			continue
		await tree.process_frame
		var art: SpriteAnimator = _art(enemy)
		if enemy.moves != null and art != null and art.sprite_frames.has_meta(EnemyArt.MOVES):
			var table: Dictionary = art.sprite_frames.get_meta(EnemyArt.MOVES)
			for move: EnemyMove in enemy.moves.moves:
				if move.feint and String(move.id).begins_with("fake_"):
					var real: StringName = StringName(String(move.id).trim_prefix("fake_"))
					if table.has(real):
						check_eq(table.get(move.id), table[real], "%s %s" % [path.get_file(), move.id])
		enemy.free()


func test_creatures_show_what_happens_to_them() -> void:
	await start_main()
	for path: String in ["hollow_miner", "hollow_thrower", "hollow_burner", "ash_wolf", "ruins/shield_guard", "ruins/lesser_scribe", "minibosses/chain_overseer"]:
		var enemy: Enemy = _spawn("res://scenes/enemies/%s.tscn" % path)
		await tree.process_frame
		var art: SpriteAnimator = _art(enemy)
		var seen: Dictionary[String, String] = {}
		for state: Enemy.State in [Enemy.State.IDLE, Enemy.State.CHASE, Enemy.State.RECOVER, Enemy.State.HURT, Enemy.State.STUNNED]:
			enemy.state = state
			enemy.velocity = Vector2(30, 0) if state == Enemy.State.CHASE else Vector2.ZERO
			art.refresh()
			seen[Enemy.State.keys()[state]] = String(art.animation).get_slice("_", 0)
		check_eq(seen["RECOVER"], "recover", "%s: spent after a blow" % path)
		check_eq(seen["HURT"], "reel", "%s: knocked back" % path)
		check(seen["IDLE"] != seen["CHASE"], "%s: standing and walking" % path)
		if enemy.crack != null and enemy.crack.can_crack():
			enemy.crack.add(99999.0)
			enemy.state = Enemy.State.STUNNED
			art.refresh()
			check(String(art.animation).begins_with("cracked"), "%s: shattered shows its cracks (%s)" % [path, art.animation])
			check(not EnemyArt.relit_pictures(enemy).is_empty() or enemy.is_big(), "%s: has pictures of the fire coming back" % path)
		enemy.free()


func test_a_soul_set_free_goes_from_ash_to_colours() -> void:
	await start_main()
	var enemy: Enemy = _spawn("res://scenes/enemies/hollow_miner.tscn")
	await tree.process_frame
	enemy.crack.add(99999.0)
	enemy.state = Enemy.State.STUNNED
	enemy.relit(player() as Player)
	var soul: FreedSoul = tree.get_first_node_in_group(&"freed_souls") as FreedSoul
	check(soul != null, "a soul rises")
	if soul == null:
		return
	var first: Texture2D = soul.texture
	await wait(FreedSoul.REKINDLE + 0.1)
	check(is_instance_valid(soul) and soul.texture != first, "its picture changed on the way")


func test_the_breath_borrows_the_whole_gesture() -> void:
	await start_main()
	var breath: TheBreath = _spawn("res://scenes/enemies/cellar/the_breath.tscn") as TheBreath
	await tree.process_frame
	var figure: BreathFigure = breath.get_node("Figure") as BreathFigure
	figure.show_figure(&"hollow_foreman")
	var standing: Texture2D = figure.texture
	var seen: Array[Texture2D] = [standing]
	for move: StringName in [&"staff", &"shovel", &"coal_fan"]:
		figure.act(move, false, 0.99, true)
		check(not seen.has(figure.texture), "the Foreman in the flame makes the %s" % move)
		check(figure.flip_h, "towards Maren")
		seen.append(figure.texture)
	figure.act(&"", false, 0.0, true)
	check_eq(figure.texture, standing, "and stands again")
	breath.free()


func test_forge_levels_change_the_weapon_in_her_hand() -> void:
	await start_main()
	var state: Node = tree.root.get_node("GameState")
	var held: HeldWeapon = player().find_child("HeldWeapon", true, false) as HeldWeapon
	check(held != null, "she holds a weapon that is drawn")
	if held == null:
		return
	router().call("go_to", &"dungeon")
	await wait(0.6)
	held = player().find_child("HeldWeapon", true, false) as HeldWeapon
	for id: String in ["rusty_pickaxe", "kitchen_cleaver", "smith_hammer", "woodcutter_axe"]:
		if not ResourceLoader.exists("res://data/items/%s.tres" % id):
			continue
		var weapon: WeaponData = load("res://data/items/%s.tres" % id) as WeaponData
		var looks: Array[String] = []
		for forged: int in 3:
			(state.get("weapon_levels") as Dictionary)[weapon.id] = forged + 1
			state.call("equip_weapon", weapon)
			await wait_physics(3)
			check(held.visible and held.texture != null, "%s +%d is drawn" % [id, forged + 1])
			var look: String = held.texture.resource_path if held.texture != null else ""
			if held.texture is AtlasTexture:
				look = (held.texture as AtlasTexture).atlas.resource_path
			looks.append(look)
		check(looks[0] != looks[2], "%s: a fully forged one looks different (%s)" % [id, looks])


func test_everybody_at_the_inn_can_walk_sit_and_eat() -> void:
	var count: int = 0
	for folder: String in ["customers", "workers", "staff"]:
		var base: String = "res://assets/characters/%s/" % folder
		for file: String in DirAccess.get_files_at(base):
			if not file.trim_suffix(".remap").ends_with("_v2_frames.tres"):
				continue
			count += 1
			var frames: SpriteFrames = load(base + file.trim_suffix(".remap")) as SpriteFrames
			for action: StringName in [&"idle", &"walk_down", &"walk_up", &"walk_side", &"sit", &"eat", &"chat", &"talk"]:
				check(frames.has_animation(action) and frames.get_animation_loop(action), "%s: %s" % [file, action])
			check(frames.has_animation(&"habit") or folder == "staff", "%s has a habit" % file)
	check(count >= 22, "everybody is drawn (%d)" % count)
