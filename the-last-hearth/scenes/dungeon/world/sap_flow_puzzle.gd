class_name SapFlowPuzzle
extends Node2D
## Sap flow of R2-04 (C5.1, MINE_LEVEL_DESIGN.md §7): sap runs from a bleeding tree through
## channels; four roots (E) open or shut them. Sap must reach the mould without spilling into the
## fire or the pit. Roots grown together (a vine drawn between them) move together: root A also
## flips B, root C also flips D. Everything that sap reaches is drawn flowing, so the board explains
## itself. Sap in the fire hisses and lets an Ash Wisp out (at most every FIRE_COOLDOWN s).

signal solved

enum Root { A, B, C, D }

## Which roots each root flips (itself first).
const FLIPS: Array = [[0, 1], [1], [2, 3], [3]]
const GOAL: Array[bool] = [true, false, true, false]
const SOURCE: Vector2 = Vector2(-96, -32)
const JUNCTION: Vector2 = Vector2(-16, -32)
const FIRE: Vector2 = Vector2(72, -56)
const LOWER: Vector2 = Vector2(-16, 32)
const MOULD: Vector2 = Vector2(80, 32)
const PIT: Vector2 = Vector2(-96, 48)
## Channel per root: [from, to].
const CHANNELS: Array = [[SOURCE, JUNCTION], [JUNCTION, FIRE], [JUNCTION, LOWER], [LOWER, PIT]]
const FILL_TIME: float = 1.5
const FIRE_COOLDOWN: float = 8.0
const SAP: Color = Color(0.75, 0.5, 0.15)
const WISP_SCENE: PackedScene = preload("res://scenes/enemies/ash_wisp.tscn")

@export var flag_id: StringName = &""
@export var reward_flag: StringName = &""
@export var reward_warmth: int = 15

var open: Array[bool] = [false, false, false, false]
var _fill: float = 0.0
var _fire_wait: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	z_index = AshFog.ABOVE_FOG_Z
	for i: int in CHANNELS.size():
		var area: Interactable = WorldProp.make_interactable(self, 14.0, &"PROMPT_TURN_ROOT")
		area.position = root_spot(i)
		area.interacted.connect(func(_actor: Node2D) -> void: turn(i))


func is_solved() -> bool:
	return GameState.world.has(flag_id)


static func root_spot(i: int) -> Vector2:
	var channel: Array = CHANNELS[i]
	return ((channel[0] as Vector2) + (channel[1] as Vector2)) * 0.5


## Pure rule: the roots after turning `root`.
static func flipped(state: Array[bool], root: int) -> Array[bool]:
	var result: Array[bool] = state.duplicate()
	for i: int in FLIPS[root]:
		result[i] = not result[i]
	return result


## Pure rule: where the sap gets with these roots ("mould", "fire", "pit").
static func reached(state: Array[bool]) -> Array[String]:
	var result: Array[String] = []
	if not state[Root.A]:
		return result
	if state[Root.B]:
		result.append("fire")
	if state[Root.C]:
		if state[Root.D]:
			result.append("pit")
		result.append("mould")
	return result


## True when the sap fills the mould and spills nowhere.
static func fills(state: Array[bool]) -> bool:
	var where: Array[String] = reached(state)
	return where.size() == 1 and where[0] == "mould"


func turn(root: int) -> void:
	if is_solved():
		return
	open = flipped(open, root)
	_fill = 0.0
	EventBus.sfx_requested.emit(&"lever")
	queue_redraw()


func _physics_process(delta: float) -> void:
	_time += delta
	_fire_wait = maxf(_fire_wait - delta, 0.0)
	if is_solved():
		return
	var where: Array[String] = reached(open)
	if where.has("fire") and _fire_wait <= 0.0:
		_fire_wait = FIRE_COOLDOWN
		_spill_into_fire()
	if fills(open):
		_fill += delta
		if _fill >= FILL_TIME:
			_solve()
	queue_redraw()


func _spill_into_fire() -> void:
	EventBus.sfx_requested.emit(&"puzzle_fail")
	var wisp: Node2D = WISP_SCENE.instantiate() as Node2D
	var level: Level = SceneRouter.get_current_level()
	if level != null and level.is_ancestor_of(self):
		level.add_enemy.call_deferred(wisp, global_position + FIRE + Vector2(0, -16))
	else:
		get_parent().add_child(wisp)
		wisp.global_position = global_position + FIRE


func _solve() -> void:
	GameState.world.set_flag(flag_id)
	GameState.world.set_flag(reward_flag)
	if reward_warmth > 0:
		GameState.add_warmth(reward_warmth)
	EventBus.sfx_requested.emit(&"puzzle_solved")
	EventBus.toast_requested.emit(tr(&"TOAST_PUZZLE_SOLVED"))
	solved.emit()
	queue_redraw()


func _draw() -> void:
	var state: Array[bool] = GOAL if is_solved() else open
	var flowing: Array[bool] = [state[0], state[0] and state[1], state[0] and state[2], state[0] and state[2] and state[3]]
	_channel(LOWER, MOULD, state[0] and state[2])
	for i: int in CHANNELS.size():
		var channel: Array = CHANNELS[i]
		_channel(channel[0], channel[1], flowing[i])
	# Bleeding tree, fire, pit, mould.
	if not ArtStyle.draw(self, "res://assets/environments/forest/env_sap_tree.png", SOURCE + Vector2(-20, -40)):
		draw_circle(SOURCE, 10.0, Color(0.25, 0.2, 0.15))
		draw_circle(SOURCE + Vector2(3, 2), 3.0, SAP)
	if not ArtStyle.draw(self, "res://assets/environments/forest/env_campfire_lit.png", FIRE + Vector2(-20, -29)):
		draw_circle(FIRE, 8.0, Color(0.3, 0.2, 0.15))
		draw_colored_polygon(PackedVector2Array([FIRE + Vector2(-5, 3), FIRE + Vector2(0, -9), FIRE + Vector2(5, 3)]), Color(1.0, 0.45, 0.15))
	if not ArtStyle.draw_patch(self, "res://assets/environments/world/env_patch_chasm.png", Rect2(PIT - Vector2(12, 10), Vector2(24, 20))):
		draw_circle(PIT, 9.0, Color(0.08, 0.07, 0.06))
	var mould: Rect2 = Rect2(MOULD + Vector2(-12, -8), Vector2(24, 16))
	var tray: bool = ArtStyle.draw(self, "res://assets/environments/forest/env_sap_mould.png", MOULD + Vector2(-16, -12))
	if not tray:
		draw_rect(mould, Color(0.35, 0.33, 0.3))
	var level: float = 1.0 if is_solved() else _fill / FILL_TIME
	if level > 0.0:
		draw_rect(Rect2(mould.position + Vector2(2, 14.0 * (1.0 - level) + 1), Vector2(20, 14.0 * level)), SAP)
	if not tray:
		draw_rect(mould, Color(0.7, 0.65, 0.5), false, 1.0)
	# Roots, with a vine joining the roots that move together.
	for pair: Array in [[0, 1], [2, 3]]:
		draw_line(root_spot(pair[0]), root_spot(pair[1]), Color(0.35, 0.5, 0.25), 1.0)
	for i: int in CHANNELS.size():
		var at: Vector2 = root_spot(i)
		if ArtStyle.draw(self, "res://assets/environments/forest/env_root_gate_%s.png" % ("open" if state[i] else "shut"), at + Vector2(-12, -14)):
			continue
		draw_circle(at, 6.0, Color(0.4, 0.3, 0.2) if state[i] else Color(0.25, 0.18, 0.12))
		if not state[i]:
			draw_line(at + Vector2(-6, 0), at + Vector2(6, 0), Color(0.15, 0.1, 0.08), 3.0)


func _channel(from: Vector2, to: Vector2, flowing: bool) -> void:
	draw_line(from, to, Color(0.18, 0.15, 0.12), 6.0)
	if not flowing:
		return
	draw_line(from, to, SAP.darkened(0.2), 3.0)
	var length: float = from.distance_to(to)
	var step: float = fmod(_time * 24.0, 12.0)
	var d: float = step
	while d < length:
		draw_circle(from.lerp(to, d / length), 1.5, SAP.lightened(0.3))
		d += 12.0
