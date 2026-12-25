extends "res://tests/test_case.gd"
## D2 (FOREST_ROOMS.md): the three keepers of the forest road, freed by the lantern, remembered on
## the Name Wall. Linnet is inside the Elder Root (test_forest_minibosses.gd).


func _found(id: StringName) -> Enemy:
	for tag: Node in tree.get_nodes_in_group(&"named_workers"):
		if (tag as NamedWorker).worker.id == id and not tag.is_queued_for_deletion():
			return (tag as NamedWorker).enemy
	return null


func _enter(number: int) -> void:
	AshForest.next_seed = 9
	MineTravel.next_forest_floor = number
	router().call("go_to", &"forest", &"entrance")
	await wait(0.9)


func test_runa_and_osk_stand_on_their_road_and_come_home_when_relit() -> void:
	await start_main()
	tree.root.get_node("GameState").call("unlock_area", &"ash_forest", false)
	for step: Array in [[1, &"runa", &"R1-11"], [2, &"osk", &"R2-05"]]:
		await _enter(step[0])
		var body: Enemy = _found(step[1])
		check(body != null, "%s is on floor %d" % [step[1], step[0]])
		if body == null:
			continue
		var forest: AshForest = level() as AshForest
		check(forest.get_room_rect_global(forest.room_index_of(step[2])).has_point(body.global_position), "%s in %s" % [step[1], step[2]])
		body.add_crack(500.0)
		body.relit(player() as Player)
		await wait(0.3)
		check(WorkerDb.is_saved(step[1]), "%s goes home" % step[1])
	await _enter(1)
	check(_found(&"runa") == null, "Runa is not there again")
	check(not WorkerDb.is_saved(&"linnet"), "Linnet still waits")
