class_name HurtVignette
extends Control
## Screen-edge feedback for Maren's health (Lô Hoàn Thiện P1, visual + sound only, no shake):
## - losing health: a short red flash along the screen edges;
## - at 1 health or less (alive): a faint pulsing red edge and a small heartbeat.
## Drawn as bands that fade toward the centre so the middle of the screen stays clear.

const EDGE_COLOR: Color = Color(0.85, 0.08, 0.06)
const FLASH_TIME: float = 0.3
const FLASH_ALPHA: float = 0.55
## Reduced flashes: the hit flash peaks at this share of FLASH_ALPHA.
const REDUCED_FACTOR: float = 0.4
const LOW_ALPHA_MIN: float = 0.12
const LOW_ALPHA_MAX: float = 0.26
const HEARTBEAT_INTERVAL: float = 0.95
## Health at or below this counts as "about to die".
const LOW_HEALTH: int = 1
## Edge band depth as a share of the shorter screen side, and the number of fading steps.
const BAND_SHARE: float = 0.16
const BAND_STEPS: int = 6

var _flash_left: float = 0.0
var _last_health: int = -1
var _last_maximum: int = -1
var _low: bool = false
var _beat_time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_PAUSABLE
	EventBus.player_health_changed.connect(_on_player_health_changed)


func _process(delta: float) -> void:
	_flash_left = maxf(_flash_left - delta, 0.0)
	if _low:
		_beat_time += delta
		if _beat_time >= HEARTBEAT_INTERVAL:
			_beat_time -= HEARTBEAT_INTERVAL
			EventBus.sfx_requested.emit(&"heartbeat")
	queue_redraw()


func is_low_health() -> bool:
	return _low


func is_flashing() -> bool:
	return _flash_left > 0.0


## Strength (0–1) of the red edge drawn this frame.
func get_edge_alpha() -> float:
	var alpha: float = 0.0
	var calm: bool = GameSettings.flashes_reduced
	if _low:
		# P3 reduced flashes: a steady faint edge instead of a pulse.
		var pulse: float = 0.5 if calm else 0.5 + 0.5 * sin(_beat_time / HEARTBEAT_INTERVAL * TAU)
		alpha = lerpf(LOW_ALPHA_MIN, LOW_ALPHA_MAX, pulse)
	if _flash_left > 0.0:
		var peak: float = FLASH_ALPHA * (REDUCED_FACTOR if calm else 1.0)
		alpha = maxf(alpha, peak * _flash_left / FLASH_TIME)
	return alpha


func _draw() -> void:
	var alpha: float = get_edge_alpha()
	if alpha <= 0.0:
		return
	var depth: float = minf(size.x, size.y) * BAND_SHARE
	var step: float = depth / BAND_STEPS
	for i: int in BAND_STEPS:
		var color: Color = Color(EDGE_COLOR, alpha * (1.0 - float(i) / BAND_STEPS) / 2.0)
		var inset: float = step * i
		draw_rect(Rect2(inset, inset, size.x - inset * 2.0, step), color)
		draw_rect(Rect2(inset, size.y - inset - step, size.x - inset * 2.0, step), color)
		draw_rect(Rect2(inset, inset + step, step, size.y - inset * 2.0 - step * 2.0), color)
		draw_rect(Rect2(size.x - inset - step, inset + step, step, size.y - inset * 2.0 - step * 2.0), color)


func _on_player_health_changed(current: int, maximum: int) -> void:
	# Only a real hit flashes: a new level's player (another max health) is not damage.
	if _last_health >= 0 and current < _last_health and maximum == _last_maximum:
		_flash_left = FLASH_TIME
	var was_low: bool = _low
	_low = current > 0 and current <= LOW_HEALTH
	if _low and not was_low:
		_beat_time = 0.0
		EventBus.sfx_requested.emit(&"heartbeat")
	_last_health = current
	_last_maximum = maximum
