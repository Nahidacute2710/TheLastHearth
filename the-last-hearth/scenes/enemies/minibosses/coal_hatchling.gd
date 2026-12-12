class_name CoalHatchling
extends CoalBeetle
## C3 playtest (owner 2026-12-12), Brood Mother phase 2: a hatchling from a phase-2 egg. Runs at
## Maren; close enough (`TOUCH`) it stops, swells and glints (a real attack), then bursts
## (`BURST_RADIUS`, `BURST_DAMAGE`) and dies. Uses the Coal Beetle scene with this script.

const TOUCH: float = 18.0
const BURST_RADIUS: float = 22.0
const BURST_DAMAGE: int = 1
const FUSE_TIME: float = 0.5
const SWELL: float = 1.4

var burst: bool = false


func _ready() -> void:
	super._ready()
	glint = AttackGlint.new()
	glint.position = Vector2(0.0, -14.0)
	add_child(glint)


func _process_chase(_delta: float) -> void:
	if target != null and global_position.distance_to(target.global_position) <= TOUCH:
		velocity = Vector2.ZERO
		_begin_windup()
	else:
		_walk_to(target.global_position if target != null else last_seen_position, data.move_speed * 1.3)


func _current_windup() -> float:
	return FUSE_TIME


func _process_attack(_delta: float) -> void:
	velocity = Vector2.ZERO
	if state != State.WINDUP:
		return
	var swell: float = 1.0 + (SWELL - 1.0) * clampf(_state_time / FUSE_TIME, 0.0, 1.0)
	_sprite.scale = _sprite_base_scale * swell
	if _state_time >= FUSE_TIME:
		_burst()


func _burst() -> void:
	burst = true
	EventBus.sfx_requested.emit(&"barrel_blast")
	if target != null and is_instance_valid(target) and target.global_position.distance_to(global_position) <= BURST_RADIUS:
		var hurtbox: HurtboxComponent = target.call(&"get_hurtbox") as HurtboxComponent
		if hurtbox != null:
			hurtbox.receive_hit(BURST_DAMAGE, global_position.direction_to(target.global_position) * 120.0, self)
	_health.take_damage(_health.current_health)
