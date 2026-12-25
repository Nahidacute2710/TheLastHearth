extends "res://tests/test_case.gd"
## D3 (docs/redesign/RUINS_ROOMS.md): the five mini-bosses of the Vael Ruins: the Guard-Captain
## (V1-12), Dorrin and Maeve (V2-12), the Name-Scribe (V3-14), the Blind Librarian (V4-12) and the
## Torchbearer (V5-06). Each has its own trick, worth less every time; none is stunned by a wall; all
## are people: they kneel once, at the end, and Maren's lantern ends it. Freed parts are safe (BUG-002).

const DIR: String = "res://scenes/enemies/ruins/%s.tscn"
const ALL: Array[String] = ["guard_captain", "baker_couple", "name_scribe", "blind_librarian", "torchbearer"]
const HOMES: Array = [["GuardCaptain", &"V1-12"], ["BakerCouple", &"V2-12"], ["NameScribe", &"V3-14"], ["BlindLibrarian", &"V4-12"], ["Torchbearer", &"V5-06"]]


## The Captain's room with nobody else in it, Maren in god mode.
func _arena() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	GameState.unlock_area(GameState.RUINS_AREA)
	MineTravel.next_ruins_floor = 1
	router().call("go_to", &"ruins", &"entrance")
	await wait(0.8)
	_nobody()
	player().call("set_god_mode", true)
	var ruins: VaelRuins = level() as VaelRuins
	player().global_position = ruins.get_room_rect_global(ruins.room_index_of(&"V1-12")).get_center() + Vector2(-30, 20)
	player().reset_physics_interpolation()
	await wait_physics(2)


func _nobody() -> void:
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()


func _add(file: String, offset: Vector2) -> RuinsMiniBoss:
	var boss: RuinsMiniBoss = (load(DIR % file) as PackedScene).instantiate() as RuinsMiniBoss
	(level() as Level).add_enemy(boss, player().global_position + offset)
	await wait_physics(4)
	return boss


func _begin(boss: Enemy, id: StringName) -> void:
	boss.moves.cancel()
	boss.set("state", Enemy.State.CHASE)
	boss.set("_hold_left", 0.0)
	boss.moves.start(boss.moves.get_move(id))


func _still(boss: Enemy) -> void:
	boss.call("_cancel_attack")
	boss.set("state", Enemy.State.CHASE)
	boss.moves.rest(60.0)


func _until(condition: Callable, frames: int) -> bool:
	for i: int in frames:
		if condition.call():
			return true
		await tree.physics_frame
	return bool(condition.call())


func _hit(who: Enemy, from: Vector2, damage: int = 1, effects: HitEffects = null) -> bool:
	var source: Node2D = Node2D.new()
	level().add_child(source)
	source.global_position = from
	var landed: bool = who.get_hurtbox().receive_hit(damage, Vector2.ZERO, source, effects)
	source.queue_free()
	return landed


func _texts() -> Array[String]:
	var lines: Array[String] = []
	for node: Node in tree.root.find_children("*", "WorldText", true, false):
		lines.append((node as WorldText).text)
	return lines


# --- rooms and what they share --------------------------------------------------------------------

func test_each_floor_holds_its_mini_boss_with_a_boss_bar() -> void:
	await start_main()
	no_room_lock()
	TranslationServer.set_locale("en")
	GameState.unlock_area(GameState.RUINS_AREA)
	for i: int in HOMES.size():
		MineTravel.next_ruins_floor = i + 1
		router().call("go_to", &"ruins", &"entrance")
		await wait(0.8)
		var spawn: MiniBossSpawn = null
		for node: Node in level().find_children("*", "MiniBossSpawn", true, false):
			spawn = node as MiniBossSpawn
		check(spawn != null and spawn.enemy != null and spawn.enemy.get_script().get_global_name() == StringName(HOMES[i][0]), "floor %d holds the %s" % [i + 1, HOMES[i][0]])
		if spawn == null or spawn.enemy == null:
			continue
		var ruins: VaelRuins = level() as VaelRuins
		check_eq(ruins.get_room_id(ruins.room_index_at(spawn.enemy.global_position)), HOMES[i][1], "in its room")
		for enemy: Node in tree.get_nodes_in_group(&"enemies"):
			if enemy != spawn.enemy and not enemy is BakerMaeve:
				enemy.remove_from_group(&"enemies")
				enemy.queue_free()
		player().call("set_god_mode", true)
		player().global_position = spawn.enemy.global_position + Vector2(50, 20)
		player().reset_physics_interpolation()
		await wait(0.8)
		var bar: Node = main.find_child("BossBar", true, false)
		check(bar.visible, "floor %d: the boss bar shows during the fight" % (i + 1))
		check_eq(bar.call("get_name_text"), tr(spawn.enemy.data.name_key), "with its name")
		await finish(spawn.enemy)
		await wait(0.6)
		check(not bar.visible, "floor %d: the bar hides when it falls" % (i + 1))
		check(GameState.world.has(spawn.flag_id), "floor %d: remembered" % (i + 1))


## Every move from start to end with Maren beside it: no errors, nothing left on the floor.
func _run_moves(file: String) -> void:
	await _arena()
	var boss: RuinsMiniBoss = await _add(file, Vector2(70, 0))
	check(boss.moves.moves.size() >= 9, "%s: %d moves" % [file, boss.moves.moves.size()])
	check(boss.moves.moves.any(func(m: EnemyMove) -> bool: return m.violet), "%s: one no guard holds" % file)
	for move: EnemyMove in boss.moves.moves:
		_still(boss)
		_begin(boss, move.id)
		await wait(move.windup + move.active + 0.2)
		_still(boss)
		await wait_physics(2)
		check(boss.moves.telegraph.move == null or not boss.moves.telegraph.visible, "%s: %s leaves no warning behind" % [file, move.id])
	boss.queue_free()
	await wait_physics(4)


func test_captain_every_move_runs() -> void:
	await _run_moves("guard_captain")


func test_bakers_every_move_runs() -> void:
	await _run_moves("baker_couple")


func test_scribe_every_move_runs() -> void:
	await _run_moves("name_scribe")


func test_librarian_every_move_runs() -> void:
	await _run_moves("blind_librarian")


func test_torchbearer_every_move_runs() -> void:
	await _run_moves("torchbearer")


## The law of D1/D2: a wall is no help, a broken crack is an opening and no more, the lantern only at
## the very end, once.
func test_no_wall_stun_no_mid_fight_lantern_one_ending() -> void:
	await _arena()
	for file: String in ALL:
		var boss: RuinsMiniBoss = await _add(file, Vector2(70, 0))
		_still(boss)
		boss.add_crack(9999.0)
		await wait_physics(3)
		check(boss.is_shattered(), "%s: opened" % file)
		check(not boss.can_be_relit(), "%s: not to be lit in the middle of the fight" % file)
		await wait(Enemy.OPENING_TIME + 0.4)
		check(not boss.is_shattered(), "%s: up again after the opening" % file)
		_still(boss)
		boss.get_health().take_damage(99999)
		await wait_physics(3)
		check(boss.kneeling and boss.can_be_relit(), "%s: kneels at the end" % file)
		boss.relit(player() as Player)
		await wait_physics(4)
		check(not is_instance_valid(boss) or boss.is_dead(), "%s: and that is all" % file)
		await see_ending()
		_nobody()
		await wait_physics(3)


func test_running_into_a_wall_does_not_stun_the_captain() -> void:
	await _arena()
	var boss: GuardCaptain = await _add("guard_captain", Vector2(90, 0)) as GuardCaptain
	var room: Rect2 = (level() as VaelRuins).get_room_rect_global((level() as VaelRuins).room_index_at(boss.global_position))
	boss.global_position.x = room.end.x - 80.0
	player().global_position = Vector2(room.end.x - 52.0, boss.global_position.y)
	player().reset_physics_interpolation()
	_begin(boss, &"run")
	await _until(func() -> bool: return boss.state == Enemy.State.RECOVER, 200)
	check(not boss.is_stunned(), "he only recovers")


# --- Guard-Captain ----------------------------------------------------------------------------------

func test_a_turned_blow_opens_the_gate() -> void:
	await _arena()
	var boss: GuardCaptain = await _add("guard_captain", Vector2(60, 0)) as GuardCaptain
	_still(boss)
	await wait(0.6)
	var front: Vector2 = boss.global_position + boss.get_facing() * 20.0
	check(boss.is_shield_up() and not _hit(boss, front), "the gate stops the front")
	check(_hit(boss, boss.global_position - boss.get_facing() * 20.0), "not the back")
	boss.on_parried(player() as Player, 10.0, 0.3)
	await wait_physics(3)
	check(not boss.is_shield_up() and _hit(boss, front), "a parry swings it open")
	check(_texts().has(tr(&"CAPTAIN_OPEN")), "and it is said")
	await wait(GuardCaptain.OPENED_TIME + 0.3)
	check(boss.is_shield_up(), "for a while")


func test_captain_throws_the_gate_away_in_phase_two() -> void:
	await _arena()
	var boss: GuardCaptain = await _add("guard_captain", Vector2(80, 0)) as GuardCaptain
	boss.get_health().take_damage(int(boss.get_health().max_health * 0.5))
	check_eq(boss.phase(), 2, "phase 2")
	check(await _until(func() -> bool: return boss.shield_gone, 300), "the gate is gone")
	check_eq(boss.art_phase(), 2, "his body shows it")
	check(not boss.is_shield_up(), "no more cover")
	_begin(boss, &"call")
	await wait(1.3)
	var men: Array[Node] = tree.get_nodes_in_group(GuardCaptain.GUARDS)
	check_eq(men.size(), 2, "two of his men come")
	men[0].free()
	await wait(0.5)
	check(is_instance_valid(boss), "one of them freed: nothing breaks")


# --- Dorrin and Maeve ---------------------------------------------------------------------------------

func test_bakers_share_one_health_and_their_flour_burns_them() -> void:
	await _arena()
	var boss: BakerCouple = await _add("baker_couple", Vector2(70, 0)) as BakerCouple
	await wait_physics(4)
	check(boss.wife != null and boss.wife.is_inside_tree(), "Maeve is there too")
	_still(boss)
	_still(boss.wife)
	var health: HealthComponent = boss.get_health()
	var before: int = health.current_health
	_hit(boss.wife, player().global_position, 5)
	await wait_physics(2)
	check(health.current_health < before, "a blow on her is a blow on both")
	check(not boss.wife.is_dead(), "she never falls alone")
	before = health.current_health
	var cloud: FlourCloud = FlourCloud.at(boss, boss.global_position + Vector2(8, 0))
	await wait(0.4)
	Reactions.touch_with_fire(tree, cloud.global_position, 14.0)
	await wait(0.9)
	check(health.current_health <= before - 5, "flour and fire: they are in it (%d -> %d)" % [before, health.current_health])
	check(_texts().has(tr(&"BAKERS_FLOUR")), "and it is said")


func test_dorrin_covers_maeve_with_the_tray() -> void:
	await _arena()
	var boss: BakerCouple = await _add("baker_couple", Vector2(90, 0)) as BakerCouple
	await wait_physics(4)
	_still(boss)
	_still(boss.wife)
	for i: int in BakerCouple.COVER_AFTER:
		_hit(boss.wife, player().global_position)
		await wait(0.3)
	check(await _until(func() -> bool: return boss.is_covering(boss.wife), 60), "he comes to stand before her")
	var before: int = boss.get_health().current_health
	check(not _hit(boss.wife, player().global_position), "nothing gets to her past the tray")
	check_eq(boss.get_health().current_health, before, "no harm done")
	boss.wife.free()
	await wait(0.6)
	check(is_instance_valid(boss) and not boss.is_dead(), "freed midway: he fights on (BUG-002)")


# --- Name-Scribe ----------------------------------------------------------------------------------------

## D3: she once swung through the wall with him when they danced beside it.
func test_the_dance_never_carries_maeve_into_a_wall() -> void:
	await _arena()
	var ruins: VaelRuins = level() as VaelRuins
	var room: Rect2 = ruins.get_room_rect_global(ruins.room_index_of(&"V1-12"))
	var boss: BakerCouple = await _add("baker_couple", Vector2(70, 0)) as BakerCouple
	await wait_physics(4)
	_still(boss)
	boss.global_position = Vector2(room.position.x + 320.0, room.position.y + 78.0)
	boss.wife.global_position = boss.global_position + Vector2(0, 30)
	boss.state = Enemy.State.ATTACK
	boss.wife.join(boss)
	boss.set_physics_process(false)
	var walls: TileMapLayer = ruins.get_node("%Walls") as TileMapLayer
	var inside: int = 0
	for i: int in 80:
		boss.set("_state_time", i / 60.0)
		await tree.physics_frame
		if walls.get_cell_source_id(walls.local_to_map(walls.to_local(boss.wife.global_position + Vector2(0, -4)))) != -1:
			inside += 1
	check_eq(inside, 0, "always on the floor")


## D3: two at once was more than the first floors had taught. While his peel is up she keeps clear.
func test_maeve_does_not_strike_while_dorrin_does() -> void:
	await _arena()
	var boss: BakerCouple = await _add("baker_couple", Vector2(70, 0)) as BakerCouple
	await wait_physics(4)
	_still(boss)
	boss.state = Enemy.State.WINDUP
	check_eq(boss.wife.call("_her_turn", null), 0.0, "his turn")
	boss.state = Enemy.State.CHASE
	check_eq(boss.wife.call("_her_turn", null), 1.0, "her turn")


func test_scribe_copies_her_weapon_and_a_change_spoils_the_page() -> void:
	await _arena()
	for id: StringName in [&"kitchen_cleaver", &"smith_hammer"]:
		if not GameState.owned_weapons.has(id):
			GameState.owned_weapons.append(id)
	GameState.equip_weapon(load("res://data/items/kitchen_cleaver.tres"))
	var boss: NameScribe = await _add("name_scribe", Vector2(90, 0)) as NameScribe
	_begin(boss, &"write")
	check(await _until(func() -> bool: return boss.page != &"", 90), "he writes")
	check_eq(boss.page, &"kitchen_cleaver", "what she holds")
	_still(boss)
	var read: MarenRead = MarenRead.new()
	check(boss.moves.get_move(&"ink_knives").liking.call(read) > 0.0, "now he throws knives")
	check_eq(boss.moves.get_move(&"ink_slam").liking.call(read), 0.0, "and has no hammer")
	var gains: Array[float] = []
	for id: StringName in [&"smith_hammer", &"kitchen_cleaver"]:
		var before: float = boss.crack.value
		GameState.equip_weapon(load("res://data/items/%s.tres" % id))
		await wait_physics(3)
		check_eq(boss.page, &"", "she changes weapon: the page is wrong")
		gains.append(boss.crack.value - before)
		_still(boss)
		boss.call("_write_page")
	check(gains[0] > 20.0 and gains[1] < gains[0], "it throws him, less each time (%s)" % str(gains))
	check(_texts().has(tr(&"SCRIBE_BLOTTED")), "and it is said")


func test_scribe_writes_down_her_skill() -> void:
	await _arena()
	GameState.unlock_skill(&"coal_blast")
	GameState.skills.equip(0, &"coal_blast")
	var boss: NameScribe = await _add("name_scribe", Vector2(90, 0)) as NameScribe
	_still(boss)
	EventBus.skill_used.emit(0, 1.0)
	boss.call("_write_page")
	check_eq(boss.page_skill, int(GameState.skills.get_equipped(0).kind), "the kind of skill is on the page")


func test_hitting_the_book_ends_the_great_letter() -> void:
	await _arena()
	var boss: NameScribe = await _add("name_scribe", Vector2(70, 0)) as NameScribe
	_still(boss)
	boss.rage.phase = 2
	_begin(boss, &"read_aloud")
	check(await _until(func() -> bool: return boss.is_reading(), 120), "he reads")
	check(is_instance_valid(boss.blast), "the room is one letter")
	for i: int in boss.book.hits_needed:
		if boss.is_reading():
			boss.book.get_hurtbox().receive_hit(1, Vector2.ZERO, player())
			await wait(0.25)
	await wait_physics(4)
	check(not boss.is_reading(), "the book is down")
	await wait(0.6)
	check(not is_instance_valid(boss.blast), "and the letter goes out")
	check(not boss.is_stunned() or boss.is_shattered(), "thrown off, not stunned")


func test_scribe_copies_have_no_shadow_and_fall_with_him() -> void:
	await _arena()
	var boss: NameScribe = await _add("name_scribe", Vector2(70, 0)) as NameScribe
	_still(boss)
	boss.call("_split")
	await wait_physics(3)
	check_eq(boss.get_copies().size(), NameScribe.COPIES, "two copies")
	boss.get_copies()[0].free()
	await wait_physics(3)
	check_eq(boss.get_copies().size(), NameScribe.COPIES - 1, "one freed: still counted right")
	await finish(boss)
	await wait_physics(4)
	check_eq(tree.get_nodes_in_group(&"scribe_copies").size(), 0, "the rest go when he kneels")
	check(tree.get_nodes_in_group(&"freed_pages").size() > 0, "and the names go home")


# --- Blind Librarian --------------------------------------------------------------------------------------

func test_librarian_loses_a_silent_maren_and_hears_a_running_one() -> void:
	await _arena()
	var boss: BlindLibrarian = await _add("blind_librarian", Vector2(80, 0)) as BlindLibrarian
	_still(boss)
	player().velocity = Vector2.ZERO
	check_eq(BlindLibrarian.loudness_of(player() as Player), 0.0, "standing still is silent")
	await wait(BlindLibrarian.FORGETS_AFTER + 0.3)
	check(boss.silence > BlindLibrarian.FORGETS_AFTER, "she has lost her")
	check_eq(boss.moves.get_move(&"stave_round").liking.call(MarenRead.new()), 0.0, "and does not strike at what she cannot hear")
	player().set("time_since_dodge", 0.0)
	await wait_physics(2)
	check(boss.silence < 0.2, "a dodge is loud")


func test_bells_draw_her_less_each_time() -> void:
	await _arena()
	var boss: BlindLibrarian = await _add("blind_librarian", Vector2(80, 0)) as BlindLibrarian
	_still(boss)
	await wait_physics(4)
	var bells: Array[LibraryBell] = boss.get_bells()
	check_eq(bells.size(), 5, "five bells")
	var opened: Array[float] = []
	for i: int in 2:
		_still(boss)
		bells[i].ring()
		check(await _until(func() -> bool: return boss.is_open(), 200), "she runs to the bell and listens (%d)" % i)
		opened.append(float(boss.get("_open_left")))
		await wait(2.2)
	check(opened[1] < opened[0], "less long the second time (%s)" % str(opened))
	_still(boss)
	bells[2].ring()
	await wait_physics(4)
	check(boss.get_move() != &"to_bell", "the third time she knows")
	check(_texts().has(tr(&"LIBRARIAN_WARY")), "and says so")
	bells[3].free()
	await wait_physics(3)
	check_eq(boss.get_bells().size(), 4, "a freed bell is no trouble (BUG-002)")


# --- Torchbearer -------------------------------------------------------------------------------------------

func test_torchbearer_burns_the_floor_and_hands_over_the_torch() -> void:
	await _arena()
	var boss: Torchbearer = await _add("torchbearer", Vector2(70, 0)) as Torchbearer
	_still(boss)
	_begin(boss, &"down")
	check(await _until(func() -> bool: return tree.get_nodes_in_group(&"rite_fires").size() >= 4, 120), "a line of fire")
	boss.rage.phase = 3
	_begin(boss, &"procession")
	check(await _until(func() -> bool: return tree.get_nodes_in_group(&"danger_spots").size() >= 3, 200), "rows of flame are announced")
	await finish(boss)
	await wait_physics(4)
	check_eq(tree.get_nodes_in_group(&"rite_fires").size(), 0, "his fires go out")
	check(tree.get_nodes_in_group(&"given_torch").size() == 1, "he gives her the torch")
