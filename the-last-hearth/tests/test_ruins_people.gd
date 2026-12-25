extends "res://tests/test_case.gd"
## D3: the four people of Vael with names, their places on the Name Wall, the pages that come home to
## it, and the Torchbearer's torch by the inn door.

const HOMES: Array = [[1, &"edda", &"V1-11"], [2, &"joss", &"V2-06"], [4, &"pell", &"V4-06"], [5, &"anselm", &"V5-10"]]


func _gs() -> Node:
	return tree.root.get_node("GameState")


func _world() -> WorldFlags:
	return _gs().get("world") as WorldFlags


func _found(id: StringName) -> Enemy:
	for tag: Node in tree.get_nodes_in_group(&"named_workers"):
		if (tag as NamedWorker).worker.id == id and not tag.is_queued_for_deletion():
			return (tag as NamedWorker).enemy
	return null


func _enter(number: int) -> void:
	VaelRuins.next_seed = 9
	MineTravel.next_ruins_floor = number
	router().call("go_to", &"ruins", &"entrance")
	await wait(0.9)


func test_each_stands_in_their_room_and_goes_home_when_relit() -> void:
	await start_main()
	_gs().call("unlock_area", GameState.RUINS_AREA, false)
	for home: Array in HOMES:
		await _enter(home[0])
		var body: Enemy = _found(home[1])
		check(body != null, "%s is on floor %d" % [home[1], home[0]])
		if body == null:
			continue
		var ruins: FixedDungeon = level() as FixedDungeon
		check(ruins.get_room_rect_global(ruins.room_index_of(home[2])).has_point(body.global_position), "%s in %s" % [home[1], home[2]])
		check((body as Enemy).crack != null and body.data.hollow, "%s can be relit" % home[1])
		body.add_crack(500.0)
		body.relit(player() as Player)
		await wait(0.3)
		check(WorkerDb.is_saved(home[1]), "%s goes home" % home[1])


func test_the_wall_waits_for_vael_until_the_road_opens() -> void:
	await start_main()
	check_eq(WorkerDb.on_the_wall().size(), 5, "five miners at first")
	_gs().call("unlock_area", &"ash_forest", false)
	check_eq(WorkerDb.on_the_wall().size(), 8, "and the forest keepers")
	_gs().call("unlock_area", GameState.RUINS_AREA, false)
	check_eq(WorkerDb.on_the_wall().size(), 12, "and the four of Vael")
	for size: int in [0, 1]:
		var panel: NameWallPanel = main.find_child("NameWallPanel", true, false) as NameWallPanel
		_world().set_flag(NameWall.SCRIBE_FLAG)
		if size == 1:
			_world().set_flag(NameWall.LIBRARIAN_FLAG)
		panel.open()
		await wait(0.1)
		check(panel.get_text().contains("Anselm"), "Anselm is on it")
		check(panel.get_text().contains(tr(StringName("NAME_WALL_PAGES_%d" % (size + 1)))), "the pages are told (%d)" % size)
		panel.close()


func test_the_freed_pages_come_home_once() -> void:
	await start_main()
	check_eq(tree.get_nodes_in_group(&"freed_pages").size(), 0, "no pages yet")
	_world().set_flag(NameWall.SCRIBE_FLAG)
	router().call("go_to", &"tavern")
	await wait(0.7)
	check_eq(tree.get_nodes_in_group(&"freed_pages").size(), 1, "the Scribe's pages fly to the board")
	await wait(4.0)
	router().call("go_to", &"tavern")
	await wait(0.7)
	check_eq(tree.get_nodes_in_group(&"freed_pages").size(), 0, "they are pinned there now")
	_world().set_flag(NameWall.LIBRARIAN_FLAG)
	router().call("go_to", &"tavern")
	await wait(0.7)
	check_eq(tree.get_nodes_in_group(&"freed_pages").size(), 1, "and then the Librarian's cards")


func test_the_torch_burns_by_the_door() -> void:
	await start_main()
	var torch: LastTorch = level().find_child("LastTorch", true, false) as LastTorch
	check(not torch.visible, "no torch yet")
	_world().set_flag(LastTorch.FLAG)
	await wait(0.1)
	check(torch.visible and torch.is_lit(), "it burns there now")
