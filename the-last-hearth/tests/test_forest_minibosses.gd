extends "res://tests/test_case.gd"
## D2 (COMBAT_V2.md §8.6): the four mini-bosses of the forest: the Ash-Eyed Alpha (R1-10), the Lamp
## Snuffer (R2-10), the Elder Root with Linnet inside (R3-10) and the Mother Wisp (R4-06). Each has
## at least 8 moves, a trick of its room that is worth less every time, a set piece per phase, and is
## safe when the things it leaves are freed (BUG-002).

var ALPHA: PackedScene = load("res://scenes/enemies/minibosses/ash_alpha.tscn")
var ELDER: PackedScene = load("res://scenes/enemies/minibosses/elder_root.tscn")
var SNUFFER: PackedScene = load("res://scenes/enemies/minibosses/lamp_snuffer.tscn")
var MOTHER: PackedScene = load("res://scenes/enemies/minibosses/mother_wisp.tscn")


## Forest floor 1, no other enemies, Maren in god mode in the middle of a wide room.
func _forest() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	GameState.unlock_area(GameState.FOREST_AREA)
	MineTravel.next_forest_floor = 1
	router().call("go_to", &"forest", &"entrance")
	await wait(0.8)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	player().call("set_god_mode", true)
	var forest: Node = level()
	var rooms: Array[Dictionary] = forest.get("rooms")
	var room: Rect2 = rooms[int(forest.call("room_index_of", &"R1-10"))]["rect"]
	player().global_position = (forest as Node2D).to_global(room.get_center())
	player().reset_physics_interpolation()
	await wait_physics(2)


func _spawn(scene: PackedScene, offset: Vector2) -> Enemy:
	await _forest()
	return await _add(scene, offset)


func _add(scene: PackedScene, offset: Vector2) -> Enemy:
	var enemy: Enemy = scene.instantiate() as Enemy
	(level() as Level).add_enemy(enemy, player().global_position + offset)
	await wait_physics(3)
	return enemy


func _played() -> Array[StringName]:
	return main.find_child("Audio", true, false).get("played")


func _texts() -> Array[String]:
	var lines: Array[String] = []
	for node: Node in tree.root.find_children("*", "WorldText", true, false):
		lines.append((node as WorldText).text)
	return lines


func _begin(boss: Enemy, id: StringName) -> void:
	boss.target = player()
	boss.moves.start(boss.moves.get_move(id))


## No move of its own for a while: the test decides.
func _still(boss: Enemy) -> void:
	boss.moves.cancel()
	boss.moves.rest(60.0)


func _wait_until(condition: Callable, frames: int) -> bool:
	for i: int in frames:
		if condition.call():
			return true
		await tree.physics_frame
	return bool(condition.call())


# --- rooms, health, boss bar, phases -------------------------------------------------------------

func test_each_floor_holds_its_mini_boss_with_a_boss_bar() -> void:
	await start_main()
	no_room_lock()
	TranslationServer.set_locale("en")
	GameState.unlock_area(GameState.FOREST_AREA)
	var wanted: Array = [[&"AshAlpha", "R1-10"], [&"LampSnuffer", "R2-10"], [&"ElderRoot", "R3-10"], [&"MotherWisp", "R4-06"]]
	for floor_number: int in [1, 2, 3, 4]:
		MineTravel.next_forest_floor = floor_number
		router().call("go_to", &"forest", &"entrance")
		await wait(0.8)
		var spawn: MiniBossSpawn = null
		for node: Node in level().find_children("*", "MiniBossSpawn", true, false):
			spawn = node as MiniBossSpawn
		var row: Array = wanted[floor_number - 1]
		check(spawn != null and spawn.enemy != null and spawn.enemy.get_script().get_global_name() == row[0], "floor %d holds the %s" % [floor_number, row[0]])
		if spawn == null or spawn.enemy == null:
			continue
		var forest: AshForest = level() as AshForest
		check_eq(forest.room_index_at(spawn.enemy.global_position), forest.room_index_of(StringName(row[1])), "in %s" % row[1])
		for enemy: Node in tree.get_nodes_in_group(&"enemies"):
			if enemy != spawn.enemy:
				enemy.remove_from_group(&"enemies")
				enemy.queue_free()
		player().call("set_god_mode", true)
		player().global_position = spawn.enemy.global_position + Vector2(50, 20)
		player().reset_physics_interpolation()
		await wait(0.8)
		var bar: Node = main.find_child("BossBar", true, false)
		check(bar.visible, "floor %d: the boss bar shows during the fight" % floor_number)
		check_eq(bar.call("get_name_text"), tr(spawn.enemy.data.name_key), "with its name")
		var marks: PackedFloat32Array = bar.call("get_marks")
		check_eq(marks.size(), 2, "and a mark at each phase (%s)" % marks)
		await finish(spawn.enemy)
		await wait(0.6)
		check(not bar.visible, "floor %d: the bar hides when it falls" % floor_number)
		check(GameState.world.has(spawn.flag_id), "floor %d: remembered" % floor_number)


func test_each_has_eight_moves_and_a_set_piece_per_phase() -> void:
	await _forest()
	var set_pieces: Dictionary = {ALPHA: [&"hunt", &"storm_1"], SNUFFER: [&"blackout", &"long_night"], ELDER: [&"chessboard", &"squeeze"], MOTHER: [&"come_apart", &"storm"]}
	for scene: PackedScene in set_pieces:
		var boss: Enemy = await _add(scene, Vector2(70, 0))
		var rage: MiniBossRage = boss.get("rage")
		check(boss.moves.moves.size() >= 8, "%s: %d moves" % [boss.name, boss.moves.moves.size()])
		check(boss.moves.moves.any(func(m: EnemyMove) -> bool: return m.feint), "%s: one of them a lie" % boss.name)
		var health: HealthComponent = boss.get_health()
		for number: int in [2, 3]:
			var at: float = rage.ratio if number == 2 else rage.last_ratio
			await wait(MiniBossRage.ROAR_TIME + 0.2)
			_played().clear()
			health.take_damage(health.current_health - int(health.max_health * at) + 1)
			check_eq(rage.phase, number, "%s: phase %d" % [boss.name, number])
			check(_played().has(&"boss_roar"), "%s: roars" % boss.name)
			check(boss.get_hurtbox().is_invulnerable(), "%s: cannot be hurt while it roars" % boss.name)
			var piece: StringName = set_pieces[scene][number - 2]
			check(await _wait_until(func() -> bool: return boss.call("get_move") == piece, 660), "%s: then %s" % [boss.name, piece])
		boss.queue_free()
		await wait_physics(2)


## Every move of every one of them, from start to end, with Maren beside it: no errors, and nothing
## drawn for it stays behind.
func test_every_move_runs_and_cleans_up() -> void:
	await _forest()
	for scene: PackedScene in [ALPHA, SNUFFER, ELDER, MOTHER]:
		var boss: Enemy = await _add(scene, Vector2(70, 0))
		await wait_physics(20)
		for move: EnemyMove in boss.moves.moves:
			_still(boss)
			boss.set("state", Enemy.State.CHASE)
			_begin(boss, move.id)
			await wait(move.windup + move.active + 0.25)
			_still(boss)
			boss.call("_cancel_attack")
			await wait_physics(2)
			check(not boss.moves.telegraph.visible or boss.moves.telegraph.move == null, "%s: %s leaves no warning behind" % [boss.name, move.id])
		boss.queue_free()
		await wait_physics(2)


# --- Ash-Eyed Alpha ------------------------------------------------------------------------------

func _howl(boss: AshAlpha) -> void:
	_begin(boss, &"ring_howl")
	await _wait_until(func() -> bool: return boss.is_ring_up(), 200)


func test_alpha_howls_a_ring_of_wolves_around_maren() -> void:
	var boss: AshAlpha = await _spawn(ALPHA, Vector2(90, 0)) as AshAlpha
	_played().clear()
	_begin(boss, &"ring_howl")
	await wait_physics(3)
	check(boss.is_howling(), "it stops and howls")
	check(_played().has(&"alpha_howl"), "with its own howl")
	check(await _wait_until(func() -> bool: return boss.is_ring_up(), 120), "then the ring rises")
	var wolves: Array[Node2D] = boss.ring.get_wolves()
	check_eq(wolves.size(), 3, "three wolves")
	for wolf: Node2D in wolves:
		var d: float = wolf.global_position.distance_to(player().global_position)
		check(d >= 40.0 and d <= 130.0, "around Maren (%d px)" % d)
		check((wolf as Enemy).hunts, "and hunting her at once")
	check(_texts().has(tr(&"ALPHA_RING_PROMPT")), "a prompt says what to do")
	check_eq((main.get_node("UILayer/ThoughtBand") as ThoughtBand).get_text(), tr(&"MAREN_HINT_RING"), "and Maren's hint the first time, on the bottom band")
	check(GameState.has_flag(&"hint_alpha_ring"), "only once per save")


func test_alpha_ring_broken_opens_it_less_each_time() -> void:
	var boss: AshAlpha = await _spawn(ALPHA, Vector2(90, 0)) as AshAlpha
	var gains: Array[float] = []
	for i: int in 2:
		await _howl(boss)
		var before: float = boss.crack.value
		(boss.ring.get_wolves()[0] as Enemy).get_health().take_damage(999)
		await wait_physics(3)
		check(not boss.is_ring_up(), "a dead wolf breaks the ring")
		gains.append(boss.crack.value - before)
		check(boss.is_stunned() or boss.is_shattered(), "it loses heart (%d)" % i)
		await wait(2.2)
		_still(boss)
	check(gains[1] < gains[0], "the same trick is worth less the second time (%s)" % str(gains))


func test_alpha_ring_holds_and_it_frenzies() -> void:
	var boss: AshAlpha = await _spawn(ALPHA, Vector2(90, 0)) as AshAlpha
	await _howl(boss)
	boss.ring.set("_left", 0.1)
	await wait(0.3)
	check(not boss.is_ring_up(), "the window ends")
	check(boss.is_frenzied(), "the ring held: frenzy")
	check(not boss.is_stunned(), "no stun")


func test_freed_ring_wolf_breaks_the_ring_safely() -> void:
	var boss: AshAlpha = await _spawn(ALPHA, Vector2(90, 0)) as AshAlpha
	await _howl(boss)
	var ring: PackRing = boss.ring
	ring.get_wolves()[1].queue_free()
	await wait_physics(3)
	check(not is_instance_valid(ring) or ring.is_queued_for_deletion(), "a freed wolf ends the ring without errors (BUG-002)")


func test_alpha_hunt_goes_into_the_trees_and_comes_back() -> void:
	var boss: AshAlpha = await _spawn(ALPHA, Vector2(90, 0)) as AshAlpha
	_begin(boss, &"hunt")
	check(await _wait_until(func() -> bool: return boss.is_away(), 120), "gone among the trees")
	var lanes: int = 0
	var seen: Array[int] = []
	for i: int in 200:
		await tree.physics_frame
		for lane: Node in level().find_children("*", "LaneStrike", true, false):
			if not seen.has(lane.get_instance_id()):
				seen.append(lane.get_instance_id())
				lanes += 1
	check(lanes >= 3, "each run is drawn first (%d)" % lanes)
	check(await _wait_until(func() -> bool: return not boss.is_away(), 200), "then it stands in the clearing again")
	check((boss.get_node("Sprite") as Sprite2D).visible, "to be seen")


# --- Lamp Snuffer --------------------------------------------------------------------------------

func test_snuffer_lamps_all_burning_open_him_and_dark_covers_him() -> void:
	var boss: LampSnuffer = await _spawn(SNUFFER, Vector2(80, 0)) as LampSnuffer
	await wait_physics(10)
	_still(boss)
	check_eq(boss.get_posts().size(), 4, "four lamps")
	var opened: Array[int] = [0]
	boss.exposed.connect(func() -> void: opened[0] += 1)
	var dark: Array[LampPost] = boss.get_posts().filter(func(p: LampPost) -> bool: return not p.is_lit)
	check_eq(dark.size(), 2, "two of them out at the start")
	check(float(boss.call("_damage_factor")) < 1.0, "the dark takes a little off every blow")
	for post: LampPost in dark:
		post.call("_on_interacted", player())
	await wait_physics(2)
	check_eq(opened[0], 1, "all four burning: he covers his face")
	check(boss.is_stunned() or boss.is_shattered(), "open for a moment")
	check_eq(float(boss.call("_damage_factor")) >= 1.0, true, "no dark left to hide in")
	await wait(3.0)
	_still(boss)
	_begin(boss, &"blackout")
	check(await _wait_until(func() -> bool: return boss.get_posts().all(func(p: LampPost) -> bool: return not p.is_lit), 120), "blackout: every lamp goes out")
	# BUG-002: one post is freed in the middle of the strikes.
	boss.get_posts()[1].queue_free()
	await wait(4.4)
	check_eq(boss.get_posts().size(), 3, "a freed post leaves the list")


func test_snuffer_kneels_and_the_lamps_come_back() -> void:
	var boss: LampSnuffer = await _spawn(SNUFFER, Vector2(80, 0)) as LampSnuffer
	await wait_physics(10)
	boss.get_health().take_damage(999)
	await wait_physics(3)
	check(boss.kneeling, "he was a man: he kneels")
	await wait(2.4)
	check(boss.get_posts().all(func(p: LampPost) -> bool: return p.is_lit), "every lamp takes its flame back")
	boss.relit(player() as Player)
	await wait(0.5)
	check(boss.is_dead(), "and the lantern lets him go")


# --- Elder Root ----------------------------------------------------------------------------------

func test_elder_heart_lights_and_a_hit_opens_it() -> void:
	var boss: ElderRoot = await _spawn(ELDER, Vector2(0, -20)) as ElderRoot
	check(await _wait_until(func() -> bool: return boss.get_hearts().size() == 3, 120), "three heart roots in the room")
	_still(boss)
	var heart: HeartRoot = boss.get_hearts()[0]
	heart.get_hurtbox().receive_hit(1, Vector2.ZERO, player())
	await wait_physics(2)
	check(not boss.is_stunned() and not boss.is_shattered(), "a dark heart does nothing")
	_played().clear()
	boss.set("_heart_left", 0.0)
	check(await _wait_until(func() -> bool: return boss.get_lit_heart() != null, 30), "a heart lights up")
	check(_played().has(&"heart_glow"), "with a chime")
	check(_texts().has(tr(&"ELDER_HEART_PROMPT")), "and a prompt over it")
	check_eq((main.get_node("UILayer/ThoughtBand") as ThoughtBand).get_text(), tr(&"MAREN_HINT_HEART"), "Maren's hint the first time, on the bottom band")
	boss.call("_send_lines", 2)
	check_eq(boss.get_lines().size(), 2, "two lines are running")
	boss.get_lines()[0].queue_free()
	await wait_physics(1)
	check_eq(boss.get_lines().size(), 1, "a freed line leaves the list (BUG-002)")
	boss.get_lit_heart().get_hurtbox().receive_hit(1, Vector2.ZERO, player())
	await wait_physics(2)
	check(boss.is_stunned() or boss.is_shattered(), "a hit on the lit heart opens the Elder")
	check(boss.get_lit_heart() == null, "the heart goes dark")
	check(_played().has(&"root_retreat"), "rustle sound")


## D6: the whip threw her and the next burst came up under her while she still staggered.
func test_elder_waits_a_breath_after_a_blow_that_landed() -> void:
	var boss: ElderRoot = await _spawn(ELDER, Vector2(0, -20)) as ElderRoot
	await _wait_until(func() -> bool: return boss.get_hearts().size() == 3, 120)
	boss.moves.cancel()
	boss.moves._wait = 0.0
	player().call("get_hurtbox").hurt.emit(1, Vector2.ZERO, boss)
	check(boss.moves._wait >= ElderRoot.EASE - 0.05, "no burst on top of the whip")


func test_elder_missed_heart_sends_two_lines() -> void:
	var boss: ElderRoot = await _spawn(ELDER, Vector2(0, -60)) as ElderRoot
	await _wait_until(func() -> bool: return boss.get_hearts().size() == 3, 120)
	_still(boss)
	boss.set("_heart_left", 0.0)
	await _wait_until(func() -> bool: return boss.get_lit_heart() != null, 30)
	boss.set("_window_left", 0.05)
	check(await _wait_until(func() -> bool: return boss.get_lines().size() == 2, 60), "missed: two root lines at once")
	check(boss.get_lit_heart() == null, "and the heart goes dark")


func test_elder_falls_and_linnet_is_free() -> void:
	var boss: ElderRoot = await _spawn(ELDER, Vector2(0, -20)) as ElderRoot
	check(not WorkerDb.is_saved(&"linnet"), "she is still in there")
	boss.get_health().take_damage(999)
	await wait_physics(2)
	check(not boss.kneeling, "roots do not kneel")
	check(WorkerDb.is_saved(&"linnet"), "saved at once, whatever happens next")
	check(await _wait_until(func() -> bool: return not level().find_children("*", "FreedSoul", true, false).is_empty(), 240), "she stands where the roots were")
	check(_texts().has(tr(WorkerDb.get_worker(&"linnet").memory_key)), "and says what she remembers")
	await see_ending()
	var toasts: PackedStringArray = main.find_child("Toast", true, false).call("get_messages")
	check("\n".join(toasts).contains(tr(WorkerDb.get_worker(&"linnet").name_key)), "her name on the screen")


# --- Mother Wisp ---------------------------------------------------------------------------------

func _mother_with_lamp() -> MotherWisp:
	await _forest()
	var lamp: Lantern = (load("res://scenes/dungeon/lantern.tscn") as PackedScene).instantiate() as Lantern
	level().get_node("Entities").add_child(lamp)
	lamp.global_position = player().global_position + Vector2(0, 40)
	lamp.light(true)
	var boss: MotherWisp = await _add(MOTHER, Vector2(60, 0)) as MotherWisp
	await wait_physics(20)
	_still(boss)
	return boss


func test_mother_children_led_home_calm_her() -> void:
	var boss: MotherWisp = await _mother_with_lamp()
	var full: int = boss.get_health().current_health
	boss.call("_call_children")
	check(boss.get_children_near().size() >= 1, "children come")
	check(await _wait_until(func() -> bool: return boss.home_count >= 1, 420), "a burning lamp takes them in")
	check(boss.get_health().current_health < full, "she lets go of some of her anger")
	var died: Array[int] = [0]
	boss.get_health().died.connect(func() -> void: died[0] += 1)
	for i: int in 12:
		if not is_instance_valid(boss) or boss.calm:
			break
		_still(boss)
		boss.call("_call_children")
		await wait(3.6)
	check(died[0] == 1, "the sixth child: she stops")
	check(not is_instance_valid(boss) or boss.calm, "by herself")


func test_mother_child_killed_makes_her_angry() -> void:
	var boss: MotherWisp = await _spawn(MOTHER, Vector2(80, 0)) as MotherWisp
	await wait_physics(10)
	_still(boss)
	for light: Node in tree.get_nodes_in_group(AshWisp.CALLING_LIGHTS):
		light.remove_from_group(AshWisp.CALLING_LIGHTS)
	boss.call("_call_children")
	var children: Array[AshWisp] = boss.get_children_near()
	children[0].get_health().take_damage(99)
	await wait(0.9)
	check(boss.moves.tempo <= MotherWisp.GRIEF + 0.001, "she is faster for a while (%.2f)" % boss.moves.tempo)
	check_eq(boss.home_count, 0, "a killed child did not go home")
	for child: AshWisp in boss.get_children_near():
		child.queue_free()
	await wait_physics(2)
	check(boss.get_children_near().is_empty(), "freed children leave the list (BUG-002)")


func test_mother_drains_a_lamp() -> void:
	var boss: MotherWisp = await _mother_with_lamp()
	var lamps: Array = boss.call("_lit_lamps")
	check(lamps.size() >= 1, "a lamp burns near her")
	_begin(boss, &"drain")
	await wait(1.4)
	check((boss.call("_lit_lamps") as Array).size() < lamps.size(), "she drew the light out of one")


# --- their own room --------------------------------------------------------------------------------

## The forest bot had the Mother follow it out of her clearing before the roots had closed.
func test_a_mini_boss_neither_leaves_its_room_nor_looks_out_of_it() -> void:
	await _forest()
	no_room_lock()
	MineTravel.next_forest_floor = 4
	router().call("go_to", &"forest", &"entrance")
	await wait(1.0)
	player().call("set_god_mode", true)
	var boss: MotherWisp = null
	for node: Node in tree.get_nodes_in_group(&"enemies"):
		if node is MotherWisp:
			boss = node as MotherWisp
	check(boss != null, "the Mother is on floor 4")
	if boss == null:
		return
	check(boss.court.has_area(), "she knows her room")
	boss.global_position = Vector2(boss.court.get_center().x, boss.court.end.y - 20.0)
	player().global_position = Vector2(boss.court.get_center().x, boss.court.end.y + 30.0)
	boss.target = player()
	check(not boss.can_see_target(300.0), "she does not see Maren in the next room")
	boss.velocity = Vector2(0, 600)
	for i: int in 20:
		boss.velocity = Vector2(0, 600)
		boss.call("_move_slowed")
	check(boss.court.has_point(boss.global_position), "she cannot be carried out of her room")
	player().global_position = boss.court.get_center()
	await wait_physics(2)
	check(boss.can_see_target(300.0), "inside, she does")


# --- D3: what killed the bot most often ----------------------------------------------------------

func test_mother_wisp_calls_one_child_at_a_time_until_she_is_hurt() -> void:
	var boss: MotherWisp = await _spawn(MOTHER, Vector2(80, 0)) as MotherWisp
	_still(boss)
	boss.target = player()
	for child: AshWisp in boss.get_children_near():
		child.free()
	boss.call("_call_children")
	await wait_physics(3)
	check_eq(boss.get_children_near().size(), 1, "one child")
	for child: AshWisp in boss.get_children_near():
		check_eq(child.data.attack_damage, 1, "that stings, not mauls")


## Wolves that chased Maren into the Alpha's clearing turned a duel into a brawl.
func test_a_guest_goes_home_when_a_mini_boss_fights() -> void:
	await _forest()
	var forest: RoomDungeon = level() as RoomDungeon
	var spawn: MiniBossSpawn = forest.find_children("*", "MiniBossSpawn", true, false)[0] as MiniBossSpawn
	spawn.enemy = await _add(ALPHA, Vector2(60, 0))
	var room: Dictionary = forest.rooms[forest.room_index_at(player().global_position)]
	spawn.enemy.court = Rect2(forest.to_global((room["rect"] as Rect2).position), (room["rect"] as Rect2).size)
	var guest: Enemy = await _add(load("res://scenes/enemies/ash_wolf.tscn") as PackedScene, Vector2(900, 0))
	var home: Vector2 = guest.global_position
	guest.home_position = home
	guest.global_position = player().global_position + Vector2(20, 0)
	spawn.enemy.target = player()
	spawn.enemy.set("state", Enemy.State.CHASE)
	spawn.call("_physics_process", 0.016)
	check(guest.global_position.distance_to(home) < 4.0, "the wolf is back where it lives")
	check(spawn.enemy.court.has_point(player().global_position), "and the duel goes on here")
	guest.free()
	spawn.call("_send_guests_home")


## D4: the coals at the edge of the Howling Rock warm Maren once in every phase; the hearts follow.
func test_the_coals_by_the_howling_rock_burn_again_in_every_phase() -> void:
	var boss: Enemy = await _spawn(ALPHA, Vector2(60, 0))
	boss.set_physics_process(false)
	player().call("set_god_mode", false)
	var coals: Array[Node] = tree.get_nodes_in_group(WarmSpot.GROUP)
	check_eq(coals.size(), 1, "one heap in the room")
	var heap: WarmSpot = coals[0] as WarmSpot
	var health: HealthComponent = player().call("get_health")
	health.current_health = 1
	player().global_position = heap.global_position + Vector2(0, 14)
	await wait(WarmSpot.TIME + 0.4)
	check_eq(health.current_health, 1 + heap.heal, "warmed")
	check(heap.spent, "used up")
	check_eq((main.find_child("HUD", true, false) as Control).get("current_health"), 1 + heap.heal, "the HUD shows it")
	boss.call(&"_on_phase")
	check(not heap.spent, "a new phase, new warmth")
