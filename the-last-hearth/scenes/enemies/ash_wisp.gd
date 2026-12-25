class_name AshWisp
extends Enemy
## Ash Wisp (R2): a floating ember of ash. It drifts toward the target; in range it winds up
## (swells, blinks, hisses, its blast circle shows on the ground) and then bursts, hurting
## everything inside explosion_radius, and is gone. Being hit during the wind-up does not stop it
## (it only stops when it dies), so kill it from range or with a charged swing, or dodge out of the
## circle. Low health, no loot.
## D2 moves: the burst · a dart straight through her · an ember spat from afar · it goes out and
## lights up again behind her. They are strays of the Mother: a burning lantern (or a Root Torch)
## calls them. They forget her, float round the light and go to sleep in it (`lulled`).

## The wisp went home into a light.
signal lulled

## Blast radius (px) 🧪.
@export var explosion_radius: float = 32.0
## How long the blast hurts (s).
@export var explosion_time: float = 0.15
## Drifts toward the target at this fraction of its speed while winding up.
@export var windup_drift: float = 0.25

## Everything that burns for them: lanterns, lamp posts, a Root Torch.
const CALLING_LIGHTS: StringName = &"calling_lights"
const LULL_REACH: float = 82.0
const LULL_TIME: float = 2.4
const LULL_SPEED: float = 58.0
const LULL_TINT: Color = Color(1.35, 1.1, 0.7)
const LULL_WARMTH: int = 4
const DART_SPEED: float = 230.0
const EMBER_SCENE: PackedScene = preload("res://scenes/enemies/thrown_rock.tscn")
const EMBER_TINT: Color = Color(0.7, 1.1, 1.5)
const BEHIND: float = 44.0

var exploded: bool = false
## The light it has gone to (null = none).
var lamp: Node2D = null

var _lull_time: float = 0.0

@onready var _marker: GroundMarker = %Marker
@onready var _blast: HitboxComponent = %Blast
@onready var _blast_shape: CollisionShape2D = %BlastShape


func _ready() -> void:
	super._ready()
	_blast.attacker = self
	_blast.damage = data.attack_damage
	_blast.knockback_force = data.attack_knockback
	(_blast_shape.shape as CircleShape2D).radius = explosion_radius
	_marker.clear()


func _has_moves() -> bool:
	return (get_script() as Script).get_global_name() == &"AshWisp"


func _make_moves() -> Array[EnemyMove]:
	if not _has_moves():
		return []
	return [
		EnemyMove.make(&"burst", data.windup_time, explosion_time, 0.1).near(0.0, data.attack_range).weighs(3.0).blind() \
				.begins(_mark_blast).winds(_drift).strikes(_explode).finishes(_end_blast),
		EnemyMove.make(&"dart", 0.5, 0.36, 0.7).near(36.0, 96.0).lane(DART_SPEED * 0.36, 6.0).hurts(1, 110.0).weighs(1.6, 3.0, 1).aims(0.7).runs(_dart),
		EnemyMove.make(&"spit", 0.6, 0.05, 0.8).near(56.0, 150.0).weighs(1.3, 3.2, 1).sounds(&"wisp_hiss").strikes(_spit),
		EnemyMove.make(&"blink", 0.4, 0.06, 0.35).near(20.0, 90.0).weighs(0.9, 6.0, 1).sounds(&"wisp_puff") \
				.when(func(read: MarenRead) -> float: return 3.0 if read.guarding > 0.5 or read.swinging else 1.0) \
				.winds(func(ratio: float) -> void: _sprite.self_modulate.a = 1.0 - ratio * 0.85).strikes(_blink_behind) \
				.finishes(func() -> void: _sprite.self_modulate.a = 1.0),
	]


func _mark_blast() -> void:
	_marker.show_circles([Vector3(0.0, 0.0, explosion_radius)] as Array[Vector3])


func _drift(_ratio: float) -> void:
	if target != null and is_instance_valid(target):
		velocity = global_position.direction_to(target.global_position) * data.move_speed * windup_drift


func _end_blast() -> void:
	_blast.deactivate()
	_marker.clear()
	_vanish()


func _dart(_delta: float) -> void:
	velocity = moves.aim * DART_SPEED
	moves.hit_touching(8.0)


func _spit() -> void:
	if target == null or not is_instance_valid(target):
		return
	EventBus.sfx_requested.emit(&"wisp_spit")
	var ember: ThrownRock = EMBER_SCENE.instantiate() as ThrownRock
	ember.modulate = EMBER_TINT
	get_parent().add_child(ember)
	ember.launch(global_position + Vector2(0, -10), ThrownRock.aim_at(global_position + Vector2(0, -10), target, data.projectile_speed, 0.3), data, self)
	ember.get_node("%Hitbox").set("damage", 1)


func _blink_behind() -> void:
	if target == null or not is_instance_valid(target):
		return
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 6.0
	var spot: Vector2 = target.global_position + global_position.direction_to(target.global_position) * BEHIND
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	# BUG-023: never through a wall. Behind it nobody could reach the wisp again.
	var way: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(target.global_position, spot, WORLD_MASK)
	if space.intersect_ray(way).is_empty() and SummonSpot.is_free(space, spot, circle):
		global_position = spot
		reset_physics_interpolation()
	SkillFx.sparks(get_parent(), global_position + Vector2(0, -8), Vector2.UP, 6, 60.0)


func is_lulled() -> bool:
	return lamp != null


func _physics_process(delta: float) -> void:
	if state != State.DEAD and _has_moves() and _follow_light(delta):
		return
	super._physics_process(delta)


## True while a light has it: no fight, only the way home.
func _follow_light(delta: float) -> bool:
	if lamp != null and (not is_instance_valid(lamp) or not _burns(lamp)):
		lamp = null
		_lull_time = 0.0
		modulate = Color.WHITE
	if lamp == null:
		if state == State.ATTACK or is_shattered() or is_rising():
			return false
		lamp = _light_near()
		if lamp == null:
			return false
		_cancel_attack()
		_change_state(State.CHASE)
		_sprite.self_modulate.a = 1.0
	_lull_time += delta
	_hurtbox.start_invulnerability(0.2)
	modulate = Color.WHITE.lerp(LULL_TINT, minf(_lull_time, 1.0))
	var spot: Vector2 = lamp.global_position + Vector2.from_angle(_lull_time * 2.6 + float(get_instance_id() % 6)) * Vector2(16, 9) + Vector2(0, -4)
	velocity = global_position.direction_to(spot) * minf(LULL_SPEED, global_position.distance_to(spot) * 6.0)
	global_position += velocity * delta
	if _lull_time >= LULL_TIME and global_position.distance_to(lamp.global_position) < 26.0:
		_go_home()
	return true


func _burns(light: Node2D) -> bool:
	if light is Lantern:
		return (light as Lantern).is_lit
	return not light is RootTorch or (light as RootTorch).is_burning()


func _light_near() -> Node2D:
	for node: Node in get_tree().get_nodes_in_group(CALLING_LIGHTS):
		var light: Node2D = node as Node2D
		if light != null and not light.is_queued_for_deletion() and _burns(light) and light.global_position.distance_to(global_position) <= LULL_REACH:
			return light
	return null


func _go_home() -> void:
	var maren: Player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	if maren != null:
		GameState.add_warmth(LULL_WARMTH)
	if Vfx.enabled():
		SkillFx.sparks(get_parent(), global_position + Vector2(0, -8), Vector2.UP, 10, 50.0)
	EventBus.sfx_requested.emit(&"wisp_merge")
	lulled.emit()
	_vanish()


func _start_attack_from_chase() -> void:
	_marker.show_circles([Vector3(0.0, 0.0, explosion_radius)] as Array[Vector3])
	_begin_windup()


## Winding up: hits do not interrupt it (only death stops the blast).
func _flinches() -> bool:
	return state != State.WINDUP and super._flinches()


func _process_attack(delta: float) -> void:
	if moves != null:
		super._process_attack(delta)
		return
	match state:
		State.WINDUP:
			velocity = Vector2.ZERO
			if target != null and is_instance_valid(target):
				velocity = global_position.direction_to(target.global_position) * data.move_speed * windup_drift
			if _state_time >= data.windup_time:
				_explode()
		State.ATTACK:
			velocity = Vector2.ZERO
			if _state_time >= explosion_time:
				_blast.deactivate()
				_marker.clear()
				_vanish()
		_:
			velocity = Vector2.ZERO


func _explode() -> void:
	exploded = true
	_blast.activate(explosion_time)
	EventBus.sfx_requested.emit(&"wisp_burst")
	if Vfx.enabled():
		SkillFx.flame_burst(get_parent(), global_position, explosion_radius)
	if moves == null:
		_change_state(State.ATTACK)


## After its own blast: gone without loot and without counting as a kill.
func _vanish() -> void:
	if state == State.DEAD:
		return
	_change_state(State.DEAD)
	_body_shape.set_deferred(&"disabled", true)
	_hurtbox.set_deferred(&"monitorable", false)
	var tween: Tween = create_tween()
	tween.tween_property(_sprite, "modulate", Color(1.0, 1.0, 1.0, 0.0), DEATH_FADE_TIME)
	tween.tween_callback(queue_free)


## The swelling and the blast both count as telegraph (shown above the Ash Fog).
func _is_telegraphing() -> bool:
	return state == State.WINDUP or state == State.ATTACK


func _cancel_attack() -> void:
	super._cancel_attack()
	_marker.clear()
	if state != State.ATTACK:
		_blast.deactivate()
