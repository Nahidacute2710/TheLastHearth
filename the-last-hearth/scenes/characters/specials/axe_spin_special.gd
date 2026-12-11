extends WeaponSpecial
## Woodcutter's Axe special "Xoay Rìu" (C1): hold to spin. Every tick hits every enemy around Maren
## and pushes them out; she walks slowly. A pouncing Ash Wolf that runs into the spin is thrown back
## and stunned. Releasing (or the max time) leaves her off balance for a moment; the cooldown starts
## then. Values 🧪 (docs/redesign/WEAPONS.md §3.4).

const TICK: float = 0.25
const FIRST_TICK: float = 0.05
const RADIUS: float = 22.0
const DAMAGE: int = 1
const KNOCKBACK: float = 120.0
const MAX_TIME: float = 2.5
const STAGGER: float = 0.3
const SPIN_MOVE_FACTOR: float = 0.4
const WOLF_STUN: float = 0.8
const WOLF_KNOCKBACK: float = 260.0
const SPIN_COLOR: Color = Color(0.95, 0.85, 0.6)

enum Stage { IDLE, SPIN, STAGGER }

var stage: Stage = Stage.IDLE
var ticks: int = 0
var wolves_repelled: int = 0

var _left: float = 0.0
var _tick_left: float = 0.0
var _angle: float = 0.0
var _area: Area2D = null


func _ready() -> void:
	_area = make_area(RADIUS)
	_area.monitoring = false
	add_child(_area)


func press(_direction: Vector2) -> bool:
	if stage != Stage.IDLE or cooldown_left > 0.0:
		return false
	stage = Stage.SPIN
	_left = MAX_TIME
	# First hit a few frames in: the area needs one physics step to see overlaps.
	_tick_left = FIRST_TICK
	ticks = 0
	_area.monitoring = true
	EventBus.sfx_requested.emit(&"axe_spin")
	return true


func release() -> void:
	if stage == Stage.SPIN:
		_stop()


func is_busy() -> bool:
	return stage != Stage.IDLE


func move_factor() -> float:
	return SPIN_MOVE_FACTOR if stage == Stage.SPIN else (0.0 if stage == Stage.STAGGER else 1.0)


func can_dodge() -> bool:
	return stage == Stage.IDLE


## A hit while spinning knocks her out of it (cooldown as if released).
func interrupt() -> bool:
	if stage != Stage.SPIN:
		return false
	_stop()
	return true


func cancel() -> void:
	if stage == Stage.SPIN:
		cooldown_left = weapon.special_cooldown
	stage = Stage.IDLE
	_area.set_deferred(&"monitoring", false)
	queue_redraw()


func _tick(delta: float) -> void:
	match stage:
		Stage.SPIN:
			_angle += delta * TAU * 3.0
			queue_redraw()
			_repel_wolves()
			_tick_left -= delta
			if _tick_left <= 0.0:
				_tick_left += TICK
				_hit_all()
			_left -= delta
			if _left <= 0.0:
				_stop()
		Stage.STAGGER:
			_left -= delta
			if _left <= 0.0:
				stage = Stage.IDLE


func _stop() -> void:
	stage = Stage.STAGGER
	_left = STAGGER
	cooldown_left = weapon.special_cooldown
	_area.set_deferred(&"monitoring", false)
	queue_redraw()


func _hit_all() -> void:
	ticks += 1
	for hurtbox: HurtboxComponent in creatures_in(_area):
		hit_creature(hurtbox, DAMAGE + GameState.get_food_damage_bonus(), global_position, KNOCKBACK)
	if ticks % 2 == 1:
		EventBus.sfx_requested.emit(&"swing")


## A pouncing wolf touching the spin bounces off, stunned (checked every frame, before its bite).
func _repel_wolves() -> void:
	for hurtbox: HurtboxComponent in creatures_in(_area):
		var wolf: AshWolf = hurtbox.owner as AshWolf
		if wolf == null or wolf.state != Enemy.State.ATTACK:
			continue
		var effects: HitEffects = HitEffects.new()
		effects.stun = WOLF_STUN
		if hit_creature(hurtbox, DAMAGE, global_position, WOLF_KNOCKBACK, effects):
			wolves_repelled += 1


func _draw() -> void:
	if stage != Stage.SPIN:
		return
	draw_arc(Vector2.ZERO, RADIUS, _angle, _angle + PI * 1.2, 16, Color(SPIN_COLOR, 0.8), 2.0)
	draw_arc(Vector2.ZERO, RADIUS * 0.7, _angle + PI, _angle + PI * 1.8, 12, Color(SPIN_COLOR, 0.5), 1.0)
