extends "res://tests/test_case.gd"
## D7: a guest who has eaten stays a while, hears the sentence out, then gets up and walks out of
## the front door. Gold, HUD and the seat are done with at once, as before.


func _gs() -> Node:
	return tree.root.get_node("GameState")


func _guest(node_name: String) -> Node2D:
	return level().find_child(node_name, true, false) as Node2D


func _leaving() -> Array[GuestFigure]:
	var out: Array[GuestFigure] = []
	for node: Node in tree.get_nodes_in_group(&"tavern_folk"):
		if node is GuestFigure and not node.is_queued_for_deletion():
			out.append(node as GuestFigure)
	return out


func _serve(guest: Node2D) -> void:
	(_gs().get("stash") as Inventory).add((guest.get("data") as CustomerData).wanted_item, 1)
	check(guest.call("serve"), "%s is served" % guest.name)


func test_the_guest_sits_on_and_walks_out_of_the_door() -> void:
	await start_main()
	var guest: Node2D = _guest("WearyTraveler")
	var gold: int = _gs().get("gold")
	_serve(guest)
	await wait(0.2)
	check(not guest.call("is_present"), "the visit is over")
	check(int(_gs().get("gold")) > gold, "paid")
	var shown: String = (main.find_child("DayGoldDisplay", true, false).find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text) as Array).reduce(func(a: String, b: String) -> String: return a + " " + b, "")
	check(shown.contains(str(_gs().get("gold"))), "HUD shows the gold (%s)" % shown)
	var people: Array[GuestFigure] = _leaving()
	check_eq(people.size(), 1, "still at the table")
	if people.is_empty():
		return
	var figure: GuestFigure = people[0]
	check_eq(figure.global_position, guest.global_position, "in the same seat")
	check(figure.find_children("*", "CollisionObject2D", true, false).is_empty(), "and in nobody's way")
	await wait(GuestFigure.LINGER - 1.0)
	check(is_instance_valid(figure) and not figure.is_walking(), "sits on for a while")
	await wait(1.5)
	check(is_instance_valid(figure) and figure.is_walking(), "gets up")
	var nearest: float = INF
	for i: int in 200:
		if not is_instance_valid(figure):
			break
		nearest = minf(nearest, figure.global_position.distance_to(HallRoads.DOOR))
		await wait(0.1)
	check(not is_instance_valid(figure), "gone")
	check(nearest < 12.0, "through the front door (%.0f px)" % nearest)


func test_the_words_are_heard_out_first() -> void:
	await start_main()
	var guest: Node2D = _guest("WearyTraveler")
	var words: WorldText = WorldText.over(guest, "A long story", Color.WHITE, GuestFigure.LINGER + 4.0)
	_serve(guest)
	await wait(GuestFigure.LINGER + 3.0)
	check(is_instance_valid(words), "still telling it")
	check_eq(_leaving().size(), 1, "still there")
	if not _leaving().is_empty():
		check(not _leaving()[0].is_walking(), "still sitting")
	await wait(3.0)
	check(_leaving().is_empty() or _leaving()[0].is_walking(), "then up and away")


func test_couples_leave_together_and_a_new_day_starts_clean() -> void:
	await start_main()
	for area: StringName in [&"forest", &"ruins"]:
		_gs().call("unlock_area_id", area) if _gs().has_method("unlock_area_id") else null
	var maeve: Node2D = _guest("Maeve")
	maeve.visible = true
	await wait(0.1)
	check(_guest("Dorrin").visible, "Dorrin came along")
	_serve(maeve)
	await wait(0.2)
	check_eq(_leaving().size(), 2, "both sit on")
	check(not _guest("Dorrin").visible, "Dorrin is there once")
	_gs().call("advance_day")
	await wait(0.2)
	check_eq(_leaving().size(), 0, "nobody is left over the next day")
