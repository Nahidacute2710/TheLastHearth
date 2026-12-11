class_name Player
extends CharacterBody2D
## Player body: movement, attack and dodge input, health, hurt reaction and death.
## Stats come from PlayerData. Origin is at the feet so y-sorting works.

## A swing of the equipped weapon hit a hurtbox (the level uses this for hit-stop).
signal attack_landed(hurtbox: HurtboxComponent)
## Health reached 0. The level handles the return to the tavern.
signal died

enum State { NORMAL, DODGE, KNOCKBACK, DEAD }

const INVULNERABLE_BLINK_INTERVAL: float = 0.08
const DODGE_ALPHA: float = 0.5
const DEAD_TINT: Color = Color(0.55, 0.25, 0.25)

@export var data: PlayerData

var state: State = State.NORMAL

var _state_time_left: float = 0.0
var _dodge_cooldown_left: float = 0.0
var _dodge_velocity: Vector2 = Vector2.ZERO
var _blink_time: float = 0.0
## Seconds toward the next food-buff heal in the mine (L5).
var _regen_time: float = 0.0
## Kills since the last heal-on-kill heal (R4 dish).
var _kills_toward_heal: int = 0
## B1: last pointer position from mouse input events (viewport px); x < 0 before the first one.
var _pointer: Vector2 = Vector2(-1.0, -1.0)

@onready var _camera: Camera2D = %Camera
@onready var _attack: PlayerAttack = %WeaponPivot
@onready var _sprite: Sprite2D = %Sprite
@onready var _health: HealthComponent = %Health
@onready var _hurtbox: HurtboxComponent = %Hurtbox
@onready var _charge_indicator: ChargeIndicator = %ChargeIndicator


func _ready() -> void:
	_attack.aim_provider = get_aim_position
	_attack.attack_landed.connect(_on_attack_landed)
	_health.health_changed.connect(_on_health_changed)
	_health.died.connect(_on_died)
	_hurtbox.hurt.connect(_on_hurt)
	EventBus.max_health_buff_changed.connect(_on_max_health_buff_changed)
	EventBus.hearth_level_changed.connect(_on_max_health_buff_changed)
	EventBus.food_buff_changed.connect(_on_food_buff_changed)
	EventBus.enemy_died.connect(_on_enemy_died)
	_on_food_buff_changed(GameState.food_buff)
	_health.reset(get_max_health())


func _physics_process(delta: float) -> void:
	_state_time_left = maxf(_state_time_left - delta, 0.0)
	_dodge_cooldown_left = maxf(_dodge_cooldown_left - delta, 0.0)
	_regenerate(delta)
	match state:
		State.NORMAL:
			_move(delta)
		State.DODGE:
			velocity = _dodge_velocity
			if _state_time_left <= 0.0:
				state = State.NORMAL
		State.KNOCKBACK:
			velocity = velocity.move_toward(Vector2.ZERO, data.friction * delta)
			if _state_time_left <= 0.0:
				state = State.NORMAL
		State.DEAD:
			velocity = Vector2.ZERO
	move_and_slide()
	_update_visual(delta)


## B1: remembers where the pointer is from the mouse events themselves, so aiming follows the input
## stream (the same for a real mouse; also works headless, where the OS cursor does not move).
func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_pointer = (event as InputEventMouse).position


func _unhandled_input(event: InputEvent) -> void:
	if state == State.DEAD:
		return
	if event.is_action_pressed(&"attack"):
		press_attack(get_aim_position() - _attack.global_position)
	elif event.is_action_released(&"attack"):
		release_attack(get_aim_position() - _attack.global_position)
	elif event.is_action_pressed(&"special"):
		use_special(get_aim_position() - _attack.global_position)
	elif event.is_action_released(&"special"):
		_attack.release_special()
	elif event.is_action_pressed(&"dodge"):
		var direction: Vector2 = Input.get_vector(&"movement_left", &"movement_right", &"movement_up", &"movement_down")
		if direction == Vector2.ZERO:
			direction = get_aim_position() - _attack.global_position
		dodge(direction)


## World position the player aims at: the pointer from the last mouse event, else the OS cursor.
func get_aim_position() -> Vector2:
	if _pointer.x < 0.0:
		return get_global_mouse_position()
	return get_canvas_transform().affine_inverse() * _pointer


## A single attack press + release toward a direction (tests, debug). True when a step started.
func attack_towards(direction: Vector2) -> bool:
	if state != State.NORMAL:
		return false
	return _attack.attack_towards(direction)


## Attack button pressed: swings, starts the hammer's charge, or buffers the next combo step.
func press_attack(direction: Vector2) -> bool:
	if state != State.NORMAL:
		return false
	return _attack.press_attack(direction)


## Starts the hammer's charge directly. Returns true when charging started.
func begin_charge() -> bool:
	if state != State.NORMAL:
		return false
	return _attack.begin_charge()


## Attack button released: releases the hammer's charge at the level reached.
func release_attack(direction: Vector2) -> bool:
	if state != State.NORMAL:
		_attack.cancel_charge()
		return false
	return _attack.release_attack(direction)


## Special button pressed (right mouse button): the carried weapon's special.
func use_special(direction: Vector2) -> bool:
	if state != State.NORMAL:
		return false
	return _attack.press_special(direction)


func get_attack() -> PlayerAttack:
	return _attack


func is_charging() -> bool:
	return _attack.is_charging()


## Short dash with i-frames. Returns true when the dodge started.
func dodge(direction: Vector2) -> bool:
	if state != State.NORMAL or _dodge_cooldown_left > 0.0 or not _attack.can_dodge():
		return false
	var dash_direction: Vector2 = direction.normalized() if direction != Vector2.ZERO else Vector2.DOWN
	var weapon: WeaponData = GameState.get_active_weapon()
	var distance_factor: float = weapon.dodge_distance_factor if weapon != null else 1.0
	var cooldown_factor: float = weapon.dodge_cooldown_factor if weapon != null else 1.0
	# C1: the dodge cancels a step's recovery (the cleaver's also its startup).
	_attack.cancel_for_dodge()
	# Hearth Flame level 5: faster dash for the same time, so it goes further.
	_dodge_velocity = dash_direction * data.dodge_speed * GameState.get_dodge_distance_factor() * distance_factor
	state = State.DODGE
	_state_time_left = data.dodge_duration
	_dodge_cooldown_left = data.dodge_cooldown * GameState.get_food_dodge_cooldown_factor() * cooldown_factor
	_hurtbox.start_invulnerability(data.dodge_invulnerability)
	EventBus.sfx_requested.emit(&"dodge")
	return true


func is_dead() -> bool:
	return state == State.DEAD


func get_health() -> HealthComponent:
	return _health


## Base max health, plus the permanent Hearth Flame bonus, plus the food buff (drawn last on the HUD).
func get_max_health() -> int:
	return data.max_health + GameState.get_hearth_max_health_bonus() + GameState.max_health_buff


func heal_full() -> void:
	if state != State.DEAD:
		_health.reset()


func set_god_mode(enabled: bool) -> void:
	_hurtbox.debug_invulnerable = enabled


func is_god_mode() -> bool:
	return _hurtbox.debug_invulnerable


## Called by the room that owns the player. Rect is in pixels, in the room's coordinates.
func set_camera_limits(rect: Rect2i) -> void:
	_camera.limit_left = rect.position.x
	_camera.limit_top = rect.position.y
	_camera.limit_right = rect.end.x
	_camera.limit_bottom = rect.end.y


func _move(delta: float) -> void:
	var direction: Vector2 = Input.get_vector(&"movement_left", &"movement_right", &"movement_up", &"movement_down")
	var speed: float = data.max_speed * GameState.get_food_speed_factor() * _attack.get_move_factor()
	if direction != Vector2.ZERO:
		velocity = velocity.move_toward(direction * speed, data.acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, data.friction * delta)


## Food buff (L5): heals 1 health every few seconds, only on an expedition (mine, forest) and only when hurt.
func _regenerate(delta: float) -> void:
	var interval: float = GameState.get_food_regen_interval()
	if interval <= 0.0 or state == State.DEAD or not SceneRouter.in_expedition() \
			or _health.current_health >= _health.max_health:
		_regen_time = 0.0
		return
	_regen_time += delta
	if _regen_time >= interval:
		_regen_time = 0.0
		_health.heal(1)


func _update_visual(delta: float) -> void:
	_blink_time += delta
	_charge_indicator.show_progress(_attack.get_charge_ratio(), _attack.is_charging(), delta, _attack.get_charge_level())
	if state == State.DEAD:
		_sprite.modulate = DEAD_TINT
	elif state == State.DODGE:
		_sprite.modulate = Color(1.0, 1.0, 1.0, DODGE_ALPHA)
	elif _hurtbox.is_invulnerable() and not _hurtbox.debug_invulnerable:
		var visible_phase: bool = int(_blink_time / INVULNERABLE_BLINK_INTERVAL) % 2 == 0
		_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0 if visible_phase else 0.3)
	else:
		_sprite.modulate = Color.WHITE


func _on_attack_landed(hurtbox: HurtboxComponent) -> void:
	# The ore vein plays its own sounds (ore_hit / ore_break).
	if hurtbox.hit_sfx == &"hit":
		EventBus.sfx_requested.emit(&"hit")
	attack_landed.emit(hurtbox)


func _on_health_changed(current: int, maximum: int) -> void:
	EventBus.player_health_changed.emit(current, maximum)


func _on_hurt(_damage: int, knockback: Vector2, _source: Node2D) -> void:
	if state == State.DEAD:
		return
	EventBus.sfx_requested.emit(&"hit")
	# C1: a top-level hammer charge or an uninterruptible special keeps Maren on her feet.
	var staggers: bool = _attack.on_owner_hurt()
	_hurtbox.start_invulnerability(data.hurt_invulnerability)
	if not staggers:
		return
	velocity = knockback
	state = State.KNOCKBACK
	_state_time_left = data.hurt_knockback_time


## Buff and Hearth Flame changes happen in the tavern (eating, kindling), on the way back, on a new game
## or a load, so a full reset is safe. (The debug "next level" key can also do it in the mine.)
func _on_max_health_buff_changed(_amount: int) -> void:
	if state != State.DEAD:
		_health.reset(get_max_health())


func _on_died() -> void:
	state = State.DEAD
	_attack.cancel_all()
	_sprite.rotation_degrees = 90.0
	_hurtbox.set_deferred(&"monitorable", false)
	died.emit()
	EventBus.player_died.emit()


## R3: the blast-resist dish lowers explosion damage for this run.
func _on_food_buff_changed(_item: ItemData) -> void:
	_hurtbox.blast_reduction = GameState.get_food_blast_resist()


## R4: the heal-on-kill dish heals 1 every few kills during an expedition.
func _on_enemy_died(_data: EnemyData, _at: Vector2) -> void:
	var every: int = GameState.get_food_heal_on_kill()
	if every <= 0 or state == State.DEAD or not SceneRouter.in_expedition():
		return
	_kills_toward_heal += 1
	if _kills_toward_heal >= every:
		_kills_toward_heal = 0
		_health.heal(1)
