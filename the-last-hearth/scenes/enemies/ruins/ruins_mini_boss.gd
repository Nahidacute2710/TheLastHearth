class_name RuinsMiniBoss
extends Enemy
## What the five Ruins mini-bosses share (D3, docs/redesign/RUINS_ROOMS.md): moves chosen by
## MoveRunner, phases by MiniBossRage, one jump with its landing drawn on the floor, and people they
## call. All of them are people: they kneel, and Maren's lantern ends it.

const PROMPT_COLOR: Color = Color(1.0, 0.85, 0.35)

var rage: MiniBossRage = null

var _md: MiniBossData = null
var _leap_from: Vector2 = Vector2.ZERO
var _leap_to: Vector2 = Vector2.ZERO
var _zone: LandingZone = null


func _ready() -> void:
	_md = data as MiniBossData
	super._ready()
	if _md == null:
		push_error("%s needs MiniBossData." % name)
		return
	glint.position = Vector2(0.0, -30.0)
	rage = MiniBossRage.new(self, _md.phase2_ratio, _md.phase3_ratio)
	rage.started.connect(_on_phase)
	rage.started.connect(func() -> void: WarmSpot.renew_all(get_tree()))


## A new phase has begun (rage.phase).
func _on_phase() -> void:
	pass


## The name of the move being made (bot, reports).
func get_move() -> StringName:
	return moves.current.id if moves != null and moves.current != null else &""


func is_feinting() -> bool:
	return _feint


func is_raging() -> bool:
	return rage != null and rage.is_raging()


func phase() -> int:
	return rage.phase if rage != null else 1


## Animation the art should play for a move the states cannot tell apart (&"" = by state).
func art_action() -> StringName:
	return &""


func _alive(node: Variant) -> bool:
	return is_instance_valid(node) and not (node as Node).is_queued_for_deletion()


func _has_target() -> bool:
	return target != null and is_instance_valid(target)


# --- one jump -----------------------------------------------------------------------------------------

## A jump onto the place where she stands: the circle follows her for `fix` of the wind-up.
func _leap_move(id: StringName, windup: float, air: float, recover: float, radius: float) -> EnemyMove:
	return EnemyMove.make(id, windup, air, recover).begins(_leap_begin.bind(radius)).winds(_leap_wind) \
			.strikes(_leap_off).runs(_leap_fly.bind(air)).finishes(_leap_end.bind(radius))


func _leap_begin(radius: float) -> void:
	_drop_zone()
	_zone = LandingZone.make(self, radius)
	_leap_to = target.global_position if _has_target() else global_position


func _leap_wind(ratio: float) -> void:
	if ratio < 0.7 and _has_target():
		_leap_to = target.global_position
	if _alive(_zone):
		_zone.track(_leap_to, ratio * 0.6, ratio >= 0.7)


func _leap_off() -> void:
	_leap_from = global_position
	_body_shape.set_deferred(&"disabled", true)
	SkillFx.smoke(get_parent(), global_position, 12.0)


func _leap_fly(_delta: float, air: float) -> void:
	var t: float = clampf(_state_time / air, 0.0, 1.0)
	global_position = _leap_from.lerp(_leap_to, t)
	_sprite.position.y = -34.0 * sin(PI * t)
	if _alive(_zone):
		_zone.track(_leap_to, 0.6 + 0.4 * t, true)


func _leap_end(radius: float) -> void:
	_sprite.position.y = 0.0
	_body_shape.set_deferred(&"disabled", state == State.DEAD)
	_drop_zone()
	if state != State.ATTACK or global_position.distance_to(_leap_to) > 8.0:
		return
	for victim: Node2D in moves.victims():
		if victim.global_position.distance_to(global_position) <= radius + 5.0:
			moves.strike(victim, moves.current.damage, moves.current.knockback)
	EventBus.sfx_requested.emit(&"boss_slam")
	EventBus.screen_shake_requested.emit(0.45)
	GroundMark.spawn(get_parent(), global_position, GroundMark.Kind.CRACK, radius * 0.8, 3.0)
	if Vfx.enabled():
		SkillFx.shockwave(get_parent(), global_position, radius * 1.2)


func _drop_zone() -> void:
	if _alive(_zone):
		_zone.done()
	_zone = null


func clear_warnings() -> void:
	super.clear_warnings()
	if state != State.ATTACK and state != State.WINDUP:
		_drop_zone()


func _cancel_attack() -> void:
	super._cancel_attack()
	_drop_zone()
	if _sprite != null:
		_sprite.position.y = 0.0
	if _body_shape != null and state != State.DEAD:
		_body_shape.set_deferred(&"disabled", false)


# --- people it calls ----------------------------------------------------------------------------------

## Calls `count` of `scene` near Maren, never more than `cap` alive; no loot (nothing to farm).
func _summon(scene: PackedScene, count: int, cap: int, group: StringName) -> Array[Enemy]:
	var called: Array[Enemy] = []
	if not _has_target():
		return called
	var alive: int = 0
	for node: Node in get_tree().get_nodes_in_group(group):
		if not (node as Enemy).is_dead():
			alive += 1
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	for i: int in mini(count, cap - alive):
		var minion: Enemy = scene.instantiate() as Enemy
		var own: EnemyData = minion.data.duplicate() as EnemyData
		own.loot = []
		own.max_health = maxi(roundi(own.max_health * 0.5), 1)
		minion.data = own
		minion.add_to_group(group)
		SummonSpot.place(self, minion, SummonSpot.find(self, target.global_position, rng, court), target)
		called.append(minion)
	return called
