class_name MirrorPuzzle
extends Node2D
## Gương Lửa (C6, RUINS_DESIGN.md §3.2, on the main path): one hearth still has red embers. Four
## bronze mirrors turn by 45° (E); the beam of firelight must reach the stone eye. The beam is always
## drawn as far as it gets, so every turn answers at once. A burning Root Torch at a mirror is a
## second source there: the beam starts from that mirror.
## Mirror angles: 0 "—", 1 "/", 2 "|", 3 "\". Saved as base 4 in `<flag_id>_state`.

signal solved

const SOURCE: Vector2 = Vector2(-136, -48)
const MIRRORS: Array[Vector2] = [Vector2(-56, -48), Vector2(-56, 40), Vector2(48, 40), Vector2(48, -32)]
const EYE: Vector2 = Vector2(136, -32)
const START: Array[int] = [0, 1, 2, 0]
const SOLUTION: Array[int] = [3, 3, 1, 1]
## The way the beam comes into each mirror when all before it are right (for a torch at that mirror).
const INCOMING: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1)]
const TORCH_REACH: float = 28.0
const BEAM_END: float = 400.0
const BOUNDS: Rect2 = Rect2(-176, -116, 352, 212)
const TORCH_GROUP: StringName = &"root_torches"

@export var flag_id: StringName = &""
@export var reward_flag: StringName = &""
@export var second_flag: StringName = &""
@export var reward_warmth: int = 15

var angles: Array[int] = []
var _torch_at: int = -1


func _ready() -> void:
	angles = _load_angles()
	Vfx.make_emissive(self)
	for i: int in MIRRORS.size():
		_add_body(MIRRORS[i], Vector2(12, 8))
		var area: Interactable = WorldProp.make_interactable(self, 18.0, &"PROMPT_TURN_MIRROR")
		area.position = MIRRORS[i]
		area.interacted.connect(func(_actor: Node2D) -> void: turn(i))
	_add_body(SOURCE + Vector2(-8, 0), Vector2(20, 14))
	_add_body(EYE + Vector2(6, 0), Vector2(16, 14))
	LightPool.attach(self, SOURCE, 48.0, Vfx.FIRE_ORANGE, 0.6)
	ArtStyle.watch(self)


func is_solved() -> bool:
	return GameState.world.has(flag_id)


## Pure rule: how a beam going `direction` leaves a mirror at `angle` (ZERO = it stops there).
static func reflect(direction: Vector2i, angle: int) -> Vector2i:
	match angle:
		1:
			return Vector2i(-direction.y, -direction.x)
		3:
			return Vector2i(direction.y, direction.x)
		0:
			return direction if direction.y == 0 else Vector2i.ZERO
		_:
			return direction if direction.x == 0 else Vector2i.ZERO


## Pure rule: the points of the beam from `from` going `direction`; the last one is EYE when it hits.
static func trace(state: Array[int], from: Vector2 = SOURCE, direction: Vector2i = Vector2i(1, 0)) -> PackedVector2Array:
	var points: PackedVector2Array = [from]
	var at: Vector2 = from
	for step: int in 12:
		var best: int = -1
		var best_distance: float = BEAM_END
		for i: int in MIRRORS.size() + 1:
			var spot: Vector2 = MIRRORS[i] if i < MIRRORS.size() else EYE
			var along: float = (spot - at).dot(Vector2(direction))
			var across: float = absf((spot - at).dot(Vector2(-direction.y, direction.x)))
			if along > 1.0 and across < 1.0 and along < best_distance:
				best = i
				best_distance = along
		if best < 0:
			var far: Vector2 = at + Vector2(direction) * BEAM_END
			points.append(far.clamp(BOUNDS.position, BOUNDS.end))
			return points
		if best == MIRRORS.size():
			points.append(EYE)
			return points
		at = MIRRORS[best]
		points.append(at)
		direction = reflect(direction, state[best])
		if direction == Vector2i.ZERO:
			return points
	return points


static func reaches_eye(points: PackedVector2Array) -> bool:
	return points[points.size() - 1] == EYE


func turn(index: int) -> void:
	if is_solved():
		return
	angles[index] = (angles[index] + 1) % 4
	EventBus.sfx_requested.emit(&"lever")
	GameState.world.set_flag(_state_flag(), _pack() + 1)
	_check()


func _physics_process(_delta: float) -> void:
	if is_solved():
		return
	var near: int = _torch_mirror()
	if near != _torch_at:
		_torch_at = near
		if near >= 0 and GameState.is_skill_awakened(&"root_torch"):
			# Awakened torch (§7.2): its fire turns every mirror by itself.
			angles = SOLUTION.duplicate()
		_check()


func _check() -> void:
	queue_redraw()
	if reaches_eye(trace(angles)) or (_torch_at >= 0 and reaches_eye(_torch_beam())):
		_solve()


func _torch_beam() -> PackedVector2Array:
	var direction: Vector2i = reflect(INCOMING[_torch_at], angles[_torch_at])
	return trace(angles, MIRRORS[_torch_at], direction) if direction != Vector2i.ZERO else PackedVector2Array([MIRRORS[_torch_at]])


## Index of the mirror a burning Root Torch stands at, -1 = none.
func _torch_mirror() -> int:
	for node: Node in get_tree().get_nodes_in_group(TORCH_GROUP):
		if not bool(node.call(&"is_burning")):
			continue
		for i: int in MIRRORS.size():
			if (node as Node2D).global_position.distance_to(global_position + MIRRORS[i]) <= TORCH_REACH:
				return i
	return -1


func _solve() -> void:
	if is_solved():
		return
	GameState.world.set_flag(_state_flag(), _pack() + 1)
	GameState.world.set_flag(flag_id)
	GameState.world.set_flag(second_flag)
	GameState.world.set_flag(reward_flag)
	if reward_warmth > 0:
		GameState.add_warmth(reward_warmth)
	EventBus.sfx_requested.emit(&"puzzle_solved")
	EventBus.toast_requested.emit(tr(&"TOAST_PUZZLE_SOLVED"))
	EventBus.toast_requested.emit(tr(&"TOAST_CHEST_FOUND") % tr(&"ITEM_KEY_STOREROOM"))
	solved.emit()
	queue_redraw()


func _state_flag() -> StringName:
	return StringName(String(flag_id) + "_state")


func _pack() -> int:
	var value: int = 0
	for i: int in angles.size():
		value += angles[i] << (2 * i)
	return value


func _load_angles() -> Array[int]:
	var value: int = GameState.world.get_value(_state_flag())
	if value == 0:
		return START.duplicate()
	var state: Array[int] = []
	for i: int in MIRRORS.size():
		state.append(((value - 1) >> (2 * i)) & 3)
	return state


func _add_body(at: Vector2, size: Vector2) -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	body.add_child(shape)
	body.position = at
	add_child(body)


func _draw() -> void:
	if not ArtStyle.draw(self, "res://assets/environments/ruins/env_ruins_furnace_lit.png", SOURCE + Vector2(-32, -26)):
		draw_rect(Rect2(SOURCE + Vector2(-18, -10), Vector2(20, 18)), Color(0.5, 0.5, 0.55))
		draw_circle(SOURCE + Vector2(-6, 0), 5.0, Color(1.0, 0.45, 0.2))
	var seen: bool = is_solved()
	if not ArtStyle.draw(self, "res://assets/environments/ruins/env_ruins_eye_%s.png" % ("open" if seen else "shut"), EYE + Vector2(-10, -26)):
		draw_rect(Rect2(EYE + Vector2(-2, -12), Vector2(16, 22)), Color(0.5, 0.5, 0.55))
		draw_circle(EYE + Vector2(4, 0), 5.0, Color(1.0, 0.8, 0.4) if seen else Color(0.2, 0.2, 0.25))
	for i: int in MIRRORS.size():
		var angle: float = [0.0, -PI * 0.25, PI * 0.5, PI * 0.25][angles[i]]
		var arm: Vector2 = Vector2.from_angle(angle) * 11.0
		draw_rect(Rect2(MIRRORS[i] + Vector2(-2, -2), Vector2(4, 10)), Color(0.35, 0.28, 0.22))
		draw_line(MIRRORS[i] - arm, MIRRORS[i] + arm, Color(0.35, 0.2, 0.12), 5.0)
		draw_line(MIRRORS[i] - arm, MIRRORS[i] + arm, Color(0.95, 0.7, 0.4), 3.0)
	_draw_beam(trace(angles))
	if _torch_at >= 0 and not seen:
		_draw_beam(_torch_beam())


func _draw_beam(points: PackedVector2Array) -> void:
	if points.size() < 2:
		return
	if GameSettings.flashes_reduced:
		draw_polyline(points, Color(0.2, 0.08, 0.04), 5.0)
	else:
		draw_polyline(points, Color(1.0, 0.5, 0.15, 0.3), 7.0)
	draw_polyline(points, Color(1.0, 0.72, 0.3), 2.0)
