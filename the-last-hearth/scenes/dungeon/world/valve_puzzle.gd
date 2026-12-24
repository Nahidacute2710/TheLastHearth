class_name ValvePuzzle
extends Node2D
## Steam valves of 2-10 (C2, MINE_LEVEL_DESIGN.md §3.2). Three valves, three gauges on a ring:
## turning valve i raises gauge i by 1 and lowers both other gauges by 1. All gauges on green (2)
## solves it (one answer in 4 turns: II, I, III, II). A gauge leaving 0..4 vents steam: a red
## ring for STEAM_WARNING s, then 1 damage inside, and the gauges go back to the start.

signal solved

const START: Array[int] = [4, 2, 4]
const GREEN: int = 2
const TOP: int = 4
const STEAM_WARNING: float = 0.8
const STEAM_RADIUS: float = 40.0

@export var flag_id: StringName = &""
@export var reward_flag: StringName = &""
@export var valve_offsets: PackedVector2Array = [Vector2(-40, 0), Vector2(0, 0), Vector2(40, 0)]
@export var gauge_offset: Vector2 = Vector2(0, -44)

var gauges: Array[int] = START.duplicate()
var _steam_left: float = -1.0


func _ready() -> void:
	for i: int in valve_offsets.size():
		var area: Interactable = WorldProp.make_interactable(self, 14.0, &"PROMPT_TURN_VALVE")
		area.position = valve_offsets[i]
		area.interacted.connect(func(_actor: Node2D) -> void: turn(i))
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _steam_left < 0.0:
		return
	_steam_left -= delta
	if _steam_left < 0.0:
		_vent()
	queue_redraw()


func is_solved() -> bool:
	return GameState.world.has(flag_id)


## Pure rule: gauges after turning valve `index` (values may leave 0..TOP: that is a failure).
static func apply_turn(values: Array[int], index: int) -> Array[int]:
	var result: Array[int] = values.duplicate()
	for i: int in result.size():
		result[i] += 1 if i == index else -1
	return result


static func is_out_of_range(values: Array[int]) -> bool:
	return values.any(func(v: int) -> bool: return v < 0 or v > TOP)


static func is_green(values: Array[int]) -> bool:
	return values.all(func(v: int) -> bool: return v == GREEN)


func turn(index: int) -> void:
	if is_solved() or _steam_left >= 0.0:
		return
	gauges = apply_turn(gauges, index)
	EventBus.sfx_requested.emit(&"lever")
	if is_out_of_range(gauges):
		_steam_left = STEAM_WARNING
		EventBus.sfx_requested.emit(&"enemy_windup")
	elif is_green(gauges):
		GameState.world.set_flag(flag_id)
		GameState.world.set_flag(reward_flag)
		EventBus.sfx_requested.emit(&"puzzle_solved")
		EventBus.toast_requested.emit(tr(&"TOAST_PUZZLE_SOLVED"))
		solved.emit()
	queue_redraw()


func is_venting() -> bool:
	return _steam_left >= 0.0


func _vent() -> void:
	_steam_left = -1.0
	gauges = START.duplicate()
	EventBus.sfx_requested.emit(&"puzzle_fail")
	var level: Level = SceneRouter.get_current_level()
	var player: Player = level.get_player() if level != null else null
	if player != null and player.global_position.distance_to(global_position) <= STEAM_RADIUS:
		var hurtbox: HurtboxComponent = player.find_child("Hurtbox", true, false) as HurtboxComponent
		if hurtbox != null:
			hurtbox.receive_hit(1, (player.global_position - global_position).normalized() * 80.0, self)


func _needle_color(good: bool, on_dial: bool) -> Color:
	if on_dial:
		return Color(0.18, 0.45, 0.16) if good else Vfx.EMBER_RED
	return Color(0.4, 0.9, 0.4) if good else Color(0.95, 0.5, 0.3)


func _draw() -> void:
	if _steam_left >= 0.0:
		var t: float = 1.0 - _steam_left / STEAM_WARNING
		draw_circle(Vector2.ZERO, STEAM_RADIUS, Color(1.0, 0.25, 0.2, 0.15 + 0.25 * t))
		draw_arc(Vector2.ZERO, STEAM_RADIUS, 0.0, TAU, 32, Color(1.0, 0.3, 0.2, 0.8), 1.0)
	for i: int in valve_offsets.size():
		var at: Vector2 = valve_offsets[i]
		if not ArtStyle.draw(self, "res://assets/environments/mine/env_valve_%d.png" % (i + 1), at + Vector2(-12, -14)):
			draw_circle(at, 6.0, Color(0.55, 0.3, 0.25))
			draw_line(at + Vector2(-6, 0), at + Vector2(6, 0), Color(0.8, 0.75, 0.7), 2.0)
			for n: int in i + 1:
				draw_rect(Rect2(at + Vector2(-4 + n * 3, 9), Vector2(2, 4)), Color(0.85, 0.8, 0.7))
		var g: Vector2 = gauge_offset + Vector2((i - 1) * 18, 0)
		var dial: bool = ArtStyle.draw(self, "res://assets/environments/mine/env_gauge.png", g + Vector2(-12, -12))
		if not dial:
			draw_circle(g, 8.0, Color(0.15, 0.14, 0.13))
		var value: int = clampi(gauges[i] if not is_solved() else GREEN, 0, TOP)
		var angle: float = PI + PI * float(value) / float(TOP)
		draw_line(g, g + Vector2.RIGHT.rotated(angle) * 7.0, _needle_color(value == GREEN, dial), 2.0)
		draw_circle(g + Vector2.RIGHT.rotated(PI * 1.5) * 9.0, 1.5, Color(0.3, 0.8, 0.35))
