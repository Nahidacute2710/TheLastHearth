class_name AntlerArena
extends Node2D
## C5.2: the props of the Ash Antler's clearing and what they teach. Six lanterns (Ysolde's marks)
## stand around the edge, each a light in the Ash Fog while lit; four dry trees stand inside.
## It also draws the guide lines the loops need: in phase 1 a dotted trail from Maren to the
## nearest dark lantern, in phase 2 dotted lines from the Antler through each standing tree (stand
## behind one), in phase 3 the lit lanterns' islands. Built by the Antler on its first frame.

const LANTERN_SCENE: PackedScene = preload("res://scenes/dungeon/lantern.tscn")
const TRAIL: Color = Color(1.0, 0.85, 0.45, 0.75)
const TREE_TRAIL: Color = Color(1.0, 0.5, 0.2, 0.6)
const LIGHT_PREFIX: String = "antler_lantern_%d"

enum Guide { NONE, LANTERNS, TREES, ISLANDS }

var boss: Node2D = null
var player: Node2D = null
var fog: AshFog = null
var light_radius: float = 56.0
var guide: Guide = Guide.NONE

var _lanterns: Array = []
var _trees: Array = []


func _ready() -> void:
	z_index = AshFog.ABOVE_FOG_Z


func build(rect: Rect2, lantern_count: int, tree_count: int) -> void:
	var center: Vector2 = rect.get_center()
	var half: Vector2 = rect.size * 0.5 - Vector2(14.0, 14.0)
	for i: int in lantern_count:
		var angle: float = -PI * 0.5 + TAU * float(i) / float(lantern_count)
		var lantern: Lantern = LANTERN_SCENE.instantiate() as Lantern
		lantern.name = "ArenaLantern%d" % i
		lantern.coal_cost = 0
		get_parent().add_child(lantern)
		lantern.global_position = center + Vector2(cos(angle) * half.x, sin(angle) * half.y)
		lantern.light(true)
		_lanterns.append(lantern)
	var tree_spots: Array[Vector2] = [Vector2(-0.3, -0.25), Vector2(0.3, -0.25), Vector2(-0.3, 0.3), Vector2(0.3, 0.3)]
	for i: int in mini(tree_count, tree_spots.size()):
		var tree: DeadTree = DeadTree.new()
		tree.name = "DeadTree%d" % i
		get_parent().add_child(tree)
		tree.global_position = center + tree_spots[i] * rect.size
		_trees.append(tree)


## Arena lanterns still in the level (freed ones dropped first, BUG-002).
func get_lanterns() -> Array[Lantern]:
	var out: Array[Lantern] = []
	for lantern: Variant in _lanterns:
		if is_instance_valid(lantern) and not (lantern as Node).is_queued_for_deletion():
			out.append(lantern as Lantern)
	return out


func lit_lanterns() -> Array[Lantern]:
	return get_lanterns().filter(func(l: Lantern) -> bool: return l.is_lit)


func dark_lanterns() -> Array[Lantern]:
	return get_lanterns().filter(func(l: Lantern) -> bool: return not l.is_lit)


func lit_spots() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for lantern: Lantern in lit_lanterns():
		out.append(lantern.global_position)
	return out


## Puts out `count` lit lanterns on one side of the clearing: one picked by `rng`, then its nearest
## lit neighbours (a roar blows out one side, so the dark ones are reachable together).
func snuff(count: int, rng: RandomNumberGenerator) -> Array[Lantern]:
	var lit: Array[Lantern] = lit_lanterns()
	var out: Array[Lantern] = []
	if lit.is_empty() or count <= 0:
		return out
	var first: Lantern = lit[rng.randi() % lit.size()]
	lit.sort_custom(func(a: Lantern, b: Lantern) -> bool:
		return a.global_position.distance_to(first.global_position) < b.global_position.distance_to(first.global_position))
	for lantern: Lantern in lit:
		if out.size() >= count:
			break
		if lantern.snuff():
			out.append(lantern)
	return out


func get_trees() -> Array[DeadTree]:
	var out: Array[DeadTree] = []
	for tree: Variant in _trees:
		if is_instance_valid(tree) and not (tree as Node).is_queued_for_deletion():
			out.append(tree as DeadTree)
	return out


func standing_trees() -> Array[DeadTree]:
	return get_trees().filter(func(t: DeadTree) -> bool: return t.standing)


func tree_rids() -> Array[RID]:
	var out: Array[RID] = []
	for tree: DeadTree in standing_trees():
		out.append(tree.get_rid())
	return out


func raise_trees() -> void:
	for tree: DeadTree in get_trees():
		tree.rise()


## Every arena lantern lit again (the Antler fell: the clearing is safe).
func light_all() -> void:
	for lantern: Lantern in dark_lanterns():
		lantern.light(true)


func clear_lights() -> void:
	if fog == null:
		return
	for i: int in _lanterns.size():
		fog.set_light(StringName(LIGHT_PREFIX % i), Vector2.ZERO, 0.0)


func _process(_delta: float) -> void:
	if fog != null:
		for i: int in _lanterns.size():
			var lantern: Variant = _lanterns[i]
			var on: bool = is_instance_valid(lantern) and (lantern as Lantern).is_lit
			fog.set_light(StringName(LIGHT_PREFIX % i), (lantern as Node2D).global_position if on else Vector2.ZERO, light_radius if on else 0.0)
	queue_redraw()


func _draw() -> void:
	if player == null or not is_instance_valid(player):
		return
	match guide:
		Guide.LANTERNS:
			var nearest: Lantern = null
			for lantern: Lantern in dark_lanterns():
				if nearest == null or lantern.global_position.distance_to(player.global_position) < nearest.global_position.distance_to(player.global_position):
					nearest = lantern
			if nearest != null:
				_dotted(player.global_position, nearest.global_position, TRAIL)
		Guide.TREES:
			if boss != null and is_instance_valid(boss):
				for tree: DeadTree in standing_trees():
					var beyond: Vector2 = tree.global_position + boss.global_position.direction_to(tree.global_position) * 28.0
					_dotted(boss.global_position, beyond, TREE_TRAIL)


func _dotted(from: Vector2, to: Vector2, color: Color) -> void:
	var a: Vector2 = to_local(from)
	var b: Vector2 = to_local(to)
	var length: float = a.distance_to(b)
	var d: float = 0.0
	while d < length:
		draw_circle(a.lerp(b, d / length), 1.0, color)
		d += 7.0
