extends SkillObstacle
## Rễ khô chắn lối: a tangle of black dry roots. Fire burns it away: a "Đuốc Gốc" torch planted
## close, or standing inside "Vòng Lửa" next to it for 3 s (group `dry_roots`, `burn()`, `heat()`).

const ROOT_COLOR: Color = Color(0.12, 0.1, 0.08)
const BURN_COLOR: Color = Color(1.0, 0.5, 0.15)
const BURN_TIME: float = 0.6
## Seconds of Ring of Fire heat it takes before it catches.
const HEAT_TO_BURN: float = 3.0

var heat_taken: float = 0.0

var _burn_left: float = 0.0


func _ready() -> void:
	super._ready()
	add_to_group(&"dry_roots")


## Sets it on fire: it blocks until it has burnt (BURN_TIME).
func burn() -> void:
	if is_cleared or _burn_left > 0.0:
		return
	_burn_left = BURN_TIME
	EventBus.sfx_requested.emit(&"wood_break")
	queue_redraw()


## Ring of Fire heat for `seconds`; catches fire after HEAT_TO_BURN in total.
func heat(seconds: float) -> void:
	heat_taken += seconds
	if heat_taken >= HEAT_TO_BURN:
		burn()


func is_burning() -> bool:
	return _burn_left > 0.0


func _process(delta: float) -> void:
	if _burn_left <= 0.0:
		return
	_burn_left -= delta
	queue_redraw()
	if _burn_left <= 0.0:
		clear_obstacle()


func _draw() -> void:
	if is_cleared:
		return
	var rect: Rect2 = Rect2(-size * 0.5, size)
	if ArtStyle.draw_patch(self, "res://assets/environments/world/env_patch_roots_burning.png" if _burn_left > 0.0 else "res://assets/environments/world/env_patch_roots.png", rect):
		return
	var color: Color = BURN_COLOR if _burn_left > 0.0 else ROOT_COLOR
	for i: int in 6:
		var x: float = rect.position.x + (i + 0.5) * size.x / 6.0
		draw_line(Vector2(x, rect.position.y), Vector2(x + (2.0 if i % 2 == 0 else -2.0), rect.end.y), color, 2.0)
	draw_line(rect.position + Vector2(0, size.y * 0.5), rect.end - Vector2(0, size.y * 0.5), color, 2.0)
