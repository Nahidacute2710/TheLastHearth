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
## P2 gamepad aim: how far ahead the aim point sits, and the stick deflection that counts.
const PAD_AIM_DISTANCE: float = 48.0
const PAD_AIM_DEADZONE: float = 0.35

## D1 (COMBAT_V2.md §1): early presses are remembered this long.
const BUFFER_TIME: float = 0.25
## After a dodge the next blow is the weapon's own dodge blow for this long.
const DODGE_FOLLOW_UP: float = 0.4
## A step forward stops this far from an enemy's feet.
const GROUP: StringName = &"player_body"
const SHARDS_PER_HEART: int = 2
const LUNGE_GAP: float = 13.0
const SLIDE_FRICTION: float = 900.0

@export var data: PlayerData

var state: State = State.NORMAL

var _state_time_left: float = 0.0
## D1: seconds since the last dodge or dash began (enemies read it).
var time_since_dodge: float = 99.0
var _dodge_cooldown_left: float = 0.0
var _dodge_velocity: Vector2 = Vector2.ZERO
var _blink_time: float = 0.0
## Seconds toward the next food-buff heal in the mine (L5).
var _regen_time: float = 0.0
## Kills since the last heal-on-kill heal (R4 dish).
var _kills_toward_heal: int = 0
## B1: last pointer position from mouse input events (viewport px); x < 0 before the first one.
var _pointer: Vector2 = Vector2(-1.0, -1.0)
## P2 gamepad aim: right stick direction, else the last walking direction.
var _pad_aim: Vector2 = Vector2.RIGHT
var _pad_stick: Vector2 = Vector2.ZERO
## C1: one near-miss Warmth bonus per dodge.
var _near_miss_given: bool = true
## D1: seconds of fire each weapon blow leaves (Root Torch, "Cầm Đuốc").
var blow_burn: float = 0.0
## D1: enemies that hurt her burn this long (Fire Ring, "Áo Lửa").
var thorns_burn: float = 0.0
## D1: half hearts from people freed on this trip.
var heart_shards: int = 0
var _framing: FightCamera = null
## D1: a press that came too early runs as soon as it can (BUFFER_TIME).
var _queued: Callable = Callable()
var _queued_left: float = 0.0
var _dodging: bool = false
var _lunge: Vector2 = Vector2.ZERO
var _lunge_left: float = 0.0
var _lunge_through: bool = false
var _slide: Vector2 = Vector2.ZERO
var _stagger_left: float = 0.0
## Multiplies the guard's Stance regeneration (Spreading Warmth, dishes).
var stance_regen_factor: float = 1.0

@onready var _camera: Camera2D = %Camera
@onready var _attack: PlayerAttack = %WeaponPivot
@onready var _sprite: Sprite2D = %Sprite
@onready var _health: HealthComponent = %Health
@onready var _hurtbox: HurtboxComponent = %Hurtbox
@onready var _charge_indicator: ChargeIndicator = %ChargeIndicator
@onready var _skills: PlayerSkills = %Skills
@onready var _guard: PlayerGuard = %Guard
## D1: speed left by the water she stands in, this frame only.
var _wade: float = 1.0
@onready var _lunch: PlayerLunch = %Lunch
@onready var _relight: PlayerRelight = %Relight


func _ready() -> void:
	Input.joy_connection_changed.connect(_on_pad_changed)
	_camera.add_child(ScreenShake.new())
	var steps: FootSteps = FootSteps.new()
	steps.name = "FootSteps"
	add_child(steps)
	_framing = FightCamera.new()
	_camera.add_child(_framing)
	_attack.aim_provider = get_aim_position
	_attack.special_gate = _can_use_special
	_attack.lunged.connect(_on_lunged)
	_guard.player = self
	_guard.raised.connect(_lunch.interrupt)
	_lunch.player = self
	_relight.player = self
	add_to_group(GROUP)
	_hurtbox.block = _receive
	_health.heal_filter = Difficulty.scale_heal
	_attack.attack_landed.connect(_on_attack_landed)
	_attack.creature_hit.connect(_on_creature_hit)
	_hurtbox.evaded.connect(_on_evaded)
	_health.health_changed.connect(_on_health_changed)
	_health.died.connect(_on_died)
	_hurtbox.hurt.connect(_on_hurt)
	EventBus.max_health_buff_changed.connect(_on_max_health_buff_changed)
	EventBus.hearth_level_changed.connect(_on_max_health_buff_changed)
	EventBus.food_buff_changed.connect(_on_food_buff_changed)
	EventBus.enemy_died.connect(_on_enemy_died)
	EventBus.blessing_taken.connect(_on_blessing_taken)
	EventBus.skill_used.connect(_on_skill_used)
	_health.last_stand = _on_last_stand
	_on_food_buff_changed(GameState.food_buff)
	_health.reset(get_max_health())


## The guard first, then the difficulty: what is left hurts.
func _receive(damage: int, knockback: Vector2, source: Node2D, effects: HitEffects) -> int:
	var left: int = _guard.receive(damage, knockback, source, effects)
	return Difficulty.scale_damage(left) if left > 0 else left


func _physics_process(delta: float) -> void:
	_state_time_left = maxf(_state_time_left - delta, 0.0)
	_dodge_cooldown_left = maxf(_dodge_cooldown_left - delta, 0.0)
	time_since_dodge += delta
	_regenerate(delta)
	match state:
		State.NORMAL:
			_move(delta)
		State.DODGE:
			velocity = _dodge_velocity
			if _state_time_left <= 0.0:
				state = State.NORMAL
				if _dodging:
					_dodging = false
					_attack.open_follow_up(PlayerAttack.OPEN_DODGE, DODGE_FOLLOW_UP)
		State.KNOCKBACK:
			velocity = velocity.move_toward(Vector2.ZERO, data.friction * delta)
			if _state_time_left <= 0.0:
				state = State.NORMAL
		State.DEAD:
			velocity = Vector2.ZERO
	move_and_slide()
	_push_along(delta)
	_run_queued(delta)
	_update_visual(delta)


## B1: remembers where the pointer is from the mouse events themselves, so aiming follows the input
## stream (the same for a real mouse; also works headless, where the OS cursor does not move).
## The gamepad is gone: she does not go on aiming where its stick last pointed.
func _on_pad_changed(_device: int, connected: bool) -> void:
	if not connected:
		_pad_stick = Vector2.ZERO


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_pointer = (event as InputEventMouse).position
	elif event is InputEventJoypadMotion:
		_note_pad_aim(event as InputEventJoypadMotion)


func _unhandled_input(event: InputEvent) -> void:
	if state == State.DEAD:
		return
	if event.is_action_pressed(&"attack"):
		_press(_input_attack)
	elif event.is_action_released(&"attack"):
		release_attack(get_aim_position() - _attack.global_position)
	elif event.is_action_pressed(&"special"):
		_press(func() -> bool: return _can_use_special() and (use_special(get_aim_position() - _attack.global_position) or true))
	elif event.is_action_released(&"special"):
		_attack.release_special()
	elif event.is_action_pressed(&"skill_1"):
		_press(_input_skill.bind(0))
	elif event.is_action_pressed(&"skill_2"):
		_press(_input_skill.bind(1))
	elif event.is_action_pressed(&"skill_3"):
		_press(_input_skill.bind(2))
	elif event.is_action_pressed(&"guard"):
		_guard.press(true)
	elif event.is_action_released(&"guard"):
		_guard.release()
	elif event.is_action_pressed(&"dodge"):
		_press(_input_dodge)
	elif event.is_action_pressed(&"swap_weapon"):
		swap_weapon()
	elif event.is_action_pressed(&"lunch"):
		eat_lunch()


## D1: the weapon on Maren's back comes to hand, also in the middle of a combo (then its first blow
## is the link blow). False when she carries one weapon or cannot act.
func swap_weapon() -> bool:
	if state == State.DEAD or GameState.second_weapon == null:
		return false
	var linked: bool = _attack.in_combo(PlayerAttack.SWAP_LINK)
	if not GameState.swap_weapons():
		return false
	_attack.on_swapped(linked)
	EventBus.sfx_requested.emit(&"pickup")
	return true


func eat_lunch() -> bool:
	return state == State.NORMAL and not _skills.is_busy() and not _attack.is_swinging() and _lunch.start()


## D1: a person was freed. Half a heart each: two mend one health.
func on_soul_freed() -> void:
	heart_shards += 1
	if heart_shards >= SHARDS_PER_HEART:
		heart_shards = 0
		_health.heal(1)
	EventBus.heart_shard_changed.emit(heart_shards)


func get_relight() -> PlayerRelight:
	return _relight


func get_lunch() -> PlayerLunch:
	return _lunch


## Runs `action` now, or remembers it for BUFFER_TIME when it cannot run yet (returned false).
func _press(action: Callable) -> void:
	_queued = Callable()
	if not bool(action.call()):
		_queued = action
		_queued_left = BUFFER_TIME


func _run_queued(delta: float) -> void:
	if not _queued.is_valid():
		return
	_queued_left -= delta
	if state == State.DEAD or _queued_left <= 0.0 or bool(_queued.call()):
		_queued = Callable()


func has_queued_press() -> bool:
	return _queued.is_valid()


func _input_attack() -> bool:
	if state != State.NORMAL or _skills.is_busy():
		return false
	_attack.track_aim = true
	press_attack(get_aim_position() - _attack.global_position)
	if not Input.is_action_pressed(&"attack"):
		release_attack(get_aim_position() - _attack.global_position)
	return true


func _input_skill(slot: int) -> bool:
	if state != State.NORMAL or _skills.is_busy() or not _attack.can_guard():
		return false
	use_skill(slot)
	return true


func _input_dodge() -> bool:
	var direction: Vector2 = Input.get_vector(&"movement_left", &"movement_right", &"movement_up", &"movement_down")
	if direction == Vector2.ZERO:
		direction = get_aim_position() - _attack.global_position
	return dodge(direction)


## World position the player aims at: the pointer from the last mouse event, else the OS cursor.
func get_aim_position() -> Vector2:
	if InputGlyphs.using_gamepad:
		return _attack.global_position + get_pad_aim_direction() * PAD_AIM_DISTANCE
	if _pointer.x < 0.0:
		return get_global_mouse_position()
	return get_canvas_transform().affine_inverse() * _pointer


## Gamepad aim (P2): the right stick when pushed past PAD_AIM_DEADZONE, else where Maren last walked.
func get_pad_aim_direction() -> Vector2:
	var stick: Vector2 = _pad_stick if Input.get_connected_joypads().is_empty() else Vector2.ZERO
	for device: int in Input.get_connected_joypads():
		stick = Vector2(Input.get_joy_axis(device, JOY_AXIS_RIGHT_X), Input.get_joy_axis(device, JOY_AXIS_RIGHT_Y))
		if stick.length() >= PAD_AIM_DEADZONE:
			break
	if stick.length() >= PAD_AIM_DEADZONE:
		_pad_aim = stick.normalized()
	else:
		var walking: Vector2 = Input.get_vector(&"movement_left", &"movement_right", &"movement_up", &"movement_down")
		if walking.length() >= PAD_AIM_DEADZONE:
			_pad_aim = walking.normalized()
	return _pad_aim


## Right stick read from events too (simulated input in tests has no connected pad).
func _note_pad_aim(motion: InputEventJoypadMotion) -> void:
	if motion.axis != JOY_AXIS_RIGHT_X and motion.axis != JOY_AXIS_RIGHT_Y:
		return
	var stick: Vector2 = _pad_stick
	if motion.axis == JOY_AXIS_RIGHT_X:
		stick.x = motion.axis_value
	else:
		stick.y = motion.axis_value
	_pad_stick = stick
	if stick.length() >= PAD_AIM_DEADZONE:
		_pad_aim = stick.normalized()


## A single attack press + release toward a direction (tests, debug). True when a step started.
func attack_towards(direction: Vector2) -> bool:
	if state != State.NORMAL or _skills.is_busy():
		return false
	_guard.drop()
	_lunch.interrupt()
	return _attack.attack_towards(direction)


## Attack button pressed: swings, starts the hammer's charge, or buffers the next combo step.
func press_attack(direction: Vector2) -> bool:
	if state != State.NORMAL or _skills.is_busy():
		return false
	_guard.drop()
	_lunch.interrupt()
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
	if not _can_use_special():
		return false
	_guard.drop()
	_lunch.interrupt()
	return _attack.press_special(direction)


func get_attack() -> PlayerAttack:
	return _attack


func get_skills() -> PlayerSkills:
	return _skills


func get_hurtbox() -> HurtboxComponent:
	return _hurtbox


## Uses the skill in `slot` (C1): a movement skill goes the way Maren walks (else where she aims), the
## others toward the aim. Like a dodge, it may cut a step's recovery. True when it started.
func use_skill(slot: int) -> bool:
	if state != State.NORMAL or _skills.is_busy() or not _attack.can_guard():
		return false
	var direction: Vector2 = get_aim_position() - _attack.global_position
	if is_move_skill(slot):
		var walking: Vector2 = Input.get_vector(&"movement_left", &"movement_right", &"movement_up", &"movement_down")
		if walking != Vector2.ZERO:
			direction = walking
	if not _skills.use_slot(slot, direction):
		return false
	_guard.drop()
	_lunch.interrupt()
	_attack.cancel_for_dodge()
	_attack.on_dodged()
	return true


## D7, for the art: rolling away (State.DODGE is also used to hold her for a skill).
func is_rolling() -> bool:
	return state == State.DODGE and _dodging


## D7, for the art: in the air (Coal Leap).
func is_lifted() -> bool:
	return _sprite.position.y < 0.0


func is_move_skill(slot: int) -> bool:
	var skill: SkillData = GameState.skills.get_equipped(slot)
	return skill != null and skill.kind == SkillData.Kind.MOVE


## A skill moves Maren itself for at most `seconds` (Móc Xích pull): input is ignored and her
## velocity is whatever set_skill_velocity() says until release_skill_hold().
## D1: lifts her picture off the ground (Coal Leap); her body stays where it is.
func set_lift(height: float) -> void:
	_sprite.position.y = -height


func hold_for_skill(seconds: float) -> void:
	if state == State.DEAD:
		return
	state = State.DODGE
	_dodging = false
	_state_time_left = seconds
	_dodge_velocity = Vector2.ZERO


func set_skill_velocity(value: Vector2) -> void:
	_dodge_velocity = value


func release_skill_hold() -> void:
	if state == State.DODGE:
		state = State.NORMAL
		_state_time_left = 0.0
		_dodge_velocity = Vector2.ZERO
		velocity = Vector2.ZERO


## A skill's dash (Bước Tro): like a dodge but set by the skill. True when it started.
func skill_dash(direction: Vector2, distance: float, duration: float, invulnerability: float) -> bool:
	if state != State.NORMAL or duration <= 0.0:
		return false
	var dash_direction: Vector2 = direction.normalized() if direction != Vector2.ZERO else Vector2.DOWN
	_dodge_velocity = dash_direction * distance / duration
	state = State.DODGE
	_state_time_left = duration
	_near_miss_given = false
	_hurtbox.start_invulnerability(invulnerability, true)
	return true


## C3.1: pushed away without damage (a boss phase change).
func shove(force: Vector2) -> void:
	if state == State.DEAD:
		return
	velocity = force
	state = State.KNOCKBACK
	_state_time_left = data.hurt_knockback_time


func is_charging() -> bool:
	return _attack.is_charging()


## Short dash with i-frames. Returns true when the dodge started.
func dodge(direction: Vector2) -> bool:
	if state != State.NORMAL or _dodge_cooldown_left > 0.0 or _skills.is_busy():
		return false
	var dash_direction: Vector2 = direction.normalized() if direction != Vector2.ZERO else Vector2.DOWN
	var weapon: WeaponData = GameState.get_active_weapon()
	var distance_factor: float = weapon.dodge_distance_factor if weapon != null else 1.0
	var cooldown_factor: float = weapon.dodge_cooldown_factor if weapon != null else 1.0
	# D1: the dodge cancels every part of a swing or special.
	_guard.drop()
	_lunch.interrupt()
	_dodging = true
	time_since_dodge = 0.0
	_lunge_left = 0.0
	_attack.cancel_for_dodge()
	# Hearth Flame level 5: faster dash for the same time, so it goes further.
	_dodge_velocity = dash_direction * data.dodge_speed * GameState.get_dodge_distance_factor() * distance_factor
	state = State.DODGE
	_state_time_left = data.dodge_duration
	_dodge_cooldown_left = data.dodge_cooldown * GameState.get_food_dodge_cooldown_factor() * cooldown_factor \
			* GameState.blessings.dodge_cooldown_factor()
	_near_miss_given = false
	_hurtbox.start_invulnerability(data.dodge_invulnerability, true)
	EventBus.sfx_requested.emit(&"dodge")
	return true


## D1: Maren may raise (or keep up) her guard now.
func can_guard() -> bool:
	return state == State.NORMAL and not _skills.is_busy() and _attack.can_guard()


func get_guard() -> PlayerGuard:
	return _guard


## Where the guard faces: the aim.
func get_guard_direction() -> Vector2:
	return get_aim_position() - _attack.global_position


## Pushed back without losing control (a held blow).
func slide(push: Vector2) -> void:
	_slide = push


## Off balance for `seconds` (guard broken): cannot act.
func stagger(seconds: float) -> void:
	_stagger_left = seconds


## A blow's step forward, a held blow's push: moves the body beside its own walking, stopping at walls.
func _push_along(delta: float) -> void:
	if _lunge_left > 0.0:
		_lunge_left -= delta
		if state == State.NORMAL and (_lunge_through or not _enemy_ahead(_lunge.normalized())):
			move_and_collide(_lunge * delta)
	if _slide != Vector2.ZERO:
		if state != State.DEAD:
			move_and_collide(_slide * delta)
		_slide = _slide.move_toward(Vector2.ZERO, SLIDE_FRICTION * delta)


func _on_lunged(direction: Vector2, distance: float, seconds: float, through: bool = false) -> void:
	_lunge_through = through
	if through:
		_hurtbox.start_invulnerability(seconds)
		_lunge = direction * distance / maxf(seconds, 0.01)
		_lunge_left = seconds
		return
	var walking: Vector2 = Input.get_vector(&"movement_left", &"movement_right", &"movement_up", &"movement_down")
	# Backing away while striking stays backing away.
	if walking.dot(direction) < -0.3:
		return
	_lunge = direction * distance / maxf(seconds, 0.01)
	_lunge_left = seconds


func _enemy_ahead(direction: Vector2) -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy.is_dead():
			continue
		var offset: Vector2 = enemy.global_position - global_position
		if offset.length() <= LUNGE_GAP and offset.dot(direction) > 0.0:
			return true
	return false


func is_dead() -> bool:
	return state == State.DEAD


func get_health() -> HealthComponent:
	return _health


## Base max health, plus the permanent Hearth Flame bonus, plus the food buff (drawn last on the HUD).
func get_max_health() -> int:
	return data.max_health + GameState.get_hearth_max_health_bonus() + GameState.max_health_buff \
			+ GameState.blessings.max_health_bonus()


## Debug test room: back on her feet with full health after dying there.
func revive_for_debug() -> void:
	state = State.NORMAL
	_sprite.rotation_degrees = 0.0
	_health.reset(get_max_health())
	_hurtbox.set_deferred(&"monitorable", true)
	_hurtbox.start_invulnerability(data.hurt_invulnerability)


func heal_full() -> void:
	if state != State.DEAD:
		_health.reset()


func set_god_mode(enabled: bool) -> void:
	_hurtbox.debug_invulnerable = enabled


## D2: safe while a beaten boss kneels.
func shelter(on: bool) -> void:
	_hurtbox.sheltered = on


func is_god_mode() -> bool:
	return _hurtbox.debug_invulnerable


## Called by the room that owns the player. Rect is in pixels, in the room's coordinates.
func set_camera_limits(rect: Rect2i) -> void:
	_framing.set_limits(rect)


## D1: standing in shallow water this frame.
func wade(factor: float) -> void:
	_wade = minf(_wade, factor)


func _move(delta: float) -> void:
	var direction: Vector2 = Input.get_vector(&"movement_left", &"movement_right", &"movement_up", &"movement_down")
	var speed: float = data.max_speed * GameState.get_food_speed_factor() * _attack.get_move_factor() * _skills.move_factor() * _guard.move_factor() * _lunch.move_factor() * _wade
	_wade = 1.0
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
	elif _relight.is_active():
		_sprite.modulate = Color.WHITE  # D6.1: whole, not a shadow, while she holds the lantern up
	elif state == State.DODGE:
		_sprite.modulate = Color(1.0, 1.0, 1.0, DODGE_ALPHA)
	elif _hurtbox.is_invulnerable() and not _hurtbox.debug_invulnerable:
		var visible_phase: bool = int(_blink_time / INVULNERABLE_BLINK_INTERVAL) % 2 == 0
		if GameSettings.flashes_reduced:
			_sprite.modulate = Color(1.0, 1.0, 1.0, 0.6)  # P3: steady see-through, no blink
		else:
			_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0 if visible_phase else 0.3)
	else:
		_sprite.modulate = Color.WHITE


func _on_attack_landed(hurtbox: HurtboxComponent) -> void:
	# The ore vein plays its own sounds (ore_hit / ore_break).
	if hurtbox.hit_sfx == &"hit":
		EventBus.sfx_requested.emit(hit_sound_for(GameState.get_active_weapon(), _enemy_of(hurtbox)))
	attack_landed.emit(hurtbox)


## P1: each weapon sounds its own, and duller/metallic when the enemy's super armour holds.
static func hit_sound_for(weapon: WeaponData, enemy: Enemy) -> StringName:
	if weapon == null:
		return &"hit"
	if enemy != null and enemy.has_active_armor():
		return weapon.armored_hit_sfx
	return weapon.hit_sfx


static func _enemy_of(hurtbox: HurtboxComponent) -> Enemy:
	var node: Node = hurtbox.get_parent()
	while node != null and not node is Enemy:
		node = node.get_parent() if not node is Level else null
	return node as Enemy


## C1 Warmth: a normal hit gives the weapon's amount, a special's hit more.
func _on_creature_hit(_hurtbox: HurtboxComponent, by_special: bool) -> void:
	var weapon: WeaponData = GameState.get_active_weapon()
	if by_special:
		GameState.add_warmth(GameState.WARMTH_PER_SPECIAL_HIT)
	elif weapon != null:
		GameState.add_warmth(weapon.warmth_per_hit)
		# C4.2 Forest Rhythm: the axe's strong third hit warms more.
		if weapon.rhythm_max > 0.0 and _attack.last_swing_combo:
			GameState.add_warmth(GameState.blessings.rhythm_finisher_warmth())


## C1: a hit reached Maren inside a dodge: a near miss, once per dodge.
func _on_evaded(_source: Node2D) -> void:
	if _near_miss_given or state == State.DEAD:
		return
	_near_miss_given = true
	if GameState.add_warmth(GameState.WARMTH_PER_NEAR_MISS) > 0 or SceneRouter.in_expedition():
		EventBus.sfx_requested.emit(&"perfect_dodge")


func _on_health_changed(current: int, maximum: int) -> void:
	EventBus.player_health_changed.emit(current, maximum)


func _on_hurt(_damage: int, knockback: Vector2, source: Node2D) -> void:
	if state == State.DEAD:
		return
	EventBus.sfx_requested.emit(&"player_hurt")
	if GameState.blessings.reveals_attackers() and source is Enemy and is_instance_valid(source):
		RevealOutline.mark(source, RunModifiers.REVEAL_TIME)
	if thorns_burn > 0.0 and source is Enemy and is_instance_valid(source):
		(source as Enemy).burn.ignite(thorns_burn)
	# C1: a top-level hammer charge or an uninterruptible special keeps Maren on her feet.
	_skills.on_owner_hurt()
	_lunch.interrupt()
	var staggers: bool = _attack.on_owner_hurt()
	_hurtbox.start_invulnerability(data.hurt_invulnerability)
	if not staggers:
		return
	velocity = knockback
	state = State.KNOCKBACK
	_state_time_left = maxf(data.hurt_knockback_time, _stagger_left)
	_stagger_left = 0.0
	_dodging = false


## Buff and Hearth Flame changes happen in the tavern (eating, kindling), on the way back, on a new game
## or a load, so a full reset is safe. (The debug "next level" key can also do it in the mine.)
func _on_max_health_buff_changed(_amount: int) -> void:
	if state == State.DEAD:
		return
	# D1: a dish from the lunch box underground changes the maximum without healing her whole.
	if SceneRouter.in_expedition():
		var gained: int = get_max_health() - _health.max_health
		_health.max_health = get_max_health()
		_health.current_health = mini(_health.current_health, _health.max_health)
		_health.health_changed.emit(_health.current_health, _health.max_health)
		_health.heal(maxi(gained, 0))
		return
	_health.reset(get_max_health())


## C4.2 whispers: Smoldering Coal raises max health at once (+1 healed).
func _on_blessing_taken(id: StringName) -> void:
	if id == RunModifiers.SMOLDERING_COAL and state != State.DEAD:
		_health.max_health = get_max_health()
		_health.heal(RunModifiers.MAX_HEALTH_BONUS)


## Ash Underfoot: a movement skill leaves slowing ash where it starts and where it ends.
func _on_skill_used(slot: int, _cooldown: float) -> void:
	if not is_move_skill(slot) or not GameState.blessings.leaves_ash_trail():
		return
	_drop_ash()
	get_tree().create_timer(0.3, false).timeout.connect(_drop_ash)


func _drop_ash() -> void:
	if is_inside_tree() and state != State.DEAD:
		BlessingZone.spawn(global_position, 24.0, RunModifiers.TRAIL_TIME, 0, 1.0 - RunModifiers.TRAIL_SLOW, self)


## HealthComponent.last_stand: Last Breath keeps Maren at 1 HP once per run; the lent lifeline (D4)
## holds once in its own room.
func _on_last_stand() -> bool:
	if RoadAdvice.use_lifeline(get_room_id()):
		_hurtbox.start_invulnerability(RoadAdvice.LIFELINE_BREATH, true)
		_health.heal.call_deferred(RoadAdvice.LIFELINE_HEALTH - 1)
		EventBus.sfx_requested.emit(&"chain_hook")
		EventBus.toast_requested.emit(tr(&"TOAST_LIFELINE_HELD"))
		return true
	if not GameState.blessings.use_last_breath():
		return false
	_hurtbox.start_invulnerability(RunModifiers.LAST_BREATH_INVULNERABILITY, true)
	GameState.set_warmth(GameState.skills.warmth_max)
	EventBus.sfx_requested.emit(&"hearth_kindle")
	EventBus.toast_requested.emit(tr(&"TOAST_LAST_BREATH"))
	return true


## Id of the dungeon room she is in, empty elsewhere.
func get_room_id() -> StringName:
	var here: Level = SceneRouter.get_current_level()
	if here == null or not here.has_method(&"get_room_id"):
		return &""
	return here.call(&"get_room_id", here.call(&"room_index_at", global_position))


## What brought her down, for RoadAdvice: the boss of the room if one fights here, else whoever hit
## her last, else the trap (by its script).
func _killer_id() -> StringName:
	for node: Node in get_tree().get_nodes_in_group(FightCamera.BOSS_GROUP):
		if node is Enemy:
			return (node as Enemy).data.id
	var by: Node2D = _hurtbox.last_source if is_instance_valid(_hurtbox.last_source) else null
	if by is Enemy:
		return (by as Enemy).data.id
	return StringName((by.get_script() as Script).resource_path.get_file().get_basename()) if by != null and by.get_script() != null else &""


func _on_died() -> void:
	state = State.DEAD
	RoadAdvice.fell(get_room_id(), _killer_id())
	_attack.cancel_all()
	_skills.cancel_all()
	_guard.reset()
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


func _can_use_special() -> bool:
	return state == State.NORMAL and not _skills.is_busy()
