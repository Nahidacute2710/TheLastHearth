class_name HallRoads
extends RefCounted
## The ways through the tavern hall, round tables, counters and boards: one grid, made once per
## visit. Shared by the people who live there and by the guests (D7). Points are global.

const CELL: float = 16.0
const SIZE: Vector2i = Vector2i(48, 30)
const FOOT: float = 6.0
const ROUND_PEOPLE: float = 14.0
## Just inside the front door, and the threshold people vanish over.
const DOOR_INSIDE: Vector2 = Vector2(448, 440)
const DOOR: Vector2 = Vector2(448, 474)
const META: StringName = &"hall_roads"

var _grid: AStarGrid2D = AStarGrid2D.new()


## The roads of the hall `node` is in; made the first time somebody asks.
static func of(node: Node2D) -> HallRoads:
	var hall: Node = node
	while hall.get_parent() != null and not hall is Level:
		hall = hall.get_parent()
	if not hall.has_meta(META):
		var roads: HallRoads = HallRoads.new()
		roads._survey(node.get_world_2d().direct_space_state)
		hall.set_meta(META, roads)
	return hall.get_meta(META) as HallRoads


## `avoid`: people to go round (D7). When they leave no way at all, the straight one is taken.
func way(from: Vector2, to: Vector2, avoid: PackedVector2Array = []) -> PackedVector2Array:
	var start: Vector2i = _open_cell(from)
	var end: Vector2i = _open_cell(to)
	var shut: Array[Vector2i] = []
	for at: Vector2 in avoid:
		var middle: Vector2i = Vector2i((at / CELL).floor())
		for x: int in range(-1, 2):
			for y: int in range(-1, 2):
				var cell: Vector2i = middle + Vector2i(x, y)
				if cell != start and cell != end and _grid.is_in_boundsv(cell) and not _grid.is_point_solid(cell) and _middle(cell).distance_to(at) < ROUND_PEOPLE:
					_grid.set_point_solid(cell, true)
					shut.append(cell)
	var cells: Array[Vector2i] = _grid.get_id_path(start, end)
	for cell: Vector2i in shut:
		_grid.set_point_solid(cell, false)
	if cells.is_empty() and not shut.is_empty():
		cells = _grid.get_id_path(start, end)
	var out: PackedVector2Array = []
	for cell: Vector2i in cells:
		out.append(_middle(cell))
	# Not back to the middle of the cell one is standing in.
	if out.size() > 1 and from.distance_to(out[1]) <= out[0].distance_to(out[1]) + 4.0:
		out.remove_at(0)
	# The end is not on the grid: no step past it and back.
	if out.size() > 1 and out[-1].distance_to(to) < CELL * 0.75:
		out.remove_at(out.size() - 1)
	out.append(to)
	return out


func _survey(space: PhysicsDirectSpaceState2D) -> void:
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.region = Rect2i(Vector2i.ZERO, SIZE)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	var foot: CircleShape2D = CircleShape2D.new()
	foot.radius = FOOT
	query.shape = foot
	query.collision_mask = 1
	for x: int in SIZE.x:
		for y: int in SIZE.y:
			query.transform = Transform2D(0.0, _middle(Vector2i(x, y)))
			_grid.set_point_solid(Vector2i(x, y), not space.intersect_shape(query, 1).is_empty())


func _middle(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * CELL


func _open_cell(at: Vector2) -> Vector2i:
	var cell: Vector2i = Vector2i((at / CELL).floor())
	for ring: int in 4:
		for x: int in range(-ring, ring + 1):
			for y: int in range(-ring, ring + 1):
				var near: Vector2i = cell + Vector2i(x, y)
				if _grid.is_in_boundsv(near) and not _grid.is_point_solid(near):
					return near
	return cell
