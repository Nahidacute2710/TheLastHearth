extends "res://tests/test_case.gd"
## C6.2 (Lô C6 Tàn Tích): Hollow Townsfolk (a calm procession until it is cut), Shield Guard (front
## covered, slow turn), Drifting Lantern (warned burning pools), Lesser Scribe (letters that burst),
## Watching Statue (stone while Maren looks at it).

const DIR: String = "res://scenes/enemies/ruins/"
const NAMES: Array[String] = ["hollow_townsfolk", "shield_guard", "drift_lantern", "lesser_scribe", "watching_statue", "hollow_keeper", "hollow_watchman", "living_pages"]


func _ready_room() -> void:
	await start_main()
	router().call("go_to", &"test_room", &"default")
	await wait(0.6)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	await wait_physics(2)


func _spawn(file: String, offset: Vector2) -> Enemy:
	var enemy: Enemy = (load(DIR + file + ".tscn") as PackedScene).instantiate() as Enemy
	level().call("add_enemy", enemy, player().global_position + offset)
	return enemy


func _aim(at: Vector2) -> void:
	player().set("_pointer", player().get_canvas_transform() * at)


func _hit(enemy: Enemy, from: Vector2, damage: int = 1, effects: HitEffects = null) -> bool:
	var source: Node2D = Node2D.new()
	level().add_child(source)
	source.global_position = from
	var landed: bool = enemy.get_hurtbox().receive_hit(damage, from.direction_to(enemy.global_position) * 100.0, source, effects)
	source.queue_free()
	return landed


func _wait_state(enemy: Enemy, wanted: int, frames: int) -> bool:
	for i: int in frames:
		await tree.physics_frame
		if not is_instance_valid(enemy):
			return false
		if int(enemy.state) == wanted:
			return true
	return false


func _wait_move(enemy: Enemy, id: StringName, frames: int) -> bool:
	for i: int in frames:
		if enemy.moves.current != null and enemy.moves.current.id == id:
			return true
		await tree.physics_frame
	return false


## The test picks the move.
func _begin(enemy: Enemy, id: StringName) -> void:
	enemy.moves.cancel()
	enemy.set("state", Enemy.State.CHASE)
	enemy.set("_hold_left", 0.0)
	enemy.set_target(player())
	enemy.moves.start(enemy.moves.get_move(id))


func _health() -> int:
	return int((player().call("get_health") as Node).get("current_health"))


func test_eight_enemies_have_their_own_look_name_data_and_four_moves() -> void:
	var seen: Dictionary = {}
	for file: String in NAMES:
		var enemy: Enemy = (load(DIR + file + ".tscn") as PackedScene).instantiate() as Enemy
		check_eq(enemy.data.id, StringName(file), file + " id")
		check(tr(enemy.data.name_key) != String(enemy.data.name_key), file + " has a name")
		var texture: Texture2D = (enemy.get_node(^"%Sprite") as Sprite2D).texture
		check(not seen.has(texture.resource_path), file + " own sprite")
		seen[texture.resource_path] = true
		check(enemy.get_script().get_script_method_list().any(func(m: Dictionary) -> bool: return m["name"] == "_make_moves"), file + " chooses among moves")
		enemy.free()
	await _ready_room()
	player().call("set_god_mode", true)
	for file: String in NAMES:
		var enemy: Enemy = _spawn(file, Vector2(70, 0))
		await wait_physics(4)
		check(enemy.moves != null and enemy.moves.moves.size() >= 4, file + " has at least four moves")
		for move: EnemyMove in enemy.moves.moves:
			enemy.call("_cancel_attack")
			_begin(enemy, move.id)
			await wait(move.windup + minf(move.active, 1.0) + 0.2)
			if not is_instance_valid(enemy):
				break
			enemy.call("_cancel_attack")
			await wait_physics(2)
			check(enemy.moves.telegraph.move == null or not enemy.moves.telegraph.visible, "%s: %s leaves no warning behind" % [file, move.id])
		if is_instance_valid(enemy):
			enemy.free()
		for node: Node in tree.get_nodes_in_group(&"enemies"):
			node.remove_from_group(&"enemies")
			node.queue_free()
		await wait_physics(2)


func test_procession_marches_calmly_until_maren_cuts_it() -> void:
	await _ready_room()
	var line: Node2D = (load(DIR + "hollow_procession.tscn") as PackedScene).instantiate() as Node2D
	level().call("add_enemy", line, player().global_position + Vector2(0, -52))
	await wait_physics(4)
	var walkers: Array[Node] = tree.get_nodes_in_group(&"enemies")
	check_eq(walkers.size(), 4, "a line of four")
	var before: Vector2 = (walkers[0] as Node2D).global_position
	await wait_physics(40)
	check((walkers[0] as Node2D).global_position.distance_to(before) > 3.0, "it marches")
	for walker: Node in walkers:
		check((walker as HollowTownsfolk).is_calm(), "and pays her no heed")
	var gap: float = (walkers[0] as Node2D).global_position.distance_to((walkers[1] as Node2D).global_position)
	check(gap >= HollowProcession.SPACING - 2.0, "still in line, a body apart (%.1f)" % gap)
	for i: int in walkers.size() - 1:
		var a: Rect2 = FigureBounds.of(walkers[i] as Node2D)
		var b: Rect2 = FigureBounds.of(walkers[i + 1] as Node2D)
		var shared: Rect2 = a.intersection(b)
		check(shared.get_area() < a.get_area() * 0.15, "walkers %d and %d are not drawn over each other" % [i, i + 1])
	player().global_position = (walkers[1] as Node2D).global_position + Vector2(0, 20)
	player().reset_physics_interpolation()
	await wait_physics(6)
	for walker: Node in walkers:
		check(not (walker as HollowTownsfolk).is_calm(), "cutting the line wakes all of it")


## BUG-002 rule: a member freed in the middle must not break the others.
func test_procession_survives_a_member_freed_midway() -> void:
	await _ready_room()
	var line: Node2D = (load(DIR + "hollow_procession.tscn") as PackedScene).instantiate() as Node2D
	level().call("add_enemy", line, player().global_position + Vector2(0, -52))
	await wait_physics(4)
	var walkers: Array[Node] = tree.get_nodes_in_group(&"enemies")
	walkers[1].queue_free()
	await wait_physics(2)
	_hit(walkers[0] as Enemy, player().global_position)
	await wait_physics(2)
	check(not (walkers[2] as HollowTownsfolk).is_calm() and not (walkers[3] as HollowTownsfolk).is_calm(), "hurting one wakes the rest")


func test_shield_stops_the_front_not_the_back() -> void:
	await _ready_room()
	var guard: ShieldGuard = _spawn("shield_guard", Vector2(60, 0)) as ShieldGuard
	check(await _wait_state(guard, Enemy.State.CHASE, 30), "sees her")
	await wait_physics(70)
	var full: int = guard.get_health().current_health
	var front: Vector2 = guard.global_position + guard.get_facing() * 16.0
	check(not _hit(guard, front), "the shield takes a hit from the front")
	check_eq(guard.get_health().current_health, full, "no damage")
	check(_hit(guard, guard.global_position - guard.get_facing() * 16.0), "from behind it lands")
	check(guard.get_health().current_health < full, "and hurts")
	await wait_physics(30)
	var crack: HitEffects = HitEffects.new()
	crack.armor_break = 2.0
	check(_hit(guard, guard.global_position + guard.get_facing() * 16.0, 1, crack), "an armor break goes through")
	check(not guard.is_shield_up(), "and the shield is down")
	check(_hit(guard, guard.global_position + guard.get_facing() * 16.0), "so the front is open")
	await wait(2.2)
	if is_instance_valid(guard) and guard.state == Enemy.State.CHASE:
		check(guard.is_shield_up(), "for a while only")


func test_guard_thrusts_twice_along_a_red_lane() -> void:
	await _ready_room()
	var guard: ShieldGuard = _spawn("shield_guard", Vector2(28, 0)) as ShieldGuard
	var health: int = _health()
	await _wait_state(guard, Enemy.State.CHASE, 60)
	_begin(guard, &"thrust")
	await wait_physics(2)
	check(guard.moves.telegraph.move != null, "the lane shows where it lands")
	check(await _wait_move(guard, &"thrust_again", 120), "a second thrust follows")
	check(await _wait_state(guard, Enemy.State.RECOVER, 120), "then he recovers")
	check(not guard.is_shield_up(), "shield down while recovering")
	check(_health() < health, "standing in the lane hurts")


func test_a_turned_blow_opens_the_shield() -> void:
	await _ready_room()
	var guard: ShieldGuard = _spawn("shield_guard", Vector2(40, 0)) as ShieldGuard
	await _wait_state(guard, Enemy.State.CHASE, 60)
	guard.moves.rest(60.0)
	check(guard.is_shield_up(), "shield up")
	guard.on_parried(player() as Player, 10.0, 0.4)
	await wait(1.4)
	check(not guard.is_shield_up(), "a parry leaves it open well after the stagger")
	check(_hit(guard, guard.global_position + guard.get_facing() * 16.0), "the front can be struck")
	await wait(2.0)
	if is_instance_valid(guard) and guard.state == Enemy.State.CHASE:
		check(guard.is_shield_up(), "then it closes")


func test_lantern_warns_then_burns_the_floor() -> void:
	await _ready_room()
	var lantern: DriftLantern = _spawn("drift_lantern", Vector2(64, 0)) as DriftLantern
	await _wait_state(lantern, Enemy.State.CHASE, 60)
	_begin(lantern, &"oil")
	await wait_physics(2)
	var marker: GroundMarker = lantern.get_node(^"%Marker") as GroundMarker
	check(marker.global_position.distance_to(player().global_position) < 2.0, "the circle is under Maren")
	check_eq(tree.get_nodes_in_group(&"rite_fires").size(), 0, "no fire before the drop lands")
	var health: int = _health()
	check(await _wait_state(lantern, Enemy.State.RECOVER, 120), "the drop falls")
	await wait_physics(4)
	check_eq(tree.get_nodes_in_group(&"rite_fires").size(), 1, "a pool burns")
	await wait(0.6)  # the floor needs 0.4 s to catch
	check(_health() < health, "standing in it hurts")
	lantern.queue_free()
	await wait(3.0)
	check_eq(tree.get_nodes_in_group(&"rite_fires").size(), 0, "burnt out after 3 s")


func test_a_lit_street_lamp_calls_the_lantern_home() -> void:
	await _ready_room()
	var lamp: StreetLamp = (load("res://scenes/dungeon/street_lamp.tscn") as PackedScene).instantiate() as StreetLamp
	level().add_child(lamp)
	lamp.global_position = player().global_position + Vector2(90, 30)
	var lantern: DriftLantern = _spawn("drift_lantern", Vector2(64, 0)) as DriftLantern
	await _wait_state(lantern, Enemy.State.CHASE, 60)
	check(not lantern.is_soothed(), "a dark post means nothing to it")
	lamp.light(true)
	check(lantern.is_soothed(), "a burning one does")
	await wait(3.0)
	check(not is_instance_valid(lantern), "it went to hang there")
	check_eq(lamp.hanging, 1, "one lantern on the arm")


func test_killing_the_lantern_stops_the_drop() -> void:
	await _ready_room()
	var lantern: DriftLantern = _spawn("drift_lantern", Vector2(64, 0)) as DriftLantern
	await _wait_state(lantern, Enemy.State.CHASE, 60)
	_begin(lantern, &"oil")
	check(await _wait_state(lantern, Enemy.State.WINDUP, 60), "shakes")
	_hit(lantern, player().global_position, 99)
	await wait(1.2)
	check_eq(tree.get_nodes_in_group(&"rite_fires").size(), 0, "no pool")


func test_scribe_writes_under_maren_and_can_be_outrun() -> void:
	await _ready_room()
	var scribe: LesserScribe = _spawn("lesser_scribe", Vector2(90, 0)) as LesserScribe
	var health: int = _health()
	await _wait_state(scribe, Enemy.State.CHASE, 60)
	_begin(scribe, &"letter")
	for i: int in 90:
		await tree.physics_frame
		if tree.get_nodes_in_group(&"ash_glyphs").size() > 0:
			break
	var glyph: AshGlyph = tree.get_first_node_in_group(&"ash_glyphs") as AshGlyph
	check(glyph != null, "a letter is written")
	check(glyph.global_position.distance_to(player().global_position) < 4.0, "under Maren")
	await wait(0.8)
	check(is_instance_valid(glyph) and not glyph.has_burst, "it brightens for a second")
	player().global_position += Vector2(0, glyph.radius + 14.0)
	await wait(0.5)
	check_eq(_health(), health, "stepping out of the circle is enough")
	scribe.queue_free()


func test_scribes_do_not_stack_their_letters() -> void:
	await _ready_room()
	for offset: Vector2 in [Vector2(90, 0), Vector2(-90, 0)]:
		_spawn("lesser_scribe", offset).moves.queue(&"letter")
	for i: int in 120:
		await tree.physics_frame
		if tree.get_nodes_in_group(&"ash_glyphs").size() >= 2:
			break
	var letters: Array[Node] = tree.get_nodes_in_group(&"ash_glyphs")
	check_eq(letters.size(), 2, "two letters")
	if letters.size() == 2:
		check((letters[0] as Node2D).global_position.distance_to((letters[1] as Node2D).global_position) >= 24.0, "side by side, so there is a way out")


func test_letters_real_and_false() -> void:
	await _ready_room()
	_state().call("set_warmth", 50)
	var health: int = _health()
	var fake: AshGlyph = AshGlyph.new()
	fake.is_real = false
	fake.delay = 0.1
	fake.player = player()
	level().add_child(fake)
	fake.global_position = player().global_position
	await wait(0.6)
	check_eq(_health(), health, "a false letter does nothing")
	var real: AshGlyph = AshGlyph.new()
	real.delay = 0.1
	real.warmth_loss = 10
	real.player = player()
	level().add_child(real)
	real.global_position = player().global_position
	await wait(0.4)
	check(_health() < health, "a real one hurts")
	check(int((_state().get("skills") as Object).get("warmth")) <= 42, "and erases Warmth")


func _state() -> Node:
	return tree.root.get_node("GameState")


func test_statue_moves_only_when_not_looked_at() -> void:
	await _ready_room()
	var statue: WatchingStatue = _spawn("watching_statue", Vector2(90, 0)) as WatchingStatue
	_aim(statue.global_position)
	await wait_physics(3)
	statue.moves.rest(1.2)  # it may already have begun a blow before she looked
	statue.call("_cancel_attack")
	statue.set("state", Enemy.State.CHASE)
	await wait_physics(30)
	var before: Vector2 = statue.global_position
	await wait_physics(30)
	check(statue.global_position.distance_to(before) < 1.0, "stone while Maren aims at it")
	check(statue.is_stone(), "stone")
	check(not _hit(statue, player().global_position), "and nothing hurts it")
	check(_state().call("has_flag", &"hint_watching_statue"), "Maren says how it works, once")
	_aim(player().global_position + Vector2(-80, 0))
	await wait_physics(20)
	check(statue.global_position.distance_to(before) > 8.0, "slides when she looks away")
	check(_hit(statue, player().global_position), "and can be hurt")
	check(await _wait_state(statue, Enemy.State.WINDUP, 200), "raises its arms next to her")
	_aim(statue.global_position)
	await wait_physics(20)
	check(not statue.is_stone(), "too late to turn back to stone")
	check(_hit(statue, player().global_position), "that is the moment to strike")


func test_statue_cracks_under_an_armor_break() -> void:
	await _ready_room()
	var statue: WatchingStatue = _spawn("watching_statue", Vector2(60, 0)) as WatchingStatue
	_aim(statue.global_position)
	await wait_physics(30)
	var crack: HitEffects = HitEffects.new()
	crack.armor_break = 1.0
	check(_hit(statue, player().global_position, 2, crack), "Armor Piercer cracks the stone")


func test_debug_digits_call_every_ruins_enemy() -> void:
	await _ready_room()
	for code: int in [KEY_4, KEY_5, KEY_6, KEY_7, KEY_8]:
		var key: InputEventKey = InputEventKey.new()
		key.physical_keycode = code as Key
		key.alt_pressed = true
		key.pressed = true
		main.get_viewport().push_input(key)
	await wait_physics(4)
	check_eq(tree.get_nodes_in_group(&"enemies").size(), 8, "four townsfolk and one of each other")


# --- D3 --------------------------------------------------------------------------------------------

## STORY_AUDIT_D1 §3: one of the procession remembers, and the rest of them turn to look.
func test_one_relit_and_the_whole_line_looks_back() -> void:
	await _ready_room()
	player().call("set_god_mode", true)
	var line: Node2D = (load(DIR + "hollow_procession.tscn") as PackedScene).instantiate() as Node2D
	level().call("add_enemy", line, player().global_position + Vector2(0, -52))
	await wait_physics(4)
	var walkers: Array[Node] = tree.get_nodes_in_group(&"enemies")
	(walkers[1] as Enemy).add_crack(999.0)
	await wait_physics(2)
	(walkers[1] as Enemy).relit(player() as Player)
	await wait_physics(4)
	for i: int in [0, 2, 3]:
		var walker: HollowTownsfolk = walkers[i] as HollowTownsfolk
		check(walker.is_looking_back(), "walker %d looks back" % i)
	var before: Vector2 = (walkers[3] as Node2D).global_position
	await wait(1.5)
	check((walkers[3] as Node2D).global_position.distance_to(before) < 2.0, "and stands still")
	walkers[0].queue_free()
	await wait(3.0)
	check(not (walkers[2] as HollowTownsfolk).is_looking_back(), "then the ash closes over it again")


func test_the_watchmans_bell_calls_and_can_be_cut() -> void:
	await _ready_room()
	player().call("set_god_mode", true)
	var man: HollowWatchman = _spawn("hollow_watchman", Vector2(100, 0)) as HollowWatchman
	await _wait_state(man, Enemy.State.CHASE, 60)
	_begin(man, &"bell")
	await wait(0.5)
	check(man.is_ringing(), "he rings")
	check(_hit(man, player().global_position), "a blow lands")
	await wait_physics(4)
	check(not man.is_ringing() and man.is_stunned(), "the bell is cut and he stands there")
	check_eq(tree.get_nodes_in_group(&"enemies").size(), 1, "nobody came")
	await wait(1.2)
	_begin(man, &"bell")
	await wait(2.0)
	check_eq(tree.get_nodes_in_group(&"enemies").size(), 1 + HollowWatchman.CALLED, "left alone, he calls the neighbours")
	for node: Node in tree.get_nodes_in_group(&"enemies"):
		if node != man:
			check((node as Enemy).data.loot.is_empty(), "who carry nothing (no farming)")


func test_pages_burn_together_and_are_nobody() -> void:
	await _ready_room()
	player().call("set_god_mode", true)
	var first: LivingPages = _spawn("living_pages", Vector2(80, 0)) as LivingPages
	var second: LivingPages = _spawn("living_pages", Vector2(110, 10)) as LivingPages
	await wait_physics(4)
	check(not first.can_be_relit(), "paper has no one to wake")
	first.moves.rest(60.0)
	second.moves.rest(60.0)
	first.burn.ignite(4.0)
	second.global_position = first.global_position + Vector2(30, 0)
	await wait(0.8)
	check(second.burn.is_burning(), "one sets the other alight")


func test_townsman_holds_on_until_she_tears_loose() -> void:
	await _ready_room()
	var man: HollowTownsfolk = _spawn("hollow_townsfolk", Vector2(18, 0)) as HollowTownsfolk
	await _wait_state(man, Enemy.State.CHASE, 90)
	_begin(man, &"hold")
	await wait(0.85)
	check(man.holding, "he has her sleeve")
	player().set("time_since_dodge", 0.0)
	await wait_physics(3)
	check(not man.holding and man.is_stunned(), "a dodge tears it loose and he stumbles")
