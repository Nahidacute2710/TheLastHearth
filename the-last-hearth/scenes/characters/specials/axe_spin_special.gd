extends WeaponSpecial
## Woodcutter's Axe special "Xoay Rìu" (D2, COMBAT_V2.md §8.5): hold to spin, walking almost freely;
## every tick hits and pushes out everything around her, a pouncing Ash Wolf bounces off. Letting go
## throws the axe toward the aim; it comes back (AxeFlight). Attack pressed as it reaches her hand
## (CATCH_EARLY before to CATCH_LATE after) keeps the beat: the combo goes on at blow 2, harder.
## Branches: wind_axe whirls at the far point and draws creatures in; beat_axe: each caught beat makes
## her faster (PlayerAttack.beats). Values 🧪.

const TICK: float = 0.25
const FIRST_TICK: float = 0.05
const RADIUS: float = 22.0
const DAMAGE: int = 1
const KNOCKBACK: float = 120.0
const MAX_TIME: float = 2.0
const SPIN_MOVE_FACTOR: float = 0.7
const THROW_DAMAGE_BONUS: int = 0
const CATCH_EARLY: float = 0.14
const CATCH_LATE: float = 0.16
const CATCH_BONUS: int = 2
const WOLF_STUN: float = 0.8
const WOLF_KNOCKBACK: float = 260.0
const SPIN_COLOR: Color = Color(0.95, 0.85, 0.6)

enum Stage { IDLE, SPIN, AWAY, CATCH }

var stage: Stage = Stage.IDLE
var ticks: int = 0
var wolves_repelled: int = 0
var flight: AxeFlight = null
var caught_on_beat: int = 0

var _left: float = 0.0
var _tick_left: float = 0.0
var _angle: float = 0.0
var _area: Area2D = null
var _early: bool = false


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
	return stage == Stage.SPIN


func blocks_attack() -> bool:
	return stage == Stage.SPIN or stage == Stage.AWAY


func move_factor() -> float:
	return SPIN_MOVE_FACTOR if stage == Stage.SPIN else 1.0


## The axe is on its way: this press counts if it comes just before the catch; too early spoils it.
func on_attack_pressed() -> void:
	if stage == Stage.AWAY and flight != null and is_instance_valid(flight):
		_early = flight.time_to_hand() <= CATCH_EARLY




## A hit while spinning knocks her out of it (cooldown as if released).
func interrupt() -> bool:
	if stage != Stage.SPIN:
		return false
	_stop()
	return true


func cancel() -> void:
	if stage == Stage.SPIN:
		cooldown_left = weapon.special_cooldown
	if stage == Stage.AWAY and attack != null and attack.is_inside_tree() and attack.get_special() == self \
			and not (attack.owner as Player).is_dead() and GameState.get_active_weapon() != null and GameState.get_active_weapon().id == weapon.id:
		return
	_drop_flight()
	stage = Stage.IDLE
	_area.set_deferred(&"monitoring", false)
	queue_redraw()


func _exit_tree() -> void:
	_drop_flight()


func _drop_flight() -> void:
	if flight != null and is_instance_valid(flight):
		flight.queue_free()
	flight = null


func art_move() -> StringName:
	return &"spinning" if stage == Stage.SPIN else &""


func is_weapon_away() -> bool:
	return stage == Stage.AWAY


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
		Stage.AWAY:
			if flight == null or not is_instance_valid(flight):
				_back_in_hand()
		Stage.CATCH:
			_left -= delta
			if _left <= 0.0:
				stage = Stage.IDLE


## Out of the spin the axe goes where she aims.
func _stop() -> void:
	_area.set_deferred(&"monitoring", false)
	cooldown_left = weapon.special_cooldown
	queue_redraw()
	var level: Node = SceneRouter.get_current_level()
	if level == null:
		stage = Stage.IDLE
		return
	stage = Stage.AWAY
	_early = false
	flight = AxeFlight.new()
	flight.special = self
	flight.holder = attack.owner as Node2D
	flight.damage = weapon.damage + THROW_DAMAGE_BONUS + GameState.get_food_damage_bonus()
	flight.hovers = weapon.branch == &"wind_axe"
	flight.returned.connect(_back_in_hand)
	var aim: Vector2 = attack._aim_direction()
	# A hit may end the spin in the middle of the physics step: areas are only born after it.
	_let_fly.call_deferred(flight, level, attack.global_position, aim)
	attack.rotation = aim.angle()
	EventBus.sfx_requested.emit(&"knife_throw")


func _let_fly(axe: AxeFlight, level: Node, from: Vector2, aim: Vector2) -> void:
	if is_instance_valid(axe) and is_instance_valid(level) and not axe.is_queued_for_deletion():
		level.add_child(axe)
		axe.launch(from, aim)


func _back_in_hand() -> void:
	flight = null
	if stage != Stage.AWAY:
		return
	EventBus.sfx_requested.emit(&"pickup")
	stage = Stage.CATCH
	_left = CATCH_LATE
	if _early:
		catch_beat()


## True when a press now would keep the beat (PlayerAttack asks before a normal blow).
func catch_beat() -> bool:
	if stage != Stage.CATCH:
		return false
	stage = Stage.IDLE
	caught_on_beat += 1
	attack.beats = mini(attack.beats + 1, PlayerAttack.BEAT_MAX) if weapon.branch == &"beat_axe" else 0
	EventBus.sfx_requested.emit(&"parry_success")
	SkillFx.sparks(attack.get_parent().get_parent(), attack.global_position, Vector2.UP, 10, 120.0)
	attack.continue_combo(1, CATCH_BONUS, attack._aim_direction())
	return true


func _hit_all() -> void:
	ticks += 1
	for hurtbox: HurtboxComponent in creatures_in(_area):
		hit_creature(hurtbox, DAMAGE + _wood_bite(hurtbox) + GameState.get_food_damage_bonus(), global_position, KNOCKBACK)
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
	if Vfx.enabled():
		_draw_ash_tornado()
		return
	draw_arc(Vector2.ZERO, RADIUS, _angle, _angle + PI * 1.2, 16, Color(SPIN_COLOR, 0.8), 2.0)
	draw_arc(Vector2.ZERO, RADIUS * 0.7, _angle + PI, _angle + PI * 1.8, 12, Color(SPIN_COLOR, 0.5), 1.0)


## VFX batch V2: an ash tornado (layered spinning rings, flakes swirling up, ember glints).
func _draw_ash_tornado() -> void:
	for ring: int in 4:
		var r: float = RADIUS * (0.45 + 0.18 * ring)
		var start: float = _angle * (1.0 + 0.25 * ring) + ring * 1.7
		var color: Color = Color(Vfx.ASH_LIGHT if ring % 2 == 0 else Vfx.ASH, 0.75 - ring * 0.12)
		draw_arc(Vector2(0, -ring * 1.5), r, start, start + PI * (1.1 - ring * 0.12), 18, color, 2.5 - ring * 0.4)
	for flake: int in 18:
		var phase: float = flake * 2.39996
		var angle: float = _angle * (1.3 + (flake % 3) * 0.2) + phase
		var r: float = RADIUS * (0.35 + 0.65 * fmod(phase * 0.618, 1.0))
		var rise: float = fmod(_angle * 2.0 + phase, 8.0)
		var spot: Vector2 = (Vector2.from_angle(angle) * Vector2(r, r * 0.6) + Vector2(0, -rise)).round()
		var color: Color = Vfx.glow(Vfx.FIRE_ORANGE, 1.6) if flake % 6 == 0 else Color(Vfx.ASH_WHITE, 0.8)
		draw_rect(Rect2(spot, Vector2.ONE * (2.0 if flake % 4 == 0 else 1.0)), color)


## D2.1: a turning axe chips a living stump twice as deep (the combo has WeaponData.wood_bonus).
func _wood_bite(hurtbox: HurtboxComponent) -> int:
	var enemy: Enemy = hurtbox.owner as Enemy
	return DAMAGE if enemy != null and enemy.data.wooden and not enemy.is_big() else 0
