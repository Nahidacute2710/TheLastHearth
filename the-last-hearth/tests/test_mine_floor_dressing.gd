extends "res://tests/test_case.gd"
## D1: the painted rooms (MineRoomArt) replaced it in the game; the class stays for tile-built floors
## and is built by hand here.
## Art S3: Mine floor 2 has its own look (rails, puddles, steam from the walls, twinkling coal).
## Decoration only: floor 1 has none of it, it follows the Mới / Tạm switch, it never collides and
## the steam stays inside its particle budget.


func _to_floor(number: int) -> Node:
	await start_main()
	MineTravel.next_floor = number
	await router().call("go_to", &"dungeon", &"entrance")
	await wait(0.5)
	no_room_lock()
	return router().call("get_current_level")


func test_floor_two_is_dressed_and_floor_one_is_not() -> void:
	var mine: Node = await _to_floor(2)
	check_eq(int(mine.get("floor_number")), 2, "on Mine floor 2")
	check(mine.get_node_or_null("MineFloorDressing") == null, "painted floors do without it")
	var veins: Array[Vector2] = []
	for vein: Node2D in mine.call("get_veins"):
		veins.append(vein.global_position)
	var dressing: MineFloorDressing = MineFloorDressing.new()
	dressing.setup(mine.get_node("%Floor") as TileMapLayer, mine.get_node("%Walls") as TileMapLayer, mine.get("rooms"), veins, 2)
	mine.add_child(dressing)
	check(dressing != null, "floor 2 is dressed")
	if dressing == null:
		return
	var rooms: int = (mine.get("rooms") as Array).size()
	check(dressing.tracks.size() >= rooms / 2, "cart rails in many rooms (%d tracks, %d rooms)" % [dressing.tracks.size(), rooms])
	check(dressing.puddles.size() >= rooms, "puddles (%d)" % dressing.puddles.size())
	check(dressing.steam_vents.size() >= rooms, "steam vents at the walls (%d)" % dressing.steam_vents.size())
	check(dressing.sparks.size() >= rooms * 3, "coal sparkle (%d)" % dressing.sparks.size())
	check(dressing.find_children("*", "CollisionObject2D", true, false).is_empty(), "no collision")
	# Puddles and rails lie on floor, never on a wall.
	var walls: TileMapLayer = mine.get_node("Walls") as TileMapLayer
	for puddle: Rect2 in dressing.puddles:
		check_eq(walls.get_cell_source_id(Vector2i(puddle.get_center() / 16.0)), -1, "puddle on the floor")
	for track: Dictionary in dressing.tracks:
		check_eq(walls.get_cell_source_id(Vector2i((track["from"] as Vector2) / 16.0)), -1, "rail on the floor")
	await wait(0.3)
	check(dressing.get_active_steam() <= MineFloorDressing.STEAM_ACTIVE_MAX, "steam budget (%d vents on)" % dressing.get_active_steam())
	check(dressing.visible, "Mới: shown")
	SaveManager.set_new_art(false)
	await tree.process_frame
	check(not dressing.visible, "Tạm: hidden")
	check_eq(dressing.get_active_steam(), 0, "Tạm: no steam")
	SaveManager.set_new_art(true)
	await tree.process_frame
	MineTravel.next_floor = 1
	await router().call("go_to", &"dungeon", &"entrance")
	await wait(0.5)
	no_room_lock()
	check(router().call("get_current_level").get_node_or_null("MineFloorDressing") == null, "floor 1 keeps its own plainer look")
