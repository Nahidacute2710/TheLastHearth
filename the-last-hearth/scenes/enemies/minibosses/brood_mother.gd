class_name BroodMother
extends CoalBeetle
## Mini-boss of Mine floor 3 (D1, COMBAT_V2.md §5.3): the Coal Brood Mother guards her nest.
## Moves: burrows and comes up under Maren · climbs and drops from the ceiling · spits a fan of
## burning coal · charges, and brakes before the wall · sweeps her legs all round · chews coal to
## mend herself (interrupt her) · lays eggs · stamps without meaning it.
## Phase 2 (D2): the nest wakes: eggs at once, and what she spits leaves the floor burning longer.
## Phase 3: she comes up three times in a row, charges three times in a row.
## LEGS: blows from the side land on her legs. LEGS_TO_FLIP broken legs and she tips over: belly up
## for FLIP_TIME, half again the damage, deep crack. She grows them back tougher. Walls no longer flip her.

signal flipped
signal flip_ended(hit: bool)
signal leg_broken(left: int)

const HINT_FLAG: StringName = &"hint_brood_nest"
const BEETLE_SCENE: PackedScene = preload("res://scenes/enemies/coal_beetle.tscn")
const FLIP_TINT: Color = Color(1.0, 0.8, 0.5)
const EGG_SPREAD: float = 22.0
## Free floor an egg needs, so what hatches does not stand in a pillar (TECH-013).
const EGG_ROOM: float = 10.0
const MAX_EGGS: int = 5
const LEG_COUNT: int = 4
const LEG_HEALTH: int = 7
const LEGS_TO_FLIP: int = 2
const LEG_GROWTH: float = 1.35
const LEG_CRACK: float = 18.0
const FLIP_TIME: float = 3.4
const FLIP_CRACK: float = 60.0
const FLIP_DAMAGE: float = 1.5
const SIDE_FROM: float = 45.0
const DIVE_TIME: float = 0.45
const UNDER_TIME: float = 1.15
const SURFACE_TIME: float = 0.6
const FALL_TIME: float = 0.55
const CHARGES: int = 3
## Seconds between two of her steps on the ceiling.
const STEP_EVERY: float = 0.24
const HOT_PUDDLE: float = 5.0
const UNDER_SPEED: float = 105.0
const ERUPT_RADIUS: float = 32.0
const CLIMB_TIME: float = 1.25
const DROP_RADIUS: float = 34.0
const FAN_COALS: int = 5
const CHEW_HITS: int = 3
const FAST: float = 0.85

var flipped_over: bool = false
var rage: MiniBossRage = null
var legs: Array[int] = []
var leg_health: int = LEG_HEALTH

var _md: MiniBossData = null
var _eggs: Array = []
var _under: bool = false
var _up: bool = false
var _spot: Vector2 = Vector2.ZERO
var _chew_hits: int = 0
var _hinted: bool = false
var _furrow: Furrow = null
var _zone: LandingZone = null
var _charges: int = 0
var _step_left: float = 0.0
var _shadow_time: float = 0.0


func _ready() -> void:
	_md = data as MiniBossData
	super._ready()
	if _md == null:
		push_error("BroodMother needs MiniBossData.")
		return
	learned_to_brake = true
	glint.position = Vector2(0.0, -17.0)
	moves.breath = 0.85
	_grow_legs()
	rage = MiniBossRage.new(self, _md.phase2_ratio, _md.phase3_ratio)
	rage.started.connect(_on_phase)


func _on_phase() -> void:
	WarmSpot.renew_all(get_tree())
	moves.tempo = FAST
	moves.queue(&"lay" if rage.phase == 2 else &"burrow_one")


func _has_moves() -> bool:
	return true


func _make_moves() -> Array[EnemyMove]:
	return [
		EnemyMove.make(&"burrow", 0.55, DIVE_TIME + UNDER_TIME + SURFACE_TIME, 0.9).near(50.0, 240.0).hurts(1, 240.0).weighs(1.8, 6.0, 1).blind() \
				.when(func(read: MarenRead) -> float: return 2.0 if read.eating or read.distance > 110.0 else 1.0) \
				.strikes(_dig).runs(_under_ground).finishes(_surface),
		EnemyMove.make(&"burrow_one", 0.55, DIVE_TIME + UNDER_TIME + SURFACE_TIME, 0.1).near(40.0, 240.0).hurts(1, 240.0).weighs(1.6, 12.0, 1).blind() \
				.when(func(_read: MarenRead) -> float: return 1.0 if rage != null and rage.phase >= 3 else 0.0) \
				.strikes(_dig).runs(_under_ground).finishes(_surface).then(&"burrow_two"),
		EnemyMove.make(&"burrow_two", 0.25, DIVE_TIME + UNDER_TIME + SURFACE_TIME, 0.1).near(INF, INF).hurts(1, 240.0).blind() \
				.strikes(_dig).runs(_under_ground).finishes(_surface).then(&"burrow_last"),
		EnemyMove.make(&"burrow_last", 0.25, DIVE_TIME + UNDER_TIME + SURFACE_TIME, 1.9).near(INF, INF).hurts(1, 240.0).blind() \
				.strikes(_dig).runs(_under_ground).finishes(_surface),
		EnemyMove.make(&"drop", 0.5, CLIMB_TIME + FALL_TIME, 1.1).near(0.0, 240.0).hurts(1, 260.0).weighs(1.4, 8.0, 1).blind() \
				.when(func(read: MarenRead) -> float: return 2.0 if read.guarding > 0.8 else 1.0) \
				.strikes(_climb).runs(_on_ceiling).finishes(_land),
		EnemyMove.make(&"spit_fan", 0.75, 0.1, 0.9).near(35.0, 130.0).arc(112.0, 38.0).hurts(1, 60.0).weighs(1.8, 4.0, 1) \
				.when(func(read: MarenRead) -> float: return 1.8 if read.just_dodged else 1.0).strikes(_spit_fan),
		EnemyMove.make(&"charge", data.windup_time, data.dash_time, 0.8).near(45.0, 170.0).lane(CHARGE_LINE_RANGE, 15.0).hurts(1, data.attack_knockback) \
				.weighs(2.2, 1.5, 2).aims(0.7).winds(_show_path).runs(_charge).finishes(_charge_again),
		EnemyMove.make(&"sweep", 0.75, 0.16, 0.9).near(0.0, 42.0).circle(43.0).hurts(1, 260.0).weighs(2.6, 2.2, 1) \
				.answering(&"backstab").strikes(_stamp),
		EnemyMove.make(&"chew", 0.4, 2.1, 0.4).near(40.0, 260.0).weighs(1.2, 11.0, 1).blind() \
				.when(func(_read: MarenRead) -> float: return 2.5 if broken_legs() > 0 or _health.current_health < _health.max_health * 0.8 else 0.0) \
				.strikes(func() -> void: _chew_hits = 0).runs(_chew).finishes(_swallow),
		EnemyMove.make(&"lay", 0.5, 0.2, 0.6).near(0.0, 260.0).weighs(1.6, 9.0, 1).blind() \
				.when(func(_read: MarenRead) -> float: return 1.0 if get_eggs().size() <= 1 else 0.0).strikes(_lay_eggs),
		EnemyMove.make(&"fake_stamp", 0.45, 0.0, 0.25).near(0.0, 46.0).circle(43.0).weighs(0.7, 6.0, 1).fake() \
				.when(func(read: MarenRead) -> float: return 2.0 if read.guarding > 0.2 else 1.0),
	]


## The nest shows it, she says it: this one grew fat on coal that still remembered (MEM_MINE_2).
func _process_chase(delta: float) -> void:
	if not _hinted and target is Player:
		_hinted = true
		MarenHint.once(target, HINT_FLAG, &"MAREN_HINT_NEST")
	super._process_chase(delta)


func get_move() -> StringName:
	return moves.current.id if moves.current != null else &""


## Animation for what the states cannot tell apart (SpriteAnimator).
func art_action() -> StringName:
	if flipped_over:
		return &"flipped"
	if state != State.WINDUP and state != State.ATTACK:
		return &""
	match get_move():
		&"lay":
			return &"lay"
		&"chew":
			return &"chew"
		&"burrow", &"burrow_one", &"burrow_two", &"burrow_last":
			return &"dig"
	return &""


func is_feinting() -> bool:
	return _feint


func is_hidden() -> bool:
	return _under or _up


# --- legs ---------------------------------------------------------------------------------------

func _grow_legs() -> void:
	legs.clear()
	for i: int in LEG_COUNT:
		legs.append(leg_health)


func broken_legs() -> int:
	return legs.count(0)


## A blow from the side lands on a leg on that side.
func _on_hurt(damage: int, knockback: Vector2, source: Node2D) -> void:
	super._on_hurt(damage, knockback, source)
	if state == State.DEAD or flipped_over or is_shattered():
		return
	if moves.current != null and moves.current.id == &"chew" and state == State.ATTACK:
		_chew_hits += 1
		if _chew_hits >= CHEW_HITS:
			add_crack(25.0, &"chew")
			interrupt_attack(1.0)
			return
	if source == null or not is_instance_valid(source):
		return
	var from: Vector2 = source.global_position - global_position
	var angle: float = rad_to_deg(_facing.angle_to(from))
	if absf(angle) < SIDE_FROM:
		return
	var first: int = 0 if angle < 0.0 else 2
	for i: int in [first, first + 1]:
		if legs[i] > 0:
			legs[i] = maxi(legs[i] - damage, 0)
			if legs[i] == 0:
				_break_leg()
			queue_redraw()
			return


func _break_leg() -> void:
	EventBus.sfx_requested.emit(&"armor_break")
	_spawn_armor_shards()
	shake(0.25)
	leg_broken.emit(LEG_COUNT - broken_legs())
	if broken_legs() >= LEGS_TO_FLIP:
		_flip()
	elif crack != null:
		crack.add(LEG_CRACK)


func _flip() -> void:
	flipped_over = true
	_sprite.flip_v = true
	stun(FLIP_TIME, true)
	EventBus.sfx_requested.emit(&"beetle_flip")
	flipped.emit()
	add_crack(FLIP_CRACK, &"flip")


func _end_flip() -> void:
	if not flipped_over:
		return
	flipped_over = false
	_sprite.flip_v = false
	leg_health = ceili(leg_health * LEG_GROWTH)
	_grow_legs()
	flip_ended.emit(true)


func _damage_factor() -> float:
	return FLIP_DAMAGE if flipped_over else 1.0


func _change_state(new_state: State) -> void:
	super._change_state(new_state)
	if flipped_over and new_state != State.STUNNED:
		_end_flip()


# --- moves --------------------------------------------------------------------------------------

func _hide_body(hidden: bool) -> void:
	_sprite.visible = not hidden
	_hurtbox.set_deferred(&"monitorable", not hidden)
	if crack != null:
		crack.visible = not hidden


func _dig() -> void:
	EventBus.sfx_requested.emit(&"beetle_windup")
	SkillFx.rocks(get_parent(), global_position, 10)
	SkillFx.smoke(get_parent(), global_position, 26.0)


## Under the floor she follows Maren (a furrow shows where), stops, and comes up.
func _under_ground(delta: float) -> void:
	if _state_time < DIVE_TIME:
		_sprite.scale = _sprite_base_scale * Vector2(1.0, maxf(1.0 - _state_time / DIVE_TIME, 0.05))
		if int(_state_time * 60.0) % 5 == 0:
			SkillFx.rocks(get_parent(), global_position + Vector2(randf_range(-16, 16), 0), 2)
		return
	if not _under:
		_under = true
		_sprite.scale = _sprite_base_scale
		_hide_body(true)
		_furrow = Furrow.new()
		get_parent().add_child(_furrow)
		_zone = LandingZone.make(self, ERUPT_RADIUS)
	if _state_time < DIVE_TIME + UNDER_TIME:
		if target != null and is_instance_valid(target):
			var to: Vector2 = target.global_position - global_position
			velocity = to.normalized() * minf(UNDER_SPEED, to.length() / maxf(delta, 0.001))
		_furrow.follow(global_position)
		_step_left -= delta
		if _step_left <= 0.0:
			_step_left = STEP_EVERY
			EventBus.sfx_requested.emit(&"rock_fall")
			SkillFx.rocks(get_parent(), global_position, 2)
	_zone.track(global_position, (_state_time - DIVE_TIME - UNDER_TIME) / SURFACE_TIME, _state_time >= DIVE_TIME + UNDER_TIME)
	queue_redraw()


func _surface() -> void:
	if not _under:
		_sprite.scale = _sprite_base_scale
		return
	_under = false
	_end_furrow()
	_hide_body(false)
	_burst_at(ERUPT_RADIUS)
	SkillFx.rocks(get_parent(), global_position, 12)
	SkillFx.smoke(get_parent(), global_position, 30.0)


func _end_furrow() -> void:
	if _furrow != null and is_instance_valid(_furrow):
		_furrow.stop()
	_furrow = null


func _climb() -> void:
	_up = true
	_spot = global_position
	_zone = LandingZone.make(self, DROP_RADIUS)
	_hide_body(true)
	SkillFx.smoke(get_parent(), global_position, 22.0)
	EventBus.sfx_requested.emit(&"beetle_crash")


## Her shadow keeps over Maren, then stays: that is where she falls.
func _on_ceiling(delta: float) -> void:
	if _state_time < CLIMB_TIME and target != null and is_instance_valid(target):
		_spot = _spot.lerp(target.global_position, minf(delta * 5.0, 1.0))
		velocity = (_spot - global_position) / maxf(delta, 0.001)
	_shadow_time += delta
	_zone.track(global_position, (_state_time - CLIMB_TIME) / FALL_TIME, _state_time >= CLIMB_TIME)
	_step_left -= delta
	if _step_left <= 0.0 and _state_time < CLIMB_TIME:
		# Claws on the rock above: a step, grit coming down. Faster as she gets ready.
		_step_left = STEP_EVERY * lerpf(1.0, 0.5, _state_time / CLIMB_TIME)
		EventBus.sfx_requested.emit(&"statue_scrape")
		SkillFx.rocks(get_parent(), global_position + Vector2(randf_range(-20, 20), randf_range(-14, 10)), 2)
		SkillFx.smoke(get_parent(), global_position + Vector2(randf_range(-16, 16), randf_range(-12, 8)), 7.0)
	queue_redraw()


func _land() -> void:
	if not _up:
		return
	_up = false
	_hide_body(false)
	_burst_at(DROP_RADIUS)


func _end_zone() -> void:
	if _zone != null and is_instance_valid(_zone):
		_zone.done()
	_zone = null


func _burst_at(radius: float) -> void:
	_end_zone()
	queue_redraw()
	EventBus.sfx_requested.emit(&"ground_slam")
	if state == State.DEAD:
		return
	for victim: Node2D in moves.victims():
		if victim.global_position.distance_to(global_position) <= radius + 4.0:
			moves.strike(victim, moves.current.damage if moves.current != null else 1, 240.0)
	SkillFx.shockwave(get_parent(), global_position, radius)
	SkillFx.rocks(get_parent(), global_position, 10)
	GroundMark.spawn(get_parent(), global_position, GroundMark.Kind.RUBBLE, radius * 0.7, 4.0)


func _spit_fan() -> void:
	EventBus.sfx_requested.emit(&"rock_throw")
	for i: int in FAN_COALS:
		var coal: SpitCoal = SpitCoal.new()
		coal.radius = 17.0
		coal.flight = 0.4 + 0.08 * absi(i - 2)
		coal.thrower = self
		if rage.phase >= 2:
			coal.burn_life = HOT_PUDDLE
		get_parent().add_child(coal)
		var way: Vector2 = moves.aim.rotated(deg_to_rad(lerpf(-32.0, 32.0, float(i) / (FAN_COALS - 1))))
		coal.launch(global_position + Vector2(0, -12), global_position + way * (84.0 if i % 2 == 0 else 56.0))


## Phase 3: turns and comes again, three times; then she has to get her breath back.
func _charge_again() -> void:
	_charges += 1
	if rage.phase >= 3 and _charges < CHARGES and state == State.ATTACK:
		moves.queue(&"charge")
		return
	if _charges >= CHARGES:
		moves.rest(1.6)
	_charges = 0


func _chew(_delta: float) -> void:
	if int(_state_time * 60.0) % 18 == 0:
		SkillFx.sparks(get_parent(), global_position + _facing * 14.0, Vector2.UP, 4, 80.0)
		EventBus.sfx_requested.emit(&"ore_break")
	queue_redraw()


## Finished chewing (not interrupted): a leg and a little health come back.
func _swallow() -> void:
	if state == State.DEAD or _state_time < 2.0:
		return
	for i: int in legs.size():
		if legs[i] == 0:
			legs[i] = leg_health
			break
	_health.heal(5)
	WorldText.over(self, "+", Color(1.0, 0.6, 0.3), 0.8)


## Eggs still waiting to hatch (freed ones dropped first, BUG-002).
func get_eggs() -> Array[Node2D]:
	var alive: Array[Node2D] = []
	for egg: Variant in _eggs:
		if is_instance_valid(egg) and not (egg as Node).is_queued_for_deletion():
			alive.append(egg as Node2D)
	_eggs = alive
	return alive


func _lay_eggs() -> void:
	EventBus.sfx_requested.emit(&"egg_lay")
	var count: int = mini(_md.child_count, MAX_EGGS - get_eggs().size())
	for i: int in count:
		var egg: CoalEgg = CoalEgg.new()
		egg.hatch_time = _md.child_delay_phase2 if rage.is_raging() else _md.child_delay
		egg.bursts = rage.is_raging()
		egg.beetle_health = _md.child_health
		egg.beetle_scene = BEETLE_SCENE
		get_parent().add_child(egg)
		egg.global_position = _egg_spot(TAU * float(i) / float(count))
		_eggs.append(egg)


## Beside her in direction `angle`; next to a wall it turns or comes closer until the beetle fits.
func _egg_spot(angle: float) -> Vector2:
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = EGG_ROOM
	for reach: float in [EGG_SPREAD, EGG_SPREAD * 0.6]:
		for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6]:
			var spot: Vector2 = global_position + Vector2.from_angle(angle + turn) * reach
			if SummonSpot.is_free(space, spot, circle):
				return spot
	return SummonSpot.nearest(self, global_position, EGG_ROOM)


func _cancel_attack() -> void:
	super._cancel_attack()
	if _under or _up:
		_under = false
		_up = false
		_end_furrow()
		_end_zone()
		_hide_body(false)
	if _sprite != null:
		_sprite.scale = _sprite_base_scale
	queue_redraw()


func _update_tint() -> void:
	if flipped_over and _flash_time_left <= 0.0 and not is_shattered():
		_sprite.modulate = FLIP_TINT
		return
	super._update_tint()


func _draw() -> void:
	if _md == null or state == State.DEAD:
		return
	draw_set_transform(Vector2.ZERO, 0.0, MoveTelegraph.unscaled(self))
	if _under and _state_time > DIVE_TIME:
		for i: int in 5:
			draw_rect(Rect2(Vector2.from_angle(i * 1.3 + _state_time * 9.0) * 7.0 - Vector2(2, 2), Vector2(5, 4)), Color(0.32, 0.27, 0.26))
		return
	if _up:
		_draw_shadow(clampf(_state_time / (CLIMB_TIME + FALL_TIME), 0.0, 1.0))
		return
	draw_set_transform(Vector2.ZERO)
	if is_shattered():
		return
	# Four leg pips under her: full, cracked, broken.
	for i: int in legs.size():
		var at: Vector2 = Vector2(-13.0 + i * 7.0, 14.0)
		draw_rect(Rect2(at - Vector2.ONE, Vector2(7, 4)), Color(0.05, 0.05, 0.07, 0.8))
		var part: float = float(legs[i]) / maxf(leg_health, 1.0)
		draw_rect(Rect2(at, Vector2(5.0 * part, 2)), Color(0.95, 0.75, 0.4) if part > 0.5 else Color(0.95, 0.4, 0.2))


## Her shadow on the floor: small and pale high up, wide and black as she comes, the legs moving.
func _draw_shadow(near: float) -> void:
	var wide: float = lerpf(10.0, DROP_RADIUS * 0.85, near * near)
	var tone: Color = Color(0.0, 0.0, 0.0, lerpf(0.3, 0.62, near))
	for i: int in 6:
		var way: float = (-0.75 if i < 3 else PI - 0.75) + (i % 3) * 0.75
		var knee: Vector2 = Vector2.from_angle(way + sin(_shadow_time * 16.0 + i * 2.1) * 0.16) * wide * 1.25
		draw_line(Vector2.ZERO, Vector2(knee.x, knee.y * 0.75), tone, maxf(wide * 0.16, 2.0))
	draw_set_transform(Vector2.ZERO, 0.0, MoveTelegraph.unscaled(self) * Vector2(1.0, 0.78))
	draw_circle(Vector2.ZERO, wide, tone)
	draw_set_transform(Vector2.ZERO, 0.0, MoveTelegraph.unscaled(self))


## Her end: over on her back, the legs fold in one by one, the coals inside go dark, the shell splits.
func _fall() -> void:
	_sprite.visible = true
	var parent: Node = get_parent()
	var at: Vector2 = global_position
	EventBus.sfx_requested.emit(&"beetle_flip")
	SkillFx.rocks(parent, at, 8)
	var tween: Tween = create_tween()
	_sprite.modulate = FLIP_TINT
	for i: int in LEG_COUNT:
		tween.tween_interval(0.32)
		tween.tween_callback(_fold_leg.bind(i))
	tween.tween_property(_sprite, "modulate", DEATH_ASH_TINT, 0.6)
	tween.tween_callback(func() -> void:
		EventBus.sfx_requested.emit(&"armor_break")
		SkillFx.rocks(parent, at + Vector2(0, -8), 14)
		CombatFx.ash_burst(parent, at, _body_radius())
		_death_fx())
	tween.tween_property(_sprite, "modulate", Color(DEATH_ASH_TINT, 0.0), 0.5)
	tween.tween_callback(queue_free)


func _fold_leg(i: int) -> void:
	EventBus.sfx_requested.emit(&"hit_pickaxe_armored")
	_sprite.modulate = FLIP_TINT.lerp(Color(0.35, 0.35, 0.42), (i + 1.0) / LEG_COUNT)
	SkillFx.sparks(get_parent(), global_position + Vector2(-18 + i * 12, -10), Vector2.UP, 5, 45.0)
	_sprite.position.x += 1.0 if i % 2 == 0 else -1.0


func _on_died() -> void:
	flipped_over = false
	for egg: Node2D in get_eggs():
		egg.queue_free()
	super._on_died()
