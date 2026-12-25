extends "res://tests/test_case.gd"
## D2.1: every room of the Ash Forest can be read before a lantern burns. Headless tests cannot render,
## so this adds up the same layers: painted room x ambient, haze over it, the rim over that. The real
## pictures are measured with tests/art/capture_d1.gd, shots light.<room>.<0|1>.

## CIE L* (0 black .. 100 white) 🧪.
const MIN_GROUND: float = 13.0
const MIN_EDGE: float = 4.0
const MIN_RIM: float = 25.0
## A lit lantern: this much brighter than the same ground in the haze.
const MIN_LIT_GAIN: float = 7.0


static func lightness(color: Color) -> float:
	var y: float = color.srgb_to_linear().get_luminance()
	return 116.0 * pow(y, 1.0 / 3.0) - 16.0 if y > 0.008856 else 903.3 * y


## What the eye gets of `ground` far from Maren in a dark room.
static func in_the_dark(ground: Color, floor_number: int) -> Color:
	var ambient: Color = (SceneLight.AMBIENT[SceneLight.Place.FOREST] as Array)[0]
	var haze: Color = AshFog.HAZE[floor_number]
	return (ground * ambient).lerp(Color(haze * ambient, 1.0), haze.a)


func test_every_room_reads_in_the_dark() -> void:
	await start_main()
	tree.root.get_node("GameState").call("unlock_area", &"ash_forest", false)
	var rooms: int = 0
	for number: int in [1, 2, 3, 4]:
		MineTravel.next_forest_floor = number
		router().call("go_to", &"forest", &"entrance")
		await wait(0.8)
		var forest: AshForest = level() as AshForest
		for index: int in forest.rooms.size():
			rooms += 1
			_check_room(forest, number, index)
	check_eq(rooms, 60, "all sixty rooms")


func _check_room(forest: AshForest, number: int, index: int) -> void:
	var id: String = String(forest.get_room_id(index))
	var picture: Image = (load("res://assets/environments/forest/rooms/env_forest_room_%s.png" % id.to_lower().replace("-", "_")) as Texture2D).get_image()
	if picture.is_compressed():
		picture.decompress()
	var rect: Rect2 = forest.rooms[index]["rect"]
	var walls: TileMapLayer = forest.get_walls()
	var ground: Color = Color(0, 0, 0)
	var thicket: float = 0.0
	var open: int = 0
	var shut: int = 0
	for y: int in int(rect.size.y / 16.0):
		for x: int in int(rect.size.x / 16.0):
			var cell: Vector2i = Vector2i((rect.position / 16.0).floor()) + Vector2i(x, y)
			var sum: Color = Color(0, 0, 0)
			for at: Vector2i in [Vector2i(3, 4), Vector2i(12, 3), Vector2i(8, 8), Vector2i(4, 13), Vector2i(13, 12)]:
				sum += picture.get_pixelv((Vector2i(x, y) * 16 + at).min(picture.get_size() - Vector2i.ONE)) * 0.2
			if walls.get_cell_source_id(cell) == -1:
				ground += sum
				open += 1
			elif _touches_ground(walls, cell):
				thicket += lightness(in_the_dark(sum, number))
				shut += 1
	ground = Color(ground / open, 1.0)
	var dark: Color = in_the_dark(ground, number)
	var seen: float = lightness(dark)
	check(seen >= MIN_GROUND, "%s: the ground reads (L* %.1f)" % [id, seen])
	check(seen - thicket / shut >= MIN_EDGE, "%s: the edge of the trail reads (%.1f)" % [id, seen - thicket / shut])
	var line: Color = EnemyRim.LINE[EnemyRim.Look.DARK]
	check(lightness(dark.lerp(Color(line, 1.0), line.a)) - seen >= MIN_RIM, "%s: a creature's rim stands out" % id)
	var ambient: Color = (SceneLight.AMBIENT[SceneLight.Place.FOREST] as Array)[0]
	var lit: Color = ground * (ambient + AshForest.ROOM_GLOW * AshForest.ROOM_GLOW_ENERGY * 0.5)
	check(lightness(lit) - seen >= MIN_LIT_GAIN, "%s: a lit lantern is plainly brighter (%.1f)" % [id, lightness(lit) - seen])
	# The heart of the forest was drowned in blue: moonlight is a touch, not the colour of everything.
	check(ground.b <= maxf(ground.r, ground.g) * 1.3, "%s: earth is not blue (%s)" % [id, ground.to_html(false)])


func _touches_ground(walls: TileMapLayer, cell: Vector2i) -> bool:
	for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if walls.get_cell_source_id(cell + side) == -1:
			return true
	return false


func test_the_rim_follows_the_body_and_goes_with_it() -> void:
	await start_main()
	tree.root.get_node("GameState").call("unlock_area", &"ash_forest", false)
	router().call("go_to", &"forest", &"entrance")
	await wait(0.8)
	var foe: Enemy = null
	for node: Node in tree.get_nodes_in_group(&"enemies"):
		if foe == null and not (node as Enemy).is_big():
			foe = node as Enemy
	var rim: EnemyRim = EnemyRim.of(foe)
	check(rim != null and rim.texture != null, "it wears the picture of the body")
	check(rim.z_index > AshFog.FOG_Z and rim.z_index < Vfx.Z_WARNING and not rim.z_as_relative, "over the fog, under the warnings")
	foe.get_node("%Sprite").set("visible", false)
	check(not rim.is_visible_in_tree(), "a hidden body has no rim")
	foe.get_node("%Sprite").set("visible", true)
	foe.queue_free()
	await wait_physics(3)
	check(not is_instance_valid(rim), "and it goes with the creature")
