class_name AshMarks
extends Node2D
## C6.4 (RUINS_DESIGN §5.3, owner's answer Q5): the Ash Marks over Maren's head. The third one makes
## her forget ONE equipped skill for `forget_time`, after `warning` seconds of notice (marks blink,
## the slot on the HUD shakes grey). Standing one second in a burning furnace's light wipes them,
## also during the notice. Child of Maren; freed with the fight.

const MAX_MARKS: int = 3
const WIPE_TIME: float = 1.0
const ABOVE: Vector2 = Vector2(0.0, -40.0)

var marks: int = 0
var warning: float = 1.0
var forget_time: float = 3.0
## `func(at: Vector2) -> bool`: true in firelight.
var in_light: Callable = Callable()
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _warn_left: float = 0.0
var _slot: int = -1
var _wipe: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	position = ABOVE
	z_as_relative = false
	z_index = Vfx.Z_WARNING
	Vfx.make_unshaded(self)
	rng.randomize()


func add_mark() -> void:
	if marks >= MAX_MARKS:
		return
	marks += 1
	EventBus.sfx_requested.emit(&"name_whisper")
	if marks == MAX_MARKS:
		_slot = _pick_slot()
		_warn_left = warning
		if _slot >= 0:
			EventBus.skill_slot_fading.emit(_slot, warning)


func is_warning() -> bool:
	return _warn_left > 0.0


func wipe() -> void:
	if is_warning() and _slot >= 0:
		EventBus.skill_slot_fading.emit(_slot, 0.0)
	marks = 0
	_warn_left = 0.0
	_wipe = 0.0
	_slot = -1


## A random equipped slot, -1 when Maren carries no skill (then the marks only blow away).
func _pick_slot() -> int:
	var worn: Array[int] = []
	for slot: int in SkillLoadout.SLOT_COUNT:
		if GameState.skills.get_equipped(slot) != null:
			worn.append(slot)
	return worn[rng.randi_range(0, worn.size() - 1)] if not worn.is_empty() else -1


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if marks == 0:
		return
	if in_light.is_valid() and bool(in_light.call((get_parent() as Node2D).global_position)):
		_wipe += delta
		if _wipe >= WIPE_TIME:
			wipe()
			EventBus.sfx_requested.emit(&"lantern_relight")
		return
	_wipe = 0.0
	if _warn_left > 0.0:
		_warn_left -= delta / Difficulty.warning_factor()
		if _warn_left <= 0.0:
			if _slot >= 0:
				EventBus.skill_slot_forgotten.emit(_slot, forget_time)
			_slot = -1
			marks = 0


func _draw() -> void:
	if marks == 0:
		return
	var blink: bool = is_warning() and fmod(_time, 0.2) < 0.1
	for i: int in MAX_MARKS:
		var at: Vector2 = Vector2((i - 1) * 9.0, 0.0)
		draw_circle(at, 4.0, Color(0.08, 0.07, 0.1, 0.85))
		if i < marks:
			draw_circle(at, 3.0, Color.WHITE if blink else Vfx.ASH_LIGHT)
			draw_line(at + Vector2(-1.5, 1.5), at + Vector2(1.5, -1.5), Color(0.3, 0.32, 0.38), 1.0)
	if _wipe > 0.0:
		draw_arc(Vector2.ZERO, 16.0, -PI * 0.5, -PI * 0.5 + TAU * minf(_wipe / WIPE_TIME, 1.0), 24, Vfx.FIRE_YELLOW, 1.5)
