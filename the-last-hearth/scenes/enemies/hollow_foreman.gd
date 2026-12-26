class_name HollowForeman
extends BossEnemy
## Boss of the Abandoned Mine, room 3-12 (D1, COMBAT_V2.md §5.3): the one who gives the orders.
## The shift bell changes the rules of the room (the ShiftBoard on the wall shows which one runs):
##   Morning  shadows of the day shift dig across the room in one line (DigRow);
##   Noon     Coal Carriers feed his furnace: full, he loads it and burns hotter, unless Maren puts
##            it out while he stands there;
##   Evening  the lamps go down and miners surround her;
##   Midnight the roof falls, on him too.
## Phases keep their names: Furnace (noon, morning), Night Shift (evening, morning), Cave-in
## (midnight, evening). Orders: "Dig!" drives the workers on, "Shield!" stands them before him.
## D2: phases 2 and 3 open with a ring of workers standing all round him (order_ring): break or free
## them, or wait RING_TIME.
## His own moves: bell staff, shovel (single or a chain of three), coal fan, furnace breath (violet),
## shoulder charge, three lumps of coal (a parry returns them), a cart down the rails (violet), and
## he rings without meaning it. Walls do not stun him. Relighting one of his workers does: he stops,
## cracks, and forgets the order he gave last until the next bell.

signal shift_changed(shift: int)
signal wavered(worth: float)

enum Shift { MORNING, NOON, EVENING, MIDNIGHT }

const CARRIER_SCENE: PackedScene = preload("res://scenes/enemies/hollow_miner.tscn")
const ROCK_SCENE: PackedScene = preload("res://scenes/enemies/thrown_rock.tscn")
const ROCK_DATA: EnemyData = preload("res://data/enemies/hollow_thrower.tres")
const RED_HOT_TINT: Color = Color(1.5, 0.7, 0.45)
## Over the v2 art: hot, but the coat and the moustache keep their colours.
const RED_HOT_TINT_ART: Color = Color(1.35, 0.95, 0.78)
const SMASH_PROMPT_COLOR: Color = Color(1.0, 0.6, 0.15)
const ORDER_COLOR: Color = Color(1.0, 0.85, 0.5)
## Story flag: Maren already thought aloud about the furnace (once per save).
const HINT_FLAG: StringName = &"hint_foreman_furnace"
const ARRIVE: float = 8.0
const PHASE_SHIFTS: Array = [
	[Shift.NOON, Shift.MORNING], [Shift.EVENING, Shift.MORNING], [Shift.MIDNIGHT, Shift.EVENING],
]
const SHIFT_KEYS: Array[StringName] = [&"SHIFT_MORNING", &"SHIFT_NOON", &"SHIFT_EVENING", &"SHIFT_MIDNIGHT"]
const PHASE_TEMPO: Array[float] = [1.05, 0.97, 0.9]
const ROW_EVERY: float = 17.0
const ROCK_EVERY: float = 2.4
const ROCK_CRACK: float = 50.0
const ROCK_STUN: float = 2.0
const CART_DAMAGE: int = 8
const CART_CRACK: float = 55.0
const CART_STUN: float = 1.6
const WAVER_CRACK: float = 60.0
const WAVER_TIME: float = 1.8
const GUARD_TIME: float = 5.0
const RING_TIME: float = 14.0
const RING_COUNT: int = 3
## Health Maren gets back when she opens the ring with the lantern.
const RING_WARMTH: int = 3
## Health left at which phases 2 and 3 close the ring a second time.
const RING_AGAIN: Array[float] = [0.5, 0.16]
const RING_RADIUS: float = 30.0
const GUARD_REACH: float = 46.0
const GUARD_ANGLE: float = 65.0
const BREATH_REACH: float = 92.0
const LUMP_EVERY: float = 0.26
const LUMP_COLOR: Color = Color(1.9, 0.85, 0.35)
const HUD_EVERY: float = 0.1

var furnace: ForemanFurnace = null
var board: ShiftBoard = null
var hatches: Array[Vector2] = []
var rails: Array[float] = []
var shift: int = -1
## The order he cannot remember until the next bell (&"" = none).
var forgotten: StringName = &""

var _fd: ForemanData = null
var _room_ready: bool = false
var _carriers: Array = []
var _shift: Array = []
var _hazards: Array = []
var _carrier_timer: float = 0.0
var _carriers_sent: int = 0
var _smash_prompt: WorldText = null
var _hint_checked: bool = false
var _returning: bool = false
var _load_open: bool = false
var _bell_due: bool = true
var _shift_left: float = 0.0
var _shift_total: float = 1.0
var _shifts_rung: int = 0
var _event_timer: float = 0.0
var _row_left: bool = true
var _last_order: StringName = &""
var _guard_left: float = 0.0
var _ring_due: bool = false
var _ring: Array = []
## Rings already called in this phase: one as it opens, one when half of it is gone.
var _rings_rung: int = 0
var _lumps: int = 0
var _burnt: bool = false
var _hud_left: float = 0.0
var _drawn_guard: bool = false


func _ready() -> void:
	super._ready()
	_fd = data as ForemanData
	if _fd == null:
		push_error("HollowForeman needs ForemanData.")
		return
	moves.stand_at = 0.0
	moves.breath = 1.4


func _make_moves() -> Array[EnemyMove]:
	return [
		EnemyMove.make(&"staff", 0.75, 0.16, 0.85).near(0.0, 54.0).circle(32.0, 22.0).hurts(1, 260.0).weighs(2.4, 0.0, 2) \
				.sounds(&"boss_slam_windup").strikes(_staff),
		EnemyMove.make(&"late_staff", 1.25, 0.16, 0.8).near(0.0, 54.0).circle(34.0, 22.0).hurts(1, 280.0).weighs(0.4, 3.0, 1).aims(0.85) \
				.answering(&"parry").sounds(&"boss_slam_windup").strikes(_staff),
		EnemyMove.make(&"shovel", 0.65, 0.16, 0.75).near(0.0, 58.0).arc(58.0, 70.0).hurts(1, 230.0).weighs(2.2, 0.0, 2) \
				.sounds(&"boss_sweep_windup").strikes(_shovel),
		EnemyMove.make(&"night_shift", 0.65, 0.14, 0.2).near(0.0, 58.0).arc(58.0, 70.0).hurts(1, 90.0).weighs(1.8, 6.0, 1) \
				.when(func(_read: MarenRead) -> float: return 1.0 if phase >= 2 else 0.0) \
				.sounds(&"boss_sweep_windup").strikes(_shovel).then(&"back_sweep"),
		EnemyMove.make(&"back_sweep", 0.45, 0.14, 0.2).near(INF, INF).arc(58.0, 70.0).hurts(1, 90.0).strikes(_shovel).then(&"last_staff"),
		EnemyMove.make(&"last_staff", 0.7, 0.16, 1.2).near(INF, INF).circle(36.0, 22.0).hurts(2, 300.0).sounds(&"boss_slam_windup").strikes(_staff),
		EnemyMove.make(&"coal_fan", 0.75, 0.1, 0.8).near(50.0, 170.0).arc(110.0, 38.0).weighs(1.6, 4.5, 1) \
				.when(func(read: MarenRead) -> float: return 1.8 if read.just_dodged else 1.0).sounds(&"furnace_load").strikes(_coal_fan),
		EnemyMove.make(&"breath", 0.95, 0.75, 0.95).near(0.0, 88.0).arc(BREATH_REACH, 28.0).hurts(1, 160.0).weighs(0.8, 9.0, 1).unblockable().aims(0.8) \
				.when(func(read: MarenRead) -> float: return 5.0 if read.guarding > 0.5 else 1.0) \
				.sounds(&"furnace_alarm").strikes(func() -> void: _burnt = false).runs(_breathe),
		EnemyMove.make(&"charge", 0.75, 0.75, 0.85).near(80.0, 280.0).lane(170.0, 13.0).hurts(1, 280.0).weighs(1.8, 3.0, 1).aims(0.75) \
				.when(func(read: MarenRead) -> float: return 2.0 if read.eating else 1.0).sounds(&"boss_charge_windup").runs(_charge),
		EnemyMove.make(&"three_lumps", 0.7, LUMP_EVERY * 3.0, 0.8).near(60.0, 260.0).weighs(1.7, 5.0, 1) \
				.when(func(_read: MarenRead) -> float: return 1.0 if phase >= 2 else 0.0) \
				.sounds(&"thrower_aim").strikes(func() -> void: _lumps = 0).runs(_throw_lumps),
		EnemyMove.make(&"cart", 0.6, 0.15, 0.7).near(0.0, 500.0).weighs(1.5, 9.0, 1).blind() \
				.when(func(_read: MarenRead) -> float: return 1.0 if phase >= 2 and not rails.is_empty() else 0.0) \
				.sounds(&"boss_anvil").strikes(_send_cart),
		EnemyMove.make(&"order_dig", 0.65, 0.15, 0.6).near(0.0, 500.0).weighs(1.6, 9.0, 1).blind() \
				.when(func(_read: MarenRead) -> float: return 0.0 if forgotten == &"order_dig" else (2.0 if not get_shift_miners().is_empty() else 0.7)) \
				.begins(func() -> void: _shout(&"FOREMAN_ORDER_DIG")).strikes(_order_dig),
		EnemyMove.make(&"order_shield", 0.5, 0.15, 0.4).near(0.0, 500.0).weighs(1.8, 11.0, 1).blind() \
				.when(func(read: MarenRead) -> float: return 0.0 if forgotten == &"order_shield" or _workers().is_empty() else (2.0 if read.distance < 80.0 else 1.0)) \
				.begins(func() -> void: _shout(&"FOREMAN_ORDER_SHIELD")).strikes(_order_shield),
		EnemyMove.make(&"order_ring", 0.9, 0.2, 0.4).near(INF, INF).begins(func() -> void: _shout(&"FOREMAN_ORDER_SHIELD")).sounds(&"boss_summon").strikes(_order_ring),
		EnemyMove.make(&"bell", 0.9, 0.2, 0.5).near(INF, INF).begins(func() -> void: _shout(&"FOREMAN_BELL")).sounds(&"boss_anvil").strikes(_ring_bell),
		EnemyMove.make(&"fake_bell", 0.7, 0.0, 0.2).near(0.0, 240.0).weighs(0.6, 10.0, 1).fake() \
				.when(func(_read: MarenRead) -> float: return 1.0 if phase >= 2 else 0.0).then(&"charge"),
		EnemyMove.make(&"fake_charge", 0.75, 0.0, 0.2).near(70.0, 220.0).lane(170.0, 13.0).weighs(0.7, 8.0, 1).fake() \
				.when(func(_read: MarenRead) -> float: return 1.0 if phase >= 2 else 0.4).then(&"coal_fan"),
		EnemyMove.make(&"load", 0.25, 2.6, 0.5).near(INF, INF).runs(func(_delta: float) -> void: pass).strikes(_open_furnace).finishes(_furnace_done),
	]


func get_move() -> StringName:
	return moves.current.id if moves.current != null else &""


## Live Coal Carriers, shift miners and floor hazards (freed ones dropped first, BUG-002).
func get_carriers() -> Array[Node2D]:
	_carriers = _alive(_carriers)
	return _typed(_carriers)


func get_shift_miners() -> Array[Node2D]:
	_shift = _alive(_shift)
	return _typed(_shift)


func get_hazards() -> Array[Node2D]:
	_hazards = _alive(_hazards)
	return _typed(_hazards)


## Workers of his on the floor: called miners and carriers.
func _workers() -> Array[Node2D]:
	var all: Array[Node2D] = get_shift_miners()
	all.append_array(get_carriers())
	return all


func is_returning_to_furnace() -> bool:
	return _returning


func is_feinting() -> bool:
	return _feint


func is_charging() -> bool:
	return state == State.ATTACK and get_move() == &"charge"


func art_phase() -> int:
	return phase


## Animation for what the states cannot tell apart (SpriteAnimator).
func art_action() -> StringName:
	if state != State.ATTACK:
		return &""
	match get_move():
		&"charge":
			return &"charge"
		&"shovel", &"night_shift", &"back_sweep", &"coal_fan":
			return &"sweep"
	return &""


# --- fight ---------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _fd == null:
		return
	if not _room_ready and arena.size != Vector2.ZERO and is_inside_tree():
		_setup_room()
	_guard_left = maxf(_guard_left - delta, 0.0)
	super._physics_process(delta)
	if is_engaged() and not is_transitioning() and not is_dead() and not kneeling:
		_set_tempo()
		_tick_shift(delta)
	if _guard_left > 0.0 or _drawn_guard:
		queue_redraw()


func _set_tempo() -> void:
	moves.tempo = PHASE_TEMPO[clampi(phase - 1, 0, 2)] * (0.85 if effects.has(&"red_hot") else 1.0)


func _tick_shift(delta: float) -> void:
	if shift >= 0:
		_shift_left -= delta
		if _shift_left <= 0.0:
			_bell_due = true
		_event_timer -= delta
	match shift:
		Shift.MORNING:
			if _event_timer <= 0.0:
				_event_timer = ROW_EVERY
				_send_row()
		Shift.NOON:
			_hint_furnace_once()
			if furnace != null and furnace.smashable and not _load_open:
				if furnace.fuel + get_carriers().size() < furnace.fuel_max:
					_carrier_timer += delta
					if _carrier_timer >= _fd.carrier_interval:
						_carrier_timer = 0.0
						_send_carrier()
				_returning = furnace.is_full()
		Shift.MIDNIGHT:
			if _event_timer <= 0.0:
				_event_timer = ROCK_EVERY
				_drop_rock()
	_hud_left -= delta
	if _hud_left <= 0.0 and shift >= 0:
		_hud_left = HUD_EVERY
		EventBus.boss_loop_changed.emit(SHIFT_KEYS[shift], clampf(1.0 - _shift_left / _shift_total, 0.0, 1.0), _load_open)


func _process_chase(delta: float) -> void:
	if not can_see_target(data.detection_radius):
		_walk_to(last_seen_position, _speed())
		return
	if _returning and furnace != null:
		if _walk_to(furnace.front(), _speed() * _fd.return_speed_factor) or global_position.distance_to(furnace.front()) <= ARRIVE:
			velocity = Vector2.ZERO
			moves.start(moves.get_move(&"load"))
		return
	if phase >= 2 and _rings_rung == 1 and _guard_left <= 0.0 and float(get_health().current_health) / get_health().max_health <= RING_AGAIN[phase - 2]:
		_ring_due = true
	if _ring_due:
		_ring_due = false
		_rings_rung += 1
		moves.start(moves.get_move(&"order_ring"))
		return
	if _bell_due:
		moves.start(moves.get_move(&"bell"))
		return
	moves.chase(delta)


func _process_attack(delta: float) -> void:
	if state == State.STUNNED:
		super._process_attack(delta)
		return
	moves.tick(delta, _state_time)


func _after_move(_delta: float) -> void:
	pass


func walk_to(point: Vector2, speed: float) -> bool:
	return _walk_to(point, speed * _speed_factor())


func _windup_time() -> float:
	return moves.windup_time() if moves != null else 0.7


func _cancel_attack() -> void:
	super._cancel_attack()
	if moves != null:
		moves.cancel()


func _speed_factor() -> float:
	return super._speed_factor() * (_fd.red_hot_speed_factor if effects.has(&"red_hot") else 1.0)


func _damage_factor() -> float:
	return _fd.vulnerable_factor if effects.has(&"vulnerable") else 1.0


func _update_tint() -> void:
	super._update_tint()
	if effects.has(&"red_hot") and (_sprite.modulate == PHASE2_COLOR or _sprite.modulate == Color.WHITE):
		_sprite.modulate = RED_HOT_TINT_ART if ArtStyle.use_new and ArtStyle.version >= 2 else RED_HOT_TINT


func _shout(key: StringName) -> void:
	WorldText.over(self, tr(key), ORDER_COLOR, 1.1)


# --- his own moves -------------------------------------------------------------------------------

func _staff() -> void:
	var at: Vector2 = global_position + moves.aim * moves.current.ahead
	var wide: float = moves.current.size
	moves.land_shape()
	EventBus.sfx_requested.emit(_boss.slam_sfx)
	EventBus.screen_shake_requested.emit(SHAKE_SLAM)
	Vfx.heavy_hit_sound()
	GroundMark.spawn(get_parent(), at, GroundMark.Kind.CRACK, wide * 0.8, MARK_TIME)
	if Vfx.enabled():
		SkillFx.shockwave(get_parent(), at, wide)
		SkillFx.rocks(get_parent(), at, 7)
	if effects.has(&"red_hot"):
		_add_burn_zone(at)


func _shovel() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"boss_sweep")
	if Vfx.enabled():
		for i: int in 5:
			SkillFx.sparks(get_parent(), global_position + Vector2(0, -8) + moves.aim.rotated(deg_to_rad(-56.0 + i * 28.0)) * 46.0, moves.aim, 3, 60.0)


func _coal_fan() -> void:
	EventBus.sfx_requested.emit(&"rock_throw")
	for i: int in 5:
		var coal: SpitCoal = SpitCoal.new()
		coal.radius = 16.0
		coal.flight = 0.42 + 0.07 * absi(i - 2)
		coal.thrower = self
		get_parent().add_child(coal)
		_hazards.append(coal)
		var way: Vector2 = moves.aim.rotated(deg_to_rad(lerpf(-32.0, 32.0, i / 4.0)))
		coal.launch(global_position + Vector2(0, -16), global_position + way * (88.0 if i % 2 == 0 else 58.0))


## The furnace on his back breathes out: the cone keeps burning for a moment, so walk out of it.
func _breathe(_delta: float) -> void:
	if not _burnt:
		_burnt = moves.hit_shape(moves.current)
	if int(_state_time * 60.0) % 4 == 0 and Vfx.enabled():
		var way: Vector2 = moves.aim.rotated(randf_range(-0.42, 0.42))
		SkillFx.flame_burst(get_parent(), global_position + way * randf_range(24.0, BREATH_REACH - 12.0), randf_range(12.0, 20.0))
	if int(_state_time * 60.0) == 1:
		EventBus.sfx_requested.emit(&"boss_red_hot")
		Vfx.flash_light(get_parent(), global_position + moves.aim * 40.0, Vfx.FIRE_ORANGE, 130.0, 1.4, 0.7)


## Head down across the room. Before a wall he digs his heels in: it costs him nothing any more.
func _charge(_delta: float) -> void:
	velocity = moves.aim * _boss.dash_speed * _speed_factor()
	moves.hit_touching(17.0)
	if state != State.ATTACK:
		return
	var from: Vector2 = global_position + Vector2(0, -6)
	if not get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + moves.aim * 26.0, WORLD_MASK, [get_rid()])).is_empty():
		velocity = Vector2.ZERO
		SkillFx.sparks(get_parent(), global_position, moves.aim, 8, 70.0)
		moves.finish()


func _throw_lumps(_delta: float) -> void:
	if _lumps >= 3 or _state_time < _lumps * LUMP_EVERY or target == null or not is_instance_valid(target):
		return
	_lumps += 1
	var from: Vector2 = global_position + Vector2(0.0, -16.0)
	var rock: ThrownRock = ROCK_SCENE.instantiate() as ThrownRock
	get_parent().add_child(rock)
	rock.modulate = LUMP_COLOR
	rock.launch(from, ThrownRock.aim_at(from, target, ROCK_DATA.projectile_speed, _fd.throw_lead), ROCK_DATA, self)
	face(from.direction_to(target.global_position))
	_hazards.append(rock)
	EventBus.sfx_requested.emit(&"rock_throw")


## The rails nearest to Maren, from the far end.
func _send_cart() -> void:
	if target == null or not is_instance_valid(target):
		return
	var lane: float = rails[0]
	for y: float in rails:
		if absf(y - target.global_position.y) < absf(lane - target.global_position.y):
			lane = y
	var cart: OreCartRun = OreCartRun.send(get_parent(), arena, lane, target.global_position.x > arena.get_center().x)
	cart.ran_over.connect(_on_cart)
	_hazards.append(cart)


func _on_cart(enemy: Enemy) -> void:
	if enemy == self:
		_hurt_by_room(CART_DAMAGE, CART_CRACK, CART_STUN, &"cart")


## His own mine turned against him: worth less every time.
func _hurt_by_room(damage: int, amount: float, seconds: float, trick: StringName) -> bool:
	if state == State.DEAD or is_transitioning():
		return false
	var worth: float = crack.habits.factor(trick)
	_health.take_damage(maxi(ceili(damage * worth), 1))
	if state == State.DEAD or is_transitioning():
		return true
	_flash_time_left = HURT_FLASH_TIME
	shake(0.3)
	if crack.add(amount, trick) or is_shattered():
		return true
	if worth < 0.3:
		crack.show_wary()
		return false
	boss_stun(seconds * worth)
	drop_armor(seconds * worth)
	return true


# --- orders --------------------------------------------------------------------------------------

## "Dig!": every worker goes at her at once, and a line of shadows crosses the room.
func _order_dig() -> void:
	_last_order = &"order_dig"
	EventBus.sfx_requested.emit(_boss.summon_sfx)
	for miner: Node2D in get_shift_miners():
		var enemy: Enemy = miner as Enemy
		if enemy.moves != null and enemy.state == State.CHASE:
			enemy.moves.queue(&"thrust")
	if get_shift_miners().is_empty() or shift == Shift.MORNING:
		_send_row()


## "Shield!": they stand between him and her. Blows from that side do not reach him; go round, or
## break the line.
func _order_shield() -> void:
	_last_order = &"order_shield"
	EventBus.sfx_requested.emit(_boss.summon_sfx)
	var toward: Vector2 = moves.aim
	var line: Array[Node2D] = _workers().slice(0, 3)
	for i: int in line.size():
		var side: float = (i - (line.size() - 1) * 0.5) * 24.0
		(line[i] as Enemy).stand_guard(self, toward * 28.0 + toward.orthogonal() * side, GUARD_TIME)
	_guard_left = GUARD_TIME


## All round him: no way in but through them.
func _order_ring() -> void:
	_last_order = &"order_shield"
	_call_shift(RING_COUNT)
	var circle: Array[Node2D] = get_shift_miners().slice(0, RING_COUNT)
	_ring.assign(circle)
	for i: int in circle.size():
		(circle[i] as Enemy).stand_guard(self, Vector2.from_angle(moves.aim.angle() + TAU * i / circle.size()) * RING_RADIUS, RING_TIME)
	_guard_left = RING_TIME


## While the ring stands nothing reaches him: call ONE of them back with the lantern, or break all three.
func is_ringed() -> bool:
	return _guard_left > 0.0 and not _ring_standing().is_empty()


func _ring_standing() -> Array[Node2D]:
	var out: Array[Node2D] = []
	for worker: Variant in _ring:
		if is_instance_valid(worker) and not (worker as Enemy).is_dead() and (worker as Enemy).is_guarding_post():
			out.append(worker as Node2D)
	return out


## Workers standing before him on the side of `from`.
func guards_toward(from: Vector2) -> Array[Node2D]:
	if _guard_left <= 0.0:
		return []
	if is_ringed():
		return _ring_standing()
	var found: Array[Node2D] = []
	for worker: Node2D in _workers():
		if (worker as Enemy).is_guarding_post() and worker.global_position.distance_to(global_position) <= GUARD_REACH \
				and absf(global_position.direction_to(worker.global_position).angle_to(global_position.direction_to(from))) <= deg_to_rad(GUARD_ANGLE):
			found.append(worker)
	return found


func _weigh_blow(damage: int, knockback: Vector2, source: Node2D, hit_effects: HitEffects) -> int:
	if source != null and is_instance_valid(source) and not guards_toward(source.global_position).is_empty():
		EventBus.sfx_requested.emit(&"hit_pickaxe_armored")
		SkillFx.sparks(get_parent(), global_position + Vector2(0, -12), -knockback, 5, 50.0)
		return -1
	return super._weigh_blow(damage, knockback, source, hit_effects)


## One of his was called by name and left. He stops, and one order is gone with it.
func _on_worker_freed() -> void:
	if state == State.DEAD or is_transitioning():
		return
	if is_ringed():
		# What one of them gives back as the ring opens: a little of her own warmth.
		var maren: Player = target as Player
		if maren != null and not maren.is_dead():
			maren.get_health().heal(RING_WARMTH)
			SkillFx.flame_burst(maren.get_parent(), maren.global_position, 14.0)
	var worth: float = crack.habits.factor(&"waver")
	wavered.emit(worth)
	if _last_order != &"":
		forgotten = _last_order
	_guard_left = 0.0
	if crack.add(WAVER_CRACK, &"waver"):
		return
	if worth < 0.3:
		return
	boss_stun(WAVER_TIME * worth)
	_say_memory(2.6)


# --- the shift bell ------------------------------------------------------------------------------

func _ring_bell() -> void:
	_bell_due = false
	forgotten = &""
	var plan: Array = PHASE_SHIFTS[clampi(phase - 1, 0, 2)]
	start_shift(int(plan[_shifts_rung % plan.size()]))
	_shifts_rung += 1


func start_shift(value: int) -> void:
	shift = value
	_shift_total = _boss.phases[phase - 1].loop_cycle
	_shift_left = _shift_total
	_event_timer = 0.8
	_carrier_timer = _fd.carrier_interval * 0.7
	if value != Shift.NOON:
		_returning = false
		for carrier: Node2D in get_carriers():
			(carrier as CoalCarrier).leave()
	EventBus.sfx_requested.emit(&"boss_summon")
	if board != null:
		board.set_shift(value)
	if value == Shift.EVENING:
		_call_shift(_fd.shift_miners - 1 if phase == 2 else _fd.shift_miners_after_win)
	shift_changed.emit(value)


func _call_shift(count: int) -> void:
	for i: int in count - get_shift_miners().size():
		var hatch: Vector2 = hatches[i % hatches.size()] if not hatches.is_empty() else global_position
		var before: int = _minions.size()
		_summon_minion(hatch)
		if _minions.size() > before:
			_shift.append(_minions[_minions.size() - 1])


func _prepare_minion(minion: Enemy) -> void:
	minion.freed.connect(_on_worker_freed)


func _send_row() -> void:
	if arena.size == Vector2.ZERO:
		return
	_row_left = not _row_left
	_hazards.append(DigRow.send(get_parent(), arena, _row_left))
	EventBus.sfx_requested.emit(&"boss_bash_windup")


## Midnight: a stone over Maren's head, or over his, or anywhere.
func _drop_rock() -> void:
	var at: Vector2 = Vector2(_rng.randf_range(arena.position.x + 16.0, arena.end.x - 16.0), _rng.randf_range(arena.position.y + 16.0, arena.end.y - 16.0))
	if target != null and is_instance_valid(target) and _rng.randf() < 0.65:
		at = target.global_position
	var rock: FallingRock = FallingRock.new()
	rock.radius = _fd.rock_radius
	rock.fuse = 1.5
	rock.damage = _fd.rock_damage
	rock.boss = self
	rock.player = target
	rock.landed.connect(_on_rock_landed)
	get_parent().add_child(rock)
	rock.global_position = at
	_hazards.append(rock)


func _on_rock_landed(hit_boss: bool) -> void:
	if hit_boss and _hurt_by_room(6, ROCK_CRACK, ROCK_STUN, &"rock"):
		_drop_chunk()


# --- the furnace ---------------------------------------------------------------------------------

func _open_furnace() -> void:
	_returning = false
	_load_open = true
	if furnace == null:
		return
	furnace.start_loading(moves.current.active)
	_smash_prompt = WorldText.over(furnace, tr(&"FOREMAN_SMASH_PROMPT"), SMASH_PROMPT_COLOR, moves.current.active, true)
	EventBus.sfx_requested.emit(&"furnace_load")
	EventBus.sfx_requested.emit(&"furnace_alarm")


## The loading ran its course: hotter for a while. Broken off (parried, shattered): nothing.
func _furnace_done() -> void:
	if _load_open:
		_close_furnace(state == State.ATTACK and _state_time >= moves.current.active - 0.05, false)


func _close_furnace(loaded: bool, put_out: bool) -> void:
	_load_open = false
	if furnace != null:
		furnace.stop_loading(put_out)
		furnace.clear_fuel()
	if _smash_prompt != null and is_instance_valid(_smash_prompt):
		_smash_prompt.queue_free()
	_smash_prompt = null
	if loaded:
		EventBus.sfx_requested.emit(&"boss_red_hot")
		effects.add(&"red_hot", _fd.red_hot_time)


func is_loading() -> bool:
	return _load_open


func _on_furnace_smashed() -> void:
	if not _load_open:
		return
	_close_furnace(false, true)
	EventBus.sfx_requested.emit(&"furnace_smash")
	var worth: float = crack.habits.factor(&"furnace")
	effects.add(&"vulnerable", _fd.vulnerable_time * maxf(worth, 0.2))
	if crack.add(40.0, &"furnace"):
		return
	boss_stun(_fd.smash_stun * maxf(worth, 0.3))
	drop_armor(_fd.smash_stun)


# --- phases --------------------------------------------------------------------------------------

## The old loop clock is the shift clock now.
func _make_loop(_phase_data: BossPhase) -> void:
	pass


func _enter_phase(number: int) -> void:
	WarmSpot.renew_all(get_tree())
	_returning = false
	_bell_due = true
	_shifts_rung = 0
	_ring_due = number >= 2
	_rings_rung = 0
	_guard_left = 0.0
	for carrier: Node2D in get_carriers():
		carrier.queue_free()
	_carriers.clear()
	if _load_open:
		_close_furnace(false, false)
	if furnace == null:
		return
	if number == 2:
		furnace.push_to_wall(Vector2(furnace.global_position.x, arena.end.y + 4.0))
	elif number >= 3:
		furnace.break_apart()
		EventBus.sfx_requested.emit(&"rock_fall")


# --- room and spawned things ---------------------------------------------------------------------

func _setup_room() -> void:
	_room_ready = true
	var center: Vector2 = arena.get_center()
	furnace = ForemanFurnace.new()
	furnace.name = "Furnace"
	furnace.hits_needed = _fd.furnace_hits_needed
	furnace.fuel_max = _fd.fuel_needed
	get_parent().add_child(furnace)
	furnace.global_position = Vector2(center.x, arena.end.y - 8.0)
	furnace.smashed.connect(_on_furnace_smashed)
	hatches = [Vector2(arena.position.x + 10.0, center.y), Vector2(arena.end.x - 10.0, center.y)]
	rails = [arena.position.y + arena.size.y * 0.3, arena.position.y + arena.size.y * 0.7]
	board = ShiftBoard.new()
	board.name = "ShiftBoard"
	board.arena = arena
	board.rails = rails
	get_parent().add_child(board)
	board.global_position = Vector2(center.x, arena.position.y + 2.0)


func _send_carrier() -> void:
	if furnace == null or hatches.is_empty():
		return
	var carrier: Enemy = CARRIER_SCENE.instantiate() as Enemy
	var carrier_data: EnemyData = carrier.data.duplicate()
	carrier_data.loot = []
	carrier_data.max_health = _fd.carrier_health
	carrier_data.move_speed = _fd.carrier_speed
	carrier_data.warmth_on_kill = 4
	carrier.set_script(CoalCarrier)
	carrier.data = carrier_data
	(carrier as CoalCarrier).furnace = furnace
	var at: Vector2 = hatches[_carriers_sent % hatches.size()]
	_carriers_sent += 1
	_add_to_level(carrier, at)
	carrier.set_target(furnace)
	carrier.rise(SummonSpot.RISE_TIME)
	carrier.freed.connect(_on_worker_freed)
	(carrier as CoalCarrier).delivered.connect(_on_carrier_delivered)
	_carriers.append(carrier)
	EventBus.sfx_requested.emit(&"boss_summon")


## The first phase 1 of a save: Maren notices where the boss draws its strength.
func _hint_furnace_once() -> void:
	if _hint_checked:
		return
	_hint_checked = true
	MarenHint.once(target, HINT_FLAG, &"MAREN_HINT_FURNACE")


func _on_carrier_delivered() -> void:
	if furnace != null and shift == Shift.NOON and not _load_open:
		_returning = furnace.add_fuel() or _returning


func _drop_chunk() -> void:
	var chunk: WarmthChunk = WarmthChunk.new()
	chunk.warmth = _fd.chunk_warmth
	chunk.player = target
	get_parent().add_child(chunk)
	chunk.global_position = global_position + Vector2(0.0, 10.0)
	_hazards.append(chunk)


func _add_burn_zone(at: Vector2) -> void:
	var zone: BurnZone = BurnZone.new()
	zone.radius = _fd.burn_radius
	zone.life = _fd.burn_time
	zone.damage = _fd.burn_damage
	zone.player = target
	get_parent().add_child(zone)
	zone.global_position = at
	_hazards.append(zone)


func _add_to_level(enemy: Enemy, at: Vector2) -> void:
	var level: Level = SceneRouter.get_current_level()
	if level != null and level.is_ancestor_of(self):
		level.add_enemy(enemy, at)
	else:
		get_parent().add_child(enemy)
		enemy.global_position = at


static func _alive(list: Array) -> Array:
	var alive: Array = []
	for node: Variant in list:
		if is_instance_valid(node) and not (node as Node).is_queued_for_deletion() \
				and not (node is Enemy and (node as Enemy).is_dead()):
			alive.append(node)
	return alive


static func _typed(list: Array) -> Array[Node2D]:
	var out: Array[Node2D] = []
	for node: Variant in list:
		out.append(node as Node2D)
	return out


## Chains of light from him to those who stand before him.
func _draw() -> void:
	_drawn_guard = _guard_left > 0.0
	if not _drawn_guard:
		return
	for worker: Node2D in _workers():
		if (worker as Enemy).is_guarding_post():
			var to: Vector2 = to_local(worker.global_position) + Vector2(0, -12)
			draw_dashed_line(Vector2(0, -20), to, Color(Vfx.HOLLOW_GLOW, 0.8), 1.0, 3.0)
			draw_arc(to, 13.0, 0.0, TAU, 20, Color(Vfx.HOLLOW_GLOW, 0.7), 1.0)


func _quiet_field() -> void:
	_guard_left = 0.0
	_returning = false
	if _load_open:
		_close_furnace(false, false)
	if board != null and is_instance_valid(board):
		board.set_shift(-1)
	for carrier: Node2D in get_carriers():
		(carrier as Enemy).crumble()
	for hazard: Node2D in get_hazards():
		hazard.queue_free()
	super._quiet_field()


func _on_died() -> void:
	super._on_died()
	if _fd != null and _fd.death_line_key != &"":
		EventBus.toast_requested.emit(tr(_fd.death_line_key))


func _record_kill() -> bool:
	var first: bool = super._record_kill()
	if first and _fd != null:
		WorldProp.give_grants(_fd.first_kill_grants)
	return first
