class_name WatchingStatue
extends Enemy
## Watching Statue (C6, D3 moves): stone while Maren aims toward it (nothing hurts it then, except a
## blow that cracks armor); slides at her when she looks away. Once it moves its arms it cannot turn
## back to stone until it has recovered: that is when it can be hurt. Reads Player.get_aim_position().
## arms brought down · a step that shakes the floor · turns its face on whoever slips behind it ·
## stands like stone a little too long, then leaps.
## Not a person: it cracks, and that is all. The Order carved them after people it had struck out.

const STONE_TINT: Color = Color(0.72, 0.76, 0.84)
const SCRAPE_EVERY: float = 0.55
const LEAP_SPEED: float = 260.0
const LEAP_TIME: float = 0.26

## Half-angle of Maren's look (degrees) 🧪.
@export var look_angle: float = 40.0
## Still soft this long after she looks at it (s) 🧪: a quick turn can catch it.
@export var freeze_delay: float = 0.25

var _looked_at: float = 0.0
var _scrape_left: float = 0.0


func _ready() -> void:
	super._ready()
	_hurtbox.guard = _stone


func _make_moves() -> Array[EnemyMove]:
	return [
		EnemyMove.make(&"slam", data.windup_time, 0.12, data.attack_recover_time).near(0.0, data.attack_range).circle(18.0, 13.0).hurts(data.attack_damage, data.attack_knockback) \
				.weighs(3.0).strikes(_slam),
		EnemyMove.make(&"step", 0.95, 0.12, 1.2).near(20.0, 50.0).circle(46.0).hurts(1, 210.0).weighs(1.2, 6.0, 1).strikes(_shake_floor),
		EnemyMove.make(&"turn", 0.48, 0.12, 0.9).near(0.0, 30.0).arc(32.0, 95.0).hurts(1, 230.0).weighs(1.0, 3.0, 1).answering(&"backstab") \
				.when(func(read: MarenRead) -> float: return 5.0 if read.side > 90.0 else 0.0).strikes(_slam),
		EnemyMove.make(&"leap", 0.9, LEAP_TIME, 1.2).near(40.0, 82.0).lane(LEAP_SPEED * LEAP_TIME, 9.0).hurts(1, 220.0).weighs(1.4, 6.0, 1).aims(0.75).runs(_leap),
	]


## Cracked, never relit: there is nobody inside.
func can_be_relit() -> bool:
	return false


func is_stone() -> bool:
	return state in [State.IDLE, State.CHASE, State.SEARCH, State.RETURN] and _looked_at >= freeze_delay \
			or state == State.IDLE


## Before a leap it keeps its hands over its face: only the lane on the floor tells.
func art_action() -> StringName:
	return &"idle" if state == State.WINDUP and moves.current != null and moves.current.id == &"leap" and _state_time < 0.55 else &""


func _is_watched() -> bool:
	if target == null or not is_instance_valid(target) or not target.has_method(&"get_aim_position"):
		return false
	var aim: Vector2 = (target.call(&"get_aim_position") as Vector2) - target.global_position
	var here: Vector2 = global_position - target.global_position
	return aim != Vector2.ZERO and absf(aim.angle_to(here)) <= deg_to_rad(look_angle)


func _stone(_damage: int, _knockback: Vector2, _source: Node2D, effects: HitEffects) -> bool:
	if not is_stone() or (effects != null and effects.armor_break > 0.0):
		return false
	EventBus.sfx_requested.emit(&"hit_hammer_armored")
	ImpactBurst.spawn(get_parent(), global_position + CombatFx.BODY_OFFSET, Vector2.UP, 0.3, true)
	return true


func _physics_process(delta: float) -> void:
	_looked_at = _looked_at + delta if _is_watched() else 0.0
	super._physics_process(delta)


func _process_idle(_delta: float) -> void:
	velocity = Vector2.ZERO
	if can_see_target(data.detection_radius):
		MarenHint.once(target, &"hint_watching_statue", &"MAREN_HINT_STATUE")
		_notice_target()


func _process_chase(delta: float) -> void:
	if is_stone():
		velocity = Vector2.ZERO
		return
	super._process_chase(delta)
	_scrape_left -= delta
	if velocity != Vector2.ZERO and _scrape_left <= 0.0:
		_scrape_left = SCRAPE_EVERY
		EventBus.sfx_requested.emit(&"statue_scrape")


func _slam() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"ground_slam")


func _shake_floor() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"boss_slam")
	if Vfx.enabled():
		SkillFx.shockwave(get_parent(), global_position, 46.0)
		SkillFx.rocks(get_parent(), global_position, 6)


func _leap(_delta: float) -> void:
	velocity = moves.aim * LEAP_SPEED
	moves.hit_touching(12.0)


func _update_tint() -> void:
	super._update_tint()
	if is_stone() and _flash_time_left <= 0.0:
		_sprite.modulate = STONE_TINT
