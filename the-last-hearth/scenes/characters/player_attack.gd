class_name PlayerAttack
extends Node2D
## Weapon pivot of the player. Rotates toward the aim direction, shows the swing placeholder
## and drives the hitbox using the equipped WeaponData from GameState.
## L3: holding the attack button charges; releasing after WeaponData.charge_time swings a charged
## attack (more damage, bigger circle, more knockback), releasing earlier swings a normal attack.
## S0: reads the carried weapon with its forge upgrades (GameState.get_active_weapon()). A swing can be
## critical (WeaponData.crit_chance): damage × crit_multiplier and a brighter arc.

signal attack_landed(hurtbox: HurtboxComponent)

## Hit circle radius in player.tscn (WeaponData.hit_radius scales from it).
const BASE_HIT_RADIUS: float = 11.0
## The swing arc is drawn this far behind the hit circle centre.
const SWING_SPRITE_BACK: float = 4.0
const CHARGED_TINT_BOOST: float = 1.4
const CHARGED_SWING_TIME_FACTOR: float = 1.4
## Arc colour of a critical swing 🧪.
const CRIT_TINT: Color = Color(1.0, 0.9, 0.55)
const CritFlash: GDScript = preload("res://scenes/effects/crit_flash.gd")

## True when the last swing was a charged one.
var last_swing_charged: bool = false
## True when the last swing was critical.
var last_swing_crit: bool = false
## True when the last swing finished a swing chain (WeaponData.combo_every, R3).
var last_swing_combo: bool = false
## Rolls critical swings; tests can seed it.
var crit_rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _cooldown_left: float = 0.0
var _swing_left: float = 0.0
## Seconds the attack has been held; negative when not charging.
var _charge_held: float = -1.0
## Normal swings in the current chain, and seconds since the last swing (R3).
var _chain_count: int = 0
var _since_swing: float = INF

@onready var _hitbox: HitboxComponent = $Hitbox
@onready var _swing_sprite: Sprite2D = $SwingSprite


func _ready() -> void:
	_hitbox.attacker = owner as Node2D
	_hitbox.hit_landed.connect(_on_hit_landed)
	_swing_sprite.visible = false


func _physics_process(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	_since_swing += delta
	if _swing_left > 0.0:
		_swing_left -= delta
		if _swing_left <= 0.0:
			_swing_sprite.visible = false
	if _charge_held >= 0.0:
		var weapon: WeaponData = GameState.get_active_weapon()
		if weapon == null:
			cancel_charge()
			return
		var was_full: bool = _charge_held >= weapon.charge_time
		_charge_held += delta
		if not was_full and _charge_held >= weapon.charge_time:
			EventBus.sfx_requested.emit(&"charge_ready")


## Normal swing right away. Returns true when a swing started.
func attack_towards(direction: Vector2) -> bool:
	var weapon: WeaponData = GameState.get_active_weapon()
	if weapon == null or _cooldown_left > 0.0:
		return false
	_swing(weapon, direction, false)
	return true


## Starts charging (attack button pressed). Returns true when charging started.
func begin_charge() -> bool:
	if GameState.get_active_weapon() == null or _charge_held >= 0.0 or _cooldown_left > 0.0:
		return false
	_charge_held = 0.0
	EventBus.sfx_requested.emit(&"charge_up")
	return true


## Attack button released: charged swing when held long enough, else a normal swing.
## Returns true when a swing started.
func release_charge(direction: Vector2) -> bool:
	var weapon: WeaponData = GameState.get_active_weapon()
	if _charge_held < 0.0 or weapon == null:
		cancel_charge()
		return false
	var full: bool = _charge_held >= weapon.charge_time
	_charge_held = -1.0
	_swing(weapon, direction, full)
	return true


func cancel_charge() -> void:
	_charge_held = -1.0


func is_charging() -> bool:
	return _charge_held >= 0.0


## 0..1 while charging (1 = a release now gives a charged swing), 0 otherwise.
func get_charge_ratio() -> float:
	var weapon: WeaponData = GameState.get_active_weapon()
	if _charge_held < 0.0 or weapon == null:
		return 0.0
	return clampf(_charge_held / maxf(weapon.charge_time, 0.01), 0.0, 1.0)


func is_swinging() -> bool:
	return _swing_left > 0.0


## Normal swings already in the current chain (0 when the chain has lapsed).
func get_chain_count() -> int:
	var weapon: WeaponData = GameState.get_active_weapon()
	return _chain_count if weapon != null and _since_swing <= weapon.combo_window else 0


## Radius of the hit circle of the last swing (for tests and debug).
func get_hit_radius() -> float:
	return BASE_HIT_RADIUS * _hitbox.scale.x


func _swing(weapon: WeaponData, direction: Vector2, charged: bool) -> void:
	rotation = (direction if direction != Vector2.ZERO else Vector2.RIGHT).angle()
	var radius: float = weapon.hit_radius * (weapon.charged_size_factor if charged else 1.0)
	_hitbox.scale = Vector2.ONE * radius / BASE_HIT_RADIUS
	_hitbox.position = Vector2(weapon.reach + radius - weapon.hit_radius, 0.0)
	var damage: int = (weapon.charged_damage if charged else weapon.damage) + GameState.get_food_damage_bonus()
	var knockback: float = weapon.charged_knockback if charged else weapon.knockback
	last_swing_combo = _advance_chain(weapon, charged)
	if last_swing_combo:
		damage += weapon.combo_damage_bonus
		knockback += weapon.combo_knockback_bonus
	last_swing_crit = weapon.crit_chance > 0.0 and crit_rng.randf() < weapon.crit_chance
	if last_swing_crit:
		damage = roundi(damage * weapon.crit_multiplier)
	_hitbox.damage = damage
	_hitbox.mining_damage = weapon.mining_damage * (weapon.charged_mining_factor if charged else 1)
	_hitbox.chopping_damage = weapon.get_chopping_damage() * (weapon.charged_mining_factor if charged else 1)
	_hitbox.knockback_force = knockback
	_hitbox.activate(weapon.hit_active_time)
	_swing_sprite.position = Vector2(_hitbox.position.x - SWING_SPRITE_BACK, 0.0)
	_swing_sprite.scale = _hitbox.scale
	_swing_sprite.modulate = CRIT_TINT if last_swing_crit else weapon.swing_tint * (CHARGED_TINT_BOOST if charged or last_swing_combo else 1.0)
	_swing_sprite.modulate.a = 1.0
	_swing_sprite.visible = true
	_swing_left = weapon.swing_duration * (CHARGED_SWING_TIME_FACTOR if charged else 1.0)
	_cooldown_left = weapon.attack_cooldown
	last_swing_charged = charged
	if last_swing_combo:
		EventBus.sfx_requested.emit(&"axe_combo")
	else:
		EventBus.sfx_requested.emit(&"swing_heavy" if charged else &"swing")


## Counts a swing into the chain; true when it is the chain finisher. A charged swing breaks the chain.
func _advance_chain(weapon: WeaponData, charged: bool) -> bool:
	if weapon.combo_every <= 0 or charged:
		_chain_count = 0
		_since_swing = 0.0
		return false
	_chain_count = _chain_count + 1 if _since_swing <= weapon.combo_window else 1
	_since_swing = 0.0
	if _chain_count >= weapon.combo_every:
		_chain_count = 0
		return true
	return false


func _on_hit_landed(hurtbox: HurtboxComponent) -> void:
	if last_swing_crit and not hurtbox.takes_mining_damage and not hurtbox.takes_chopping_damage:
		_crit_feedback(hurtbox.global_position)
	attack_landed.emit(hurtbox)


## B0: a critical hit gets its own sound and a bright burst on the target, not only a tinted arc.
func _crit_feedback(at: Vector2) -> void:
	EventBus.sfx_requested.emit(&"crit_hit")
	var flash: Node2D = CritFlash.new()
	var level: Node = SceneRouter.get_current_level()
	(level if level != null else get_tree().current_scene).add_child(flash)
	flash.global_position = at
