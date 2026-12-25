extends "res://tests/test_case.gd"
## D3: every room of the Vael Ruins can be read without a lamp, by the thresholds of D2.1
## (tests/test_forest_light.gd): the ground, the foot of the walls, and a creature's rim.

const Forest: GDScript = preload("res://tests/test_forest_light.gd")
const SAMPLES: Array[Vector2i] = [Vector2i(3, 4), Vector2i(12, 3), Vector2i(8, 8), Vector2i(4, 13), Vector2i(13, 12)]


func test_every_room_reads_in_the_dark() -> void:
	await start_main()
	tree.root.get_node("GameState").call("unlock_area", &"ashen_ruins", false)
	var ambient: Color = (SceneLight.AMBIENT[SceneLight.Place.RUINS] as Array)[0]
	var line: Color = EnemyRim.LINE[EnemyRim.Look.DARK]
	var rooms: int = 0
	var floor_tones: Array[Color] = []
	for number: int in [1, 2, 3, 4, 5]:
		MineTravel.next_ruins_floor = number
		router().call("go_to", &"ruins", &"entrance")
		await wait(0.8)
		var ruins: VaelRuins = level() as VaelRuins
		var tone: Color = Color(0, 0, 0)
		for index: int in ruins.rooms.size():
			rooms += 1
			var id: String = String(ruins.get_room_id(index))
			var sums: Array = _sums(ruins, index)
			var dark: Color = Color((sums[0] as Color) * ambient, 1.0)
			var seen: float = Forest.lightness(dark)
			check(seen >= Forest.MIN_GROUND, "%s: the ground reads (L* %.1f)" % [id, seen])
			# Walls here are lit fronts to the north and dark backs to the south: each tile by itself.
			var edge: float = 0.0
			for tile: Color in sums[1]:
				edge += absf(Forest.lightness(Color(tile * ambient, 1.0)) - seen)
			edge /= (sums[1] as Array).size()
			check(edge >= Forest.MIN_EDGE, "%s: the foot of the walls reads (%.1f)" % [id, edge])
			check(Forest.lightness(dark.lerp(Color(line, 1.0), line.a)) - seen >= Forest.MIN_RIM, "%s: a creature's rim stands out" % id)
			tone += sums[0] as Color
		floor_tones.append(Color(tone / ruins.rooms.size(), 1.0))
	check_eq(rooms, 78, "all seventy-eight rooms")
	# Five floors, five colours: no two are the same picture with other furniture.
	for a: int in 5:
		for b: int in range(a + 1, 5):
			var gap: Vector3 = Vector3(floor_tones[a].r - floor_tones[b].r, floor_tones[a].g - floor_tones[b].g, floor_tones[a].b - floor_tones[b].b)
			check(gap.length() >= 0.03, "floors %d and %d differ in tone (%.3f)" % [a + 1, b + 1, gap.length()])


## [mean colour of the open ground, colour of every wall tile that touches it].
func _sums(ruins: VaelRuins, index: int) -> Array:
	var id: String = String(ruins.get_room_id(index)).to_lower().replace("-", "_")
	var picture: Image = (load("res://assets/environments/ruins/rooms/env_ruins_room_%s.png" % id) as Texture2D).get_image()
	if picture.is_compressed():
		picture.decompress()
	var rect: Rect2 = ruins.rooms[index]["rect"]
	var walls: TileMapLayer = ruins.get_walls()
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
