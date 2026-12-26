class_name AntlerArena
extends Node2D
## The clearing of the Ash Antler: four old lamps in its corners, each a light in the Ash Fog while it
## burns, and four dry trees. D2: a ring of light closes round a burning lamp; full, the lamp is
## `ripe` and the Antler falters when he comes near it. A dotted trail leads to the nearest dark lamp.
## Built by the Antler on its first frame.

const LANTERN_SCENE: PackedScene = preload("res://scenes/dungeon/lantern.tscn")
const TRAIL: Color = Color(1.0, 0.85, 0.45, 0.75)
const RIPE: Color = Color(1.0, 0.92, 0.6)
## The lamps stand well inside the clearing.
const SPREAD: float = 0.92
## D3: a lamp warms Maren once in every phase of the fight: stand by it for WARM_TIME.
const WARM_REACH: float = 26.0
const WARM_TIME: float = 1.0
const WARM_HEAL: int = 2
const HEART: Color = Color(1.0, 0.42, 0.36)
const LIGHT_PREFIX: String = "antler_lantern_%d"

var boss: Node2D = null
var player: Node2D = null
var fog: AshFog = null
var light_radius: float = 56.0

var _lanterns: Array = []
var _trees: Array = []
## Seconds each lamp has burned without a break, by instance id.
var _burned: Dictionary = {}
var _ripe_after: float = 8.0
## Lamps (instance ids) that gave their warmth in this phase, and how long Maren stood by one.
var _warmed: Dictionary = {}
var _warm_left: float = WARM_TIME


func _ready() -> void:
	z_index = AshFog.ABOVE_FOG_Z


func build(rect: Rect2, lantern_count: int, tree_count: int) -> void:
	var center: Vector2 = rect.get_center()
	var half: Vector2 = rect.size * 0.5 - Vector2(14.0, 14.0)
	for i: int in lantern_count:
		var angle: float = -PI * 0.75 + TAU * float(i) / float(lantern_count)
		var lantern: Lantern = LANTERN_SCENE.instantiate() as Lantern
		lantern.name = "ArenaLantern%d" % i
		lantern.coal_cost = 0
		get_parent().add_child(lantern)
		lantern.global_position = center + Vector2(cos(angle) * half.x, sin(angle) * half.y) * SPREAD
		if i % 2 == 0:  # some still burn, some do not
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


## Adds `delta` to every burning lamp; the longest burn so far.
func burn_lamps(delta: float, ripe_after: float) -> float:
	_ripe_after = ripe_after
	var best: float = 0.0
	for lamp: Lantern in get_lanterns():
		var id: int = lamp.get_instance_id()
		_burned[id] = float(_burned.get(id, 0.0)) + delta if lamp.is_lit else 0.0
		best = maxf(best, _burned[id])
	return best


func ripe_lamp(near: Vector2, reach: float, ripe_after: float) -> Lantern:
	for lamp: Lantern in lit_lanterns():
		if float(_burned.get(lamp.get_instance_id(), 0.0)) >= ripe_after and lamp.global_position.distance_to(near) <= reach:
			return lamp
	return null


func restart_lamp(lamp: Lantern) -> void:
	_burned[lamp.get_instance_id()] = 0.0


func burned_for(lamp: Lantern) -> float:
	return float(_burned.get(lamp.get_instance_id(), 0.0))


## A new phase: every lamp has warmth to give again.
func renew_warmth() -> void:
	_warmed.clear()


## Burning lamps that can still warm Maren in this phase.
func warm_lamps() -> Array[Lantern]:
	return lit_lanterns().filter(func(l: Lantern) -> bool: return not _warmed.has(l.get_instance_id()))


func _needs_warmth() -> bool:
	if player == null or not is_instance_valid(player) or not player.has_method(&"get_health"):
		return false
	var health: HealthComponent = player.call(&"get_health") as HealthComponent
	return not health.is_dead() and health.current_health < health.max_health


func _warm_maren(delta: float) -> void:
	var by: Lantern = null
	if _needs_warmth():
		for lamp: Lantern in warm_lamps():
			if lamp.global_position.distance_to(player.global_position) <= WARM_REACH:
				by = lamp
	if by == null:
		_warm_left = WARM_TIME
		return
	_warm_left -= delta
	if _warm_left > 0.0:
		return
	_warm_left = WARM_TIME
	_warmed[by.get_instance_id()] = true
	(player.call(&"get_health") as HealthComponent).heal(WARM_HEAL)
	EventBus.sfx_requested.emit(&"hearth_kindle")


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


## BUG-027: a tree somebody stands on stays down, it must not grow through them.
func raise_trees() -> void:
	for tree: DeadTree in get_trees():
		if not _somebody_at(tree.global_position):
			tree.rise()


func _somebody_at(at: Vector2) -> bool:
	for group: StringName in [Player.GROUP, &"enemies"]:
		for node: Node in get_tree().get_nodes_in_group(group):
			var body: Node2D = node as Node2D
			var reach: float = (body as Enemy).get_body_radius() if body is Enemy else 6.0
			if body.global_position.distance_to(at) <= DeadTree.RADIUS + reach + 4.0:
				return true
	return false


## Every arena lantern lit again (the Antler fell: the clearing is safe).
func light_all() -> void:
	for lantern: Lantern in dark_lanterns():
		lantern.light(true)


func clear_lights() -> void:
	if fog == null:
		return
	for i: int in _lanterns.size():
		fog.set_light(StringName(LIGHT_PREFIX % i), Vector2.ZERO, 0.0)


func _physics_process(delta: float) -> void:
	_warm_maren(delta)


func _process(_delta: float) -> void:
	if fog != null:
		for i: int in _lanterns.size():
			var lantern: Variant = _lanterns[i]
			var on: bool = is_instance_valid(lantern) and (lantern as Lantern).is_lit
			fog.set_light(StringName(LIGHT_PREFIX % i), (lantern as Node2D).global_position if on else Vector2.ZERO, light_radius if on else 0.0)
	queue_redraw()


func _draw() -> void:
	for lamp: Lantern in lit_lanterns():
		var share: float = clampf(burned_for(lamp) / _ripe_after, 0.0, 1.0)
		var at: Vector2 = to_local(lamp.global_position)
		draw_arc(at, 15.0, -PI * 0.5, -PI * 0.5 + TAU * share, 28, Color(RIPE if share >= 1.0 else TRAIL, 0.9), 2.0 if share >= 1.0 else 1.0)
	if _needs_warmth():
		for lamp: Lantern in warm_lamps():
			_heart(to_local(lamp.global_position) + Vector2(0.0, -44.0))
	if player == null or not is_instance_valid(player) or boss == null or not is_instance_valid(boss) or not boss.call(&"is_engaged"):
		return
	var nearest: Lantern = null
	for lantern: Lantern in dark_lanterns():
		if nearest == null or lantern.global_position.distance_to(player.global_position) < nearest.global_position.distance_to(player.global_position):
			nearest = lantern
	if nearest != null and lit_lanterns().size() < 2:
		_dotted(player.global_position, nearest.global_position, TRAIL)


## The sign over a lamp that still has warmth for her.
func _heart(at: Vector2) -> void:
	for side: float in [-2.0, 2.0]:
		draw_circle(at + Vector2(side, 0.0), 2.4, HEART)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-4.4, 0.8), at + Vector2(4.4, 0.8), at + Vector2(0.0, 5.6)]), HEART)


func _dotted(from: Vector2, to: Vector2, color: Color) -> void:
	var a: Vector2 = to_local(from)
	var b: Vector2 = to_local(to)
	var length: float = a.distance_to(b)
	var d: float = 0.0
	while d < length:
		draw_circle(a.lerp(b, d / length), 1.0, color)
		d += 7.0
