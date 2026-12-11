class_name Enemy
extends CharacterBody2D
## Behaviour every enemy shares (L1). Sub-classes only add their attack.
## - Sight: the target is seen only within a radius AND with a clear line through World walls
##   (raycast on layer 1). It never sees through walls.
## - Chase while seen. Out of sight for lose_sight_time: walk to the last seen spot (SEARCH), look
##   around for search_time, walk home (RETURN), stand (IDLE). Seeing the target again resumes CHASE.
## - Walking uses the NavigationAgent2D child %Agent on the level's baked navigation. Where there is
##   no navigation (a room without a NavigationRegion2D) it walks straight.
## - Hurt: flash, knockback stun, then chase toward where the hit came from. Death: enemy_died,
##   fade, free.
## Sub-classes implement _start_attack_from_chase() and _process_attack(delta) for WINDUP, ATTACK,
## RECOVER and STUNNED, and _cancel_attack() for when they are hit or die.
## Origin is at the feet so y-sorting works.

enum State { IDLE, CHASE, WINDUP, ATTACK, RECOVER, HURT, DEAD, SEARCH, RETURN, STUNNED }

const WORLD_MASK: int = 1
const EYE_OFFSET: Vector2 = Vector2(0, -8)
const ARRIVE_DISTANCE: float = 6.0
## The navigation target is moved only when the goal moved further than this (px).
const REPATH_DISTANCE: float = 8.0
const WINDUP_COLOR: Color = Color(1.0, 0.35, 0.2)
const WINDUP_BLINK_INTERVAL: float = 0.1
const HURT_FLASH_COLOR: Color = Color(3.0, 3.0, 3.0)
const HURT_FLASH_TIME: float = 0.08
const DEATH_FADE_TIME: float = 0.3

@export var data: EnemyData

var state: State = State.IDLE
var target: Node2D = null
## Where it stands when idle; set on its first physics frame.
var home_position: Vector2 = Vector2.ZERO
var last_seen_position: Vector2 = Vector2.ZERO

var _state_time: float = 0.0
var _flash_time_left: float = 0.0
var _unseen_time: float = 0.0
var _home_set: bool = false
## Time (in SEARCH) when the last seen spot was reached, -1 before.
var _search_arrived_at: float = -1.0

@onready var _sprite: Sprite2D = %Sprite
@onready var _body_shape: CollisionShape2D = %BodyShape
@onready var _health: HealthComponent = %Health
@onready var _hurtbox: HurtboxComponent = %Hurtbox
@onready var _agent: NavigationAgent2D = %Agent


func _ready() -> void:
	add_to_group(&"enemies")
	_health.reset(data.max_health)
	_health.died.connect(_on_died)
	_hurtbox.hurt.connect(_on_hurt)


func set_target(new_target: Node2D) -> void:
	target = new_target


func is_dead() -> bool:
	return state == State.DEAD


func get_health() -> HealthComponent:
	return _health


## True when the target is within `radius` and no World wall is in the way.
func can_see_target(radius: float) -> bool:
	if target == null or not is_instance_valid(target) or not target.is_inside_tree():
		return false
	var from: Vector2 = global_position + EYE_OFFSET
	var to: Vector2 = target.global_position + EYE_OFFSET
	if from.distance_to(to) > radius:
		return false
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, to, WORLD_MASK, [get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _physics_process(delta: float) -> void:
	if not _home_set:
		home_position = global_position
		_home_set = true
	_state_time += delta
	_flash_time_left = maxf(_flash_time_left - delta, 0.0)
	match state:
		State.IDLE:
			velocity = Vector2.ZERO
			if can_see_target(data.detection_radius):
				_notice_target()
		State.CHASE:
			if _keep_tracking(delta):
				_process_chase(delta)
		State.SEARCH:
			if can_see_target(data.detection_radius):
				_notice_target()
			elif _search_arrived_at >= 0.0 or _walk_to(last_seen_position, data.move_speed):
				# Arrived: look around for a while, then go home.
				velocity = Vector2.ZERO
				if _search_arrived_at < 0.0:
					_search_arrived_at = _state_time
				elif _state_time - _search_arrived_at >= data.search_time:
					_change_state(State.RETURN)
		State.RETURN:
			if can_see_target(data.detection_radius):
				_notice_target()
			elif _walk_to(home_position, data.move_speed):
				_change_state(State.IDLE)
		State.HURT:
			velocity = velocity.move_toward(Vector2.ZERO, data.knockback_friction * delta)
			if _state_time >= data.hurt_stun_time:
				_unseen_time = 0.0
				_change_state(State.CHASE)
		State.DEAD:
			velocity = Vector2.ZERO
		_:
			_process_attack(delta)
	move_and_slide()
	_after_move(delta)
	_update_tint()


## Default chase: walk to the target and start the attack in range. Sub-classes may override.
func _process_chase(_delta: float) -> void:
	if global_position.distance_to(target.global_position) <= data.attack_range:
		_start_attack_from_chase()
	else:
		_walk_to(last_seen_position, data.move_speed)


## Starts the attack (usually the wind-up). Sub-classes override.
func _start_attack_from_chase() -> void:
	_change_state(State.RECOVER)


## WINDUP, ATTACK, RECOVER, STUNNED. Sub-classes override.
func _process_attack(_delta: float) -> void:
	velocity = Vector2.ZERO
	if _state_time >= data.attack_recover_time:
		_change_state(State.CHASE)


## Hides attack visuals and hitboxes (hit or death). Sub-classes override.
func _cancel_attack() -> void:
	pass


## After move_and_slide (for example to react to hitting a wall). Sub-classes override.
func _after_move(_delta: float) -> void:
	pass


## True while the enemy shows a telegraph (wind-up, aim line...). R1: the Ash Fog shows it above the fog.
func is_telegraphing() -> bool:
	return _is_telegraphing()


## True while the enemy shows a visible wind-up (blinks).
func _is_telegraphing() -> bool:
	return state == State.WINDUP


## Starts the wind-up: state, and the enemy's own wind-up sound (seen AND heard).
func _begin_windup() -> void:
	_change_state(State.WINDUP)
	EventBus.sfx_requested.emit(data.windup_sfx)


## A hit interrupts and pushes back, unless the enemy has super armor and is not stunned.
func _flinches() -> bool:
	return not data.super_armor or state == State.STUNNED


## Updates last_seen_position while the target is visible. Switches to SEARCH (and returns false)
## once it has been out of sight for lose_sight_time, or out of reach.
func _keep_tracking(delta: float) -> bool:
	if target == null or not is_instance_valid(target):
		_change_state(State.RETURN)
		return false
	if can_see_target(data.lose_interest_radius):
		_unseen_time = 0.0
		last_seen_position = target.global_position
		return true
	_unseen_time += delta
	if _unseen_time >= data.lose_sight_time:
		_change_state(State.SEARCH)
		return false
	return true


func _notice_target() -> void:
	last_seen_position = target.global_position
	_unseen_time = 0.0
	_change_state(State.CHASE)


## Walks toward `point` (navigation path when there is one). Returns true once there.
func _walk_to(point: Vector2, speed: float) -> bool:
	if global_position.distance_to(point) <= ARRIVE_DISTANCE:
		velocity = Vector2.ZERO
		return true
	if _agent.target_position.distance_to(point) > REPATH_DISTANCE:
		_agent.target_position = point
	var next: Vector2 = _agent.get_next_path_position()
	if _agent.get_current_navigation_path().is_empty() or next.distance_to(global_position) < 0.5:
		next = point
	velocity = global_position.direction_to(next) * speed
	return false


func _change_state(new_state: State) -> void:
	state = new_state
	_state_time = 0.0
	_search_arrived_at = -1.0


func _update_tint() -> void:
	if _flash_time_left > 0.0:
		_sprite.modulate = HURT_FLASH_COLOR
	elif _is_telegraphing() and int(_state_time / WINDUP_BLINK_INTERVAL) % 2 == 0:
		_sprite.modulate = WINDUP_COLOR
	elif state != State.DEAD:
		_sprite.modulate = Color.WHITE


func _on_hurt(damage: int, knockback: Vector2, source: Node2D) -> void:
	if state == State.DEAD:
		return
	_flash_time_left = HURT_FLASH_TIME
	if state == State.STUNNED and data.stunned_damage_factor > 1:
		_health.take_damage(damage * (data.stunned_damage_factor - 1))
		if state == State.DEAD:
			return
	if source != null and is_instance_valid(source):
		last_seen_position = source.global_position
	elif target != null and is_instance_valid(target):
		last_seen_position = target.global_position
	if not _flinches():
		# Armoured: keeps attacking; an unaware one turns toward the hit.
		if state == State.IDLE or state == State.SEARCH or state == State.RETURN:
			_unseen_time = 0.0
			_change_state(State.CHASE)
		return
	_cancel_attack()
	velocity = knockback
	_change_state(State.HURT)


func _on_died() -> void:
	_change_state(State.DEAD)
	_cancel_attack()
	_body_shape.set_deferred(&"disabled", true)
	_hurtbox.set_deferred(&"monitorable", false)
	_sprite.modulate = HURT_FLASH_COLOR
	EventBus.enemy_died.emit(data, global_position)
	var tween: Tween = create_tween()
	tween.tween_property(_sprite, "modulate", Color(1.0, 1.0, 1.0, 0.0), DEATH_FADE_TIME)
	tween.tween_callback(queue_free)
