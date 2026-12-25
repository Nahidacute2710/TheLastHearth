class_name DriftLantern
extends Enemy
## Drifting Lantern (C6, D3 moves): a procession lantern that lost its bearer. Floats over everything.
## a drop of burning oil under her feet · a burning dive · a shower of sparks · flickers out and lights
## again on her other side.
## D3: it only wants a post to hang on. Near a lit street lamp it forgets her, drifts there and hangs
## itself up: peace, with everything it carried left for her. Anything that burns, it sets alight.

const DROP_HEIGHT: float = 26.0
const FALL_TIME: float = 0.4
const DIVE_SPEED: float = 185.0
const SPARK_COUNT: int = 3
const LAMP_REACH: float = 118.0
const HANG_DISTANCE: float = 9.0
const LAMP_GROUP: StringName = &"street_lamps"

@export var pool_radius: float = 18.0
@export var pool_time: float = 3.0

var _drop_at: Vector2 = Vector2.ZERO
var _hung: bool = false

@onready var _marker: GroundMarker = %Marker


func _ready() -> void:
	super._ready()
	_marker.top_level = true
	_marker.clear()
	moves.stand_at = 72.0


func _make_moves() -> Array[EnemyMove]:
	return [
		EnemyMove.make(&"oil", data.windup_time, 0.05, 1.5).near(0.0, 124.0).weighs(3.0, 1.0).blind().sounds(&"wisp_spit").aims(0.0) \
				.begins(_mark_drop).winds(_let_drop_fall).strikes(_spill),
		EnemyMove.make(&"dive", 0.75, 0.55, 1.3).near(36.0, 120.0).lane(DIVE_SPEED * 0.55, 8.0).hurts(data.attack_damage, 130.0).weighs(1.4, 4.0, 1).sounds(&"wisp_hiss") \
				.when(func(read: MarenRead) -> float: return 2.0 if read.eating else 1.0).runs(_dive),
		EnemyMove.make(&"sparks", 0.7, 0.05, 1.4).near(40.0, 130.0).weighs(1.2, 5.0, 1).sounds(&"fuse_burn").strikes(_rain),
		EnemyMove.make(&"flicker", 0.5, 0.1, 0.35).near(0.0, 56.0).weighs(1.2, 7.0, 1).aims(0.0).sounds(&"wisp_dim").quiet().strikes(_flicker),
	]


## The lit street lamp it is drawn to, null when none is near.
func calling_lamp() -> Node2D:
	var best: Node2D = null
	for node: Node in get_tree().get_nodes_in_group(LAMP_GROUP):
		var lamp: Node2D = node as Node2D
		if lamp == null or not lamp.get(&"is_lit"):
			continue
		var gap: float = lamp.global_position.distance_to(global_position)
		if gap <= LAMP_REACH and (best == null or gap < best.global_position.distance_to(global_position)):
			best = lamp
	return best


func is_soothed() -> bool:
	return _hung or calling_lamp() != null


func _physics_process(delta: float) -> void:
	var lamp: Node2D = calling_lamp() if not is_dead() and not _hung and state != State.HURT else null
	if lamp == null:
		super._physics_process(delta)
		return
	if state in [State.WINDUP, State.ATTACK]:
		_cancel_attack()
	if state != State.CHASE:
		_change_state(State.CHASE)
	_flash_time_left = maxf(_flash_time_left - delta, 0.0)
	_update_tint()
	var to_lamp: Vector2 = lamp.global_position - global_position
	velocity = to_lamp.normalized() * data.move_speed * 1.6
	move_and_slide()
	if to_lamp.length() <= HANG_DISTANCE + 6.0:
		_hang_on(lamp)


func _hang_on(lamp: Node2D) -> void:
	_hung = true
	velocity = Vector2.ZERO
	state = State.DEAD
	_body_shape.set_deferred(&"disabled", true)
	_hurtbox.set_deferred(&"monitorable", false)
	if lamp.has_method(&"hold_lantern"):
		lamp.call(&"hold_lantern")
	EventBus.sfx_requested.emit(&"lantern_relight")
	EventBus.enemy_died.emit(_certain_loot(), global_position)
	MemoryMote.spawn(get_parent(), global_position + Vector2(0, -20), 0.0)
	queue_free()


func _mark_drop() -> void:
	_drop_at = target.global_position
	_marker.global_position = _drop_at
	_marker.show_circles([Vector3(0.0, 0.0, pool_radius)] as Array[Vector3])
	shake(data.windup_time)


func _let_drop_fall(ratio: float) -> void:
	_marker.progress = clampf(ratio, 0.0, 1.0)
	queue_redraw()


func _spill() -> void:
	_marker.clear()
	queue_redraw()
	RiteFire.light(get_parent(), _drop_at, pool_radius, pool_time, data.attack_damage, target)
	Reactions.touch_with_fire(get_tree(), _drop_at, pool_radius)
	EventBus.sfx_requested.emit(&"wisp_puff")
	if Vfx.enabled():
		SkillFx.sparks(get_parent(), _drop_at, Vector2.UP, 8, 50.0)


func _dive(_delta: float) -> void:
	velocity = moves.aim * DIVE_SPEED
	moves.hit_touching(11.0)
	Reactions.touch_with_fire(get_tree(), global_position, 12.0)
	if is_on_wall():
		moves.finish()


func _rain() -> void:
	if target == null or not is_instance_valid(target):
		return
	for i: int in SPARK_COUNT:
		var side: Vector2 = Vector2.from_angle(TAU * float(i) / SPARK_COUNT + moves.aim.angle()) * (24.0 if i > 0 else 0.0)
		LobbedEmber.throw_at(self, global_position + Vector2(0, -DROP_HEIGHT), target.global_position + side, 12.0, 0.75 + 0.18 * i, 0.9)


## Out, and lit again behind her.
func _flicker() -> void:
	if target == null or not is_instance_valid(target):
		return
	SkillFx.ash_puff(get_parent(), global_position + Vector2(0, -16), 10.0, 10)
	var through: Vector2 = global_position.direction_to(target.global_position)
	global_position = FreeSpot.near(self, target.global_position, target.global_position + through * 66.0)
	reset_physics_interpolation()
	EventBus.sfx_requested.emit(&"lantern_relight")
	SkillFx.sparks(get_parent(), global_position + Vector2(0, -16), Vector2.UP, 6, 50.0)


func _cancel_attack() -> void:
	super._cancel_attack()
	_marker.clear()
	queue_redraw()


## The falling drop, from the lantern to the circle.
func _draw() -> void:
	if state != State.WINDUP or moves.current == null or moves.current.id != &"oil":
		return
	var fallen: float = 1.0 - (_current_windup() - _state_time) / FALL_TIME
	if fallen < 0.0:
		return
	var from: Vector2 = Vector2(0.0, -DROP_HEIGHT)
	var at: Vector2 = from.lerp(to_local(_drop_at), clampf(fallen, 0.0, 1.0))
	draw_circle(at, 2.5, Vfx.glow(Vfx.FIRE_YELLOW, 1.6))
