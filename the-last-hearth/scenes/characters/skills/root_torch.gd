class_name RootTorch
extends Node2D
## The "Đuốc Gốc" torch (C1, reworked 2026-12-12): thrown in an arc to `target`, it sticks in the
## ground and burns for a while. Enemies in the fire lose health every TICK; Ash Bats and Ash Wisps
## fear it and turn away at its edge, the rest are pushed back a little by each burn. It also clears
## the Ash Fog around it, lights lanterns and burns dry roots within the fire. Values 🧪 (SKILLS.md §3 #9).

signal landed
signal burnt_out

const LIGHT_ID: StringName = &"root_torch"
const POLE_COLOR: Color = Color(0.35, 0.25, 0.15)
const FLAME_COLOR: Color = Color(1.0, 0.55, 0.15)
const FIRE_COLOR: Color = Color(1.0, 0.45, 0.12)
const SPARK_EVERY: float = 0.06
const FLIGHT_SPEED: float = 260.0
const ARC_HEIGHT: float = 14.0
const TICK: float = 0.5
const DAMAGE: int = 1
const KNOCKBACK: float = 70.0

## D1 "Ba Đuốc": each torch lights the fog under its own name.
var light_id: StringName = LIGHT_ID
var time_left: float = 8.0
var fire_radius: float = 40.0
var light_radius: float = 96.0
var target: Vector2 = Vector2.ZERO
## Who threw it (hit source).
var thrower: Node2D = null
var lanterns_lit: int = 0
var roots_burnt: int = 0
var burns: int = 0

var _flying: bool = true
var _flight_from: Vector2 = Vector2.ZERO
var _flight_time: float = 0.05
var _flight_left: float = 0.0
var _tick_left: float = TICK
var _area: Area2D = null


var _light: PointLight2D = null
var _spark_left: float = 0.0

func _ready() -> void:
	add_to_group(AshWisp.CALLING_LIGHTS)
	add_to_group(&"root_torches")
	z_index = AshFog.ABOVE_FOG_Z
	Vfx.make_emissive(self)
	_area = CombatArea.make_area(fire_radius)
	_area.monitoring = false
	add_child(_area)


## Starts the flight from where it is now (call once it is placed in the level).
func throw_to(where: Vector2) -> void:
	target = where
	_flight_from = global_position
	_flight_time = maxf(_flight_from.distance_to(target) / FLIGHT_SPEED, 0.05)
	_flight_left = _flight_time


func is_burning() -> bool:
	return not _flying


func _physics_process(delta: float) -> void:
	queue_redraw()
	if _flying:
		_flight_left -= delta
		global_position = _flight_from.lerp(target, clampf(1.0 - _flight_left / _flight_time, 0.0, 1.0))
		_spark_trail(delta)
		if _flight_left <= 0.0:
			_land()
		return
	time_left -= delta
	if time_left <= 0.0:
		put_out()
		return
	var fog: AshFog = _fog()
	if fog != null:
		fog.set_light(light_id, global_position, light_radius)
	_reach_out()
	_keep_fearful_out()
	_tick_left -= delta
	if _tick_left <= 0.0:
		_tick_left += TICK
		_burn()


func put_out() -> void:
	var fog: AshFog = _fog()
	if fog != null:
		fog.set_light(light_id, Vector2.ZERO, 0.0)
	set_physics_process(false)
	burnt_out.emit()
	queue_free()


func _land() -> void:
	_flying = false
	global_position = target
	reset_physics_interpolation()
	_area.monitoring = true
	EventBus.sfx_requested.emit(&"root_torch")
	if Vfx.enabled():
		SkillFx.sparks(get_parent(), global_position + Vector2(0, -12), Vector2.UP, 12, 70.0)
		Vfx.flash_light(get_parent(), global_position, Vfx.FIRE_YELLOW, fire_radius * 2.5, 1.3, 0.4)
		_light = Vfx.steady_light(self, Vector2(0, -12), Vfx.FIRE_ORANGE, fire_radius * 2.0, 0.7)
	_reach_out()
	landed.emit()


func _burn() -> void:
	burns += 1
	Reactions.touch_with_fire(get_tree(), global_position, fire_radius)
	for hurtbox: HurtboxComponent in CombatArea.creatures_in(_area):
		CombatArea.hit(hurtbox, DAMAGE, global_position, KNOCKBACK, thrower)


## Ash Bats, Ash Wisps and Drifting Lanterns do not fly into the fire: at its edge they turn back.
func _keep_fearful_out() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy.is_dead() or not (enemy is AshBat or enemy is AshWisp or enemy is DriftLantern):
			continue
		if enemy is AshWisp and (enemy as AshWisp).is_lulled():
			continue
		if enemy.global_position.distance_to(global_position) <= fire_radius:
			enemy.avoid_fire(global_position, fire_radius)


## Lights unlit lanterns and burns dry roots within the fire (every frame: things can come in reach).
func _reach_out() -> void:
	if not is_inside_tree():
		return
	for node: Node in get_tree().get_nodes_in_group(&"lanterns"):
		var lantern: Lantern = node as Lantern
		if lantern != null and not lantern.is_lit and lantern.global_position.distance_to(global_position) <= fire_radius:
			if lantern.light(true):
				lanterns_lit += 1
				EventBus.fire_lit.emit(lantern.global_position)
	for node: Node in get_tree().get_nodes_in_group(&"dry_roots"):
		var roots: SkillObstacle = node as SkillObstacle
		if roots == null or roots.is_cleared or (roots.has_method(&"is_burning") and bool(roots.call(&"is_burning"))):
			continue
		var rect: Rect2 = roots.get_rect()
		var closest: Vector2 = Vector2(clampf(global_position.x, rect.position.x, rect.end.x), clampf(global_position.y, rect.position.y, rect.end.y))
		if closest.distance_to(global_position) <= fire_radius:
			roots.call(&"burn")
			roots_burnt += 1


func _fog() -> AshFog:
	# Not typed AshForest: the forest loads rooms whose lanterns load this script (TECH-014).
	var level: Node = SceneRouter.get_current_level()
	return level.call(&"get_fog") as AshFog if level != null and level.has_method(&"get_fog") else null


func _draw() -> void:
	if _flying:
		var progress: float = clampf(1.0 - _flight_left / _flight_time, 0.0, 1.0)
		var lift: float = -ARC_HEIGHT * sin(progress * PI)
		draw_line(Vector2(0, lift), Vector2(0, lift - 8), POLE_COLOR, 2.0)
		draw_circle(Vector2(0, lift - 9), 2.5, FLAME_COLOR)
		return
	var flicker: float = 1.0 + 0.2 * sin(time_left * 12.0)
	var fade: float = clampf(time_left / 0.5, 0.0, 1.0)
	draw_circle(Vector2.ZERO, fire_radius, Color(FIRE_COLOR, 0.14 * fade))
	draw_arc(Vector2.ZERO, fire_radius, 0.0, TAU, 40, Color(FIRE_COLOR, (0.55 + 0.25 * sin(time_left * 9.0)) * fade), 1.5)
	draw_line(Vector2.ZERO, Vector2(0, -12), POLE_COLOR, 2.0)
	draw_circle(Vector2(0, -14), 3.0 * flicker, FLAME_COLOR)
	if Vfx.enabled():
		SkillFx.draw_flames(self, Vector2(0, -12), 1.5, 3, time_left * 1.3, 7.0 * flicker, fade)
		SkillFx.draw_flames(self, Vector2.ZERO, fire_radius, 10, time_left, 4.0, 0.6 * fade)
		if _light != null:
			_light.energy = 0.7 * fade * flicker


## VFX batch V6: sparks fall off the torch along its flight.
func _spark_trail(delta: float) -> void:
	if not Vfx.enabled():
		return
	_spark_left -= delta
	if _spark_left > 0.0:
		return
	_spark_left = SPARK_EVERY
	var progress: float = clampf(1.0 - _flight_left / _flight_time, 0.0, 1.0)
	var tip: Vector2 = global_position + Vector2(0, -ARC_HEIGHT * sin(progress * PI) - 9.0)
	SkillFx.sparks(get_parent(), tip, Vector2.DOWN, 3, 120.0)
