extends "res://tests/art/a9_capturer.gd"
## Drives tests/art/capture_d1.gd. Shots are described by their name (see _shots).

const PANEL_ENTITIES: Dictionary[String, String] = {"WeaponPanel": "WeaponRack", "ForgePanel": "Forge", "MapPanel": "MapBoard"}
const FILM_STEP: int = 4

var _film_dir: String = ""
var _film_frame: int = 0


func _shots() -> Dictionary[String, Array]:
	var shots: Dictionary[String, Array] = {}
	for arg: String in OS.get_cmdline_user_args():
		if not arg.begins_with("only="):
			continue
		for shot: String in arg.trim_prefix("only=").split(","):
			var parts: PackedStringArray = shot.split(".")
			if parts[0] == "room":
				var area: StringName = {"R": &"forest", "V": &"ruins", "H": &"cellar"}.get(parts[1].left(1), &"dungeon")
				shots[shot] = [area, int(parts[1].lstrip("RVH").left(1)), StringName(parts[1]), "d1room"]
			elif parts[0] == "light":
				# D2.1: light.<forest room>.<0|1 lantern lit>: with and without its creatures, for the contrast table.
				shots[shot] = [&"forest", int(parts[1].substr(1, 1)), StringName(parts[1]), "light " + parts[2]]
			elif parts[0] == "fight":
				shots[shot] = [&"dungeon", 1, &"1-02", "fight " + parts[1]]
			elif parts[0] == "skill":
				# skill.<id>.<branch 0-2>.<tenths of a second> or skill.<reaction id>.r.<tenths>
				shots[shot] = [&"dungeon", 1, &"1-02", "skill %s %s %s" % [parts[1], parts[2], parts[3]]]
			elif parts[0] == "boss":
				# boss.<name>.<move>.<w = end of the wind-up | tenths of a second after the strike>
				shots[shot] = _home_of(parts[1]) + ["mineboss %s %s %s" % [parts[1], parts[2], parts[3]]]
			elif parts[0] == "blow":
				# D2: blow.<weapon id>.<1-3 finisher | s special>.<branch | 0>.<tenths after the last press>
				shots[shot] = [&"dungeon", 1, &"1-02", "blow %s %s %s %s" % [parts[1], parts[2], parts[3], parts[4]]]
			elif parts[0] == "ending":
				# D2: ending.<Mine boss>.<tenths after the last blow>
				shots[shot] = _home_of(parts[1]) + ["ending %s %s" % [parts[1], parts[2]]]
			elif parts[0] == "tavern":
				shots[shot] = [&"tavern", 0, &"", "tavern_now " + " ".join(parts.slice(1))]
			elif parts[0] == "worker":
				var who: WorkerData = WorkerDb.get_worker(StringName(parts[1]))
				shots[shot] = [{&"mine": &"dungeon", &"forest": &"forest", &"ruins": &"ruins"}[who.area], who.floor_number, who.room_id, "worker " + parts[1]]
			elif parts[0] == "panel":
				shots[shot] = [&"tavern", 0, &"", "panel %s %s" % [parts[1], parts[2]]]
	return shots


## Level, floor and room a boss is staged in: the forest's own rooms for the forest's own (D2).
func _home_of(who: String) -> Array:
	return FOREST_HOMES.get(who, [&"dungeon", 1, &"1-02"])


## film=<seconds> (one shot per run): also keeps a frame every FILM_STEP frames, from the staging until
## that long after it, as <out>/film_<shot>/NNN.jpg for a GIF.
func _stage_shot(level: Node2D, player: Node2D, entry: Array, words: PackedStringArray) -> void:
	var seconds: float = 0.0
	var shot: String = "shot"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("film="):
			seconds = arg.trim_prefix("film=").to_float()
		elif arg.begins_with("only="):
			shot = arg.trim_prefix("only=")
	if seconds > 0.0:
		RenderingServer.render_loop_enabled = true
		_film_dir = out_dir.path_join("film_" + shot)
		DirAccess.make_dir_recursive_absolute(_film_dir)
	await _stage_words(level, player, entry, words)
	if seconds > 0.0:
		await _wait(seconds)
		_film_dir = ""


func _process(_delta: float) -> void:
	if _film_dir.is_empty():
		return
	_film_frame += 1
	if _film_frame % FILM_STEP == 0:
		get_viewport().get_texture().get_image().save_jpg(_film_dir.path_join("%04d.jpg" % _film_frame), 0.92)


func _stage_words(level: Node2D, player: Node2D, entry: Array, words: PackedStringArray) -> void:
	match words[0]:
		"d1room":
			var rect: Rect2 = level.call(&"get_room_rect_global", level.call(&"room_index_of", entry[2]))
			_move(player, rect.get_center() + Vector2(0, 40))
			await _wait(1.2)
		"light":
			await _stage_light(level, player, entry[2], words[1] == "1")
		"tavern_now":
			var world: Object = _state.get(&"world")
			for id: StringName in WorkerDb.IDS:
				world.call(&"set_flag", StringName("worker_%s" % id))
				if String(id) == words[1]:
					break
				world.call(&"set_flag", StringName("worker_%s_thanked" % id))
			world.call(&"set_flag", GameState.RELIT_COUNT, 17)
			if words[1] == "full" or words[1].contains("_"):
				for flag: StringName in [NameWall.SCRIBE_FLAG, NameWall.LIBRARIAN_FLAG, LastTorch.FLAG, &"miniboss_v2_12", &"miniboss_t3_06"]:
					world.call(&"set_flag", flag)
				world.call(&"set_flag", NameWall.PAGES_SEEN, 2)
				world.call(&"set_flag", GameState.CELEBRANT_FLAG)
				if int(_state.get(&"day")) > 2:
					world.call(&"set_flag", CellarCrack.SEEN_WALL)
				_state.call(&"unlock_area", GameState.RUINS_AREA, false)
				_state.set(&"hearth_level", 7)
			_state.call(&"advance_day")
			# tavern.<x>_<y>: from another corner of the hall.
			var spot: PackedStringArray = words[1].split("_")
			_move(player, Vector2(330, 90) if spot.size() != 2 else Vector2(float(spot[0]), float(spot[1])))
			if words.size() > 2:  # "evening": everybody has eaten
				for guest: Node in get_tree().get_nodes_in_group(&"tavern_customers"):
					_state.call(&"mark_customer_served", guest.call(&"get_visit_id"))
					guest.call(&"_refresh")
				await _wait(18.0)
			await _wait(4.0 if words[1] == "full" or spot.size() == 2 else 0.8)
		"worker":
			for tag: Node in get_tree().get_nodes_in_group(&"named_workers"):
				if (tag as NamedWorker).worker.id == StringName(words[1]):
					_move(player, (tag as NamedWorker).enemy.global_position + Vector2(-46, 20))
			await _wait(0.5)
		"fight":
			await _stage_fight(level, player as Player, entry[2], words[1])
		"skill":
			await _stage_skill(level, player as Player, entry[2], words)
		"blow":
			await _stage_blow(level, player as Player, entry[2], words)
		"ending":
			await _stage_ending(level, player as Player, entry[2], words)
		"mineboss":
			await _stage_boss(level, player as Player, entry[2], words)
		"panel":
			_unlock_everything()
			TranslationServer.set_locale(words[2])
			await _wait(0.2)
			_open_panel(level, player, words[1])
			await _wait(0.3)


func _unlock_everything() -> void:
	_state.call(&"record_antler_kill", &"LETTER_ANTLER")
	_state.call(&"record_foreman_kill", &"LETTER_FOREMAN")
	var world: Object = _state.get(&"world")
	for flag: StringName in [&"recipe_bat_skewer", &"recipe_moss_tea", &"recipe_moss_cake", &"recipe_sap_glazed", &"key_iron"]:
		world.call(&"set_flag", flag)
	while _state.call(&"kindle_hearth", true):
		pass
	for id: StringName in [&"kitchen_cleaver", &"smith_hammer", &"woodcutter_axe"]:
		if not (_state.get(&"owned_weapons") as Array).has(id):
			(_state.get(&"owned_weapons") as Array).append(id)
	for file: String in DirAccess.get_files_at("res://data/skills/"):
		_state.call(&"unlock_skill", StringName(file.get_file().get_basename()))
	for quest: QuestData in QuestBook.all():
		(_state.get(&"quest_states") as Dictionary)[quest.id] = QuestData.State.ACTIVE


func _open_panel(level: Node2D, player: Node2D, panel_name: String) -> void:
	var panel: Control = get_tree().root.find_child(panel_name, true, false) as Control
	match panel_name:
		"CookPanel":
			panel.call(&"open", level.find_child("CookingStation", true, false))
		"NameWallPanel":
			for id: StringName in WorkerDb.IDS.slice(0, 3):
				_state.get(&"world").call(&"set_flag", StringName("worker_%s" % id))
			_state.get(&"world").call(&"set_flag", GameState.RELIT_COUNT, 17)
			panel.call(&"open")
		"BlessingPanel":
			panel.call(&"open", "test", RunModifiers.pool().slice(0, 3))
		"SettingsMenu":
			panel.call(&"open", null)
		_:
			if PANEL_ENTITIES.has(panel_name):
				(level.find_child(PANEL_ENTITIES[panel_name], true, false).find_child("Interactable", true, false) as Interactable).interacted.emit(player)
			else:
				panel.call(&"open")


## Staged moments of the new fighting: crack, shatter, relight, freed, boss_crack.
func _stage_fight(level: Node2D, player: Player, room: StringName, moment: String) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		node.remove_from_group(&"enemies")
		node.queue_free()
	var rect: Rect2 = level.call(&"get_room_rect_global", level.call(&"room_index_of", room))
	_move(player, rect.get_center() + Vector2(-16, 16))
	await _wait(0.5)
	var one: Enemy = _add(level, "res://scenes/enemies/hollow_miner.tscn", player, Vector2(26, -2))
	var two: Enemy = _add(level, "res://scenes/enemies/hollow_thrower.tscn", player, Vector2(70, -30))
	await _wait(0.2)
	one.add_crack(24.0)
	two.add_crack(30.0)
	if moment == "crack":
		return
	if moment in ["guard", "parry"]:
		two.queue_free()
		one.set_target(player)
		player.set("_pointer", get_viewport().get_canvas_transform() * one.global_position)
		one.moves.start(one.moves.moves[0])
		await _wait(one.moves.windup_time() * 0.6)
		if moment == "guard":
			player.get_guard().press()
			await _wait(one.moves.windup_time() * 0.4 + 0.1)
		else:
			await _wait(one.moves.windup_time() * 0.4 - 0.06)
			player.get_guard().press()
			await _wait(0.12)
		return
	if moment == "boss_crack":
		var boss: Enemy = _add(level, "res://scenes/enemies/minibosses/chain_overseer.tscn", player, Vector2(60, 40))
		boss.add_crack(boss.crack.capacity * 0.7)
		await _wait(0.3)
		return
	one.add_crack(100.0)
	await _wait(0.5)
	if moment == "shatter":
		return
	player.get_relight().start()
	await _wait(0.45 if moment == "relight" else 1.2)


func _add(level: Node2D, path: String, player: Player, offset: Vector2) -> Enemy:
	var enemy: Enemy = (load(path) as PackedScene).instantiate() as Enemy
	level.call(&"add_enemy", enemy, player.global_position + offset)
	enemy.set_target(null)
	return enemy


## One skill (or a pair) used on three enemies, caught `tenths` after the last press.
func _stage_skill(level: Node2D, player: Player, room: StringName, words: PackedStringArray) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		node.remove_from_group(&"enemies")
		node.queue_free()
	var rect: Rect2 = level.call(&"get_room_rect_global", level.call(&"room_index_of", room))
	_move(player, rect.get_center() + Vector2(-40, 16))
	await _wait(0.5)
	var foes: Array[Enemy] = []
	for one: Array in [["hollow_miner", Vector2(56, -4)], ["hollow_miner", Vector2(84, 34)], ["hollow_thrower", Vector2(88, -34)]]:
		var enemy: Enemy = _add(level, "res://scenes/enemies/%s.tscn" % one[0], player, one[1])
		enemy.get_health().max_health = 60
		enemy.get_health().current_health = 60
		foes.append(enemy)
	await _wait(0.2)
	var aim: Vector2 = Vector2(74, 0)
	var steps: Array = [[words[1], aim, 0.0]]
	if words[2] == "r":
		match words[1]:
			"coal_storm":
				steps = [["ash_pull", aim, 0.5], ["coal_blast", aim, 0.0]]
			"spreading_fire":
				foes[0].burn.ignite(4.0)
				steps = [["fire_chain", Vector2(56, -4), 0.0]]
			"mark_bloom":
				steps = [["ember_mark", Vector2(56, -4), 0.5], ["coal_blast", Vector2(56, -4), 0.0]]
			"fire_shade":
				steps = [["memory_shade", aim, 0.2], ["fire_ring", aim, 0.0]]
			"remember":
				foes[0].add_crack(foes[0].crack.capacity * 0.7)
				steps = [["calling", aim, 0.0]]
			"lantern_volley":
				steps = [["orbit_lantern", aim, 0.4], ["ash_step", Vector2(40, 0), 0.0]]
			"gathered":
				foes[0].add_crack(999.0)
				_move(player, foes[0].global_position + Vector2(-18, 4))
				steps = [["warm_spread", aim, 0.4]]
	for step: Array in steps:
		var id: StringName = StringName(step[0])
		_state.call(&"unlock_skill", id)
		if words[2] != "r":
			_state.call(&"choose_skill_branch", id, int(words[2]), true)
		var slot: int = steps.find(step)
		(_state.get(&"skills") as SkillLoadout).equip(slot, id)
		EventBus.skills_changed.emit()
		_state.call(&"add_warmth", 200)
		(player.get_node("%Skills") as PlayerSkills).use_slot(slot, step[1])
		await _wait(step[2])
	if words[1] == "gathered":
		player.get_relight().start()
	await _wait(float(words[3]) / 10.0)


## D2: a finisher after its 1–3 blows, or the special with its second press, on three enemies.
func _stage_blow(level: Node2D, player: Player, room: StringName, words: PackedStringArray) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		node.remove_from_group(&"enemies")
		node.queue_free()
	var weapon: WeaponData = load("res://data/items/%s.tres" % words[1])
	_state.call(&"equip_weapon", weapon)
	if words[3] != "0":
		while int(_state.call(&"get_weapon_level", weapon.id)) < weapon.max_forge_level():
			_state.call(&"upgrade_weapon", weapon, true)
		_state.call(&"choose_forge_branch", weapon, StringName(words[3]))
	var rect: Rect2 = level.call(&"get_room_rect_global", level.call(&"room_index_of", room))
	_move(player, rect.get_center() + Vector2(-40, 16))
	player.set_god_mode(true)
	await _wait(0.5)
	var near: float = 60.0 if words[2] == "s" else 28.0
	for one: Array in [["hollow_miner", Vector2(near, -2)], ["coal_beetle", Vector2(near + 14.0, 26)], ["hollow_thrower", Vector2(near + 30.0, -20)]]:
		var enemy: Enemy = _add(level, "res://scenes/enemies/%s.tscn" % one[0], player, one[1])
		enemy.get_health().max_health = 80
		enemy.get_health().current_health = 80
		enemy.stun(20.0, true)
	await _wait(0.2)
	var attack: PlayerAttack = player.get_attack()
	attack.aim_provider = func() -> Vector2: return attack.global_position + Vector2(100, 0)
	if words[2] != "s":
		attack.press_attack(Vector2.RIGHT)
		attack.release_attack(Vector2.RIGHT)
		for frame: int in 200:
			if attack.get_step_index() == int(words[2]) - 1 and attack.get_phase() == PlayerAttack.Phase.RECOVERY:
				break
			if attack.get_phase() == PlayerAttack.Phase.RECOVERY:
				attack.press_attack(Vector2.RIGHT)
				attack.release_attack(Vector2.RIGHT)
			await get_tree().physics_frame
		attack.press_special(Vector2.RIGHT)
		attack.release_special()
	else:
		attack.press_special(Vector2.RIGHT)
		match weapon.special_id:
			&"armor_break":
				await _wait(0.6)
				attack.press_special(Vector2.RIGHT)
			&"knife_throw":
				for i: int in 3:
					attack.release_special()
					await _wait(0.26)
					attack.press_special(Vector2.RIGHT.rotated(0.25 * (i - 1)))
				await _wait(0.3)
			&"ground_slam":
				await _wait(1.2)
			&"axe_spin":
				await _wait(0.7)
		attack.release_special()
	await _wait(float(words[4]) / 10.0)


## D2: the last blow on a Mine boss and what follows (the kneeling ones are lit).
func _stage_ending(level: Node2D, player: Player, room: StringName, words: PackedStringArray) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		node.remove_from_group(&"enemies")
		node.queue_free()
	var rect: Rect2 = level.call(&"get_room_rect_global", level.call(&"room_index_of", room))
	_move(player, rect.get_center() + Vector2(-20, 16))
	player.set_god_mode(true)
	await _wait(0.4)
	var boss: Enemy = (load("res://scenes/enemies/%s.tscn" % BOSSES[words[1]]) as PackedScene).instantiate() as Enemy
	if boss is HollowForeman:
		(boss as HollowForeman).arena = rect.grow(-17.0)
	elif boss is BossEnemy:
		(boss as BossEnemy).arena = rect.grow(-40.0)
	(level as Level).add_enemy(boss, player.global_position + Vector2(38, -6))
	boss.set_target(player)
	# Held still first: some of them blink away before the picture.
	boss.set_physics_process(false)
	await _wait(0.4)
	boss.set_physics_process(true)
	boss.get_health().take_damage(9999)
	await _wait(1.4)
	if boss.kneeling:
		player.get_relight().start()
	await _wait(float(words[2]) / 10.0)


const BOSSES: Dictionary[String, String] = {
	"overseer": "minibosses/chain_overseer", "demolisher": "minibosses/hollow_demolisher",
	"brood": "minibosses/brood_mother", "foreman": "hollow_foreman",
	"alpha": "minibosses/ash_alpha", "snuffer": "minibosses/lamp_snuffer", "elder": "minibosses/elder_root",
	"mother": "minibosses/mother_wisp", "antler": "ash_antler", "wolf": "ash_wolf", "root": "hollow_root",
	"wisp": "ash_wisp", "burner": "hollow_burner",
	"captain": "ruins/guard_captain", "bakers": "ruins/baker_couple", "scribe": "ruins/name_scribe",
	"librarian": "ruins/blind_librarian", "torchbearer": "ruins/torchbearer", "celebrant": "celebrant/hollow_celebrant",
	"breath": "cellar/the_breath",
}
const FOREST_HOMES: Dictionary[String, Array] = {
	"alpha": [&"forest", 1, &"R1-10"], "snuffer": [&"forest", 2, &"R2-10"], "elder": [&"forest", 3, &"R3-10"],
	"mother": [&"forest", 4, &"R4-06"], "antler": [&"forest", 4, &"R4-12"], "wolf": [&"forest", 1, &"R1-10"],
	"root": [&"forest", 3, &"R3-10"], "wisp": [&"forest", 4, &"R4-06"], "burner": [&"forest", 1, &"R1-10"],
	"captain": [&"ruins", 1, &"V1-12"], "bakers": [&"ruins", 2, &"V2-12"], "scribe": [&"ruins", 3, &"V3-14"],
	"librarian": [&"ruins", 4, &"V4-12"], "torchbearer": [&"ruins", 5, &"V5-06"], "celebrant": [&"ruins", 5, &"V5-13"],
	"breath": [&"cellar", 2, &"H2-08"],
}


## One move of a Mine boss on Maren, stopped at the end of its warning or just after it landed.
func _stage_boss(level: Node2D, player: Player, room: StringName, words: PackedStringArray) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		node.remove_from_group(&"enemies")
		node.queue_free()
	var rect: Rect2 = level.call(&"get_room_rect_global", level.call(&"room_index_of", room))
	_move(player, rect.get_center() + Vector2(-36, 16))
	player.set_god_mode(true)
	await _wait(0.4)
	if words[1] == "foreman":
		await _stage_foreman(level, player, rect, words)
		return
	var boss: Enemy = (load("res://scenes/enemies/%s.tscn" % BOSSES[words[1]]) as PackedScene).instantiate() as Enemy
	if boss is BossEnemy:
		(boss as BossEnemy).arena = rect.grow(-40.0)
	(level as Level).add_enemy(boss, player.global_position + Vector2(76, -6))
	await _wait(0.3)
	if words[3] != "w":
		boss.set_target(player)
	if words.size() > 1 and words[1] in FOREST_HOMES:
		boss.set_target(player)
		await _wait(0.4)
		boss.moves.cancel()
		if words[2] in ["sweep", "two_sweeps", "stomp", "toss", "back_kick", "smother", "snuff", "whip", "grab", "jaws", "swell", "orbit", "ash_kick", "shove"]:
			boss.global_position = player.global_position + Vector2(38, -4)
	if boss is RuinsMiniBoss:
		_dress_ruins_boss(boss as RuinsMiniBoss, player, words[2])
	if boss is HollowCelebrant:
		await _dress_celebrant(boss as HollowCelebrant, player, words[2])
	if words[1] == "demolisher" and words[2] in ["kick_keg", "light_chain", "fake_light"]:
		for at: Vector2 in [Vector2(-24, 6), Vector2(-52, 40), Vector2(-60, -36)]:
			var keg: PowderKeg = PowderKeg.new()
			boss.get_parent().add_child(keg)
			keg.global_position = boss.global_position + at
	if words[2] in ["ring", "elbow", "hammer", "sweep", "fake_stamp", "step_back", "hop_back", "staff", "breath"]:
		boss.global_position = player.global_position + Vector2(32, -4)
	boss.set_target(player)
	if words[2] == "bound":
		boss.moves.start(boss.moves.get_move(&"lash"))
		boss.on_parried(player, 40.0, 1.0)
		await _wait(0.4)
	elif words[2] == "flip":
		boss.call(&"_flip")
		await _wait(0.5)
	else:
		boss.moves.start(boss.moves.get_move(StringName(words[2])))
		await _wait(boss.moves.windup_time() * (0.85 if words[3] == "w" else 1.0) + (0.0 if words[3] == "w" else float(words[3]) / 10.0))


## The Foreman in a room of his own: a move, or "shift<0-3>" that many tenths after the bell.
func _stage_foreman(level: Node2D, player: Player, rect: Rect2, words: PackedStringArray) -> void:
	var close: bool = words[2] in ["staff", "shovel", "breath"]
	var boss: HollowForeman = (load("res://scenes/enemies/hollow_foreman.tscn") as PackedScene).instantiate() as HollowForeman
	boss.arena = rect.grow(-17.0)
	(level as Level).add_enemy(boss, player.global_position + (Vector2(38, -4) if close else Vector2(86, -10)))
	boss.set_target(player)
	await _wait(0.3)
	for move: EnemyMove in boss.moves.moves:
		move.weight = 0.0
	boss.set("_bell_due", false)
	boss.moves.cancel()
	boss.call(&"_change_state", Enemy.State.CHASE)
	if not words[2] in ["staff", "shovel", "coal_fan", "breath", "charge", "shift0", "shift1"]:
		boss.phase = 3 if words[2] == "shift3" else 2
		boss.furnace.push_to_wall(Vector2(boss.furnace.global_position.x, boss.arena.end.y + 4.0))
	if words[2].begins_with("shift"):
		boss.start_shift(int(words[2].right(1)))
		await _wait(float(words[3]) / 10.0)
		return
	if words[2] in ["order_shield", "order_dig"]:
		boss.start_shift(2)
		await _wait(0.8)
	if words[2] == "load":
		boss.start_shift(1)
		boss.global_position = boss.furnace.front()
	boss.moves.cancel()
	boss.moves.start(boss.moves.get_move(StringName(words[2])))
	await _wait(boss.moves.windup_time() * (0.85 if words[3] == "w" else 1.0) + (0.0 if words[3] == "w" else float(words[3]) / 10.0))


## What a move of a Ruins mini-boss needs to look like itself (D3): distance, phase, his page.
func _dress_ruins_boss(boss: RuinsMiniBoss, player: Player, id: String) -> void:
	var move: EnemyMove = boss.moves.get_move(StringName(id))
	if move == null:
		return
	if move.reach_max < 90.0:
		boss.global_position = player.global_position + Vector2(maxf(move.reach_max * 0.7, 34.0), -4)
	if boss is GuardCaptain and id in ["long_thrust", "whirl", "flurry_1", "leap", "shove", "call"]:
		(boss as GuardCaptain).shield_gone = true
	if boss is NameScribe and id.begins_with("ink_"):
		var by: Dictionary = {"ink_pick": "rusty_pickaxe", "ink_knives": "kitchen_cleaver", "ink_cut": "kitchen_cleaver", "ink_slam": "smith_hammer", "ink_spin": "woodcutter_axe"}
		GameState.equip_weapon(load("res://data/items/%s.tres" % by.get(id, "rusty_pickaxe")))
		boss.call(&"_write_page")
	if id in ["procession", "oven_night", "hand_in_hand", "rush_storm", "both_ends"]:
		boss.rage.phase = 3


## The altar with the ring up. `keepers<n>`: that many already called back.
func _dress_celebrant(boss: HollowCelebrant, player: Player, id: String) -> void:
	await _wait(0.2)
	boss.global_position = boss.rite.global_position + Vector2(30, -20)
	_move(player, boss.global_position + Vector2(-60, 26))
	boss.set_target(player)
	boss.rite.player = player
	boss.rite.risen = 1.0
	var gone: int = 3 if id in ["rows", "ring_of_names"] else (1 if id in ["wave", "drink", "litany"] else 0)
	if id in ["wave", "drink", "litany"]:
		boss.phase = 2
	elif id in ["rows", "ring_of_names"]:
		boss.phase = 3
		var flame: WhiteFlame = WhiteFlame.new()
		boss.add_child(flame)
		boss.move_child(flame, 0)
	for i: int in gone:
		boss.rite.posts[i * 2] = RiteCircle.Post.FREED
		boss.rite.keeper_at(i * 2).queue_free()
	var move: EnemyMove = boss.moves.get_move(StringName(id))
	if move != null and move.reach_max < 90.0:
		boss.global_position = player.global_position + Vector2(maxf(move.reach_max * 0.7, 34.0), -4)


## Maren by the west side, everybody still. Saves <room>_<lit>_with.png and _without.png.
func _stage_light(level: Node2D, player: Node2D, room: StringName, lit: bool) -> void:
	var index: int = level.call(&"room_index_of", room)
	var rect: Rect2 = level.call(&"get_room_rect_global", index)
	_move(player, rect.get_center() + Vector2(0, 40))
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		(node as Enemy).moves.rest(600.0) if (node as Enemy).moves != null else null
		(node as Enemy).set_physics_process(false)
	if lit:
		level.call(&"_on_lantern_lit", index)
		for lantern: Node in get_tree().get_nodes_in_group(&"lanterns"):
			if rect.has_point((lantern as Node2D).global_position):
				lantern.call(&"light", true)
	await _wait(1.3)
	var name_of: String = out_dir.path_join("%s_%d_" % [room, 1 if lit else 0])
	RenderingServer.render_loop_enabled = true
	get_tree().paused = true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(name_of + "with.png")
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		(node as Enemy).hide()
	level.call(&"get_fog").set_process(false)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(name_of + "without.png")
	get_tree().paused = false
