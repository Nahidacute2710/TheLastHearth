class_name BakerMaeve
extends Enemy
## Maeve of the baker couple (D3, BakerCouple): quick, light, always somewhere else, flour in both
## hands. Whatever hurts her hurts them both; her own health never runs out.
## flour cloud · rolling pin, twice · slips past and leaves a cloud · sticky dough · fake pin.

const SLIP_SPEED: float = 230.0
const JOIN_DISTANCE: float = 34.0
## After a blow of her own she goes back to her flour for this long 🧪: he is the one to watch.
const BETWEEN_BLOWS: float = 5.0

var husband: BakerCouple = null

var _blow_wait: float = 0.0
var _dancing: bool = false
var _beside: bool = false
var _slip_cloud: float = 0.0


func _ready() -> void:
	super._ready()
	GroundKeeper.watch(self, _body_shape, _body_radius())  # her data is an ordinary creature's, she is half a boss
	moves.stand_at = 88.0
	moves.breath = 2.6
	_hurtbox.guard = _behind_the_tray
	_health.health_changed.connect(_pass_on)


func _make_moves() -> Array[EnemyMove]:
	return [
		EnemyMove.make(&"flour", 0.5, 0.08, 0.5).near(30.0, 260.0).weighs(2.6, 4.2, 1).blind().quiet().sounds(&"wisp_puff").strikes(_throw_flour) \
				.when(func(_read: MarenRead) -> float: return 0.0 if get_tree().get_nodes_in_group(RoomTrap.GROUP).filter(func(n: Node) -> bool: return n is FlourCloud).size() >= 5 else 1.0),
		EnemyMove.make(&"pin", 0.56, 0.12, 0.06).near(0.0, 32.0).arc(33.0, 60.0).hurts(1, 110.0).weighs(1.8, 3.2, 1).when(_her_turn).then(&"pin_back"),
		EnemyMove.make(&"pin_back", 0.36, 0.12, 0.8).near(INF, INF).arc(35.0, 60.0).hurts(1, 200.0),
		EnemyMove.make(&"slip", 0.42, 0.42, 0.6).near(20.0, 110.0).weighs(1.7, 4.0, 1).aims(0.5).quiet() \
				.when(func(read: MarenRead) -> float: return 2.4 if read.swinging or read.guarding > 0.4 else 1.0).strikes(func() -> void: _slip_cloud = 0.16).runs(_slip),
		EnemyMove.make(&"dough", 0.62, 0.08, 0.6).near(60.0, 220.0).weighs(1.4, 6.0, 1).sounds(&"thrower_aim").when(_her_turn).strikes(_throw_dough),
		EnemyMove.make(&"fake_pin", 0.36, 0.0, 0.08).near(0.0, 34.0).arc(33.0, 60.0).weighs(0.7, 6.0, 1).fake() \
				.when(func(read: MarenRead) -> float: return 2.0 if read.guarding > 0.2 else 0.6).then(&"slip"),
	]


## Two who have worked one oven for thirty years: while his peel is in the air she stays clear.
func _her_turn(_read: MarenRead) -> float:
	if _blow_wait > 0.0 or husband != null and is_instance_valid(husband) and husband.state in [State.WINDUP, State.ATTACK]:
		return 0.0
	return 1.0


func art_action() -> StringName:
	return &"pin" if moves.current != null and moves.current.id in [&"pin", &"pin_back"] and state == State.ATTACK else &""


# --- one health between two ------------------------------------------------------------------------------

func _behind_the_tray(_damage: int, _knockback: Vector2, _source: Node2D, _effects: HitEffects) -> bool:
	if husband == null or not husband.is_covering(self):
		return false
	EventBus.sfx_requested.emit(&"hit_pickaxe_armored")
	return true


func _pass_on(current: int, maximum: int) -> void:
	var lost: int = maximum - current
	if lost <= 0 or husband == null or not is_instance_valid(husband) or is_dead():
		return
	_health.reset(maximum)
	husband.share_hurt(lost, lost * 4.0, &"")


## Nothing ends her but the end of them both.
func _outlives_blow() -> bool:
	return not _relit and not _crumbling


func on_parried(by: Player, crack_amount: float, seconds: float) -> void:
	super.on_parried(by, 0.0, seconds)
	if husband != null and is_instance_valid(husband):
		husband.add_crack(crack_amount * 0.7, &"parry")


## The blast counts once, on him.
func on_powder_blast(at: Vector2) -> void:
	interrupt_attack(0.7)
	if husband != null and is_instance_valid(husband) and husband.global_position.distance_to(at) > FlourCloud.RADIUS + 8.0:
		husband.on_powder_blast(at)


func can_be_relit() -> bool:
	return false


# --- moves --------------------------------------------------------------------------------------------------

func _throw_flour() -> void:
	if target != null and is_instance_valid(target):
		var where: Vector2 = target.global_position
		# Half the time she puts it between Maren and him: that is where the peel comes down.
		if husband != null and is_instance_valid(husband) and randf() < 0.5:
			where = where.lerp(husband.global_position, 0.35)
		FlourCloud.at(self, where)


## Past Maren and gone, leaving flour behind her: no blow, only a bad place to stand.
func _slip(delta: float) -> void:
	velocity = moves.aim * SLIP_SPEED
	_slip_cloud -= delta
	if _slip_cloud <= 0.0:
		_slip_cloud = INF
		FlourCloud.at(self, global_position)
	if is_on_wall():
		moves.finish()


func _throw_dough() -> void:
	if target == null or not is_instance_valid(target):
		return
	var lump: LobbedDough = LobbedDough.new()
	lump.thrower = self
	lump.damage = data.attack_damage
	lump.radius = 17.0
	lump.flight = 0.75
	get_parent().add_child(lump)
	lump.launch(global_position + Vector2(0, -24), target.global_position)


# --- the dance, the end ----------------------------------------------------------------------------------------

func join(_with: BakerCouple) -> void:
	_cancel_attack()
	_dancing = true
	_hurtbox.start_invulnerability(0.6)


func leave_dance() -> void:
	if _dancing:
		_dancing = false
		_change_state(State.CHASE)


func kneel_beside(him: BakerCouple) -> void:
	_dancing = false
	_beside = true
	_cancel_attack()
	kneeling = true
	velocity = Vector2.ZERO
	_change_state(State.STUNNED)
	_hold_left = INF
	_hurtbox.start_invulnerability(INF)
	var side: float = 1.0 if global_position.x >= him.global_position.x else -1.0
	create_tween().tween_property(self, "global_position", FreeSpot.near(self, him.global_position, him.global_position + Vector2(20.0 * side, 1.0)), 0.7).set_trans(Tween.TRANS_SINE)


func take_his_hand(him: BakerCouple) -> void:
	if is_dead():
		return
	_relit = true
	state = State.DEAD
	_body_shape.set_deferred(&"disabled", true)
	remove_from_group(&"enemies")
	FreedSoul.spawn(get_parent(), self)
	EventBus.sfx_requested.emit(&"hearth_kindle")
	HeldHands.between(self, him)
	var tween: Tween = create_tween()
	tween.tween_property(_sprite, "modulate", Color(1.3, 1.05, 0.75, 0.0), FAREWELL_FADE)
	tween.tween_callback(queue_free)


func _physics_process(delta: float) -> void:
	if _beside:
		_update_tint()
		return
	if _dancing and husband != null and is_instance_valid(husband):
		var angle: float = husband.whirl_angle() if husband.state == State.ATTACK else 0.0
		var place: Vector2 = husband.global_position + Vector2.from_angle(angle) * JOIN_DISTANCE
		move_and_collide(global_position.move_toward(place, 420.0 * delta) - global_position)  # never into a wall
		_facing = global_position.direction_to(husband.global_position)
		_update_tint()
		return
	_blow_wait = maxf(_blow_wait - delta, 0.0)
	if state == State.ATTACK and moves.current != null and moves.current.id in [&"pin_back", &"dough"]:
		_blow_wait = BETWEEN_BLOWS
	super._physics_process(delta)
