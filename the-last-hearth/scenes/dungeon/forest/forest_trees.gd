class_name ForestTrees
extends Node2D
## A10: the trees of the Ash Forest. The walls of the forest are thickets; this plants drawn trees,
## stumps, brush and fallen trunks on the wall cells, so a wall reads as a clump of trees with an
## uneven outline instead of a block. Pictures only: the walls keep their collision, every trunk
## stands on a wall cell, and everything here is drawn under the entities, so no crown ever hides a
## creature, an item or a warning. The same trees are drawn once more, dim, over the Ash Fog
## (`add_shapes_to`): in the dark Maren sees where the trees and the paths are, and nothing else.
## "Mới" only. Added by AshForest.

## Cells of the atlas (tools/pixel_art/draw_forest_trees.py). 0..5 = trees, tall to short.
enum Kind { TREE_TALL, TREE_MID, TREE_BROAD, TREE_SMALL, TREE_YOUNG, TREE_LOW, STUMP, BRUSH_A, BRUSH_B, FALLEN_A, FALLEN_B, STUMP_FLIPPED }

const ART: String = "res://assets/environments/forest/env_forest_trees_f%d.png"
const CELL: Vector2 = Vector2(48, 64)
const COLS: int = 6
## The foot of the drawing inside its cell.
const FOOT: Vector2 = Vector2(24, 61)
const TILE: int = 16
## Trees are drawn in patches of this many tiles, so patches off the screen cost nothing.
const PATCH: Vector2i = Vector2i(24, 16)
## Height (px) of each kind; the crown may rise this far past the north edge of its thicket.
const HEIGHTS: Array[float] = [50.0, 42.0, 44.0, 34.0, 30.0, 27.0, 16.0, 13.0, 13.0, 14.0, 14.0, 16.0]
const MAX_RISE: float = 24.0
## Trees inside a thicket: on this many cells in 100 (the open front gets its own row).
## Fainter than the trunks in front of it, so the trees stand out.
const MASS: Color = Color(0.0, 0.0, 0.0, 0.62)
const INNER_CHANCE: int = 42
## And on this many of the cells along its sides.
const SIDE_CHANCE: int = 80

## One planted thing: {"kind": Kind, "at": Vector2 (foot, px), "flip": bool}.
var planted: Array[Dictionary] = []

var _walls: TileMapLayer = null
var _art_path: String = ""
var _shapes: Node2D = null


## A patch of trees; `shapes` = the dim copy over the fog, which also shows the thicket's ground.
class Patch extends Node2D:
	var trees: Array[Dictionary] = []
	var cells: Array[Vector2i] = []
	var art_path: String = ""
	var shapes: bool = false
	## Every wall cell of the floor (shared), to know which sides are open.
	var walls: Dictionary[Vector2i, bool] = {}

	func _draw() -> void:
		var art: Texture2D = ArtStyle.texture(art_path)
		if art == null:
			return
		if shapes:
			for cell: Vector2i in cells:
				_draw_mass(cell)
		for tree: Dictionary in trees:
			var kind: int = tree["kind"]
			var source: Rect2 = Rect2(Vector2(kind % COLS, kind / COLS) * CELL, CELL)
			var at: Vector2 = (tree["at"] as Vector2) - FOOT
			var size: Vector2 = CELL
			if tree["flip"]:
				size.x = -size.x
			draw_texture_rect_region(art, Rect2(at, size), source)

	## The dark ground of a thicket cell: whole inside, frayed on the sides that open on a path.
	func _draw_mass(cell: Vector2i) -> void:
		var open_up: bool = not walls.has(cell + Vector2i.UP)
		var open_down: bool = not walls.has(cell + Vector2i.DOWN)
		var open_left: bool = not walls.has(cell + Vector2i.LEFT)
		var open_right: bool = not walls.has(cell + Vector2i.RIGHT)
		var from: Vector2 = Vector2(cell * TILE)
		if not (open_up or open_down or open_left or open_right):
			draw_rect(Rect2(from, Vector2(TILE, TILE)), MASS)
			return
		for i: int in 8:
			var h: int = ForestTrees._hash(cell * 8 + Vector2i(i, 3))
			var top: float = 1.0 + h % 5 if open_up else 0.0
			var bottom: float = 2.0 + (h / 7) % 6 if open_down else 0.0
			if open_left or open_right:
				# Row by row: the side is ragged; the first and last row pull in like a corner.
				var corner: float = 5.0 if (i == 0 and open_up) or (i == 7 and open_down) else 0.0
				var left: float = corner + (h / 50) % 6 if open_left else 0.0
				var right: float = corner + (h / 300) % 6 if open_right else 0.0
				draw_rect(Rect2(from + Vector2(left, i * 2), Vector2(TILE - left - right, 2)), MASS)
				continue
			draw_rect(Rect2(from + Vector2(i * 2, top), Vector2(2, TILE - top - bottom)), MASS)


func setup(walls: TileMapLayer, floor_number: int) -> void:
	name = "ForestTrees"
	_walls = walls
	_art_path = ART % clampi(floor_number, 1, 3)
	EventBus.art_style_changed.connect(func(_use_new: bool) -> void: _apply_style())
	rebuild()


## Puts the dim copy on `fog` with `shape_material` (it follows the fog's own light).
func add_shapes_to(fog: Node2D, shape_material: ShaderMaterial) -> void:
	_shapes = Node2D.new()
	_shapes.name = "TreeShapes"
	_shapes.material = shape_material
	fog.add_child(_shapes)
	rebuild()


## Walls are carved while the level builds, never later: AshForest plants once, after that.
func rebuild() -> void:
	plant()
	_fill(self, false)
	if _shapes != null:
		_fill(_shapes, true)
	_apply_style()


## Fills `planted` from the wall cells: always the same for the same walls.
func plant() -> void:
	planted.clear()
	for cell: Vector2i in _walls.get_used_cells():
		var h: int = _hash(cell)
		if _is_wall(cell + Vector2i.DOWN):
			var narrow: bool = not (_is_wall(cell + Vector2i.LEFT) and _is_wall(cell + Vector2i.RIGHT))
			if h % 100 < (SIDE_CHANCE if narrow else INNER_CHANCE):
				_plant(cell, Vector2(2 + (h / 100) % 12, 5 + (h / 1300) % 10), h, false)
			continue
		# The open front: one or two feet per cell, never on a line.
		_plant(cell, Vector2(1 + (h / 100) % 8, 9 + (h / 900) % 6), h, true)
		if h % 3 == 0:
			_plant(cell, Vector2(9 + (h / 70) % 6, 11 + (h / 500) % 4), h / 3 + 17, true)
	planted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa: Vector2 = a["at"]
		var pb: Vector2 = b["at"]
		return pa.y < pb.y or (pa.y == pb.y and pa.x < pb.x))


func _plant(cell: Vector2i, inside: Vector2, h: int, front: bool) -> void:
	var at: Vector2 = Vector2(cell * TILE) + inside
	var roll: int = (h / 11) % 100
	var kind: int = (h / 37) % 6
	if roll >= 72:
		kind = [Kind.BRUSH_A, Kind.BRUSH_B, Kind.STUMP, Kind.STUMP_FLIPPED][(h / 53) % 4]
	if front and roll >= 92 and _is_wall(cell + Vector2i.LEFT) and _is_wall(cell + Vector2i.RIGHT):
		kind = Kind.FALLEN_A if h % 2 == 0 else Kind.FALLEN_B
	# How much thicket lies behind the foot: a tall tree needs depth, or it would cover the path.
	var depth: float = inside.y
	var up: Vector2i = cell + Vector2i.UP
	while depth < 60.0 and _is_wall(up):
		depth += TILE
		up += Vector2i.UP
	while kind < Kind.TREE_LOW and HEIGHTS[kind] > depth + MAX_RISE:
		kind += 1
	planted.append({"kind": kind, "at": at, "flip": (h / 7) % 2 == 0})


func _fill(parent: Node2D, shapes: bool) -> void:
	for child: Node in parent.get_children():
		if child is Patch:
			child.queue_free()
	var patches: Dictionary[Vector2i, Patch] = {}
	var walls: Dictionary[Vector2i, bool] = {}
	for tree: Dictionary in planted:
		_patch_for(patches, Vector2i(((tree["at"] as Vector2) / TILE).floor())).trees.append(tree)
	if shapes:
		for cell: Vector2i in _walls.get_used_cells():
			walls[cell] = true
			_patch_for(patches, cell).cells.append(cell)
	var keys: Array[Vector2i] = patches.keys()
	keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	for key: Vector2i in keys:
		var patch: Patch = patches[key]
		patch.art_path = _art_path
		patch.shapes = shapes
		patch.walls = walls
		patch.use_parent_material = shapes
		parent.add_child(patch)
		ArtStyle.watch(patch)


func _patch_for(patches: Dictionary[Vector2i, Patch], cell: Vector2i) -> Patch:
	var key: Vector2i = Vector2i(floori(float(cell.x) / PATCH.x), floori(float(cell.y) / PATCH.y))
	if not patches.has(key):
		patches[key] = Patch.new()
	return patches[key]


func _apply_style() -> void:
	# D2: in style v2 every room is a painting with its own trees.
	visible = ArtStyle.use_new and not ArtStyle.is_v2()
	if _shapes != null:
		_shapes.visible = visible


func _is_wall(cell: Vector2i) -> bool:
	return _walls.get_cell_source_id(cell) != -1


static func _hash(cell: Vector2i) -> int:
	return absi((cell.x * 92837111) ^ (cell.y * 689287499) ^ 0x3c6ef372) % 1000003
