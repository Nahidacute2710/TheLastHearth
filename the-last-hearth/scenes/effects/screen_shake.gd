class_name ScreenShake
extends Node
## VFX batch (owner 2026-12-23, replaces the 2026-12-10 "no screen shake" rule): optional camera
## shake, child of the player's Camera2D. Only very heavy hits ask for it through
## EventBus.screen_shake_requested; GameSettings.shake_level picks Off / Light / Strong.
## Moves Camera2D.offset only (whole pixels): never the player, hitboxes or timing.

## Largest offset in pixels at strength 1, per level (Off, Light, Strong). Values 🧪.
const MAX_OFFSET: Array[float] = [0.0, 2.0, 4.0]
const DURATION: float = 0.26
## How often the offset jumps to a new spot (a 60 Hz jitter reads as blur).
const STEP_TIME: float = 1.0 / 30.0

## Largest jitter size (px) the current or last shake reached; tests read it because the random,
## pixel-rounded offset can land on 0 on any frame (TECH-011).
var peak_size: float = 0.0

var _camera: Camera2D = null
var _left: float = 0.0
var _strength: float = 0.0
var _step_left: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


## Pixels at `strength` for a settings level (0 at Off).
static func amplitude(level: int, strength: float) -> float:
	return MAX_OFFSET[clampi(level, 0, MAX_OFFSET.size() - 1)] * clampf(strength, 0.0, 1.0)


func _ready() -> void:
	name = "ScreenShake"
	# Keeps shaking through hit-stop (entities are disabled then); stops while the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_camera = get_parent() as Camera2D
	if _camera == null:
		push_error("ScreenShake must be a child of a Camera2D")
	EventBus.screen_shake_requested.connect(shake)


func shake(strength: float) -> void:
	if amplitude(GameSettings.shake_level, strength) <= 0.0:
		return
	_strength = maxf(_strength * _left / DURATION, clampf(strength, 0.0, 1.0))
	_left = DURATION
	_step_left = 0.0
	peak_size = 0.0


func is_shaking() -> bool:
	return _left > 0.0


func _process(delta: float) -> void:
	if _camera == null or _left <= 0.0:
		return
	if get_tree().paused:
		_stop()
		return
	_left -= delta
	if _left <= 0.0:
		_stop()
		return
	_step_left -= delta
	if _step_left > 0.0:
		return
	_step_left = STEP_TIME
	var size: float = amplitude(GameSettings.shake_level, _strength) * (_left / DURATION)
	peak_size = maxf(peak_size, size)
	_camera.offset = Vector2(roundf(_rng.randf_range(-size, size)), roundf(_rng.randf_range(-size, size)))


func _stop() -> void:
	_left = 0.0
	_strength = 0.0
	if _camera != null:
		_camera.offset = Vector2.ZERO
