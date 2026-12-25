extends "res://tests/test_case.gd"
## D1 (COMBAT_V2.md §3.3): the five named workers. One fixed room each, only relighting saves them,
## killed ones come back another day, saved ones visit the tavern with a gift; the Name Wall.


func _state() -> Node:
	return tree.root.get_node("GameState")


func _floor(number: int) -> void:
	MineTravel.next_floor = number
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.9)


func _found(id: StringName) -> Enemy:
	for tag: Node in tree.get_nodes_in_group(&"named_workers"):
		if (tag as NamedWorker).worker.id == id and not tag.is_queued_for_deletion():
			return (tag as NamedWorker).enemy
	return null


func test_each_worker_stands_in_their_room_once() -> void:
	await start_main()
	for number: int in [1, 2, 3]:
		await _floor(number)
		for worker: WorkerData in WorkerDb.all():
			if String(worker.room_id).begins_with("R"):
				continue # keepers of the forest: test_forest_keepers
			var body: Enemy = _found(worker.id)
			check_eq(body != null, worker.floor_number == number, "%s on floor %d" % [worker.id, number])
			if body != null:
				var rect: Rect2 = level().call("get_room_rect_global", level().call("room_index_of", worker.room_id))
				check(rect.has_point(body.global_position), "%s in room %s" % [worker.id, worker.room_id])
				check(body.data.hollow and body.crack != null, "%s can be relit" % worker.id)
		router().call("go_to", &"tavern")
		await wait(0.6)


func test_killed_returns_another_day_relit_goes_home() -> void:
	await start_main()
	await _floor(1)
	var harl: Enemy = _found(&"harl")
	harl.get_health().take_damage(999)
	await wait(0.8)
	check(not WorkerDb.is_saved(&"harl"), "killing does not save")
	await _floor(2)
	await _floor(1)
	check(_found(&"harl") == null, "gone for today")
	router().call("go_to", &"tavern")
	await wait(0.6)
	_state().call("advance_day")
	await _floor(1)
	harl = _found(&"harl")
	check(harl != null, "back another day")
	harl.add_crack(500.0)
	harl.relit(player() as Player)
	await wait(0.6)
	check(WorkerDb.is_saved(&"harl"), "relit = saved")
	_state().call("advance_day")
	router().call("go_to", &"tavern")
	await wait(0.6)
	await _floor(1)
	check(_found(&"harl") == null, "home for good")


func test_guest_thanks_then_eats_and_the_wall_shows_the_name() -> void:
	await start_main()
	var guest: Node2D = level().find_child("WorkerGuest", true, false) as Node2D
	var wall: NameWall = level().find_child("NameWall", true, false) as NameWall
	var panel: NameWallPanel = main.find_child("NameWallPanel", true, false) as NameWallPanel
	check(not guest.visible, "nobody yet")
	check_eq(wall.lit_count(), 0, "a dark wall")
	(_state().get("world") as WorldFlags).set_flag(&"worker_tam")
	(_state().get("world") as WorldFlags).set_flag(GameState.RELIT_COUNT, 7)
	_state().call("advance_day")
	await wait(0.2)
	check(guest.visible, "Tam came up")
	check_eq(wall.lit_count(), 1, "his name burns")
	panel.open()
	check(panel.get_text().contains("Tam") and panel.get_text().contains("7"), "the wall tells it")
	panel.close()
	var gold: int = _state().get("gold")
	guest.call("_on_interacted", player())
	await wait(0.2)
	check_eq(_state().get("gold"), gold + 40, "his wages")
	check(main.find_child("DialogueBox", true, false).visible, "he speaks")
	var box: Node = main.find_child("DialogueBox", true, false)
	for i: int in 12:
		if not box.visible:
			break
		await tap(&"ui_accept")
		await wait(0.1)
	guest.call("_on_interacted", player())
	check_eq(_state().get("gold"), gold + 40, "the gift comes once")
	(_state().get("world") as WorldFlags).set_flag(&"worker_corr")
	(_state().get("world") as WorldFlags).set_flag(&"worker_corr_thanked")
	var seen: Array[StringName] = []
	for day: int in [10, 11]:
		seen.append(WorkerDb.guest_of(day).id)
	check(seen.has(&"tam") and seen.has(&"corr"), "they take turns")
