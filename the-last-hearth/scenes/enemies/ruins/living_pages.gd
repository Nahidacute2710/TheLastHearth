class_name LivingPages
extends Enemy
## Living Pages (D3): leaves torn out of the Vault of Names, moving like a flock. Not a person.
## rains down in three places · curls into a ring of edges and drifts at her · folds into a bird and
## dives · scatters and gathers again behind her.
## Paper: one that burns sets the others alight, and burning they cannot fold.

const RAIN_SPREAD: float = 34.0
const RING_SPEED: float = 62.0
const BIRD_SPEED: float = 235.0
const SCATTER_TIME: float = 0.5
const CATCH_RADIUS: float = 56.0

var _tick: float = 0.0


func _ready() -> void:
	super._ready()
	moves.stand_at = 62.0


func _make_moves() -> Array[EnemyMove]:
	return [
		EnemyMove.make(&"rain", 0.7, 0.05, 1.1).near(36.0, 150.0).weighs(1.8, 3.0, 1).strikes(_rain),
		EnemyMove.make(&"ring", 0.62, 0.9, 0.9).near(0.0, 44.0).circle(27.0).hurts(data.attack_damage, 120.0).weighs(2.4, 2.0).runs(_cut),
		EnemyMove.make(&"bird", 0.72, 0.42, 1.0).near(44.0, 130.0).lane(BIRD_SPEED * 0.42, 8.0).hurts(data.attack_damage, 150.0).weighs(2.4, 2.4, 1).sounds(&"bat_screech").runs(_dive),
		EnemyMove.make(&"scatter", 0.4, SCATTER_TIME, 0.06).near(0.0, 90.0).weighs(1.0, 7.0, 1).sounds(&"name_whisper").quiet() \
				.when(func(read: MarenRead) -> float: return 3.0 if read.swinging else 1.0).strikes(_scatter).finishes(_gather).then(&"ring"),
	]


func can_be_relit() -> bool:
	return false


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_tick -= delta
	if _tick <= 0.0 and burn.is_burning() and not is_dead():
		_tick = 0.5
		_pass_fire()


func _pass_fire() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var other: LivingPages = node as LivingPages
		if other != null and other != self and not other.is_dead() and not other.burn.is_burning() and other.global_position.distance_to(global_position) <= CATCH_RADIUS:
			other.burn.ignite(burn.left)


func _rain() -> void:
	if target == null or not is_instance_valid(target):
		return
	EventBus.sfx_requested.emit(&"name_whisper")
	for i: int in 3:
		var glyph: AshGlyph = AshGlyph.new()
		glyph.radius = 14.0
		glyph.delay = 0.7 + 0.16 * i
		glyph.damage = data.attack_damage
		glyph.player = target
		get_parent().add_child(glyph)
		glyph.global_position = target.global_position + Vector2.from_angle(moves.aim.angle() + TAU * float(i) / 3.0) * (RAIN_SPREAD if i > 0 else 0.0)


func _cut(_delta: float) -> void:
	velocity = global_position.direction_to(target.global_position) * RING_SPEED if target != null and is_instance_valid(target) else Vector2.ZERO
	moves.hit_touching(25.0)


func _dive(_delta: float) -> void:
	velocity = moves.aim * BIRD_SPEED
	moves.hit_touching(11.0)


func _scatter() -> void:
	_hurtbox.start_invulnerability(SCATTER_TIME)
	SkillFx.ash_puff(get_parent(), global_position + Vector2(0, -16), 16.0, 8)


func _gather() -> void:
	if target == null or not is_instance_valid(target):
		return
	var through: Vector2 = global_position.direction_to(target.global_position)
	global_position = FreeSpot.near(self, target.global_position, target.global_position + through * 34.0)
	reset_physics_interpolation()


## A flock has no one shape: its own pictures for the ring, the bird and the scatter.
func art_action() -> StringName:
	if moves.current == null or not state in [State.WINDUP, State.ATTACK]:
		return &""
	return moves.current.id if moves.current.id in [&"ring", &"bird", &"scatter"] else &""
