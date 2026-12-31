class_name PlayerAttack
extends Node2D
## Weapon pivot of the player (C1 redesign, docs/redesign/WEAPONS.md). Runs the carried weapon's
## combo step by step: startup (telegraph drawn, no damage) → active (hitbox on, arc shown) →
## recovery. A press during a step is buffered and continues the combo when the step ends; a press
## after it continues it inside WeaponData.chain_window (or the rhythm window of the axe). The Smith
## Hammer charges instead (3 levels, HammerCharge; step numbers in SwingStats). The special (right mouse button) is a
## WeaponSpecial child created per weapon; a special pressed mid-swing is buffered
## D2: pressed INSIDE a combo the right mouse button is a finisher instead (WeaponData.finishers).
## (WeaponData.special_buffer) and fires as soon as the swing's active part ends. Reads GameState.get_active_weapon() (forge upgrades).

signal attack_landed(hurtbox: HurtboxComponent)
## C1: a creature (not an ore vein or a trunk) was hit; `by_special` for the weapon special (Warmth).
signal creature_hit(hurtbox: HurtboxComponent, by_special: bool)
## D1: a blow steps forward `distance` px over `seconds` (the player body moves itself). `through`:
## past creatures, unhurt.
signal lunged(direction: Vector2, distance: float, seconds: float, through: bool)
## D2: a finisher started (1, 2 or 3).
signal finisher_used(number: int)

enum Phase { IDLE, STARTUP, ACTIVE, RECOVERY }

## Hit circle radius in player.tscn (radii scale from it).
const BASE_HIT_RADIUS: float = 11.0
## The swing arc is drawn this far behind the hit circle centre.
const SWING_SPRITE_BACK: float = 4.0
const FINISHER_TINT_BOOST: float = 1.4
## Arc colour of a critical or backstab hit 🧪.
const CRIT_TINT: Color = Color(1.0, 0.9, 0.55)
const STARTUP_COLOR: Color = Color(1.0, 1.0, 1.0, 0.45)
## VFX batch: screen shake strength (0..1) of a top-level hammer charge (heavy hits only).
const SHAKE_CHARGE_3: float = 0.8
## VFX batch V3: the big gold number of a crit/backstab.
const CRIT_NUMBER_SIZE: int = 16
const CRIT_NUMBER_OFFSET: Vector2 = Vector2(0, -20)
const CritFlash: GDScript = preload("res://scenes/effects/crit_flash.gd")
## D1: Maren keeps turning toward the aim while a blow winds up (rad/s) 🧪.
const TURN_SPEED: float = 14.0
## Gap between the hits of a flurry (AttackStep.repeats).
const REPEAT_GAP: float = 0.05
const LUNGE_TIME_MIN: float = 0.08
const LUNGE_TIME_MAX: float = 0.2
## Openings: which blow replaces the combo's first step.
const OPEN_DODGE: StringName = &"dodge_hit"
const OPEN_PARRY: StringName = &"parry_hit"
const OPEN_SWAP: StringName = &"swap_hit"
## A swap this soon after a combo blow links; the link blow waits this long 🧪.
const SWAP_LINK: float = 0.5
const SWAP_FOLLOW_UP: float = 0.6
## D2: how long after a blow the right mouse button still means "finisher" 🧪.
const FINISHER_WINDOW: float = 0.32
const HOP_TIME: float = 0.14
## How near counts as "around her" for a weapon's crowd rules.
const CROWD_RADIUS: float = 60.0
## Ringing hammer: when and how strong the second shock is.
const AFTERSHOCK_DELAY: float = 0.45
## Beat axe: faster per caught beat, up to BEAT_MAX.
const BEAT_SPEED: float = 0.12
const BEAT_MAX: int = 3
const CRIT_OPEN_TIME: float = 1.2
const SPECIALS: Dictionary[StringName, String] = {
	&"armor_break": "res://scenes/characters/specials/armor_break_special.gd",
	&"knife_throw": "res://scenes/characters/specials/knife_throw_special.gd",
	&"ground_slam": "res://scenes/characters/specials/ground_slam_special.gd",
	&"axe_spin": "res://scenes/characters/specials/axe_spin_special.gd",
}

static var _special_scripts: Dictionary[StringName, GDScript] = {}

## Returns the global aim point (set by Player); used by hold-to-repeat.
var aim_provider: Callable = Callable()
## Asked before a buffered special fires (the player's state may have changed); true = allowed.
var special_gate: Callable = Callable()
## Facts about the last step that went active (tests, bot, HUD).
var last_swing_charged: bool = false
var last_charge_level: int = 0
var last_swing_crit: bool = false
## True while the pivot hitbox carries a special's strike (Armor Break), not a combo step.
var _strike_is_special: bool = false
## D2.1: where the running blow landed (INF = nowhere yet): the hammer's quake starts there.
var _quake_at: Vector2 = Vector2.INF
var last_swing_combo: bool = false
var last_step_index: int = -1
## Hurtboxes the current activation backstabbed.
var last_backstabs: int = 0
## Rolls critical hits; tests can seed it.
var crit_rng: RandomNumberGenerator = RandomNumberGenerator.new()

## True for presses from the player's input: the blow follows the aim until it goes out.
var track_aim: bool = false
## Opening used by the last step (OPEN_*), &"" for a normal one.
var last_opening: StringName = &""

## Number of the last finisher used (0 = none yet).
var last_finisher: int = 0
## D2 beat axe: caught beats in a row.
var beats: int = 0

var _finisher_left: float = -1.0
var _finisher_direction: Vector2 = Vector2.RIGHT
## Damage added to the next blow (a caught axe).
var _bonus_next: int = 0
var _bonus: int = 0
var _crit_open_left: float = 0.0
var _swing_number: int = 0
var _openings: Dictionary[StringName, float] = {}
var _repeats_left: int = 0
var _finisher_next: bool = false
var _phase: Phase = Phase.IDLE
var _phase_left: float = 0.0
## D7: how long the running phase lasts from its start (the art reads its progress).
var _phase_length: float = 0.0
var _step: AttackStep = null
var _step_index: int = -1
var _step_charge_level: int = 0
var _since_active_end: float = INF
var _since_step_start: float = INF
var _buffered: bool = false
var _buffer_time: float = 0.0
var _buffer_direction: Vector2 = Vector2.RIGHT
## Seconds the buffered special press stays valid (< 0: none).
var _special_buffer_left: float = -1.0
var _strike_hit_stop: float = -1.0
var _special_buffer_direction: Vector2 = Vector2.RIGHT
var _eager: bool = false
var _attack_held: bool = false
var _charge: HammerCharge = HammerCharge.new()
var _special: WeaponSpecial = null
var _special_weapon: StringName = &""
## D1: cooldown left of the special of the weapon on her back.
var _special_cooldowns: Dictionary[StringName, float] = {}
var _backstabbed: Array[HurtboxComponent] = []
var _arc_left: float = 0.0
var _weapon_id: StringName = &""

var _trail: SwingTrail = null

@onready var _hitbox: HitboxComponent = $Hitbox
@onready var _swing_sprite: Sprite2D = $SwingSprite


func _ready() -> void:
	_hitbox.attacker = owner as Node2D
	_hitbox.hit_landed.connect(_on_hit_landed)
	_hitbox.damage_modifier = _backstab_bonus
	_swing_sprite.visible = false
	_trail = SwingTrail.new()
	add_child(_trail)
	# Read while the level loads: the first use of a weapon would stop the game for 12 ms (TECH-015).
	for id: StringName in SPECIALS:
		if not _special_scripts.has(id) and ResourceLoader.exists(SPECIALS[id]):
			_special_scripts[id] = load(SPECIALS[id]) as GDScript


## VFX batch V2: the slash trail of the last swing (tests).
func get_trail() -> SwingTrail:
	return _trail


func _physics_process(delta: float) -> void:
	var weapon: WeaponData = GameState.get_active_weapon()
	_check_weapon(weapon)
	_since_active_end += delta
	_since_step_start += delta
	for id: StringName in _special_cooldowns:
		_special_cooldowns[id] = maxf(_special_cooldowns[id] - delta * GameState.blessings.special_cooldown_speed(), 0.0)
	for opening: StringName in _openings:
		_openings[opening] -= delta
	if _special_buffer_left >= 0.0:
		_special_buffer_left -= delta
	if _finisher_left >= 0.0:
		_finisher_left -= delta
	_crit_open_left = maxf(_crit_open_left - delta, 0.0)
	if _arc_left > 0.0:
		_arc_left -= delta
		if _arc_left <= 0.0:
			_swing_sprite.visible = false
	if _phase != Phase.IDLE:
		_phase_left -= delta
		if _phase_left <= 0.0:
			_advance_phase()
	if _charge.is_active():
		_tick_charge(weapon, delta)
	elif _phase == Phase.IDLE and _attack_held and weapon != null and weapon.hold_repeats:
		press_attack(_aim_direction())
	if _phase == Phase.STARTUP:
		if track_aim and aim_provider.is_valid():
			rotation = rotate_toward(rotation, _aim_direction().angle(), TURN_SPEED * delta)
		queue_redraw()


## Attack button pressed. Swings now (returns true), starts the charge (true), or buffers the press
## for the end of the current step (false).
func press_attack(direction: Vector2) -> bool:
	_attack_held = true
	var weapon: WeaponData = GameState.get_active_weapon()
	_check_weapon(weapon)
	if weapon == null or weapon.combo.is_empty():
		return false
	if _special != null and _special.blocks_attack():
		_special.on_attack_pressed()
		return false
	if _special != null and _special.catch_beat():
		return true
	if weapon.can_charge() and _phase == Phase.IDLE and _open_step(weapon) == null:
		return begin_charge()
	if _phase != Phase.IDLE:
		_buffered = true
		_buffer_time = _since_step_start
		_buffer_direction = direction
		return false
	return _start_next(weapon, direction, _since_step_start)


## D1: for `seconds` the next blow is the weapon's `opening` blow (after a dodge, parry or swap).
func open_follow_up(opening: StringName, seconds: float) -> void:
	_openings[opening] = seconds


func has_opening(opening: StringName) -> bool:
	return _openings.get(opening, 0.0) > 0.0


## True shortly after a combo blow landed or while one runs (a swap then links, §2.4).
func in_combo(window: float) -> bool:
	return _phase != Phase.IDLE or _since_active_end <= window


## The weapon in hand just changed (Player.swap_weapon): mid-combo, its first blow is the link blow.
func on_swapped(linked: bool) -> void:
	_check_weapon(GameState.get_active_weapon())
	_openings.erase(OPEN_DODGE)
	_openings.erase(OPEN_PARRY)
	if linked:
		open_follow_up(OPEN_SWAP, SWAP_FOLLOW_UP)


## The blow the best open window gives, or null.
func _open_step(weapon: WeaponData) -> AttackStep:
	if has_opening(OPEN_PARRY) and weapon.parry_step != null:
		return weapon.parry_step
	if has_opening(OPEN_SWAP) and weapon.swap_step != null:
		return weapon.swap_step
	if has_opening(OPEN_DODGE) and weapon.dodge_step != null:
		return weapon.dodge_step
	return null


## One press that is never buffered (tests, debug): true when a step (or the charge) started now.
func attack_towards(direction: Vector2) -> bool:
	if _phase != Phase.IDLE:
		return false
	track_aim = false
	var started: bool = press_attack(direction)
	_attack_held = false
	return started


## Attack button released: releases the hammer's charge.
func release_attack(direction: Vector2) -> bool:
	_attack_held = false
	return release_charge(direction) if _charge.is_active() else false


func begin_charge() -> bool:
	var weapon: WeaponData = GameState.get_active_weapon()
	if weapon == null or not weapon.can_charge() or _charge.is_active() or _phase != Phase.IDLE:
		return false
	_charge.begin()
	return true


## Swings at the charge level reached (level 0 = the normal swing with its startup).
func release_charge(direction: Vector2) -> bool:
	var weapon: WeaponData = GameState.get_active_weapon()
	if not _charge.is_active() or weapon == null:
		cancel_charge()
		return false
	var level: int = _charge.level
	cancel_charge()
	if level <= 0:
		return _start_next(weapon, direction, _since_step_start)
	_start_step(weapon, weapon.charge_steps[level - 1], -1, direction, level)
	return true


func cancel_charge() -> void:
	_charge.cancel()


func is_charging() -> bool:
	return _charge.is_active()


func get_charge_level() -> int:
	return _charge.level


## 0..1 toward the top charge level, 0 when not charging.
func get_charge_ratio() -> float:
	return _charge.ratio(GameState.get_active_weapon())


## Special button pressed / released.
func press_special(direction: Vector2) -> bool:
	_check_weapon(GameState.get_active_weapon())
	if _special == null or is_charging():
		return false
	if not _special.takes_every_press() and _press_finisher(direction):
		return true
	if _phase in [Phase.STARTUP, Phase.ACTIVE]:
		var weapon: WeaponData = GameState.get_active_weapon()
		_special_buffer_left = weapon.special_buffer if weapon != null else 0.0
		_special_buffer_direction = direction
		return false
	if _phase == Phase.RECOVERY:
		_end_step()
	return _special.press(direction)


## D2: mid-combo the press picks the finisher by the blows made so far. True when one started or waits.
func _press_finisher(direction: Vector2) -> bool:
	var weapon: WeaponData = GameState.get_active_weapon()
	if weapon == null or finisher_ready() == 0:
		return false
	if _phase in [Phase.STARTUP, Phase.ACTIVE]:
		_finisher_left = 0.6
		_finisher_direction = direction
		return true
	_start_finisher(weapon, direction)
	return true


## Which finisher the right mouse button would give now (1..3), 0 = the special.
func finisher_ready() -> int:
	var weapon: WeaponData = GameState.get_active_weapon()
	if weapon == null or weapon.finishers.is_empty() or _step_index < 0 or _step == null or _step.name_key != &"" or _step.follow != null:
		return 0
	if _phase == Phase.IDLE and _since_active_end > FINISHER_WINDOW:
		return 0
	return mini(_step_index + 1, weapon.finishers.size())


func _start_finisher(weapon: WeaponData, direction: Vector2) -> void:
	var number: int = finisher_ready()
	_finisher_left = -1.0
	if number == 0:
		return
	_buffered = false
	_finisher_next = false
	_eager = false
	last_opening = &""
	last_finisher = number
	if _phase != Phase.IDLE:
		_end_step()
	_start_step(weapon, weapon.finishers[number - 1], -1, direction, 0)
	finisher_used.emit(number)


## D2 (axe): the combo goes on from blow `index` with `bonus` more damage, whatever the rhythm.
func continue_combo(index: int, bonus: int, direction: Vector2) -> void:
	var weapon: WeaponData = GameState.get_active_weapon()
	if weapon == null or weapon.combo.is_empty():
		return
	if _phase != Phase.IDLE:
		_end_step()
	_bonus_next = bonus
	last_opening = &""
	var step: int = clampi(index, 0, weapon.combo.size() - 1)
	_start_step(weapon, weapon.combo[step], step, direction, 0)


## D2 (anchor pickaxe): the next blow within `seconds` is critical.
func open_crit(seconds: float = CRIT_OPEN_TIME) -> void:
	_crit_open_left = seconds


## Maren dodged (Player): some branches answer by themselves.
func on_dodged() -> void:
	if _special != null:
		_special.on_dodged()


func lunge(direction: Vector2, distance: float, seconds: float, through: bool = false) -> void:
	lunged.emit(direction, distance, seconds, through)


func _tempo(weapon: WeaponData) -> float:
	return weapon.timing_factor * (1.0 - BEAT_SPEED * beats if weapon.branch == &"beat_axe" else 1.0)


func release_special() -> void:
	if _special != null:
		_special.release()


func get_special() -> WeaponSpecial:
	return _special


## Hit-stop of the hit that just landed: a special's own (strike(hit_stop)) or the weapon's.
func get_hit_stop_time() -> float:
	if _strike_is_special and _strike_hit_stop >= 0.0:
		return _strike_hit_stop
	var weapon: WeaponData = GameState.get_active_weapon()
	return weapon.hit_stop_time if weapon != null else 0.0


## True while a special press waits for the current swing to end (tests, HUD).
func has_buffered_special() -> bool:
	return _special_buffer_left >= 0.0


## True while the special keeps Maren from normal attacks (e.g. the cleaver is in the air).
func blocks_attack_now() -> bool:
	return _special != null and _special.blocks_attack()


## Any step (startup, active or recovery) or a running special.
func is_swinging() -> bool:
	return _phase != Phase.IDLE or (_special != null and _special.is_busy())


func get_phase() -> Phase:
	return _phase


## Combo step (0-based) of the current or last swing; -1 before any (art reads it).
func get_step_index() -> int:
	return _step_index


## Seconds the current (or last) step lasts from start to end of recovery (animation timing).
func get_step_duration() -> float:
	var weapon: WeaponData = GameState.get_active_weapon()
	if _step == null or weapon == null:
		return 0.0
	return (_step.startup + _step.active + _step.recovery) * _tempo(weapon)


## D7: how far the running phase is, 0..1 (the art shows the frame that belongs to it).
func get_phase_progress() -> float:
	return clampf(1.0 - _phase_left / _phase_length, 0.0, 1.0) if _phase_length > 0.0 else 1.0


## D7: name of the blow for the art: "1".."4" combo, "f1".."f3" finisher, "c1".."c3" charge,
## "dodge" / "parry" / "swap" openings.
func get_blow_name() -> StringName:
	var weapon: WeaponData = GameState.get_active_weapon()
	if _step == null or weapon == null:
		return &""
	if _step_index >= 0:
		return StringName(str(_step_index + 1))
	if _step_charge_level > 0:
		return StringName("c%d" % _step_charge_level)
	if _step == weapon.dodge_step:
		return &"dodge"
	if _step == weapon.parry_step:
		return &"parry"
	if _step == weapon.swap_step:
		return &"swap"
	if _step.follow != null:
		return &"2"  # the small blow before the big one
	if _step.name_key != &"" and last_finisher > 0:
		return StringName("f%d" % last_finisher)
	return &"1"


## Movement speed multiplier now.
func get_move_factor() -> float:
	var weapon: WeaponData = GameState.get_active_weapon()
	if weapon == null:
		return 1.0
	if _special != null and (_special.is_busy() or _special.blocks_attack()):
		return _special.move_factor()
	if is_charging():
		return weapon.charge_move_factor
	return weapon.swing_move_factor if _phase != Phase.IDLE else 1.0


## True when a guard or a skill may start: anything but a blow that is landing right now.
func can_guard() -> bool:
	return _phase != Phase.ACTIVE and (_special == null or not _special.is_busy())


func cancel_for_dodge() -> void:
	cancel_charge()
	_buffered = false
	_special_buffer_left = -1.0
	_finisher_left = -1.0
	# A thrown knife keeps flying through a dodge; only a special Maren is performing is cancelled.
	if _special != null and _special.is_busy():
		_special.cancel()
	if _phase != Phase.IDLE:
		_end_step()


## A special hit a creature outside the pivot hitbox (thrown knife, slam ring, spin): same feedback
## and signal as a normal hit.
func report_special_hit(hurtbox: HurtboxComponent, crit: bool, damage: int = 0) -> void:
	if crit:
		_crit_feedback(hurtbox.global_position, damage)
	attack_landed.emit(hurtbox)
	creature_hit.emit(hurtbox, true)


## Maren was hit. Returns true when she staggers (false: a steady charge or an uninterruptible
## special keeps her on her feet). Charges and startups are lost either way.
func on_owner_hurt() -> bool:
	var weapon: WeaponData = GameState.get_active_weapon()
	beats = 0
	if _special != null and _special.is_uninterruptible():
		return false
	if _special != null:
		_special.interrupt()
	var steady: bool = is_charging() and weapon != null and _charge.level >= weapon.charge_steady_level
	cancel_charge()
	_buffered = false
	_special_buffer_left = -1.0
	if _phase != Phase.IDLE:
		_end_step()
	return not steady


func cancel_all() -> void:
	cancel_charge()
	_attack_held = false
	_special_buffer_left = -1.0
	if _special != null:
		_special.cancel()
	if _phase != Phase.IDLE:
		_end_step()


## Radius of the hit circle of the last hit (tests and debug).
func get_hit_radius() -> float:
	return BASE_HIT_RADIUS * _hitbox.scale.x


## One hit with the pivot hitbox, used by specials: aims, sets damage/effects, turns the hitbox on.
func strike(direction: Vector2, reach: float, radius: float, damage: int, knockback: float, effects: HitEffects, active_time: float, tint: Color, mining: int = -1, hit_stop: float = -1.0) -> void:
	rotation = (direction if direction != Vector2.ZERO else Vector2.RIGHT).angle()
	_hitbox.scale = Vector2.ONE * radius / BASE_HIT_RADIUS
	_hitbox.position = Vector2(reach, 0.0)
	_hitbox.damage = damage
	_hitbox.knockback_force = knockback
	_hitbox.effects = effects
	var weapon: WeaponData = GameState.get_active_weapon()
	_hitbox.mining_damage = mining if mining >= 0 else (weapon.mining_damage if weapon != null else 1)
	_hitbox.chopping_damage = _hitbox.mining_damage if mining >= 0 else (weapon.get_chopping_damage() if weapon != null else 1)
	_backstabbed.clear()
	last_backstabs = 0
	last_swing_crit = false
	_strike_is_special = true
	_strike_hit_stop = hit_stop
	_hitbox.max_creatures = 0
	_quake_at = Vector2.INF
	_hitbox.activate(active_time)
	_show_arc(_hitbox.position.x, _hitbox.scale, tint, active_time)


func _start_next(weapon: WeaponData, direction: Vector2, since_start: float) -> bool:
	var opening: AttackStep = _open_step(weapon)
	if opening != null:
		last_opening = OPEN_PARRY if opening == weapon.parry_step else (OPEN_SWAP if opening == weapon.swap_step else OPEN_DODGE)
		_openings.clear()
		_eager = false
		_start_step(weapon, opening, -1, direction, 0)
		_finisher_next = opening.opens_finisher
		return true
	last_opening = &""
	if _finisher_next:
		_finisher_next = false
		_eager = false
		_start_step(weapon, weapon.combo[-1], weapon.combo.size() - 1, direction, 0)
		return true
	var index: int = 0
	var penalty: bool = false
	if weapon.rhythm_max > 0.0:
		if _step_index >= 0 and since_start >= weapon.rhythm_min and since_start <= weapon.rhythm_max + GameState.blessings.rhythm_window_bonus():
			index = (_step_index + 1) % weapon.combo.size()
		elif _step_index >= 0 and since_start < weapon.rhythm_min:
			penalty = true
	elif _step_index >= 0 and (since_start == -1.0 or _since_active_end <= weapon.chain_window):
		index = (_step_index + 1) % weapon.combo.size()
	_eager = penalty
	_start_step(weapon, weapon.combo[index], index, direction, 0)
	if weapon.rhythm_max > 0.0 and index > 0:
		EventBus.sfx_requested.emit(&"rhythm_tick")
	return true


func _start_step(weapon: WeaponData, step: AttackStep, index: int, direction: Vector2, charge_level: int) -> void:
	rotation = (direction if direction != Vector2.ZERO else Vector2.RIGHT).angle()
	_step = step
	_swing_number += 1
	_bonus = _bonus_next
	_bonus_next = 0
	_step_index = index if index >= 0 else -1
	_step_charge_level = charge_level
	_since_step_start = 0.0
	_buffered = false
	_repeats_left = step.repeats - 1
	if charge_level > 0:
		last_opening = &""
	if step.lunge > 0.0:
		var seconds: float = clampf((step.startup + step.active) * _tempo(weapon), LUNGE_TIME_MIN, LUNGE_TIME_MAX)
		lunged.emit(Vector2.RIGHT.rotated(rotation), step.lunge, seconds, step.pass_through)
	_phase = Phase.STARTUP
	_phase_left = step.startup * _tempo(weapon)
	_phase_length = _phase_left
	if _phase_left <= 0.0:
		_advance_phase()
	queue_redraw()


func _advance_phase() -> void:
	var weapon: WeaponData = GameState.get_active_weapon()
	if weapon == null or _step == null:
		_end_step()
		return
	match _phase:
		Phase.STARTUP:
			_phase = Phase.ACTIVE
			_phase_left = _step.active * _tempo(weapon)
			_phase_length = _phase_left
			_go_active(weapon)
		Phase.ACTIVE when _repeats_left > 0:
			_repeats_left -= 1
			_hitbox.deactivate()
			_phase = Phase.STARTUP
			_phase_left = REPEAT_GAP
			_phase_length = _phase_left
		Phase.ACTIVE:
			_quake(weapon)
			_phase = Phase.RECOVERY
			_since_active_end = 0.0
			_phase_left = (_step.recovery + (weapon.eager_penalty if _eager else 0.0)) * _tempo(weapon) * _crowd_factor(weapon)
			_phase_length = _phase_left
			if _step.follow != null:
				_start_step(weapon, _step.follow, -1, Vector2.RIGHT.rotated(rotation), 0)
				return
			if _finisher_left >= 0.0:
				_start_finisher(weapon, _finisher_direction)
				queue_redraw()
				return
			if _special_buffer_left >= 0.0:
				_fire_buffered_special()
				queue_redraw()
				return
		Phase.RECOVERY:
			_end_step()
			if _buffered:
				_buffered = false
				var held: bool = _attack_held
				if weapon.can_charge() and held:
					begin_charge()
					return
				_start_next(weapon, _buffer_direction, _buffer_time if weapon.rhythm_max > 0.0 else -1.0)
				_attack_held = held
	queue_redraw()


## The swing's active part ended with a special press waiting: the special replaces the recovery
## (a special may always cancel recovery) and the buffered combo press is dropped.
func _fire_buffered_special() -> void:
	_special_buffer_left = -1.0
	if special_gate.is_valid() and not special_gate.call():
		return
	_buffered = false
	press_special(_special_buffer_direction)


func _end_step() -> void:
	_phase = Phase.IDLE
	_phase_left = 0.0
	_hitbox.deactivate()
	queue_redraw()


func _go_active(weapon: WeaponData) -> void:
	var step: AttackStep = _step
	var radius: float = step.hit_radius + weapon.radius_bonus
	_hitbox.scale = Vector2.ONE * radius / BASE_HIT_RADIUS
	_hitbox.position = Vector2(step.reach, 0.0)
	var damage: int = SwingStats.step_damage(weapon, step, _step_charge_level, GameState.get_food_damage_bonus())
	damage += _bonus
	if weapon.crowd_damage > 0 and _crowded(weapon):
		damage += weapon.crowd_damage
	last_swing_crit = step.always_crit or (step.last_crit and _repeats_left == 0 and step.repeats > 1) or _crit_open_left > 0.0 \
			or weapon.crit_chance > 0.0 and crit_rng.randf() < weapon.crit_chance
	_crit_open_left = 0.0
	if last_swing_crit:
		damage = roundi(damage * weapon.crit_multiplier)
	_hitbox.damage = damage
	_hitbox.knockback_force = step.knockback + weapon.knockback_bonus
	_hitbox.mining_damage = weapon.mining_damage + step.mining_bonus + GameState.blessings.mining_bonus()
	_hitbox.chopping_damage = weapon.get_chopping_damage() + step.mining_bonus
	_hitbox.effects = SwingStats.step_effects(weapon, step, _step_charge_level)
	_hitbox.effects.trick = last_opening
	_backstabbed.clear()
	last_backstabs = 0
	last_swing_charged = _step_charge_level > 0
	last_charge_level = _step_charge_level
	last_swing_combo = step.finisher
	last_step_index = _step_index
	if _step_charge_level >= 3:
		EventBus.screen_shake_requested.emit(SHAKE_CHARGE_3)
		Vfx.heavy_hit_sound()
	# C4.2 Ringing Anvil: a top-level hammer charge leaves a hot ring where it lands.
	if _step_charge_level >= 3 and GameState.blessings.leaves_hot_ring():
		BlessingZone.spawn(_hitbox.global_position, 32.0, 2.0, 1, 0.0, owner as Node2D)
	_strike_is_special = false
	_hitbox.max_creatures = 1 if weapon.single_target and weapon.combo.has(step) else 0
	_quake_at = Vector2.INF
	_hitbox.activate(_phase_left)
	var tint: Color = CRIT_TINT if last_swing_crit else weapon.swing_tint * (FINISHER_TINT_BOOST if step.finisher or last_swing_charged else 1.0)
	_show_arc(step.reach, _hitbox.scale, tint, _phase_left + 0.04)
	if Vfx.enabled():
		var power: int = _step_charge_level if _step_charge_level > 0 else (1 if step.finisher else 0)
		_trail.play(weapon, step.reach, radius, _phase_left, maxi(_step_index, 0), power, step.arc_degrees)
	EventBus.sfx_requested.emit(step.sfx)
	_leave_trace(weapon, step, radius)


## What a finisher (or a branch of the last forge level) leaves behind.
func _leave_trace(weapon: WeaponData, step: AttackStep, radius: float) -> void:
	var at: Vector2 = _hitbox.global_position
	var forward: Vector2 = Vector2.RIGHT.rotated(rotation)
	var parent: Node = SceneRouter.get_current_level()
	if step.hop_back > 0.0:
		lunged.emit(-forward, step.hop_back, HOP_TIME, true)
	if parent == null:
		return
	if step.name_key != &"":
		FinisherFx.spawn(parent, self, step, radius, weapon.branch, step.repeats - _repeats_left, _repeats_left == 0 and step.follow == null)
	match step.trace:
		&"embers":
			for i: int in 7:
				SkillFx.sparks(parent, global_position + forward.rotated(deg_to_rad(-90.0 + i * 30.0)) * radius, forward.rotated(deg_to_rad(-90.0 + i * 30.0)), 3, 90.0)
		&"crack":
			GroundMark.spawn(parent, at, GroundMark.Kind.CRACK, radius * 1.5, 2.6)
			if step.name_key != &"":
				EventBus.screen_shake_requested.emit(SHAKE_CHARGE_3)
				Vfx.heavy_hit_sound()
			SkillFx.rocks(parent, at, 8)
		&"wind":
			SkillFx.shockwave(parent, global_position, radius)
	var heavy: bool = step.name_key != &"" and step.follow == null
	if weapon.branch == &"ember_tip" and heavy or weapon.branch == &"furnace_hammer" and (heavy or _step_charge_level >= 2):
		BlessingZone.spawn(at, 20.0, 2.0, 1, 0.0, owner as Node2D)
	if weapon.branch == &"ringing_hammer" and (heavy or _step_charge_level >= 1):
		aftershock(at, radius + 8.0, maxi(ceili(_hitbox.damage * 0.5), 1))


## D2.1, the cleaver: with a ring of them around her there is no rhythm to keep.
func _crowd_factor(weapon: WeaponData) -> float:
	return weapon.crowd_factor if _crowded(weapon) else 1.0


func _crowded(weapon: WeaponData) -> bool:
	if weapon.crowd_factor == 1.0 and weapon.crowd_damage == 0 or not weapon.combo.has(_step):
		return false
	var close: int = 0
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy != null and not enemy.is_dead() and enemy.global_position.distance_to(global_position) <= CROWD_RADIUS:
			close += 1
	return close >= weapon.crowd_count


## D2.1, the hammer: the floor jumps under whatever stands around the one it hit.
func _quake(weapon: WeaponData) -> void:
	if weapon.quake_radius <= 0.0 or _quake_at == Vector2.INF:
		return
	var level: Node2D = SceneRouter.get_current_level()
	var at: Vector2 = _quake_at
	_quake_at = Vector2.INF
	if level == null:
		return
	var effects: HitEffects = HitEffects.new()
	effects.armored_flinch = weapon.quake_flinch
	effects.crack = weapon.quake_crack
	effects.weapon_id = weapon.id
	CombatArea.blast(level, at, weapon.quake_radius, weapon.quake_damage, 150.0, owner as Node2D, effects, _hitbox.has_hit)
	SkillFx.shockwave(level, at, weapon.quake_radius)


## Ringing hammer: the floor answers a moment later.
func aftershock(at: Vector2, radius: float, damage: int) -> void:
	var ring: Aftershock = Aftershock.new()
	ring.radius = radius
	ring.damage = damage
	ring.delay = AFTERSHOCK_DELAY
	ring.source = owner as Node2D
	ring.attack = self
	var level: Node = SceneRouter.get_current_level()
	if level == null:
		return
	level.add_child(ring)
	ring.global_position = at


func _show_arc(reach: float, hit_scale: Vector2, tint: Color, duration: float) -> void:
	_swing_sprite.position = Vector2(reach - SWING_SPRITE_BACK, 0.0)
	_swing_sprite.scale = hit_scale
	_swing_sprite.modulate = Color(tint.r, tint.g, tint.b, 1.0)
	# VFX batch: with the new art the trail replaces the placeholder arc (kept, invisible, for tests).
	_swing_sprite.self_modulate.a = 0.0 if Vfx.enabled() and not _strike_is_special else 1.0
	_swing_sprite.visible = true
	_arc_left = maxf(duration, 0.05)


func _tick_charge(weapon: WeaponData, delta: float) -> void:
	if weapon == null or not weapon.can_charge():
		cancel_charge()
	elif _charge.tick(weapon, delta):
		release_charge(_aim_direction())


func _aim_direction() -> Vector2:
	if aim_provider.is_valid():
		return (aim_provider.call() as Vector2) - global_position
	return Vector2.RIGHT.rotated(rotation)


## A weapon change (rack, debug) drops the running step/charge/special and restarts the combo.
func _check_weapon(weapon: WeaponData) -> void:
	var weapon_id: StringName = weapon.id if weapon != null else &""
	if weapon_id != _weapon_id:
		_weapon_id = weapon_id
		cancel_all()
		_step_index = -1
	_sync_special(weapon)


func _sync_special(weapon: WeaponData) -> void:
	var wanted: StringName = weapon.id if weapon != null and SPECIALS.has(weapon.special_id) else &""
	if _special != null and _special_weapon == wanted:
		_special.weapon = weapon
		return
	if _special != null:
		_special.cancel()
		_special_cooldowns[_special_weapon] = _special.cooldown_left
		_special.queue_free()
		_special = null
	_special_weapon = wanted
	if wanted == &"":
		return
	_special = _special_scripts[weapon.special_id].new() as WeaponSpecial
	_special.attack = self
	_special.weapon = weapon
	_special.name = "Special"
	_special.cooldown_left = _special_cooldowns.get(wanted, 0.0)
	add_child(_special)


## HitboxComponent.damage_modifier: backstab bonus on an unarmoured enemy hit from behind.
func _backstab_bonus(hurtbox: HurtboxComponent) -> int:
	var weapon: WeaponData = GameState.get_active_weapon()
	var enemy: Enemy = hurtbox.owner as Enemy
	var wood: int = weapon.wood_bonus if weapon != null and enemy != null and enemy.data.wooden else 0
	if wood > 0 and enemy.is_big():
		wood = 1  # an old trunk, not a stump
	if not SwingStats.is_backstab(weapon, (owner as Node2D).global_position, enemy):
		return wood
	_backstabbed.append(hurtbox)
	last_backstabs += 1
	if _special != null:
		_special.on_backstab()
	return wood + weapon.backstab_bonus + GameState.blessings.backstab_bonus()


func _on_hit_landed(hurtbox: HurtboxComponent) -> void:
	var creature: bool = not hurtbox.takes_mining_damage and not hurtbox.takes_chopping_damage
	if creature and (last_swing_crit or _backstabbed.has(hurtbox)):
		var amount: int = _hitbox.damage
		if _backstabbed.has(hurtbox):
			amount += _backstab_amount()
		_crit_feedback(hurtbox.global_position, amount)
	if creature and not _strike_is_special and _quake_at == Vector2.INF:
		_quake_at = hurtbox.global_position
	attack_landed.emit(hurtbox)
	if creature:
		creature_hit.emit(hurtbox, _strike_is_special)


## B0: a critical hit gets its own sound and a bright burst on the target, not only a tinted arc.
## VFX batch V3: with "Mới" also a big gold number (the damage dealt) and a gold light.
func _crit_feedback(at: Vector2, amount: int) -> void:
	EventBus.sfx_requested.emit(&"crit_hit")
	var flash: Node2D = CritFlash.new()
	var level: Node = SceneRouter.get_current_level()
	var parent: Node = level if level != null else get_tree().current_scene
	parent.add_child(flash)
	flash.global_position = at
	if not Vfx.enabled():
		return
	Vfx.flash_light(parent, at, Vfx.GOLD, 34.0, 1.0, 0.22)
	if amount <= 0:
		return
	var number: DamageNumber = DamageNumber.new()
	number.amount = amount
	number.font_size = CRIT_NUMBER_SIZE
	number.color_override = Vfx.glow(Vfx.GOLD, 1.3)
	parent.add_child(number)
	number.global_position = at + CRIT_NUMBER_OFFSET
	number.add_to_group(&"crit_number")


func _backstab_amount() -> int:
	var weapon: WeaponData = GameState.get_active_weapon()
	return (weapon.backstab_bonus if weapon != null else 0) + GameState.blessings.backstab_bonus()


## Startup telegraph: a faint circle where the hit will land, filling as the step comes out.
func _draw() -> void:
	if _phase != Phase.STARTUP or _step == null:
		return
	var weapon: WeaponData = GameState.get_active_weapon()
	var total: float = maxf(_step.startup * (_tempo(weapon) if weapon != null else 1.0), 0.01)
	var progress: float = clampf(1.0 - _phase_left / total, 0.0, 1.0)
	var radius: float = _step.hit_radius + (weapon.radius_bonus if weapon != null else 0.0)
	draw_arc(Vector2(_step.reach, 0.0), radius * (0.4 + 0.6 * progress), 0.0, TAU, 16, STARTUP_COLOR, 1.0)
