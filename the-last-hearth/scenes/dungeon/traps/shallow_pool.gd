class_name ShallowPool
extends RoomTrap
## Shallow water: slows whoever wades, puts out burning. Fire on it turns to a cloud of steam that
## staggers and cracks everyone inside.

const SLOW: float = 0.72
const ENEMY_CRACK: float = 22.0
## D2: warm sap holds harder than water. D3: so do wax and glue.
const SAP_SLOW: float = 0.58
const STEAM_COOLDOWN: float = 4.0

## Half width and half height of the pool (px).
@export var extent: Vector2 = Vector2(56, 22)

var _steam_left: float = 0.0


func _setup() -> void:
	z_as_relative = false
	z_index = -1


func contains(at: Vector2) -> bool:
	return ((at - global_position) / extent).length() <= 1.0


func touch_fire(center: Vector2, radius: float) -> void:
	var near: Vector2 = (center - global_position).clamp(-extent, extent)
	if center.distance_to(global_position + near) <= radius:
		_on_fire()


func _tick(delta: float) -> void:
	_steam_left = maxf(_steam_left - delta, 0.0)
	var maren: Player = _maren()
	if maren != null and contains(maren.global_position):
		maren.wade(_slow())
	for enemy: Enemy in _enemies():
		if not enemy.flies() and contains(enemy.global_position):
			enemy.wade(_slow())
			if enemy.burn.is_burning():
				enemy.burn.put_out()
				_on_fire()
	queue_redraw()


func _slow() -> float:
	return SAP_SLOW if look in [&"sap", &"wax"] else SLOW


func _on_fire() -> void:
	if _steam_left > 0.0:
		return
	_steam_left = STEAM_COOLDOWN
	EventBus.sfx_requested.emit(&"wisp_puff")
	for enemy: Enemy in _enemies():
		if contains(enemy.global_position):
			_hit_enemy(enemy, 1, ENEMY_CRACK, 40.0, 0.5)
	if Vfx.enabled():
		for i: int in 5:
			SkillFx.smoke(get_parent(), global_position + Vector2(extent.x * (i - 2) * 0.35, 0), 16.0)


func _draw() -> void:
	if look == &"wax":
		_draw_wax()
		return
	var sap: bool = look == &"sap"
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in 28:
		var angle: float = TAU * i / 28.0
		points.append(Vector2.from_angle(angle) * extent * (0.94 + 0.06 * sin(angle * 3.0 + 1.0)))
	draw_colored_polygon(points, Color(0.55, 0.22, 0.07, 0.86) if sap else Color(0.13, 0.24, 0.34, 0.72))
	points.append(points[0])
	draw_polyline(points, Color(0.2, 0.08, 0.04, 0.9) if sap else Color(0.45, 0.62, 0.7, 0.45), 1.0)
	for i: int in 4:
		var y: float = extent.y * (-0.55 + 0.35 * i)
		var wide: float = extent.x * sqrt(1.0 - pow(y / extent.y, 2.0)) * 0.55
		var x: float = sin(_time * 0.7 + i * 2.1) * extent.x * 0.18
		draw_line(Vector2(x - wide * 0.5, y), Vector2(x + wide * 0.35, y), Color(1.0, 0.72, 0.3, 0.45) if sap else Color(0.65, 0.82, 0.9, 0.28), 1.0)


## Spilt wax: pale, thick, with a skin on it that wrinkles.
func _draw_wax() -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in 28:
		var angle: float = TAU * i / 28.0
		points.append(Vector2.from_angle(angle) * extent * (0.92 + 0.08 * sin(angle * 5.0 + 0.6)))
	draw_colored_polygon(points, Color(0.62, 0.56, 0.44, 0.82))
	points.append(points[0])
	draw_polyline(points, Color(0.2, 0.15, 0.16, 0.8), 1.0)
	for i: int in 3:
		var ring: PackedVector2Array = PackedVector2Array()
		for k: int in 15:
			var angle: float = PI * 1.1 + PI * 0.8 * k / 14.0
			ring.append(Vector2.from_angle(angle) * extent * (0.78 - 0.22 * i + 0.01 * sin(_time * 1.3 + i)))
		draw_polyline(ring, Color(0.93, 0.88, 0.74, 0.5), 1.0)
