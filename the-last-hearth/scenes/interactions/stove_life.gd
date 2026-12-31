class_name StoveLife
extends Node2D
## D7: the stove at work, a picture only. Embers breathe in the fire box all day; while a dish cooks
## the fire leaps, the pot boils over its rim, steam climbs into the hood and sparks jump. A quick dish is ready in half
## a second, so the pot boils on for a while. With the cook at work something always simmers.

## Seen from the stove's foot (env_stove.png).
const FIRE_BOX: Rect2 = Rect2(-7, -15, 15, 7)
const POT: Vector2 = Vector2(4, -29)
const HOOD: float = -78.0
const PUFFS: int = 9
const BUBBLES: int = 4
const BOILS_ON: float = 5.0
const SIMMER: float = 0.35
const SIZZLE_EVERY: float = 1.7
const STEAM: Color = Color(0.93, 0.92, 0.88)

var _stove: Node = null
var _time: float = 0.0
var _heat: float = 0.0
var _sizzle: float = 0.0
var _boils: float = 0.0


func _ready() -> void:
	name = "StoveLife"
	_stove = get_parent()
	Vfx.make_unshaded(self)
	EventBus.art_style_changed.connect(func(_on: bool) -> void: _follow_style())
	_follow_style()


func _follow_style() -> void:
	visible = ArtStyle.is_v2()


## 0 = only embers, 1 = boiling.
func get_heat() -> float:
	return _heat


func is_boiling() -> bool:
	return _boils > 0.0


func _process(delta: float) -> void:
	_time += delta
	_boils = BOILS_ON if bool(_stove.call(&"is_cooking")) else _boils - delta
	var cook: StaffData = GameState.STAFF_TABLE.get_role(StaffData.Role.COOK)
	var simmer: float = SIMMER if cook != null and GameState.staff.is_working(cook.id) else 0.0
	_heat = move_toward(_heat, 1.0 if _boils > 0.0 else simmer, delta * 2.4)
	if is_boiling():
		_sizzle -= delta
		if _sizzle <= 0.0:
			_sizzle = SIZZLE_EVERY
			EventBus.sfx_requested.emit(&"pot_bubble")
	queue_redraw()


func _draw() -> void:
	# Tongues behind the bars.
	for x: int in int(FIRE_BOX.size.x):
		var high: float = (1.5 + 3.5 * _heat) * (0.6 + 0.4 * sin(_time * 9.0 + x * 1.9) * sin(_time * 5.3 + x))
		var from: float = FIRE_BOX.end.y - 1.0
		draw_rect(Rect2(FIRE_BOX.position.x + x, from - high, 1, high), Color(1.0, 0.62 + 0.2 * sin(_time * 7.0 + x), 0.22, 0.45 + 0.4 * _heat))
	if _heat <= 0.0:
		return
	for i: int in BUBBLES:
		var part: float = fmod(_time * 2.4 + i * 0.27, 1.0)
		draw_circle(POT + Vector2(-4.0 + i * 2.7, 1.0 - part * 2.0), 1.0 + part, Color(1.0, 0.72, 0.4, _heat * (1.0 - part)))
	for i: int in PUFFS:
		var up: float = fmod(_time * 0.42 + float(i) / PUFFS, 1.0)
		var at: Vector2 = Vector2(POT.x + sin(_time * 1.3 + i * 1.7 + up * 4.0) * (1.5 + up * 5.0), lerpf(POT.y - 3.0, HOOD, up))
		draw_circle(at, 1.5 + up * 3.5, Color(STEAM, 0.34 * _heat * (1.0 - up) * minf(up * 6.0, 1.0)))
	for i: int in 3:
		var part: float = fmod(_time * 1.1 + i * 0.37, 1.0)
		var from: Vector2 = Vector2(FIRE_BOX.position.x + 3.0 + i * 5.0, FIRE_BOX.end.y)
		draw_rect(Rect2((from + Vector2(sin(i * 5.0 + floorf(_time * 1.1 + i * 0.37)) * 8.0 * part, -9.0 * part + 12.0 * part * part)).round(), Vector2.ONE), Color(1.0, 0.8, 0.35, _heat * (1.0 - part)))
