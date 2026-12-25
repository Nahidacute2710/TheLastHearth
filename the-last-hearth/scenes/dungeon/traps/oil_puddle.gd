class_name OilPuddle
extends RoomTrap
## D2: lamp oil on the forest floor (thrown by the Hollow Burner, spilled by the Lamp Snuffer). Slows
## whoever wades through it; any fire sets it alight: it burns for LIFE seconds and hurts everyone in
## it, the one who spilled it too.

const SLOW: float = 0.7
const LIFE: float = 4.0
const TICK: float = 0.6
const DRY_TIME: float = 14.0
const FLASH_TIME: float = 0.55
const ENEMY_DAMAGE: int = 2
const ENEMY_CRACK: float = 14.0
const OIL: Color = Color(0.16, 0.12, 0.1, 0.85)
const SHEEN: Color = Color(0.72, 0.56, 0.3, 0.55)

var radius: float = 22.0
var burning: bool = false

var _burn_left: float = 0.0
var _tick_left: float = 0.0
var _seed: float = randf() * TAU
## Fire runs over the oil for a moment before it bites (the warning).
var _catching: float = -1.0


static func spill(parent: Node, at: Vector2, wide: float = 22.0) -> OilPuddle:
	var puddle: OilPuddle = OilPuddle.new()
	puddle.radius = wide
	parent.add_child(puddle)
	puddle.global_position = at
	return puddle


func _setup() -> void:
	z_index = -1


func is_catching() -> bool:
	return _catching >= 0.0 and not burning


func _tick(delta: float) -> void:
	queue_redraw()
	if burning:
		_burn(delta)
		return
	if _catching >= 0.0:
		_catching += delta
		if _catching >= FLASH_TIME:
			_ignite()
		return
	if _time >= DRY_TIME:
		queue_free()
		return
	var maren: Player = _maren()
	if maren != null and maren.global_position.distance_to(global_position) <= radius:
		maren.wade(SLOW)
	for enemy: Enemy in _enemies():
		if not enemy.flies() and enemy.global_position.distance_to(global_position) <= radius:
			enemy.wade(SLOW)


func _on_fire() -> void:
	if burning or _catching >= 0.0:
		return
	_catching = 0.0
	add_to_group(&"danger_spots")
	EventBus.sfx_requested.emit(&"fuse_burn")


func _ignite() -> void:
	burning = true
	_burn_left = LIFE
	EventBus.sfx_requested.emit(&"hearth_kindle")
	if Vfx.enabled():
		SkillFx.flame_burst(get_parent(), global_position, radius)
		Vfx.flash_light(get_parent(), global_position, Vfx.FIRE_ORANGE, radius * 3.0, 1.0, 0.4)
	Reactions.touch_with_fire(get_tree(), global_position, radius)


func _burn(delta: float) -> void:
	_burn_left -= delta
	_tick_left -= delta
	if _burn_left <= 0.0:
		GroundMark.spawn(get_parent(), global_position, GroundMark.Kind.SCORCH, radius * 0.8, 4.0)
		queue_free()
		return
	if _tick_left > 0.0:
		return
	_tick_left = TICK
	var maren: Player = _maren()
	if maren != null and maren.global_position.distance_to(global_position) <= radius:
		maren.get_hurtbox().receive_hit(1, Vector2.ZERO, self)
	for enemy: Enemy in _enemies():
		if not enemy.flies() and enemy.global_position.distance_to(global_position) <= radius:
			_hit_enemy(enemy, ENEMY_DAMAGE, ENEMY_CRACK, 0.0)


func _draw() -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in 18:
		var angle: float = TAU * i / 18.0
		points.append(Vector2.from_angle(angle) * radius * (0.9 + 0.1 * sin(angle * 3.0 + _seed)) * Vector2(1.0, 0.86))
	draw_colored_polygon(points, OIL)
	if not burning:
		draw_arc(Vector2(-radius * 0.15, -radius * 0.2), radius * 0.5, PI * 1.05, PI * 1.6, 10, SHEEN, 1.0)
		draw_arc(Vector2(radius * 0.2, radius * 0.15), radius * 0.35, PI * 0.1, PI * 0.6, 8, Color(SHEEN, 0.3), 1.0)
	if _catching >= 0.0 and not burning:
		var share: float = _catching / FLASH_TIME
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, Color(MoveTelegraph.RED, 0.9), 1.0)
		SkillFx.draw_flames(self, Vector2.ZERO, radius * share, 6, _time, 6.0, 1.0)
	elif burning:
		var fade: float = clampf(_burn_left, 0.25, 1.0)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, Color(1.0, 0.55, 0.2, 0.9 * fade), 1.0)
		SkillFx.draw_flames(self, Vector2.ZERO, radius * 0.75, 7, _time, 10.0, fade)
		SkillFx.draw_flames(self, Vector2.ZERO, radius * 0.35, 4, _time + 1.7, 12.0, fade)
