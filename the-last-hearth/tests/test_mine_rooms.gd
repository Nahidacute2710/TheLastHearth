extends "res://tests/test_case.gd"
## D1 part F: Mine rooms of one screen (RoomCamera, RoomLock, Minimap), pits and the room traps.

const MINER: PackedScene = preload("res://scenes/enemies/hollow_miner.tscn")
const BAT: PackedScene = preload("res://scenes/enemies/ash_bat.tscn")


func _enter(number: int) -> AbandonedMine:
	if main == null:
		await start_main()
	MineTravel.next_floor = number
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	return level() as AbandonedMine


func _put(at: Vector2) -> void:
	player().global_position = at
	player().velocity = Vector2.ZERO
	player().reset_physics_interpolation()
	await wait_physics(3)


func _room(mine: AbandonedMine, id: StringName) -> Rect2:
	return mine.get_room_rect_global(mine.room_index_of(id))


func _doors() -> Array[Node]:
	return tree.get_nodes_in_group(&"door_shutters").filter(func(door: Node) -> bool: return not (door as DoorShutter).is_open())


func _clear() -> void:
	for node: Node in tree.get_nodes_in_group(&"enemies"):
		node.remove_from_group(&"enemies")
		node.queue_free()
	await wait_physics(2)


func _camera_centre() -> Vector2:
	return player().get_viewport().get_camera_2d().get_screen_center_position()


## A lone, unmoving miner beside a trap, far from Maren.
func _dummy(at: Vector2, scene: PackedScene = MINER) -> Enemy:
	var enemy: Enemy = scene.instantiate() as Enemy
	(level() as Level).add_enemy(enemy, at)
	enemy.set_physics_process(false)
	await wait_physics(2)
	return enemy


# --- rooms ------------------------------------------------------------------------------------------

func test_every_room_is_one_screen_and_has_an_intent() -> void:
	var text: String = FileAccess.get_file_as_string("res://docs/redesign/MINE_ROOMS.md")
	for data: FloorData in AbandonedMine.FLOORS:
		check_eq(data.cell_size, Vector2i(40, 22), "floor %d grid = one screen" % data.number)
		for room: RoomData in data.rooms:
			var scene: MineRoom = room.scene.instantiate() as MineRoom
			check_eq(scene.size_tiles, Vector2i(56, 32) if room.is_boss else Vector2i(40, 22), "%s size" % room.id)
			scene.free()
			check(text.contains("| %s |" % room.id), "%s has its intent written down" % room.id)
			var doors: int = data.links.filter(func(link: FloorLink) -> bool: return link.joins(room.id)).size()
			check(doors >= 1 and doors <= 4, "%s has 1 to 4 doors" % room.id)


func test_the_camera_stays_on_the_room_and_slides_to_the_next() -> void:
	var mine: AbandonedMine = await _enter(1)
	await _clear()
	await wait(0.2)
	var first: Rect2 = _room(mine, &"1-01")
	check(_camera_centre().distance_to(first.get_center()) < 6.0, "the view is the entrance room")
	await _put(first.get_center() + Vector2(120, 20))
	check(_camera_centre().distance_to(first.get_center()) < 6.0, "it does not follow her inside the room")
	var second: Rect2 = _room(mine, &"1-02")
	var door: Vector2 = mine.to_global(mine.doorway_of(mine.floor_data.link_between(&"1-01", &"1-02"))[0])
	await _put(door + Vector2(12, 0))
	check(mine.room_view.is_sliding(), "through the door the view slides")
	await wait(0.4)
	check(_camera_centre().distance_to(second.get_center()) < 6.0, "and rests on the next room")


func test_doors_shut_on_a_fight_and_open_after_it() -> void:
	var mine: AbandonedMine = await _enter(1)
	(player() as Player).set_god_mode(true)
	var rect: Rect2 = _room(mine, &"1-02")
	var door: Vector2 = mine.to_global(mine.doorway_of(mine.floor_data.link_between(&"1-01", &"1-02"))[0])
	await _put(door + Vector2(20, 0))
	check(not mine.room_lock.is_locked(), "not on top of her in the doorway")
	await _put(door + Vector2(90, 0))
	check(mine.room_lock.is_locked(), "inside: shut")
	check_eq(_doors().size(), mine.open_doorways(mine.room_index_of(&"1-02")).size(), "a grate in every open doorway")
	for enemy: Enemy in mine.room_lock.foes_in(mine.room_index_of(&"1-02")):
		check(enemy.state != Enemy.State.IDLE, "%s knows she is here" % enemy.name)
	# One of them is freed without dying (a scripted removal) while the doors are shut.
	var foes: Array[Enemy] = mine.room_lock.foes_in(mine.room_index_of(&"1-02"))
	foes[0].free()
	await wait_physics(3)
	check(mine.room_lock.is_locked(), "still somebody left")
	for enemy: Enemy in mine.room_lock.foes_in(mine.room_index_of(&"1-02")):
		enemy.get_health().take_damage(99)
	await wait(0.8)
	check(not mine.room_lock.is_locked() and _doors().is_empty(), "won: open")
	await _put(rect.get_center() + Vector2(0, 60))
	await _put(_room(mine, &"1-01").get_center())
	await _put(rect.get_center() + Vector2(0, 60))
	check(not mine.room_lock.is_locked(), "cleared today: walked through freely")


func test_a_stuck_fight_opens_the_doors_by_itself() -> void:
	var mine: AbandonedMine = await _enter(1)
	(player() as Player).set_god_mode(true)
	await _put(_room(mine, &"1-02").get_center() + Vector2(0, 60))
	check(mine.room_lock.is_locked(), "shut")
	for enemy: Enemy in mine.room_lock.foes_in(mine.room_index_of(&"1-02")):
		enemy.set_physics_process(false)
	mine.room_lock.set(&"_quiet", RoomLock.GIVE_UP_TIME - 0.2)
	await wait(0.6)
	check(_doors().is_empty(), "nobody hurt anybody for long: the grates give way")


func test_the_small_map_remembers_rooms_and_shows_the_doors_not_taken() -> void:
	var mine: AbandonedMine = await _enter(1)
	await _clear()
	var map: Minimap = main.find_child("Minimap", true, false) as Minimap
	check(map != null and map.visible, "shown in the Mine")
	check_eq(map.current, mine.room_index_of(&"1-01"), "on her room")
	check(map.is_known(mine.room_index_of(&"1-02")) and not map.is_seen(mine.room_index_of(&"1-02")), "the next room is a question mark")
	check(not map.is_known(mine.room_index_of(&"1-10")), "far rooms are not on it")
	check(not map.is_known(mine.room_index_of(&"1-S")), "nor the secret one")
	await _put(_room(mine, &"1-02").get_center() + Vector2(0, 60))
	check(map.is_seen(mine.room_index_of(&"1-02")), "walked in: seen")
	var screen: Vector2 = map.get_viewport_rect().size
	check(Rect2(Vector2.ZERO, screen).encloses(map.get_global_rect()), "inside the screen")
	router().call("go_to", &"tavern", &"default")
	await wait(0.8)
	check(not map.visible, "gone in the tavern")
	mine = await _enter(1)
	check(map.is_seen(mine.room_index_of(&"1-02")), "remembered on the next visit")


func test_ilse_marks_the_secret_room() -> void:
	var mine: AbandonedMine = await _enter(1)
	var map: Minimap = main.find_child("Minimap", true, false) as Minimap
	check_eq(mine.revealed_room(), -1, "not before she is home")
	var state: Node = tree.root.get_node("GameState")
	(state.get("world") as WorldFlags).set_flag(&"worker_ilse")
	check_eq(mine.revealed_room(), mine.room_index_of(&"1-S"), "after: the hidden room")
	check(map.is_known(mine.revealed_room()), "drawn on the small map")


func test_painted_rooms_replace_the_tiles_and_give_them_back() -> void:
	var mine: AbandonedMine = await _enter(2)
	var walls: CanvasItem = mine.get_node("%Walls") as CanvasItem
	check(mine.room_art.visible and not walls.visible, "Mới: the painted room")
	for data: FloorData in AbandonedMine.FLOORS:
		for room: RoomData in data.rooms:
			check(MineRoomArt.has_picture(room.id), "%s is painted" % room.id)
	check(mine.find_children("Solid_*", "Sprite2D", true, false).size() > 5, "solid things stand among the bodies")
	ArtStyle.set_use_new(false)
	check(walls.visible and not mine.room_art.visible, "Tạm: the tiles")
	ArtStyle.set_use_new(true)
	check(not walls.visible, "and back")
	# Hidden tiles still stop her.
	await _put(_room(mine, &"2-01").position + Vector2(60, 100))
	Input.action_press(&"movement_left")
	await wait(0.6)
	Input.action_release(&"movement_left")
	check(player().global_position.x > _room(mine, &"2-01").position.x + 30.0, "the rock is solid")


# --- pits and traps --------------------------------------------------------------------------------

func test_pits_stop_walkers_but_not_bats_or_stones() -> void:
	await start_main()
	var miner: Enemy = MINER.instantiate() as Enemy
	var bat: Enemy = BAT.instantiate() as Enemy
	level().add_child(miner)
	level().add_child(bat)
	check(miner.collision_mask & RoomPit.LAYER != 0 and not miner.flies(), "a miner stops at the edge")
	check(bat.collision_mask & RoomPit.LAYER == 0 and bat.flies(), "a bat flies over")
	check(player().collision_mask & RoomPit.LAYER != 0, "Maren stops too")
	var pit: RoomPit = RoomPit.new()
	level().add_child(pit)
	check_eq(pit.collision_layer, RoomPit.LAYER, "stones and glances (layer World) pass over it")
	miner.free()
	bat.free()


func _trap_floor() -> AbandonedMine:
	var mine: AbandonedMine = await _enter(1)
	await _clear()
	(player() as Player).set_god_mode(true)
	await _put(_room(mine, &"1-10").position + Vector2(100, 300))
	await _clear()
	return mine


func _add_trap(trap: Node2D, at: Vector2) -> void:
	level().get_node("%Entities").add_child(trap)
	trap.global_position = at
	await wait_physics(2)


func test_a_roof_prop_comes_down_after_two_blows_and_warns_first() -> void:
	var mine: AbandonedMine = await _trap_floor()
	var at: Vector2 = _room(mine, &"1-10").position + Vector2(400, 230)
	var prop: RoofProp = RoofProp.new()
	await _add_trap(prop, at)
	var enemy: Enemy = await _dummy(at + Vector2(24, 0))
	var before: int = enemy.get_health().current_health
	var hurtbox: HurtboxComponent = prop.get_node("Hurtbox") as HurtboxComponent
	hurtbox.receive_hit(1, Vector2.RIGHT, player())
	check_eq(prop.hits_left, 1, "one blow: it leans")
	hurtbox.receive_hit(1, Vector2.RIGHT, player())
	await wait_physics(3)
	check(not prop.fallen and enemy.get_health().current_health == before, "a warning first")
	check(not tree.get_nodes_in_group(&"danger_spots").is_empty(), "with a ring on the floor")
	await wait(RoofProp.WARNING + 0.1)
	check(prop.fallen, "down")
	check(enemy.get_health().current_health < before or enemy.is_shattered(), "on the miner")
	check(enemy.crack.value > 0.0 or enemy.is_shattered(), "who cracks")


func test_a_cart_runs_its_rail_through_the_enemies() -> void:
	var mine: AbandonedMine = await _trap_floor()
	var at: Vector2 = _room(mine, &"1-10").position + Vector2(240, 230)
	var cart: PushCart = PushCart.new()
	cart.run = 200.0
	cart.position = mine.get_node("%Entities").to_local(at)
	mine.get_node("%Entities").add_child(cart)
	var enemy: Enemy = await _dummy(at + Vector2(110, 0))
	var gone: Enemy = await _dummy(at + Vector2(160, 0))
	var before: int = enemy.get_health().current_health
	(cart.get_node("Hurtbox") as HurtboxComponent).receive_hit(1, Vector2.RIGHT * 50.0, null)
	check(cart.is_rolling(), "rolls")
	gone.free()
	await wait(1.2)
	check(not cart.is_rolling() and absf(cart.global_position.x - at.x - 200.0) < 2.0, "to the end of the rail")
	check(enemy.get_health().current_health < before or enemy.is_shattered(), "and through the miner")
	(cart.get_node("Hurtbox") as HurtboxComponent).receive_hit(1, Vector2.RIGHT * 50.0, null)
	check(cart.rolling < 0.0, "from the far end it can only come back")


func test_water_slows_puts_out_fire_and_steams() -> void:
	var mine: AbandonedMine = await _trap_floor()
	var at: Vector2 = _room(mine, &"1-10").position + Vector2(400, 230)
	var pool: ShallowPool = ShallowPool.new()
	await _add_trap(pool, at)
	var enemy: Enemy = await _dummy(at + Vector2(10, 0))
	enemy.burn.ignite(3.0)
	await wait_physics(3)
	check(not enemy.burn.is_burning(), "the fire is out")
	check(enemy.crack.value > 0.0 or enemy.is_shattered(), "steam cracks it")
	await _put(at)
	Input.action_press(&"movement_right")
	await wait(0.25)
	var slow: float = player().velocity.length()
	Input.action_release(&"movement_right")
	check(slow > 10.0 and slow < (player() as Player).data.max_speed * 0.8, "wading is slow (%.0f)" % slow)


func test_gas_hisses_then_blows_and_fire_sets_it_off_at_once() -> void:
	var mine: AbandonedMine = await _trap_floor()
	var at: Vector2 = _room(mine, &"1-10").position + Vector2(400, 230)
	var gas: GasVein = GasVein.new()
	await _add_trap(gas, at)
	var enemy: Enemy = await _dummy(at + Vector2(20, 0))
	var before: int = enemy.get_health().current_health
	(gas.get_node("Hurtbox") as HurtboxComponent).receive_hit(1, Vector2.RIGHT, player())
	check(gas.is_hissing() and gas.is_in_group(&"danger_spots"), "it hisses first")
	await wait(GasVein.HISS + 0.15)
	check(not gas.is_full() and not gas.is_hissing(), "then it is empty")
	check(enemy.get_health().current_health < before or enemy.is_shattered(), "the blast hurts")
	var other: GasVein = GasVein.new()
	await _add_trap(other, at + Vector2(0, 40))
	Reactions.touch_with_fire(tree, other.global_position, 10.0)
	await wait(0.2)
	check(not other.is_full(), "fire does not wait")


func test_a_steam_pipe_shoves_its_lane() -> void:
	var mine: AbandonedMine = await _trap_floor()
	var at: Vector2 = _room(mine, &"1-10").position + Vector2(400, 180)
	var pipe: SteamPipe = SteamPipe.new()
	await _add_trap(pipe, at)
	var enemy: Enemy = await _dummy(at + Vector2(0, 40))
	var from: float = enemy.global_position.y
	(pipe.get_node("Hurtbox") as HurtboxComponent).receive_hit(1, Vector2.RIGHT, player())
	await wait(SteamPipe.WARNING + 0.5)
	check(pipe.is_blowing(), "blowing")
	check(enemy.global_position.y > from + 15.0, "pushed along")
	check(enemy.crack.value > 0.0 or enemy.is_shattered(), "and cracked")
	await wait(SteamPipe.JET)
	check(not pipe.is_blowing() and not pipe.is_ready(), "then it must build up pressure")


func test_a_charging_beetle_sets_traps_off() -> void:
	var mine: AbandonedMine = await _trap_floor()
	var prop: RoofProp = RoofProp.new()
	await _add_trap(prop, _room(mine, &"1-10").position + Vector2(400, 230))
	prop.ram(Vector2.RIGHT)
	check_eq(prop.hits_left, 0, "one ram breaks it")
	await wait(RoofProp.WARNING + 0.1)
	check(prop.fallen, "and down it comes")


## D4: the powder store killed the same bot nine times: door to door runs a way no keg reaches, and
## one keg never sets off another.
func test_the_powder_store_has_a_safe_way_through() -> void:
	var mine: AbandonedMine = await _enter(2)
	await _clear()
	var index: int = mine.room_index_of(&"2-09")
	var rect: Rect2 = _room(mine, &"2-09")
	var kegs: Array[Node2D] = []
	for node: Node in tree.get_nodes_in_group(PowderKeg.GROUP):
		if rect.has_point((node as Node2D).global_position):
			kegs.append(node as Node2D)
	check_eq(kegs.size(), 3, "still a powder store")
	for a: Node2D in kegs:
		for b: Node2D in kegs:
			if a != b:
				check(a.global_position.distance_to(b.global_position) > PowderKeg.RADIUS * 2.0 + 14.0, "kegs far enough apart")
	var from: Vector2 = mine.to_global(mine.door_between(index, mine.room_index_of(&"2-07"))[0])
	var to: Vector2 = mine.to_global(mine.door_between(index, mine.room_index_of(&"2-12"))[0])
	for step: int in 21:
		var at: Vector2 = from.lerp(to, step / 20.0)
		for keg: Node2D in kegs:
			check(at.distance_to(keg.global_position) > PowderKeg.RADIUS + 12.0, "the stone path is out of reach of %s at %s" % [keg.position, at])
