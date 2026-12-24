class_name MineFloorDressing
extends Node2D
## Art S3: the look of Mine floor 2 (the deep coal galleries), so it reads apart from floor 1.
## Cart rails laid along the long runs of every room, puddles of standing water that catch the
## light, cold steam breathing out of cracks at the foot of the walls, and coal that twinkles on
## the seams and the veins. Drawn over the floor tiles, under the walls' props and every entity;
## no collision, no navigation change. "Mới" only (hidden with "Tạm"). Added by AbandonedMine.

const TILE: int = 16
## Rails: a track needs this many floor tiles in a row (with floor on both sides).
const RAIL_MIN_RUN: int = 7
const PUDDLES_PER_ROOM: int = 3
const STEAM_PER_ROOM: int = 2
## Steam vents only breathe near the camera, so at most this many emit at once (particle budget).
const STEAM_ACTIVE_MAX: int = 4
const STEAM_RANGE: float = 380.0
const STEAM_PARTICLES: int = 6
const SPARKS_PER_ROOM: int = 6
const REDRAW_EVERY: float = 0.1

const RAIL: Color = Color("9aa3ad")
const RAIL_SHADOW: Color = Color("3e4452")
const RAIL_RUST: Color = Color("6e4a3a")
const SLEEPER: Color = Color("5a3626")
const SLEEPER_DARK: Color = Color("33201a")
const WATER: Color = Color(0.13, 0.19, 0.26, 0.9)
const WATER_EDGE: Color = Color(0.07, 0.08, 0.11, 0.9)
const WATER_LIP: Color = Color(0.45, 0.56, 0.66, 0.8)
const WATER_SHINE: Color = Color(0.56, 0.91, 1.0, 0.75)
const STEAM: Color = Color(0.85, 0.93, 1.0, 0.42)
const SPARK_COLD: Color = Color("cfe6f2")
const SPARK_GOLD: Color = Color("ffd35c")

## Each track: {"from": Vector2 (px), "to": Vector2, "vertical": bool, "gaps": PackedInt32Array}.
var tracks: Array[Dictionary] = []
## Each puddle: Rect2 (px).
var puddles: Array[Rect2] = []
var steam_vents: Array[CPUParticles2D] = []
## Each spark: Vector3(x, y, phase).
var sparks: Array[Vector3] = []

var _time: float = 0.0
var _redraw_left: float = 0.0


## floor/walls: the level's layers; rooms: RoomDungeon.rooms; veins: positions of the ore veins.
func setup(floor_layer: TileMapLayer, walls: TileMapLayer, room_list: Array[Dictionary], veins: Array[Vector2], seed_value: int) -> void:
	name = "MineFloorDressing"
	add_to_group(&"mine_floor_dressing")
	var floor_cells: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in floor_layer.get_used_cells():
		if walls.get_cell_source_id(cell) == -1:
			floor_cells[cell] = true
	var used: Dictionary[Vector2i, bool] = {}
	for room: Dictionary in room_list:
		var rect: Rect2 = room["rect"] as Rect2
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%d:%s" % [seed_value, str(room["id"])])
		var cells: Rect2i = Rect2i(Vector2i(rect.position / TILE), Vector2i(rect.size / TILE))
		_lay_tracks(cells, floor_cells, used, rng)
		_place_puddles(cells, floor_cells, used, rng)
		_place_steam(cells, floor_cells, walls, rng)
		_place_sparks(cells, floor_cells, walls, rng)
	for at: Vector2 in veins:
		for k: int in 4:
			sparks.append(Vector3(at.x - 6 + (k * 5) % 13, at.y - 10 + (k * 7) % 9, k * 0.25))
	_apply_style()
	EventBus.art_style_changed.connect(func(_use_new: bool) -> void: _apply_style())


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_redraw_left -= delta
	if _redraw_left <= 0.0:
		_redraw_left = REDRAW_EVERY
		queue_redraw()
	_wake_steam_near_camera()


func get_active_steam() -> int:
	var count: int = 0
	for vent: CPUParticles2D in steam_vents:
		if vent.emitting:
			count += 1
	return count


func _apply_style() -> void:
	visible = Vfx.enabled()
	if not visible:
		for vent: CPUParticles2D in steam_vents:
			vent.emitting = false


func _wake_steam_near_camera() -> void:
	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera == null:
		return
	var center: Vector2 = camera.get_screen_center_position()
	var by_distance: Array[CPUParticles2D] = steam_vents.duplicate()
	by_distance.sort_custom(func(a: CPUParticles2D, b: CPUParticles2D) -> bool:
		return a.global_position.distance_squared_to(center) < b.global_position.distance_squared_to(center))
	for i: int in by_distance.size():
		var vent: CPUParticles2D = by_distance[i]
		var wanted: bool = i < STEAM_ACTIVE_MAX and vent.global_position.distance_to(center) < STEAM_RANGE
		if vent.emitting != wanted:
			vent.emitting = wanted


# --- layout -----------------------------------------------------------------------------------------

## Rails along the longest interior row of the room, and down the longest column in rooms tall
## enough for one, with a few missing sleepers and broken rail ends (an abandoned line).
func _lay_tracks(cells: Rect2i, floor_cells: Dictionary[Vector2i, bool], used: Dictionary[Vector2i, bool], rng: RandomNumberGenerator) -> void:
	for vertical: bool in [false, true]:
		var best: Array = []
		var lines: int = cells.size.x if vertical else cells.size.y
		var length: int = cells.size.y if vertical else cells.size.x
		for i: int in range(2, lines - 2):
			var run: Array[Vector2i] = []
			for j: int in length:
				var cell: Vector2i = cells.position + (Vector2i(i, j) if vertical else Vector2i(j, i))
				var side: Vector2i = Vector2i(1, 0) if vertical else Vector2i(0, 1)
				if floor_cells.has(cell) and floor_cells.has(cell + side) and floor_cells.has(cell - side) and not used.has(cell):
					run.append(cell)
				else:
					if run.size() > best.size() or (run.size() == best.size() and rng.randf() < 0.3):
						best = run.duplicate()
					run.clear()
			if run.size() > best.size():
				best = run.duplicate()
		if best.size() < RAIL_MIN_RUN:
			continue
		var gaps: PackedInt32Array = []
		for k: int in best.size():
			used[best[k]] = true
			if rng.randf() < 0.12:
				gaps.append(k)
		var first: Vector2 = Vector2(best[0] * TILE)
		var last: Vector2 = Vector2(best[best.size() - 1] * TILE)
		tracks.append({"from": first, "to": last, "vertical": vertical, "gaps": gaps})


## Puddles on open floor (a 3x2 patch of floor), off the rails.
func _place_puddles(cells: Rect2i, floor_cells: Dictionary[Vector2i, bool], used: Dictionary[Vector2i, bool], rng: RandomNumberGenerator) -> void:
	var placed: int = 0
	for _try: int in 40:
		if placed >= PUDDLES_PER_ROOM:
			return
		var at: Vector2i = cells.position + Vector2i(rng.randi_range(1, cells.size.x - 4), rng.randi_range(1, cells.size.y - 3))
		var ok: bool = true
		for dx: int in 3:
			for dy: int in 2:
				var cell: Vector2i = at + Vector2i(dx, dy)
				if not floor_cells.has(cell) or used.has(cell):
					ok = false
		if not ok:
			continue
		for dx: int in 3:
			for dy: int in 2:
				used[at + Vector2i(dx, dy)] = true
		var w: float = rng.randf_range(22.0, 40.0)
		var h: float = rng.randf_range(9.0, 16.0)
		puddles.append(Rect2(Vector2(at * TILE) + Vector2(rng.randf_range(2.0, 46.0 - w), rng.randf_range(4.0, 30.0 - h)).round(), Vector2(w, h).round()))
		placed += 1


## Steam breathes from cracks at the foot of walls that face the floor (wall above, floor below).
func _place_steam(cells: Rect2i, floor_cells: Dictionary[Vector2i, bool], walls: TileMapLayer, rng: RandomNumberGenerator) -> void:
	var faces: Array[Vector2i] = _wall_faces(cells, floor_cells, walls)
	for i: int in mini(STEAM_PER_ROOM, faces.size()):
		var cell: Vector2i = faces.pop_at(rng.randi_range(0, faces.size() - 1))
		steam_vents.append(_vent(Vector2(cell * TILE) + Vector2(rng.randf_range(4.0, 12.0), TILE - 1.0)))


func _place_sparks(cells: Rect2i, floor_cells: Dictionary[Vector2i, bool], walls: TileMapLayer, rng: RandomNumberGenerator) -> void:
	var faces: Array[Vector2i] = _wall_faces(cells, floor_cells, walls)
	for i: int in mini(SPARKS_PER_ROOM, faces.size()):
		var cell: Vector2i = faces.pop_at(rng.randi_range(0, faces.size() - 1))
		sparks.append(Vector3(cell.x * TILE + rng.randi_range(2, 13), cell.y * TILE + rng.randi_range(3, 11), rng.randf()))


func _wall_faces(cells: Rect2i, floor_cells: Dictionary[Vector2i, bool], walls: TileMapLayer) -> Array[Vector2i]:
	var faces: Array[Vector2i] = []
	for x: int in range(cells.position.x, cells.end.x):
		for y: int in range(cells.position.y, cells.end.y):
			var cell: Vector2i = Vector2i(x, y)
			if walls.get_cell_source_id(cell) != -1 and floor_cells.has(cell + Vector2i(0, 1)):
				faces.append(cell)
	return faces


func _vent(at: Vector2) -> CPUParticles2D:
	var vent: CPUParticles2D = CPUParticles2D.new()
	vent.position = at
	vent.amount = STEAM_PARTICLES
	vent.lifetime = 2.2
	vent.emitting = false
	vent.texture = Vfx.light_texture()
	vent.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	vent.emission_rect_extents = Vector2(3, 1)
	vent.direction = Vector2(0.15, -1.0)
	vent.spread = 18.0
	vent.gravity = Vector2(1.5, -4.0)
	vent.initial_velocity_min = 6.0
	vent.initial_velocity_max = 11.0
	vent.scale_amount_min = 0.18
	vent.scale_amount_max = 0.3
	var grow: Curve = Curve.new()
	grow.add_point(Vector2(0.0, 0.4))
	grow.add_point(Vector2(1.0, 1.0))
	vent.scale_amount_curve = grow
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color(STEAM, 0.0))
	ramp.set_color(1, Color(STEAM, 0.0))
	ramp.add_point(0.25, STEAM)
	vent.color_ramp = ramp
	vent.z_as_relative = false
	vent.z_as_relative = false
	vent.z_index = Vfx.Z_FX
	add_child(vent)
	return vent


# --- drawing ----------------------------------------------------------------------------------------

func _draw() -> void:
	for track: Dictionary in tracks:
		_draw_track(track)
	for puddle: Rect2 in puddles:
		_draw_puddle(puddle)
	for spark: Vector3 in sparks:
		_draw_spark(spark)


func _draw_track(track: Dictionary) -> void:
	var from: Vector2 = track["from"] as Vector2
	var to: Vector2 = track["to"] as Vector2
	var vertical: bool = track["vertical"] as bool
	var gaps: PackedInt32Array = track["gaps"] as PackedInt32Array
	var count: int = int((to - from).length() / TILE) + 1
	for k: int in count:
		var at: Vector2 = from + (Vector2(0, k * TILE) if vertical else Vector2(k * TILE, 0))
		if k in gaps:
			continue
		# Two sleepers per tile, across the track.
		for s: int in 2:
			var r: Rect2 = Rect2(at + Vector2(2, 3 + s * 8), Vector2(12, 3)) if vertical else Rect2(at + Vector2(3 + s * 8, 2), Vector2(3, 12))
			draw_rect(r, SLEEPER)
			draw_rect(Rect2(r.position + (Vector2(0, 2) if vertical else Vector2(2, 0)), Vector2(12, 1) if vertical else Vector2(1, 12)), SLEEPER_DARK)
	# Rails run unbroken over the sleepers, rusting in patches.
	var span: Vector2 = to - from + Vector2(TILE, TILE)
	for offset: int in [4, 11]:
		var rail: Rect2 = Rect2(from + Vector2(offset, 0), Vector2(1, span.y)) if vertical else Rect2(from + Vector2(0, offset), Vector2(span.x, 1))
		var shade: Rect2 = Rect2(rail.position + Vector2(1, 0), rail.size) if vertical else Rect2(rail.position + Vector2(0, 1), rail.size)
		draw_rect(shade, RAIL_SHADOW)
		draw_rect(rail, RAIL)
		for k: int in count:
			if (k * 7 + offset) % 5 == 0:
				var at: Vector2 = rail.position + (Vector2(0, k * TILE + 5) if vertical else Vector2(k * TILE + 5, 0))
				draw_rect(Rect2(at, Vector2(1, 4) if vertical else Vector2(4, 1)), RAIL_RUST)


func _draw_puddle(r: Rect2) -> void:
	var c: Vector2 = r.get_center()
	var rx: float = r.size.x * 0.5
	var ry: float = r.size.y * 0.5
	_ellipse(c, rx, ry, WATER_EDGE)
	_ellipse(c + Vector2(0, 0.5), rx - 1.5, ry - 1.5, WATER)
	# The far lip of the puddle catches the light; the near half mirrors the dark ceiling.
	draw_rect(Rect2(Vector2(roundf(c.x - rx * 0.55), roundf(c.y - ry + 1.0)), Vector2(roundf(rx * 1.1), 1)), WATER_LIP)
	_ellipse(c + Vector2(0, ry * 0.45), rx * 0.7, ry * 0.3, Color(0.05, 0.07, 0.1, 0.5))
	# The shine: a short bright streak sliding slowly across, as if the light above wavers.
	var slide: float = fmod(_time * 6.0 + r.position.x, r.size.x * 0.8) - r.size.x * 0.4
	var y: float = c.y - ry * 0.3
	draw_rect(Rect2(Vector2(roundf(c.x + slide - 4.0), roundf(y)), Vector2(8, 1)), WATER_SHINE)
	draw_rect(Rect2(Vector2(roundf(c.x + slide - 1.0), roundf(y - 1.0)), Vector2(3, 1)), Color(1, 1, 1, 0.8))
	draw_rect(Rect2(Vector2(roundf(c.x - slide * 0.5 - 1.0), roundf(y + 2.0)), Vector2(3, 1)), Color(WATER_SHINE, 0.4))


func _draw_spark(spark: Vector3) -> void:
	# A twinkle: off most of the time, then a small cross flares and fades.
	var t: float = fmod(_time * 0.6 + spark.z, 1.0)
	if t > 0.35:
		return
	var power: float = sin(t / 0.35 * PI)
	var col: Color = SPARK_GOLD if int(spark.z * 10.0) % 3 == 0 else SPARK_COLD
	var at: Vector2 = Vector2(spark.x, spark.y)
	draw_rect(Rect2(at, Vector2.ONE), Color(col, power))
	if power > 0.3:
		for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			draw_rect(Rect2(at + d, Vector2.ONE), Color(col, power * 0.7))
	if power > 0.7:
		for d: Vector2 in [Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2)]:
			draw_rect(Rect2(at + d, Vector2.ONE), Color(col, power * 0.4))


func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	for y: int in range(int(-ry), int(ry) + 1):
		var half: float = rx * sqrt(maxf(0.0, 1.0 - float(y * y) / (ry * ry)))
		if half < 0.5:
			continue
		draw_rect(Rect2(Vector2(roundf(c.x - half), c.y + y), Vector2(roundf(half * 2.0), 1)), col)
