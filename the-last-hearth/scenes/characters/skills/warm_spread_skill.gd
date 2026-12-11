extends SkillAction
## "Hơi Ấm Lan" (spell slot): stand still and gather warmth for 0.6 s, then heal 1. A hit during
## the gathering cancels it (the Warmth is lost). Values 🧪 (SKILLS.md §3 #10).

const CHANNEL: float = 0.6
const HEAL: int = 1
const GLOW_COLOR: Color = Color(1.0, 0.7, 0.3)

var channel_left: float = 0.0
var heals: int = 0


func activate(_direction: Vector2) -> bool:
	if player.get_health().current_health >= player.get_health().max_health:
		return false
	channel_left = CHANNEL
	EventBus.sfx_requested.emit(&"warm_spread")
	return true


func is_busy() -> bool:
	return channel_left > 0.0


func move_factor() -> float:
	return 0.0


func interrupt() -> bool:
	if channel_left <= 0.0:
		return false
	channel_left = 0.0
	queue_redraw()
	return true


func cancel() -> void:
	channel_left = 0.0
	queue_redraw()


func _tick(delta: float) -> void:
	if channel_left <= 0.0:
		return
	channel_left -= delta
	queue_redraw()
	if channel_left <= 0.0:
		player.get_health().heal(HEAL)
		heals += 1
		EventBus.sfx_requested.emit(&"hearth_kindle")


func _draw() -> void:
	if channel_left <= 0.0:
		return
	var progress: float = 1.0 - channel_left / CHANNEL
	draw_arc(Vector2(0, -8), 6.0 + 8.0 * progress, 0.0, TAU, 20, Color(GLOW_COLOR, 0.4 + 0.6 * progress), 1.0)
