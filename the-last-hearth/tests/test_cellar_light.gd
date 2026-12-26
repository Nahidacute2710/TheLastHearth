extends "res://tests/test_case.gd"
## D4: every room of the Cellar can be read however little light is left, by the thresholds of D2.1
## (tests/test_forest_light.gd): the ground, the foot of the walls, and a creature's rim.

const Forest: GDScript = preload("res://tests/test_forest_light.gd")
const SAMPLES: Array[Vector2i] = [Vector2i(3, 4), Vector2i(12, 3), Vector2i(8, 8), Vector2i(4, 13), Vector2i(13, 12)]


func test_every_room_reads_in_the_dark() -> void:
	await start_main()
	var line: Color = EnemyRim.LINE[EnemyRim.Look.DARK]
	var rooms: int = 0
	var light: Dictionary[StringName, float] = {}
	for number: int in [1, 2]:
		MineTravel.next_cellar_floor = number
		router().call("go_to", &"cellar", &"entrance")
		await wait(0.8)
		var cellar: HearthCellar = level() as HearthCellar
		for index: int in cellar.rooms.size():
			rooms += 1
			var id: StringName = cellar.get_room_id(index)
			var ambient: Color = HearthCellar.ambient_of(id)
			var sums: Array = _sums(cellar, index)
			var dark: Color = Color((sums[0] as Color) * ambient, 1.0)
			var seen: float = Forest.lightness(dark)
			light[id] = seen
			check(seen >= Forest.MIN_GROUND, "%s: the ground reads (L* %.1f)" % [id, seen])
			var edge: float = 0.0
			for tile: Color in sums[1]:
				edge += absf(Forest.lightness(Color(tile * ambient, 1.0)) - seen)
			edge /= (sums[1] as Array).size()
			check(edge >= Forest.MIN_EDGE, "%s: the foot of the walls reads (%.1f)" % [id, edge])
			check(Forest.lightness(dark.lerp(Color(line, 1.0), line.a)) - seen >= Forest.MIN_RIM, "%s: a creature's rim stands out" % id)
	check_eq(rooms, 16, "all sixteen rooms")
	check(light[&"H1-01"] > light[&"H1-08"] and light[&"H1-08"] > light[&"H2-06"], "less and less light on the way down")
	check(light[&"H2-07"] > light[&"H2-06"] + 4.0, "until the table")


## [mean colour of the open ground, colour of every wall tile that touches it].
func _sums(cellar: HearthCellar, index: int) -> Array:
	var id: String = String(cellar.get_room_id(index)).to_lower().replace("-", "_")
	var picture: Image = (load("res://assets/environments/cellar/rooms/env_cellar_room_%s.png" % id) as Texture2D).get_image()
	if picture.is_compressed():
		picture.decompress()
	var rect: Rect2 = cellar.rooms[index]["rect"]
	var walls: TileMapLayer = cellar.get_walls()
	var ground: Color = Color(0, 0, 0)
	var open: int = 0
	var edges: Array[Color] = []
	for y: int in int(rect.size.y / 16.0):
		for x: int in int(rect.size.x / 16.0):
			var cell: Vector2i = Vector2i((rect.position / 16.0).floor()) + Vector2i(x, y)
			var shut: bool = walls.get_cell_source_id(cell) != -1
			if shut and not _touches_ground(walls, cell):
				continue
			var tile: Color = Color(0, 0, 0)
			for at: Vector2i in SAMPLES:
				tile += picture.get_pixelv((Vector2i(x, y) * 16 + at).min(picture.get_size() - Vector2i.ONE)) * 0.2
			if shut:
				edges.append(tile)
			else:
				ground += tile
				open += 1
	return [Color(ground / open, 1.0), edges]


func _touches_ground(walls: TileMapLayer, cell: Vector2i) -> bool:
	for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if walls.get_cell_source_id(cell + side) == -1:
			return true
	return false
