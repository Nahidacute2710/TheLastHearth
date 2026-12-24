class_name RuinsDressing
extends Node2D
## C6.2: what makes each floor of the Vael Ruins its own place, painted over the floor and the wall
## faces (like MineFloorDressing): no collision, no navigation, hidden with "Tạm". Added by VaelRuins.
## Floor 1 (the Procession Road): torn banners, fallen columns, drifts of ash, a line of dull gold
## inlay the procession followed. Floor 2 (the Hall): a worn wine carpet, whole banners, cold braziers
## along the walls. Floor 3 (the Temple): circles of the rite cut in the floor, a few cracks that
## still breathe orange, cold braziers.

const TILE: int = 16
const DIR: String = "res://assets/environments/ruins/env_ruins_%s.png"
const BANNER_EVERY: int = 4
const PIECES_PER_ROOM: int = 2
## Keeps this far from anything that can be used or fought (px).
const CLEARANCE: float = 34.0
const GOLD: Color = Color("8a5a3b")
const GOLD_LIT: Color = Color("c98e5a")
const CARPET: Color = Color("7a2e35")
const CARPET_EDGE: Color = Color("33201a")
const ENGRAVED: Color = Color("5f6670")
const ENGRAVED_DARK: Color = Color("16141c")
const RUN_MIN: int = 6

## Each stamp: {"tex": String, "at": Vector2 (top left)}.
var stamps: Array[Dictionary] = []
## Each run: Rect2 (px) of floor along the room's longest row or column.
var runs: Array[Rect2] = []
## Rite circles: Vector3(x, y, radius).
var circles: Array[Vector3] = []

var _floor_number: int = 1


## floor/walls: the level's layers; busy: spots (px) of props and creatures to stay clear of.
func setup(floor_layer: TileMapLayer, walls: TileMapLayer, room_list: Array[Dictionary], busy: Array[Vector2], floor_number: int) -> void:
	name = "RuinsDressing"
	add_to_group(&"ruins_dressing")
	_floor_number = floor_number
	var floor_cells: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in floor_layer.get_used_cells():
		if walls.get_cell_source_id(cell) == -1:
			floor_cells[cell] = true
	for room: Dictionary in room_list:
		var rect: Rect2 = room["rect"] as Rect2
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("ruins%d:%s" % [floor_number, str(room["id"])])
		var cells: Rect2i = Rect2i(Vector2i(rect.position / TILE), Vector2i(rect.size / TILE))
		_hang_on_walls(cells, floor_cells, walls, busy, rng)
		if floor_number == 3:
			circles.append(Vector3(rect.get_center().x, rect.get_center().y, minf(rect.size.x, rect.size.y) * 0.3))
		else:
			_find_run(cells, floor_cells)
		if floor_number == 1:
			_drop_pieces(cells, floor_cells, busy, rng)
	_apply_style()
	EventBus.art_style_changed.connect(func(_use_new: bool) -> void: _apply_style())


func _apply_style() -> void:
	visible = Vfx.enabled()


## Banners and braziers against wall faces (a wall cell with floor below it).
func _hang_on_walls(cells: Rect2i, floor_cells: Dictionary[Vector2i, bool], walls: TileMapLayer, busy: Array[Vector2], rng: RandomNumberGenerator) -> void:
	var step: int = rng.randi_range(0, BANNER_EVERY - 1)
	for y: int in range(cells.position.y, cells.end.y):
		for x: int in range(cells.position.x, cells.end.x):
			var cell: Vector2i = Vector2i(x, y)
			if walls.get_cell_source_id(cell) == -1 or not floor_cells.has(cell + Vector2i.DOWN):
				continue
			# Only on real walls, not on every broken stump.
			if walls.get_cell_source_id(cell + Vector2i.LEFT) == -1 or walls.get_cell_source_id(cell + Vector2i.RIGHT) == -1:
				continue
			step += 1
			var foot: Vector2 = Vector2(cell * TILE) + Vector2(8, 16)
			if step % BANNER_EVERY != 0 or not _is_clear(foot, busy, 20.0):
				continue
			if _floor_number == 3 or (_floor_number == 2 and rng.randf() < 0.45):
				stamps.append({"tex": "brazier", "at": foot + Vector2(-8, -14)})
			else:
				var torn: bool = _floor_number == 1 and rng.randf() < 0.65
				stamps.append({"tex": "banner_torn" if torn else "banner", "at": foot + Vector2(-8, -24)})


## The longest run of floor through the room (row or column), with floor on both sides.
func _find_run(cells: Rect2i, floor_cells: Dictionary[Vector2i, bool]) -> void:
	var best: Rect2 = Rect2()
	var middle: Vector2i = cells.position + cells.size / 2
	for vertical: bool in [false, true]:
		var along: Vector2i = Vector2i.DOWN if vertical else Vector2i.RIGHT
		var side: Vector2i = Vector2i.RIGHT if vertical else Vector2i.DOWN
		var from: Vector2i = middle
		var to: Vector2i = middle
		while floor_cells.has(from - along) and floor_cells.has(from - along + side) and cells.has_point(from - along):
			from -= along
		while floor_cells.has(to + along) and floor_cells.has(to + along + side) and cells.has_point(to + along):
			to += along
		var size: Vector2i = to - from + Vector2i.ONE
		if maxi(size.x, size.y) >= RUN_MIN and maxi(size.x, size.y) * TILE > maxf(best.size.x, best.size.y):
			best = Rect2(Vector2(from * TILE), Vector2(size * TILE))
	if best.size != Vector2.ZERO:
		runs.append(best)


func _drop_pieces(cells: Rect2i, floor_cells: Dictionary[Vector2i, bool], busy: Array[Vector2], rng: RandomNumberGenerator) -> void:
	var placed: int = 0
	for i: int in 30:
		if placed >= PIECES_PER_ROOM:
			return
		var cell: Vector2i = cells.position + Vector2i(rng.randi_range(1, cells.size.x - 4), rng.randi_range(1, cells.size.y - 3))
		var fits: bool = true
		for dx: int in 3:
			for dy: int in 2:
				fits = fits and floor_cells.has(cell + Vector2i(dx, dy))
		var at: Vector2 = Vector2(cell * TILE)
		if not fits or not _is_clear(at + Vector2(24, 14), busy, CLEARANCE):
			continue
		busy.append(at + Vector2(24, 14))
		stamps.append({"tex": "column_drums" if rng.randf() < 0.7 else "column_fallen", "at": at + Vector2(0, 4)})
		placed += 1


func _is_clear(at: Vector2, busy: Array[Vector2], distance: float) -> bool:
	for spot: Vector2 in busy:
		if spot.distance_to(at) < distance:
			return false
	return true


func _draw() -> void:
	for run: Rect2 in runs:
		if _floor_number == 1:
			_draw_inlay(run)
		else:
			_draw_carpet(run)
	for circle: Vector3 in circles:
		_draw_circle_of_rite(circle)
	for stamp: Dictionary in stamps:
		var tex: Texture2D = ArtStyle.texture(DIR % str(stamp["tex"]))
		if tex != null:
			draw_texture(tex, stamp["at"] as Vector2)


## Two thin lines of gold with a flame every few slabs, worn away in places.
func _draw_inlay(run: Rect2) -> void:
	var vertical: bool = run.size.y > run.size.x
	var length: int = int(maxf(run.size.x, run.size.y))
	for k: int in range(0, length, 4):
		if (k * 7 + int(run.position.x)) % 23 < 6:
			continue
		for offset: float in [3.0, 28.0]:
			var at: Vector2 = run.position + (Vector2(offset, k) if vertical else Vector2(k, offset))
			draw_rect(Rect2(at, Vector2(1, 4) if vertical else Vector2(4, 1)), GOLD if (k / 4) % 5 else GOLD_LIT)
	for k: int in range(24, length - 8, 64):
		var c: Vector2 = run.position + (Vector2(16, k) if vertical else Vector2(k, 16))
		draw_rect(Rect2(c + Vector2(-1, -4), Vector2(2, 3)), GOLD_LIT)
		draw_rect(Rect2(c + Vector2(-2, -1), Vector2(4, 3)), GOLD)


func _draw_carpet(run: Rect2) -> void:
	var vertical: bool = run.size.y > run.size.x
	var strip: Rect2 = Rect2(run.position + (Vector2(4, 6) if vertical else Vector2(6, 4)), Vector2(24, run.size.y - 12) if vertical else Vector2(run.size.x - 12, 24))
	draw_rect(strip, CARPET_EDGE)
	draw_rect(strip.grow(-1.0), Color(CARPET, 0.92))
	draw_rect(strip.grow(-3.0), GOLD, false, 1.0)
	# Holes and burns, in fixed places.
	var length: int = int(maxf(run.size.x, run.size.y)) - 20
	for i: int in length / 40:
		var k: float = float((i * 71 + int(run.position.x)) % maxi(length, 1)) + 8.0
		var across: float = float((i * 13) % 16) + 5.0
		var at: Vector2 = strip.position + (Vector2(across, k) if vertical else Vector2(k, across))
		draw_rect(Rect2(at, Vector2(5, 3)), CARPET_EDGE)
		draw_rect(Rect2(at + Vector2(1, 2), Vector2(3, 2)), ENGRAVED)


func _draw_circle_of_rite(circle: Vector3) -> void:
	var c: Vector2 = Vector2(circle.x, circle.y)
	for r: float in [circle.z, circle.z - 5.0]:
		draw_arc(c + Vector2(0, 1), r, 0.0, TAU, 64, ENGRAVED_DARK, 1.0)
		draw_arc(c, r, 0.0, TAU, 64, ENGRAVED, 1.0)
	for i: int in 12:
		var d: Vector2 = Vector2.from_angle(TAU * i / 12.0)
		draw_line(c + d * (circle.z - 5.0), c + d * circle.z, ENGRAVED, 1.0)
	for i: int in 4:
		var d: Vector2 = Vector2.from_angle(TAU * i / 4.0 + PI / 4.0)
		draw_line(c + d * 10.0, c + d * (circle.z - 8.0), ENGRAVED_DARK, 1.0)
