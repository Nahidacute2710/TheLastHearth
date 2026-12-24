class_name WatchingStatue
extends HollowMiner
## Watching Statue (C6): stone while Maren aims toward it (nothing hurts it then, except a blow that
## cracks armor); slides at her when she looks away. Once it raises its arms it cannot turn back to
## stone until it has recovered: that is when it can be hurt. Reads Player.get_aim_position().

const STONE_TINT: Color = Color(0.72, 0.76, 0.84)
const SCRAPE_EVERY: float = 0.55

## Half-angle of Maren's look (degrees) 🧪.
@export var look_angle: float = 40.0
## Still soft this long after she looks at it (s) 🧪: a quick turn can catch it.
@export var freeze_delay: float = 0.25

var _looked_at: float = 0.0
var _scrape_left: float = 0.0


func _ready() -> void:
	super._ready()
	_hurtbox.guard = _stone


func is_stone() -> bool:
	return state in [State.IDLE, State.CHASE, State.SEARCH, State.RETURN] and _looked_at >= freeze_delay \
			or state == State.IDLE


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


func _update_tint() -> void:
	super._update_tint()
	if is_stone() and _flash_time_left <= 0.0:
		_sprite.modulate = STONE_TINT
