class_name HollowRoot
extends Enemy
## D2: called the Ash Root in the game (a tree is not a hollow person). Moves: the burst below · a
## whip all round its front · a root shot in a straight line · a cage of bursts round her with one
## way out · sap spat over cover that glues the floor.
## Hollow Root (R2): a rooted stump that never moves and has a lot of health (super armor: hits do
## not interrupt it). When it sees the target in range it winds up (creaks, blinks) and marks a
## circle on the ground where the target stands; after windup_time roots burst up inside the circle
## (eruption hitbox). Step out of the circle in time. The marker and the burst draw above the Ash
## Fog. Drops Sap.

## Radius of the root circle on the ground (px) 🧪.
@export var eruption_radius: float = 22.0
## How long the burst hurts (s).
@export var eruption_time: float = 0.2

const LINE_LENGTH: float = 150.0
const CAGE_COUNT: int = 6
const CAGE_RADIUS: float = 34.0
const SAP_RADIUS: float = 20.0

var _eruption_at: Vector2 = Vector2.ZERO

@onready var _marker: GroundMarker = %Marker
@onready var _eruption: HitboxComponent = %Eruption
@onready var _eruption_shape: CollisionShape2D = %EruptionShape


func _ready() -> void:
	super._ready()
	_eruption.attacker = _eruption
	_eruption.damage = data.attack_damage
	_eruption.knockback_force = data.attack_knockback
	(_eruption_shape.shape as CircleShape2D).radius = eruption_radius
	_marker.clear()


func _has_moves() -> bool:
	return (get_script() as Script).get_global_name() == &"HollowRoot"


func _make_moves() -> Array[EnemyMove]:
	if not _has_moves():
		return []
	var far: float = data.attack_range
	return [
		EnemyMove.make(&"burst", data.windup_time, eruption_time, data.attack_recover_time).near(0.0, far).hurts(data.attack_damage, data.attack_knockback) \
				.weighs(3.0).begins(_mark_burst).strikes(_burst).finishes(func() -> void: _marker.clear()),
		EnemyMove.make(&"whip", 0.7, 0.14, 1.0).near(0.0, 42.0).arc(44.0, 75.0).hurts(data.attack_damage, 230.0).weighs(4.0, 2.0),
		EnemyMove.make(&"root_line", 0.75, 0.1, 1.3).near(30.0, LINE_LENGTH).weighs(1.6, 3.5, 1).aims(0.0) \
				.when(func(read: MarenRead) -> float: return 2.0 if read.guarding > 0.6 else 1.0).begins(_send_line),
		EnemyMove.make(&"cage", 0.5, 0.1, 1.6).near(34.0, far).weighs(1.2, 7.0, 1) \
				.when(func(read: MarenRead) -> float: return 2.5 if read.eating or read.just_dodged else 1.0).strikes(_cage),
		EnemyMove.make(&"spit_sap", 0.6, 0.05, 0.9).near(40.0, 170.0).weighs(1.0, 6.0, 1).blind().sounds(&"wisp_spit").strikes(_spit_sap),
	]


func _mark_burst() -> void:
	_eruption_at = target.global_position
	_marker.global_position = _eruption_at
	_marker.show_circles([Vector3(0.0, 0.0, eruption_radius)] as Array[Vector3])


func _burst() -> void:
	_eruption.global_position = _eruption_at
	_eruption.activate(eruption_time)
	EventBus.sfx_requested.emit(&"root_burst")
	SkillFx.rocks(get_parent(), _eruption_at, 4)


func _send_line() -> void:
	var lane: LaneStrike = LaneStrike.across(self, global_position + moves.aim * (LINE_LENGTH * 0.5 + 10.0), moves.aim, LINE_LENGTH, moves.windup_time(), &"root")
	lane.tied_to = moves.current
	lane.damage = data.attack_damage
	lane.sound = &"root_burst"


## A ring of bursts round her, one gap left open: stand still or walk out through it.
func _cage() -> void:
	if target == null or not is_instance_valid(target):
		return
	var gap: int = randi() % CAGE_COUNT
	for i: int in CAGE_COUNT:
		if i != gap:
			RootBurst.at(self, target.global_position + Vector2.from_angle(TAU * i / CAGE_COUNT) * CAGE_RADIUS, 13.0, 0.75 + 0.06 * i, data.attack_damage)


func _spit_sap() -> void:
	if target == null or not is_instance_valid(target):
		return
	SapGlob.spit(self, global_position + Vector2(0, -24), target.global_position, SAP_RADIUS)


## Where the last root circle was marked (global px). Tests and the bot read it.
func get_eruption_position() -> Vector2:
	return _eruption_at


func is_marking() -> bool:
	return state == State.WINDUP


func _process_chase(delta: float) -> void:
	velocity = Vector2.ZERO
	if moves != null:
		super._process_chase(delta)
		return
	if global_position.distance_to(target.global_position) <= data.attack_range and can_see_target(data.attack_range):
		_start_attack_from_chase()


## Rooted: never walks (search and return just stand).
func _walk_to(_point: Vector2, _speed: float) -> bool:
	velocity = Vector2.ZERO
	return true


func _start_attack_from_chase() -> void:
	_eruption_at = target.global_position
	_marker.global_position = _eruption_at
	_marker.show_circles([Vector3(0.0, 0.0, eruption_radius)] as Array[Vector3])
	_begin_windup()


func _process_attack(delta: float) -> void:
	velocity = Vector2.ZERO
	if moves != null:
		super._process_attack(delta)
		return
	match state:
		State.WINDUP:
			if _state_time >= data.windup_time:
				_eruption.global_position = _eruption_at
				_eruption.activate(eruption_time)
				EventBus.sfx_requested.emit(&"root_burst")
				_change_state(State.ATTACK)
		State.ATTACK:
			if _state_time >= eruption_time:
				_marker.clear()
				_change_state(State.RECOVER)
		_:
			if _state_time >= data.attack_recover_time:
				_change_state(State.CHASE)


## The marked circle and the burst both count as telegraph (shown above the Ash Fog).
func _is_telegraphing() -> bool:
	return state == State.WINDUP or state == State.ATTACK


func _cancel_attack() -> void:
	super._cancel_attack()
	_eruption.deactivate()
	_marker.clear()
