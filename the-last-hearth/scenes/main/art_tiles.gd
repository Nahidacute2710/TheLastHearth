class_name ArtTiles
extends TileMapLayer
## Lô Art Thử Nghiệm: paints the new tileset over a placeholder TileMapLayer (its parent), cell for
## cell, choosing each tile from the neighbours (wall top with edges, wall face above the floor,
## floor shaded under a wall, a few floor variants so the floor does not repeat). It has no physics
## and no navigation; the placeholder layer keeps all of that and is only hidden (self_modulate).
## The atlas layout below matches tools/pixel_art/draw_mine_tiles.py.

const NODE_NAME: StringName = &"ArtTiles"
const SOURCE_ID: int = 0
const COLS: int = 8
## Plain floor variants and how often each is picked.
const FLOOR_PLAIN: Array[int] = [0, 1, 2, 3]
const FLOOR_WEIGHTS: Array[int] = [6, 3, 3, 2]
## Ash patch, pebbles, crack, small rubble: on about 1 floor cell in 9.
const FLOOR_DECOR: Array[int] = [4, 5, 6, 7]
const DECOR_CHANCE: int = 11
## Floor right under a wall face (darker strip at the top).
const FLOOR_SHADOW: Array[int] = [8, 9]
## Wall top: 16 + mask of open sides (N = 1, E = 2, W = 4).
const WALL_TOP: int = 16
## Wall face: 24 + mask of open ends (E = 1, W = 2); 28 + mask = face with a timber prop.
const WALL_FACE: int = 24
const WALL_FACE_BEAM: int = 28
const BEAM_EVERY: int = 5

var _source: TileMapLayer = null
var _pending: bool = false


## Links to the placeholder layer `source` (the parent) and the new `art_tile_set`.
func setup(source: TileMapLayer, art_tile_set: TileSet) -> void:
	name = NODE_NAME
	_source = source
	tile_set = art_tile_set
	collision_enabled = false
	navigation_enabled = false
	_source.changed.connect(_queue_rebuild)
	var walls: TileMapLayer = _walls_layer()
	if walls != null and walls != _source:
		walls.changed.connect(_queue_rebuild)


## Repaints every cell from the placeholder layers.
func rebuild() -> void:
	_pending = false
	clear()
	if _source == null or not is_instance_valid(_source):
		return
	var walls: TileMapLayer = _walls_layer()
	var is_walls: bool = walls == _source
	for cell: Vector2i in _source.get_used_cells():
		var index: int = wall_tile(walls, cell) if is_walls else floor_tile(walls, cell)
		if index >= 0:
			set_cell(cell, SOURCE_ID, Vector2i(index % COLS, index / COLS))


## Atlas index of a wall cell (-1 = not a wall).
static func wall_tile(walls: TileMapLayer, cell: Vector2i) -> int:
	if not _is_wall(walls, cell):
		return -1
	if not _is_wall(walls, cell + Vector2i.DOWN):
		var ends: int = (1 if not _is_wall(walls, cell + Vector2i.RIGHT) else 0) \
			| (2 if not _is_wall(walls, cell + Vector2i.LEFT) else 0)
		var beam: bool = ends == 0 and _hash(cell) % BEAM_EVERY == 0
		return (WALL_FACE_BEAM if beam else WALL_FACE) + ends
	var open: int = (1 if not _is_wall(walls, cell + Vector2i.UP) else 0) \
		| (2 if not _is_wall(walls, cell + Vector2i.RIGHT) else 0) \
		| (4 if not _is_wall(walls, cell + Vector2i.LEFT) else 0)
	return WALL_TOP + open


## Atlas index of a floor cell (-1 = covered by a wall, the wall layer paints it).
static func floor_tile(walls: TileMapLayer, cell: Vector2i) -> int:
	if _is_wall(walls, cell):
		return -1
	var h: int = _hash(cell)
	if _is_wall(walls, cell + Vector2i.UP):
		return FLOOR_SHADOW[h % FLOOR_SHADOW.size()]
	if h % 100 < DECOR_CHANCE:
		return FLOOR_DECOR[(h / 100) % FLOOR_DECOR.size()]
	var total: int = 0
	for w: int in FLOOR_WEIGHTS:
		total += w
	var pick: int = (h / 7) % total
	for i: int in FLOOR_PLAIN.size():
		pick -= FLOOR_WEIGHTS[i]
		if pick < 0:
			return FLOOR_PLAIN[i]
	return FLOOR_PLAIN[0]


func _queue_rebuild() -> void:
	if _pending or not visible:
		return
	_pending = true
	rebuild.call_deferred()


func _walls_layer() -> TileMapLayer:
	if _source == null:
		return null
	if _source.name == &"Walls":
		return _source
	return _source.get_parent().get_node_or_null(^"Walls") as TileMapLayer


static func _is_wall(walls: TileMapLayer, cell: Vector2i) -> bool:
	return walls != null and walls.get_cell_source_id(cell) != -1


## Stable per-cell number, so the same room always looks the same.
static func _hash(cell: Vector2i) -> int:
	return absi((cell.x * 73856093) ^ (cell.y * 19349663) ^ 0x5bd1e995) % 1000003
