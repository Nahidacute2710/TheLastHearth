extends WeaponSpecial
## Smith's Hammer special "Nện Đất" (C1): raise the hammer (red circle on the ground), slam: a
## shockwave ring grows around Maren, damages and pushes every enemy out and knocks rocks out of
## the air. Hits do not interrupt her during wind-up and slam (she still loses health). No armor break.
## Values 🧪 (docs/redesign/WEAPONS.md §3.3).

const WINDUP: float = 0.5
const WAVE_TIME: float = 0.25
const RECOVERY: float = 0.35
const RADIUS: float = 48.0
const DAMAGE: int = 3
const KNOCKBACK: float = 320.0
const WINDUP_MOVE_FACTOR: float = 0.2
const ZONE_COLOR: Color = Color(0.9, 0.2, 0.15)
const WAVE_COLOR: Color = Color(1.0, 0.75, 0.4)
## VFX batch: screen shake (0..1) when the hammer hits the floor.
const SHAKE: float = 1.0

enum Stage { IDLE, WINDUP, WAVE, RECOVERY }

var stage: Stage = Stage.IDLE
## Enemies hit by the current wave (tests).
var hit_this_slam: Array[HurtboxComponent] = []
var rocks_shot_down: int = 0

var _left: float = 0.0
var _area: Area2D = null
var _shape: CircleShape2D = null


func _ready() -> void:
	_area = make_area(1.0)
	_area.monitoring = false
	_shape = (_area.get_child(0) as CollisionShape2D).shape as CircleShape2D
	add_child(_area)


func press(_direction: Vector2) -> bool:
	if stage != Stage.IDLE or cooldown_left > 0.0:
		return false
	stage = Stage.WINDUP
	_left = WINDUP
	hit_this_slam.clear()
	rocks_shot_down = 0
	EventBus.sfx_requested.emit(&"ground_slam_windup")
	queue_redraw()
	return true


func is_busy() -> bool:
	return stage != Stage.IDLE


func is_uninterruptible() -> bool:
	return stage == Stage.WINDUP or stage == Stage.WAVE


func move_factor() -> float:
	return WINDUP_MOVE_FACTOR if stage == Stage.WINDUP else (0.0 if stage == Stage.WAVE else 1.0)


func can_dodge() -> bool:
	return stage == Stage.IDLE or stage == Stage.RECOVERY


func get_wave_radius() -> float:
	return _shape.radius if stage == Stage.WAVE else 0.0


func cancel() -> void:
	stage = Stage.IDLE
	_area.set_deferred(&"monitoring", false)
	queue_redraw()


func _tick(delta: float) -> void:
	if stage == Stage.IDLE:
		return
	_left -= delta
	queue_redraw()
	if stage == Stage.WAVE:
		var progress: float = clampf(1.0 - _left / WAVE_TIME, 0.0, 1.0)
		_shape.radius = maxf(RADIUS * progress, 4.0)
		_hit_wave()
	if _left > 0.0:
		return
	match stage:
		Stage.WINDUP:
			stage = Stage.WAVE
			_left = WAVE_TIME
			_shape.radius = 4.0
			_area.monitoring = true
			cooldown_left = weapon.special_cooldown
			EventBus.sfx_requested.emit(&"ground_slam")
			EventBus.screen_shake_requested.emit(SHAKE)
			Vfx.heavy_hit_sound()
		Stage.WAVE:
			_shape.radius = RADIUS
			_hit_wave()
			if GameState.blessings.leaves_hot_ring():
				BlessingZone.spawn(_area.global_position, 32.0, 2.0, 1, 0.0, attack.owner as Node2D)
			_area.set_deferred(&"monitoring", false)
			stage = Stage.RECOVERY
			_left = RECOVERY
		Stage.RECOVERY:
			stage = Stage.IDLE


func _hit_wave() -> void:
	var center: Vector2 = global_position
	rocks_shot_down += shoot_down_projectiles(center, _shape.radius)
	for hurtbox: HurtboxComponent in creatures_in(_area):
		if hit_this_slam.has(hurtbox):
			continue
		hit_this_slam.append(hurtbox)
		hit_creature(hurtbox, DAMAGE + GameState.get_food_damage_bonus(), center, KNOCKBACK)


## Drawn in the pivot's space; circles need no rotation.
func _draw() -> void:
	match stage:
		Stage.WINDUP:
			var progress: float = clampf(1.0 - _left / WINDUP, 0.0, 1.0)
			draw_circle(Vector2.ZERO, RADIUS, Color(ZONE_COLOR, 0.12 + 0.18 * progress))
			draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 32, Color(ZONE_COLOR, 0.8), 1.0)
		Stage.WAVE:
			draw_arc(Vector2.ZERO, _shape.radius, 0.0, TAU, 32, WAVE_COLOR, 3.0)
