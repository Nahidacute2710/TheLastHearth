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
## C1: hits can carry HitEffects. Armor break: super armor is off for a while (hits flinch it).
## Stun: STUNNED for a while, then CHASE (EnemyData.stun_immune ignores it). An armoured flinch
## interrupts the attack briefly without stunning. Facing (get_facing) follows the target while
## chasing and stays locked while winding up / attacking / recovering, so a dodge behind it works
## for backstabs.
## C3.1: bosses and mini-bosses set `glint` (AttackGlint): a real attack flashes it AttackGlint.LEAD
## seconds before the wind-up ends; a feint (`_feint`) never does. `_damage_factor()` lets a
## temporary effect raise the damage taken (fractions carry over to the next hit).

## D1: a person was relit and is gone from here (not killed).
signal freed

enum State { IDLE, CHASE, WINDUP, ATTACK, RECOVER, HURT, DEAD, SEARCH, RETURN, STUNNED }

const WORLD_MASK: int = 1
const EYE_OFFSET: Vector2 = Vector2(0, -8)
## How far a court holder stays from the border of its room.
const COURT_EDGE: float = 14.0
const ARRIVE_DISTANCE: float = 6.0
## The navigation target is moved only when the goal moved further than this (px).
const REPATH_DISTANCE: float = 8.0
const WINDUP_COLOR: Color = Color(1.0, 0.35, 0.2)
## Art S3: over drawn v2 art a full red multiply turned the whole body into a red blob (the cold
## Hollow look and the wind-up pose were lost). The blink stays, as a neutral brightening instead
## (a warm one still read red under Maren's lantern); the glint and the red warning zones still
## carry the telegraph.
const WINDUP_COLOR_ART: Color = Color(1.35, 1.35, 1.4)
const WINDUP_BLINK_INTERVAL: float = 0.1
const HURT_FLASH_COLOR: Color = Color(3.0, 3.0, 3.0)
const HURT_FLASH_SOFT_COLOR: Color = Color(1.5, 1.5, 1.5)
## About two frames at 60 fps (Lô Hoàn Thiện P1: a crisp white blink, not a long glow).
const HURT_FLASH_TIME: float = 0.034
const DEATH_FADE_TIME: float = 0.3
const DEATH_ASH_TINT: Color = Color(0.55, 0.52, 0.5)
const ROAR_COLOR: Color = Color(1.0, 0.3, 0.2)
## Tints for the C1 statuses (placeholder readability).
const ARMOR_BROKEN_TINT: Color = Color(0.75, 0.85, 1.0)
const STUN_TINT: Color = Color(1.0, 0.95, 0.45)
const STUN_BLINK_INTERVAL: float = 0.12
## Sprite shake when its armor is broken (no screen shake, VS-B decision).
const ARMOR_SHAKE_TIME: float = 0.2
const ARMOR_SHAKE_PIXELS: float = 1.5
## VFX batch V3: knockback of a blow drawn with the biggest impact burst; armour shards per break.
const IMPACT_HEAVY_KNOCKBACK: float = 320.0
## VFX batch V4: death 🧪.
const DEATH_EMBERS: int = 10
const DEATH_EMBERS_BIG: int = 28
const MOTE_DELAY: float = 0.15
const BOSS_MOTES: int = 4
const BOSS_DEATH_SLOW_TIME: float = 0.4
const BOSS_DEATH_SLOW_SCALE: float = 0.3
const BOSS_LIGHT_FADE: float = 1.4
const ARMOR_SHARDS: int = 10
## VFX batch V1: short point light where a hit lands (visual only) 🧪.
const HIT_LIGHT_RADIUS: float = 22.0
const HIT_LIGHT_ENERGY: float = 0.55
const HIT_LIGHT_TIME: float = 0.14
## D1 (COMBAT_V2.md §3.2) 🧪.
const SHATTER_GRACE: float = 0.3
## D2 (§8.1): a boss or mini-boss that shatters is only open for a moment, then throws her off.
const OPENING_TIME: float = 2.0
const OPENING_DAMAGE: float = 1.2
## D2 (§8.2): the farewell of a relit boss fades slowly.
const DRAG_SPEED: float = 420.0
const DRAG_TIME: float = 0.4
const DRAG_STUN: float = 0.6
## D7 (BUG-037): caught under or behind a falling grate, it steps into the room this fast.
const STEP_IN_SPEED: float = 90.0
const STEP_IN_TIME: float = 1.5
## Held up on the way in (Maren in the doorway): it gets this long to act on its own first.
const STEP_IN_REST: float = 4.0
## How far to the side it looks for a way past what it ran into, and how far ahead must be free (px).
const ASIDE_REACH: int = 64
const ASIDE_LOOK: float = 5.0
## Walking for this long without getting anywhere: it backs off this far another way and tries again.
const STALL_TIME: float = 0.8
const STALL_PROGRESS: float = 6.0
const BACK_OFF: float = 40.0
const FAREWELL_FADE: float = 1.3
## He is gone, the shape that rose from him not yet: his things wait for it too.
const FAREWELL_REST: float = 0.7
const RELIT_WARMTH: int = 25
const MEMORY_COLOR: Color = Color(1.0, 0.88, 0.62)
const SHATTER_TINT: Color = Color(0.72, 0.9, 1.15)

@export var data: EnemyData

var state: State = State.IDLE
var target: Node2D = null
## Where it stands when idle; set on its first physics frame.
var home_position: Vector2 = Vector2.ZERO
## Mini-bosses of one-screen rooms: the room they neither leave nor look out of. Empty = no limit.
var court: Rect2 = Rect2()
var last_seen_position: Vector2 = Vector2.ZERO

var _state_time: float = 0.0
var _flash_time_left: float = 0.0
var _unseen_time: float = 0.0
var _home_set: bool = false
## Time (in SEARCH) when the last seen spot was reached, -1 before.
var _search_arrived_at: float = -1.0
var _facing: Vector2 = Vector2.DOWN
var _armor_broken_left: float = 0.0
## Seconds left of a forced STUNNED / flinch (HURT) pause from HitEffects.
var _hold_left: float = 0.0
var _drag_left: float = 0.0
var _drag_point: Vector2 = Vector2.ZERO
var _step_in_left: float = 0.0
var _step_in_rest: float = 0.0
var _aside: Vector2 = Vector2.ZERO
var _aside_left: float = 0.0
var _stall_left: float = STALL_TIME
var _stall_from: Vector2 = Vector2.ZERO
var _back_off_left: float = 0.0
var _back_off_turn: int = 0
var _step_in_point: Vector2 = Vector2.ZERO
## Stun of the hit being handled, applied after `hurt` so the stunning hit itself is not multiplied.
var _pending_stun: float = 0.0
var _pending_flinch: float = 0.0
## Spreading Warmth (C1): fraction of speed lost and wind-up stretch, refreshed while in the ring.
var _warm_slow: float = 0.0
## D1: speed left by the water it stands in, this frame only.
var _wade: float = 1.0
var _warm_windup: float = 1.0
var _warm_left: float = 0.0
var _shake_left: float = 0.0
var _sprite_base_offset: Vector2 = Vector2.ZERO
## C3.1: optional white glint before real attacks (bosses, mini-bosses).
var glint: AttackGlint = null
## C3.1: the current wind-up is a feint (no glint).
var _feint: bool = false
var _glint_done: bool = false
## D1: the current attack cannot be guarded: violet glint and a struck-out skull overhead.
var _unblockable: bool = false
var _damage_carry: float = 0.0
## Summoned by a boss (C3 playtest): sees Maren at any range (walls still block sight).
var hunts: bool = false
var _rise_left: float = 0.0
var _rise_time: float = 0.0
var _sprite_base_scale: Vector2 = Vector2.ONE

## D1: cracks in its ash and fire on its back (null when its data has no crack_capacity).
var crack: CrackMeter = null
var burn: BurnStatus = null
## Running from a call (flee) or fooled by a Memory Shade (lure).
var _flee_left: float = 0.0
var _flee_from: Vector2 = Vector2.ZERO
## Ordered to stand in front of someone (stand_guard).
var _post_left: float = 0.0
var _post_owner: Node2D = null
var _post_offset: Vector2 = Vector2.ZERO
var _lure_left: float = 0.0
var _lured_from: Node2D = null
## The blow being handled: what it does to the crack, worked out before the damage lands.
var _blow_crack: float = 0.0
var _blow_trick: StringName = &""
var _blow_shatters: bool = false
var _relit: bool = false
## D2: a person who ruled a room, out of strength: on his knees, waiting for the lantern (E). The
## fight is over; nothing can hurt Maren until it is done.
var kneeling: bool = false
## D2.1: Maren has raised the lantern to him: the key over his head has done its work.
var answered: bool = false
## D2: animation it holds while it goes down in its own way ("" = its death animation).
var ending_pose: StringName = &""
var _crumbling: bool = false
## D1: its moves (null = the sub-class runs its own attack).
var moves: MoveRunner = null

@onready var _sprite: Sprite2D = %Sprite
@onready var _body_shape: CollisionShape2D = %BodyShape
@onready var _health: HealthComponent = %Health
@onready var _hurtbox: HurtboxComponent = %Hurtbox
@onready var _agent: NavigationAgent2D = %Agent


func _ready() -> void:
	if not flies():
		collision_mask |= RoomPit.LAYER
	add_to_group(&"enemies")
	_sprite_base_offset = _sprite.offset
	Vfx.make_emissive(_sprite)
	_health.reset(data.max_health)
	_health.died.connect(_on_died)
	_hurtbox.hurt.connect(_on_hurt)
	_hurtbox.effects_received.connect(_on_effects_received)
	var list: Array[EnemyMove] = _make_moves()
	if not list.is_empty():
		moves = MoveRunner.new(self, list)
		if glint == null:
			glint = AttackGlint.new()
			glint.position = Vector2(0.0, -data.body_height * 0.75)
			add_child(glint)
	burn = BurnStatus.new()
	burn.setup(self)
	add_child(burn)
	_health.last_stand = _outlives_blow
	if data.crack_capacity > 0.0:
		crack = CrackMeter.new()
		crack.setup(self)
		add_child(crack)
		crack.shattered.connect(_on_shattered)
		_hurtbox.block = _weigh_blow
	if is_big():
		GroundKeeper.watch(self, _body_shape, _body_radius())


## D1: the moves MoveRunner picks from. Empty = the sub-class overrides the attack functions.
func _make_moves() -> Array[EnemyMove]:
	return []


## MoveRunner -> enemy: a move starts winding up, strikes, recovers, is over.
func begin_move(move: EnemyMove) -> void:
	_unblockable = move.violet
	_feint = move.feint
	face(moves.aim)
	_change_state(State.WINDUP)
	_glint_done = move.harmless
	# A feint keeps quiet; a move with its own sound (MoveRunner plays it) does not need this one.
	if not move.feint and move.sfx == &"":
		EventBus.sfx_requested.emit(data.windup_sfx)


func go_to_strike() -> void:
	_change_state(State.ATTACK)


func go_to_recover() -> void:
	_change_state(State.RECOVER)


func end_move() -> void:
	_unblockable = false
	_feint = false
	_change_state(State.CHASE)


func face(direction: Vector2) -> void:
	if direction != Vector2.ZERO:
		_facing = direction.normalized()


func walk_to(point: Vector2, speed: float) -> bool:
	return _walk_to(point, speed)


func set_target(new_target: Node2D) -> void:
	target = new_target
	_lure_left = 0.0
	_lured_from = null


## D1: goes for `bait` instead of its target for `seconds` (refreshed while the bait stands).
## Bosses are not fooled; mini-bosses only while they have not seen the trick too often.
func lure(bait: Node2D, seconds: float) -> void:
	if data is BossData or target == null or state == State.DEAD:
		return
	if target != bait:
		if data is MiniBossData and crack != null and crack.habits.record(&"shade") < 0.6:
			return
		if _lured_from == null:
			_lured_from = target
		target = bait
		last_seen_position = bait.global_position
	_lure_left = seconds


func _tick_lure(delta: float) -> void:
	if _lured_from == null:
		return
	_lure_left -= delta
	if _lure_left <= 0.0 or not is_instance_valid(target):
		target = _lured_from if is_instance_valid(_lured_from) else null
		_lured_from = null
		if target != null:
			last_seen_position = target.global_position


## D1: the attack it was winding up or making ends; it stands for `seconds`, armour or not.
func interrupt_attack(seconds: float) -> void:
	if is_shattered() or not state in [State.WINDUP, State.ATTACK]:
		return
	_cancel_attack()
	_feint = false
	velocity = Vector2.ZERO
	_change_state(State.HURT)
	_hold_left = seconds


## D1: backs away from `from` for `seconds`, not fighting (Calling, "Cả Ca Nghe").
func flee(from: Vector2, seconds: float) -> void:
	if state == State.DEAD or is_shattered():
		return
	_cancel_attack()
	_change_state(State.CHASE)
	_flee_from = from
	_flee_left = seconds


## D1: stands `offset` from `owner_node` for `seconds`, facing its target, instead of fighting
## (the Foreman's order "Chắn!"). A blow still interrupts it as usual.
func stand_guard(owner_node: Node2D, offset: Vector2, seconds: float) -> void:
	if state == State.DEAD or is_shattered():
		return
	_cancel_attack()
	_change_state(State.CHASE)
	_post_owner = owner_node
	_post_offset = offset
	_post_left = seconds


func is_guarding_post() -> bool:
	return _post_left > 0.0 and state == State.CHASE and is_instance_valid(_post_owner)


func is_fleeing() -> bool:
	return _flee_left > 0.0


## Comes up out of the ground for `seconds` (still, growing from the floor), then chases at once.
func rise(seconds: float) -> void:
	if _rise_left <= 0.0:
		_sprite_base_scale = _sprite.scale
	_rise_left = seconds
	_rise_time = seconds
	velocity = Vector2.ZERO
	_sprite.scale = _sprite_base_scale * Vector2(1.0, 0.1)


func is_rising() -> bool:
	return _rise_left > 0.0


func is_dead() -> bool:
	return state == State.DEAD


func get_hurtbox() -> HurtboxComponent:
	return _hurtbox


func get_health() -> HealthComponent:
	return _health


## Direction the enemy looks at (unit vector). Locked during its own attack.
func get_facing() -> Vector2:
	return _facing


func is_armor_broken() -> bool:
	return _armor_broken_left > 0.0


## True when hits do not interrupt it right now (super armor that is not broken).
func has_active_armor() -> bool:
	return data.super_armor and not is_armor_broken()


## Removes the super armor for `seconds` (EnemyData.max_armor_break caps it, bosses).
func break_armor(seconds: float) -> void:
	if data.max_armor_break >= 0.0:
		seconds = minf(seconds, data.max_armor_break)
	if seconds <= 0.0 or state == State.DEAD:
		return
	if _armor_broken_left <= 0.0 and data.super_armor:
		EventBus.sfx_requested.emit(&"armor_break")
		_spawn_armor_shards()
	_armor_broken_left = maxf(_armor_broken_left, seconds)


## Spreading Warmth: slowed by `slow` (0..1) and wind-ups last `windup_stretch` times longer, for
## `seconds` (the ring refreshes it every frame).
func apply_warmth(slow: float, windup_stretch: float, seconds: float) -> void:
	_warm_slow = clampf(slow, 0.0, 0.9)
	_warm_windup = maxf(windup_stretch, 1.0)
	_warm_left = seconds


func is_warmed() -> bool:
	return _warm_left > 0.0


## Fire it fears (Root Torch): stops an attack, stands at the edge and heads away.
func avoid_fire(center: Vector2, radius: float) -> void:
	if state == State.DEAD:
		return
	var away: Vector2 = center.direction_to(global_position)
	if away == Vector2.ZERO:
		away = Vector2.RIGHT
	if state in [State.WINDUP, State.ATTACK]:
		_cancel_attack()
		_change_state(State.RECOVER)
	global_position = center + away * (radius + 1.0)
	velocity = away * data.move_speed


## Shakes the sprite for a moment (armor break feedback).
func shake(seconds: float) -> void:
	_shake_left = maxf(_shake_left, seconds)


## C3 playtest: a mini-boss changing phase. Stops what it was doing, shakes, shouts over its
## head, and cannot be hurt for `seconds`; then chases again.
func roar(seconds: float) -> void:
	if state == State.DEAD:
		return
	_cancel_attack()
	_feint = false
	velocity = Vector2.ZERO
	_change_state(State.HURT)
	_hold_left = seconds
	_hurtbox.start_invulnerability(seconds)
	shake(seconds)
	EventBus.sfx_requested.emit(&"boss_roar")
	PhaseFx.play(self, 2)
	WorldText.over(self, tr(&"MINIBOSS_ROAR"), ROAR_COLOR, seconds + 0.3)


## Stuns for `seconds`: cancels the attack, stands still. Ignored when EnemyData.stun_immune,
## unless `force` (C3: a loop result on a boss or mini-boss).
func stun(seconds: float, force: bool = false) -> void:
	if seconds <= 0.0 or (data.stun_immune and not force) or state == State.DEAD:
		return
	_cancel_attack()
	velocity = Vector2.ZERO
	_change_state(State.STUNNED)
	_hold_left = seconds


## D2 (anchor pickaxe): dragged along the floor to `point`, then off balance for a moment.
func yank_to(point: Vector2) -> void:
	if state == State.DEAD or is_big():
		return
	stun(DRAG_STUN, true)
	_drag_point = point
	_drag_left = DRAG_TIME


## D7 (BUG-037): walks straight to `point`, whatever it was doing (DoorShutter.let_in).
func step_in(point: Vector2) -> void:
	if state == State.DEAD or _hold_left > 0.0 or _step_in_rest > 0.0:
		return
	_cancel_attack()
	_change_state(State.CHASE)
	_step_in_point = point
	_step_in_left = STEP_IN_TIME
	_step_in_rest = STEP_IN_TIME + STEP_IN_REST


func is_stepping_in() -> bool:
	return _step_in_left > 0.0


## D1: Maren turned its blow. The attack ends and it is off balance for `seconds`, armour or not
## (stun-immune bosses recover twice as fast). Sub-classes answer in their own way.
func on_parried(_by: Player, crack_amount: float, seconds: float) -> void:
	if state == State.DEAD or is_shattered() or kneeling:
		return
	if crack != null:
		seconds *= maxf(crack.habits.factor(&"parry"), 0.35)
		if crack.add(crack_amount, &"parry"):
			return
	_cancel_attack()
	_feint = false
	velocity = Vector2.ZERO
	_change_state(State.STUNNED)
	_hold_left = seconds * (0.5 if data.stun_immune else 1.0)


## D1: the ash around it is broken: it stands still and can be relit or finished.
func is_shattered() -> bool:
	return crack != null and crack.is_shattered() and state != State.DEAD


## D2: a boss or a mini-boss.
func is_big() -> bool:
	return data is BossData or data is MiniBossData


## D2: the lantern can do something for it now: a shattered ordinary creature, a kneeling boss.
func can_be_relit() -> bool:
	return state != State.DEAD and (kneeling or (is_shattered() and not is_big()))


## D2: bosses who are people do not die of a blow: they fall to their knees.
func kneels() -> bool:
	return data.hollow and is_big()


## HealthComponent asks when a blow would end it: true = it keeps its last breath.
func _outlives_blow() -> bool:
	if _relit or _crumbling:
		return false
	if kneels():
		if not kneeling:
			kneeling = true
			# At once, not with the rest: nothing that lands in this same frame may still beat her.
			_shelter_maren()
			_kneel.call_deferred()
		return true
	return _blow_shatters and not is_big()


## The room he stands in (null for a boss opened alone, F6).
func _level() -> Level:
	var node: Node = get_parent()
	while node != null and not node is Level:
		node = node.get_parent()
	return node as Level


## The fight is over: he stops, what he called falls to ash, and Maren is safe.
func _kneel() -> void:
	_cancel_attack()
	_feint = false
	velocity = Vector2.ZERO
	_flee_left = 0.0
	_post_left = 0.0
	_change_state(State.STUNNED)
	_hold_left = INF
	_hurtbox.start_invulnerability(INF)
	if crack != null:
		crack.visible = false
	_quiet_field()
	EventBus.sfx_requested.emit(&"enemy_ash")
	add_child(KneelMark.new())
	EventBus.boss_knelt.emit(self)


func _shelter_maren() -> void:
	var maren: Player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	if maren != null:
		maren.shelter(true)


## Everything this boss put into the room goes (sub-classes add their own things).
func _quiet_field() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var other: Enemy = node as Enemy
		if other != null and other != self and other.hunts and not other.is_dead():
			other.crumble()


## Falls to ash without leaving anything (called up by a boss that is beaten).
func crumble() -> void:
	if state == State.DEAD:
		return
	var bare: EnemyData = data.duplicate() as EnemyData
	bare.loot = []
	data = bare
	_crumbling = true
	_health.take_damage(maxi(_health.current_health, 1))


## Top of its picture over its feet (px): bars, cracks and flames are placed by it.
func get_head_height() -> float:
	return data.body_height


func get_body_radius() -> float:
	return _body_radius()


## Works out what a blow does to the crack before the damage lands: a blow that would both kill and
## shatter leaves the creature standing, shattered (HurtboxComponent.block).
func _weigh_blow(damage: int, _knockback: Vector2, source: Node2D, effects: HitEffects) -> int:
	_blow_crack = 0.0
	_blow_trick = effects.trick if effects != null else &""
	_blow_shatters = false
	if not crack.can_crack():
		return damage
	var from_behind: bool = source is Player and state in [State.RECOVER, State.CHASE, State.IDLE, State.WINDUP] \
			and global_position.direction_to(source.global_position).dot(_facing) < -0.35
	if from_behind:
		_blow_trick = &"backstab"
	_blow_crack = crack.worth(damage, from_behind or state == State.WINDUP, effects)
	var kept: float = crack.habits.factor(_blow_trick) if _blow_trick != &"" else 1.0
	_blow_shatters = crack.would_fill(_blow_crack * kept)
	return damage


func add_crack(amount: float, trick: StringName = &"") -> void:
	if crack != null and state != State.DEAD:
		crack.add(amount * GameState.get_food_crack_factor(), trick)


func _on_shattered() -> void:
	if state == State.DEAD:
		return
	_cancel_attack()
	_feint = false
	velocity = Vector2.ZERO
	_change_state(State.STUNNED)
	_hold_left = OPENING_TIME if is_big() else data.shatter_time
	# A flurry already on its way must not kill by accident what Maren just opened.
	if not is_big():
		_hurtbox.start_invulnerability(SHATTER_GRACE)
	EventBus.sfx_requested.emit(&"armor_break")
	EventBus.enemy_shattered.emit(self)
	if Vfx.enabled():
		Vfx.flash_light(get_parent(), global_position + CombatFx.BODY_OFFSET, Vfx.HOLLOW_GLOW, 46.0, 1.2, 0.4)
		_spawn_armor_shards()


## Maren raises her lantern to it: it waits, whatever its time.
func begin_relight(seconds: float) -> void:
	_hold_left = maxf(_hold_left, seconds)
	if kneeling:
		answered = true
		_say_memory(seconds + 1.6)
	elif crack != null:
		crack.being_lit = true


## The lantern has done its work. A person is freed, an animal goes down; for a kneeling boss it is
## the end of the fight, and his rewards follow as for any other end.
func relit(by: Player) -> void:
	if not can_be_relit():
		return
	if data.hollow:
		EventBus.enemy_relit.emit(data, global_position)
		if not kneeling:
			_say_memory(2.6)
			by.on_soul_freed()
			freed.emit()
	_relit = true
	if data.hollow:
		FreedSoul.spawn(get_parent(), self)
	if kneeling:
		by.shelter(false)
	_blow_shatters = false
	_health.take_damage(maxi(_health.current_health, 1))


func _say_memory(seconds: float) -> void:
	if data.memory_lines.is_empty():
		return
	WorldText.farewell(self, tr(data.memory_lines.pick_random()), MEMORY_COLOR, seconds)


## D1: effects of its current blow on Maren (null = an ordinary one a guard can hold).
func blow_effects() -> HitEffects:
	if not _unblockable:
		return null
	var effects: HitEffects = HitEffects.new()
	effects.unblockable = true
	return effects


func is_unblockable() -> bool:
	return _unblockable


func is_stunned() -> bool:
	return state == State.STUNNED


## True when the target is within `radius` and no World wall is in the way.
func can_see_target(radius: float) -> bool:
	if target == null or not is_instance_valid(target) or not target.is_inside_tree():
		return false
	if court.has_area() and not court.has_point(target.global_position):
		return false
	var from: Vector2 = global_position + EYE_OFFSET
	var to: Vector2 = target.global_position + EYE_OFFSET
	if from.distance_to(to) > radius and not hunts:
		return false
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, to, WORLD_MASK, [get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _physics_process(delta: float) -> void:
	if not _home_set:
		home_position = global_position
		_home_set = true
	if _rise_left > 0.0:
		_tick_rise(delta)
		return
	_tick_warmth(delta)
	_state_time += delta / (_warm_windup * Difficulty.warning_factor()) if state == State.WINDUP else delta
	if glint != null and state == State.WINDUP and not _feint and not _glint_done \
			and _current_windup() - _state_time <= AttackGlint.LEAD:
		_glint_done = true
		glint.flash(_unblockable)
	_flash_time_left = maxf(_flash_time_left - delta, 0.0)
	_armor_broken_left = maxf(_armor_broken_left - delta, 0.0)
	_tick_lure(delta)
	if moves != null:
		moves.cool(delta)
	if _flee_left > 0.0 and _hold_left <= 0.0:
		_flee_left -= delta
		velocity = _flee_from.direction_to(global_position) * data.move_speed * 1.25
		_facing = velocity.normalized()
		_move_slowed()
		_update_tint()
		return
	_step_in_rest = maxf(_step_in_rest - delta, 0.0)
	if _step_in_left > 0.0 and _hold_left <= 0.0 and state != State.HURT and state != State.DEAD:
		_step_in_left -= delta
		if global_position.distance_to(_step_in_point) <= ARRIVE_DISTANCE:
			_step_in_left = 0.0
		velocity = global_position.direction_to(_step_in_point) * maxf(STEP_IN_SPEED, data.move_speed)
		_move_slowed()
		_update_facing()
		_update_tint()
		return
	_post_left = maxf(_post_left - delta, 0.0)
	if is_guarding_post():
		var post: Vector2 = _post_owner.global_position + _post_offset
		if global_position.distance_to(post) > 3.0:
			velocity = global_position.direction_to(post) * data.move_speed * 2.6
		else:
			velocity = Vector2.ZERO
		_move_slowed()
		_update_facing()
		_update_tint()
		return
	if _drag_left > 0.0:
		_drag_left -= delta
		var gap: Vector2 = _drag_point - global_position
		if gap.length() > 4.0:
			move_and_collide(gap.limit_length(DRAG_SPEED * delta))
		else:
			_drag_left = 0.0
	if _hold_left > 0.0:
		_hold_left -= delta
		velocity = velocity.move_toward(Vector2.ZERO, data.knockback_friction * delta)
		if _hold_left <= 0.0:
			_hold_left = 0.0
			_unseen_time = 0.0
			if is_shattered():
				crack.mend(is_big())
				if is_big():
					_throw_off()
			if _hold_left <= 0.0:
				_change_state(State.CHASE)
		_move_slowed()
		_update_tint()
		return
	match state:
		State.IDLE:
			_process_idle(delta)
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
	_move_slowed()
	_after_move(delta)
	_update_facing()
	_update_tint()


## D2 (§8.1): the ash closes over a boss again and bursts outward: a ring everyone can see coming,
## then a shove. He stands still until it is out.
func _throw_off() -> void:
	_change_state(State.STUNNED)
	_hold_left = CrackBurst.WARN + 0.1
	CrackBurst.start(self)


## D3: gives the hunt up at once and is back where it lives (another creature's fight goes on here).
func slip_home() -> void:
	if is_dead() or kneeling or not _home_set:
		return
	SkillFx.sparks(get_parent(), global_position + Vector2(0, -8), Vector2.UP, 8, 60.0)
	_cancel_attack()
	global_position = home_position
	reset_physics_interpolation()
	velocity = Vector2.ZERO
	_change_state(State.IDLE)


## Default idle: stands until it sees the target. Sub-classes may override (C6: the procession).
func _process_idle(_delta: float) -> void:
	velocity = Vector2.ZERO
	if can_see_target(data.detection_radius):
		_notice_target()


## Default chase: walk to the target and start the attack in range. Sub-classes may override.
func _process_chase(delta: float) -> void:
	if moves != null:
		moves.chase(delta)
	elif global_position.distance_to(target.global_position) <= data.attack_range:
		_start_attack_from_chase()
	else:
		_walk_to(last_seen_position, data.move_speed)


## Starts the attack (usually the wind-up). Sub-classes override.
func _start_attack_from_chase() -> void:
	_change_state(State.RECOVER)


## WINDUP, ATTACK, RECOVER, STUNNED. Sub-classes override.
func _process_attack(delta: float) -> void:
	if moves != null:
		moves.tick(delta, _state_time)
		return
	velocity = Vector2.ZERO
	if _state_time >= data.attack_recover_time:
		_change_state(State.CHASE)


## D2 (§8.8): every picture that warns of an attack goes out here, and only an attack in progress may
## show one. Called on every way out of an attack; sub-classes add their own lines and circles.
func clear_warnings() -> void:
	if moves != null:
		moves.telegraph.clear_windup()
	for child: Node in get_children():
		if child is GroundMarker:
			(child as GroundMarker).clear()


## Hides attack visuals and hitboxes (hit or death). Sub-classes override.
func _cancel_attack() -> void:
	if moves != null:
		moves.cancel()


## After move_and_slide (for example to react to hitting a wall). Sub-classes override.
func _after_move(_delta: float) -> void:
	pass


## True while the enemy shows a telegraph (wind-up, aim line...). R1: the Ash Fog shows it above the fog.
func is_telegraphing() -> bool:
	return _is_telegraphing()


## True while the enemy shows a visible wind-up (blinks).
func _is_telegraphing() -> bool:
	return state == State.WINDUP


## Length of the current wind-up (the glint shows AttackGlint.LEAD before its end). Sub-classes
## with several attacks override.
func _current_windup() -> float:
	if moves != null and moves.current != null:
		return moves.windup_time()
	return data.windup_time


## Length of the wind-up it is in (the animation is stretched to it).
func get_windup_time() -> float:
	return _current_windup()


## Damage taken is multiplied by this (C3.1 temporary effects). 1 = normal.
func _damage_factor() -> float:
	return 1.0


## Starts the wind-up: state, and the enemy's own wind-up sound (seen AND heard).
func _begin_windup() -> void:
	_change_state(State.WINDUP)
	EventBus.sfx_requested.emit(data.windup_sfx)


## A hit interrupts and pushes back, unless the enemy has super armor (not broken) and is not stunned.
func _flinches() -> bool:
	return not data.super_armor or state == State.STUNNED or is_armor_broken()


func _update_facing() -> void:
	if state in [State.WINDUP, State.ATTACK, State.RECOVER, State.HURT, State.STUNNED, State.DEAD]:
		return
	if state == State.CHASE and target != null and is_instance_valid(target):
		var to_target: Vector2 = target.global_position - global_position
		if to_target.length() > 0.5:
			_facing = to_target.normalized()
	elif velocity.length() > 1.0:
		_facing = velocity.normalized()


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


## D1: standing in shallow water this frame.
func wade(factor: float) -> void:
	_wade = minf(_wade, factor)


## Crosses pits and water (bats, wisps: they never bump into other enemies either).
func flies() -> bool:
	return not get_collision_mask_value(3)


## D1: the doors shut on her: it knows where she is, wherever it stood.
func wake(player: Node2D) -> void:
	if state != State.IDLE or player == null:
		return
	if target == null:
		target = player
	_notice_target()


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
	velocity = _way_around(global_position.direction_to(next), speed * get_physics_process_delta_time()) * speed
	return false


## D7 (BUG-037): running straight into something (the corner it cut, a table) it steps aside to the
## nearer end of it instead of pushing against it for ever. Free floor: `heading` as it is.
func _way_around(heading: Vector2, stride: float) -> Vector2:
	if _back_off_left > 0.0:
		_back_off_left -= stride
		if _back_off_left <= 0.0:
			_agent.target_position = _agent.target_position  # a fresh road from here
		return _aside
	if _is_stalled():
		_back_off()
	if _aside_left > 0.0:
		_aside_left -= stride
		if test_move(global_transform, heading * ASIDE_LOOK):
			return _aside
		_aside_left = 0.0
		# Past it: a fresh path from here (the old one may lead back to where it was stuck).
		_agent.target_position = _agent.target_position
		return heading
	if get_slide_collision_count() == 0:
		return heading
	var hit: KinematicCollision2D = get_last_slide_collision()
	if hit.get_collider() is Enemy or hit.get_normal().dot(heading) > -0.7:
		return heading
	var side: Vector2 = hit.get_normal().orthogonal()
	for reach: float in range(2, ASIDE_REACH, 3):
		for way: Vector2 in [side, -side]:
			if not test_move(global_transform, way * reach) and not test_move(global_transform.translated(way * reach), heading * ASIDE_LOOK):
				_aside = way
				_aside_left = reach + ASIDE_LOOK
				return way
	return heading


func _is_stalled() -> bool:
	_stall_left -= get_physics_process_delta_time()
	if _stall_from.distance_to(global_position) > STALL_PROGRESS:
		_stall_from = global_position
		_stall_left = STALL_TIME
	return _stall_left <= 0.0


## Wedged in a spot where neither the road nor the way round helps: off in the freest direction that
## has not just been tried.
func _back_off() -> void:
	_stall_left = STALL_TIME
	_stall_from = global_position
	_aside_left = 0.0
	var best: float = 0.0
	for i: int in 8:
		var way: Vector2 = Vector2.from_angle(TAU * ((i + _back_off_turn) % 8) / 8.0)
		var free: float = 0.0
		while free < BACK_OFF and not test_move(global_transform, way * (free + 4.0)):
			free += 4.0
		if free > best:
			best = free
			_aside = way
	_back_off_turn += 3
	_back_off_left = best


func _change_state(new_state: State) -> void:
	if new_state != State.STUNNED and new_state != State.HURT:
		_hold_left = 0.0
	state = new_state
	_state_time = 0.0
	if new_state != State.WINDUP and new_state != State.ATTACK:
		clear_warnings()
	if new_state == State.WINDUP:
		_glint_done = false
	_search_arrived_at = -1.0


func _update_tint() -> void:
	# P3 reduced flashes: a soft hit tint, and steady (not blinking) wind-up and stun tints.
	var calm: bool = GameSettings.flashes_reduced
	if _flash_time_left > 0.0:
		_sprite.modulate = HURT_FLASH_SOFT_COLOR if calm else HURT_FLASH_COLOR
	elif _is_telegraphing() and (calm or int(_state_time / WINDUP_BLINK_INTERVAL) % 2 == 0):
		_sprite.modulate = WINDUP_COLOR_ART if ArtStyle.use_new and ArtStyle.version >= 2 else WINDUP_COLOR
	elif kneeling:
		_sprite.modulate = Color(0.82, 0.86, 0.95)
	elif is_shattered():
		_sprite.modulate = SHATTER_TINT if calm else SHATTER_TINT.lerp(Color(0.5, 0.62, 0.8), 0.5 + 0.5 * sin(_hold_left * 9.0))
	elif state == State.STUNNED and _hold_left > 0.0:
		_sprite.modulate = STUN_TINT if calm or int(_state_time / STUN_BLINK_INTERVAL) % 2 == 0 else Color.WHITE
	elif is_armor_broken() and data.super_armor:
		_sprite.modulate = ARMOR_BROKEN_TINT
	elif state != State.DEAD:
		_sprite.modulate = Color.WHITE


func _on_effects_received(effects: HitEffects, _source: Node2D) -> void:
	if state == State.DEAD:
		return
	if effects.armor_break > 0.0:
		if data.super_armor:
			shake(ARMOR_SHAKE_TIME)
		break_armor(effects.armor_break)
	_pending_stun = maxf(_pending_stun, effects.stun)
	_pending_flinch = maxf(_pending_flinch, effects.armored_flinch)
	burn.ignite(effects.burn)
	# D1 "Cầm Đuốc": while her torch burns, Maren's own blows set things alight.
	if effects.weapon_id != &"":
		var maren: Player = get_tree().get_first_node_in_group(Player.GROUP) as Player
		if maren != null:
			burn.ignite(maren.blow_burn)


func _on_hurt(damage: int, knockback: Vector2, source: Node2D) -> void:
	var stun_seconds: float = _pending_stun
	var flinch_seconds: float = _pending_flinch
	_pending_stun = 0.0
	_pending_flinch = 0.0
	_spawn_hit_sparks(knockback, source)
	if state == State.DEAD:
		return
	_flash_time_left = HURT_FLASH_TIME
	var shattered: bool = is_shattered()
	var open: float = 1.0
	if shattered:
		open = OPENING_DAMAGE if is_big() else CrackMeter.SHATTERED_DAMAGE
	var factor: float = maxf(_damage_factor(), open)
	if factor > 1.0:
		_damage_carry += float(damage) * (factor - 1.0)
		var extra: int = int(floor(_damage_carry + 0.0001))
		_damage_carry -= float(extra)
		_health.take_damage(extra)
		if state == State.DEAD:
			return
	if shattered:
		return
	if state == State.STUNNED and data.stunned_damage_factor > 1:
		_health.take_damage(damage * (data.stunned_damage_factor - 1))
		if state == State.DEAD:
			return
	if source != null and is_instance_valid(source):
		last_seen_position = source.global_position
	elif target != null and is_instance_valid(target):
		last_seen_position = target.global_position
	if crack != null and _blow_crack > 0.0:
		var opened: bool = crack.add(_blow_crack, _blow_trick)
		_blow_crack = 0.0
		_blow_shatters = false
		if opened:
			return
	if stun_seconds > 0.0 and not data.stun_immune:
		stun(stun_seconds)
		return
	if not _flinches():
		if flinch_seconds > 0.0 and not data.stun_immune:
			_cancel_attack()
			velocity = Vector2.ZERO
			_change_state(State.HURT)
			_hold_left = flinch_seconds
			return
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
	_sprite.modulate = HURT_FLASH_SOFT_COLOR if GameSettings.flashes_reduced else HURT_FLASH_COLOR
	var freed_person: bool = _relit and data.hollow
	if is_big() and _level() != null:
		_level().begin_ending(self)
	EventBus.enemy_died.emit(_certain_loot() if freed_person else data, global_position)
	if kneeling:
		_farewell()
		return
	if is_big():
		_fall()
		return
	# P1: the Hollow crumbles to ash (Ash = Forgetting): grey out, then fade, with drifting ash.
	CombatFx.ash_burst(get_parent(), global_position, _body_radius())
	_death_fx()
	EventBus.sfx_requested.emit(&"enemy_ash")
	var tween: Tween = create_tween()
	tween.tween_property(_sprite, "modulate", DEATH_ASH_TINT, DEATH_FADE_TIME * 0.4)
	tween.tween_property(_sprite, "modulate", Color(DEATH_ASH_TINT, 0.0), DEATH_FADE_TIME * 0.6)
	tween.tween_callback(queue_free)


## D2: the end of a relit boss: no blast, no slow motion. The ash leaves him upward, slowly.
func _farewell() -> void:
	kneeling = false
	EventBus.sfx_requested.emit(&"relight")
	if Vfx.enabled():
		SkillFx.ash_puff(get_parent(), global_position + Vector2(0, -14), _body_radius() * 2.0, 34)
		Vfx.flash_light(get_parent(), global_position + CombatFx.BODY_OFFSET, Vfx.FIRE_CORE, 150.0, 1.3, 1.8)
		for i: int in BOSS_MOTES + 3:
			MemoryMote.spawn(get_parent(), global_position + Vector2(randf_range(-14.0, 14.0), randf_range(-30.0, -4.0)), i * 0.18)
	var tween: Tween = create_tween()
	tween.tween_property(_sprite, "modulate", Color(1.3, 1.05, 0.75, 0.0), FAREWELL_FADE)
	tween.tween_interval(FAREWELL_REST)
	tween.tween_callback(queue_free)


## D2: how a beast, a bug or a root boss goes down (each has its own; this is the plain one).
func _fall() -> void:
	CombatFx.ash_burst(get_parent(), global_position, _body_radius())
	_death_fx()
	EventBus.sfx_requested.emit(&"enemy_ash")
	var tween: Tween = create_tween()
	tween.tween_property(_sprite, "modulate", DEATH_ASH_TINT, DEATH_FADE_TIME)
	tween.tween_property(_sprite, "modulate", Color(DEATH_ASH_TINT, 0.0), DEATH_FADE_TIME)
	tween.tween_callback(queue_free)


## A freed person leaves everything behind: each drop is certain.
func _certain_loot() -> EnemyData:
	var copy: EnemyData = data.duplicate() as EnemyData
	copy.warmth_on_kill = RELIT_WARMTH
	var sure: Array[LootEntry] = []
	for entry: LootEntry in data.loot:
		var drop: LootEntry = entry.duplicate() as LootEntry
		drop.chance = 1.0
		sure.append(drop)
	copy.loot = sure
	return copy


func _spawn_hit_sparks(knockback: Vector2, source: Node2D) -> void:
	var direction: Vector2 = knockback
	if direction.length_squared() < 0.01 and source != null and is_instance_valid(source):
		direction = global_position - source.global_position
	CombatFx.hit_sparks(get_parent(), global_position, direction, has_active_armor())
	ImpactBurst.spawn(get_parent(), global_position + CombatFx.BODY_OFFSET, direction, clampf(knockback.length() / IMPACT_HEAVY_KNOCKBACK, 0.0, 1.0), has_active_armor())
	if Vfx.enabled():
		Vfx.flash_light(get_parent(), global_position + CombatFx.BODY_OFFSET, Vfx.FIRE_YELLOW if has_active_armor() else Vfx.FIRE_CORE, HIT_LIGHT_RADIUS, HIT_LIGHT_ENERGY, HIT_LIGHT_TIME)


## VFX batch V4: embers rise from the ash and ONE memory mote leaves (Fire = Memory). Mini-bosses
## and bosses: 0.4 s slow motion, a big ash burst, a light that dies out, several motes.
func _death_fx() -> void:
	if not Vfx.enabled():
		return
	var parent: Node = get_parent()
	var at: Vector2 = global_position + CombatFx.BODY_OFFSET
	var big: bool = data is MiniBossData or data is BossData
	var embers: CPUParticles2D = Vfx.burst(parent, at, DEATH_EMBERS_BIG if big else DEATH_EMBERS, 1.1)
	if embers != null:
		embers.explosiveness = 0.7
		embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		embers.emission_sphere_radius = _body_radius() * (1.5 if big else 0.8)
		embers.direction = Vector2.UP
		embers.spread = 35.0
		embers.gravity = Vector2(0, -40)
		embers.initial_velocity_min = 8.0
		embers.initial_velocity_max = 30.0 if big else 20.0
		embers.color_ramp = Vfx.fade_ramp(Vfx.glow(Vfx.FIRE_YELLOW, 1.8), Vfx.glow(Vfx.EMBER_RED, 1.1))
		Vfx.fire(embers)
	if not big:
		MemoryMote.spawn(parent, at, MOTE_DELAY)
		return
	Vfx.slow_motion(BOSS_DEATH_SLOW_TIME, BOSS_DEATH_SLOW_SCALE)
	CombatFx.ash_burst(parent, global_position, _body_radius() * 2.5)
	ImpactBurst.spawn(parent, at, Vector2.UP, 1.0, false)
	Vfx.flash_light(parent, at, Vfx.FIRE_ORANGE, 90.0, 1.4, BOSS_LIGHT_FADE)
	for i: int in BOSS_MOTES:
		MemoryMote.spawn(parent, at + Vector2(randf_range(-10.0, 10.0), randf_range(-6.0, 6.0)), MOTE_DELAY + i * 0.25)


## VFX batch V3: plates of armour fly off when it breaks (grey metal, a few hot edges).
func _spawn_armor_shards() -> void:
	if not Vfx.enabled():
		return
	var shards: CPUParticles2D = Vfx.burst(get_parent(), global_position + CombatFx.BODY_OFFSET, ARMOR_SHARDS, 0.7)
	if shards == null:
		return
	shards.direction = Vector2.UP
	shards.spread = 75.0
	shards.initial_velocity_min = 60.0
	shards.initial_velocity_max = 120.0
	shards.gravity = Vector2(0, 320)
	shards.damping_min = 20.0
	shards.damping_max = 40.0
	shards.angular_velocity_min = -720.0
	shards.angular_velocity_max = 720.0
	shards.scale_amount_min = 2.0
	shards.scale_amount_max = 3.0
	var colors: Gradient = Gradient.new()
	colors.set_color(0, Vfx.METAL)
	colors.set_color(1, Vfx.SLATE)
	shards.color_initial_ramp = colors
	shards.color_ramp = Vfx.fade_ramp(Color.WHITE, Color(1, 1, 1, 0))
	Vfx.fire(shards)
	ImpactBurst.spawn(get_parent(), global_position + CombatFx.BODY_OFFSET, Vector2.UP, 1.0, true)
	Vfx.flash_light(get_parent(), global_position + CombatFx.BODY_OFFSET, Vfx.FIRE_YELLOW, 30.0, 0.8, 0.2)


func _body_radius() -> float:
	var circle: CircleShape2D = _body_shape.shape as CircleShape2D
	return circle.radius if circle != null else 6.0


func _tick_warmth(delta: float) -> void:
	if _warm_left > 0.0:
		_warm_left -= delta
		if _warm_left <= 0.0:
			_warm_slow = 0.0
			_warm_windup = 1.0
	if _shake_left > 0.0:
		_shake_left = maxf(_shake_left - delta, 0.0)
		# Alternating sides each frame (no RNG: keeps seeded runs repeatable).
		var side: float = 1.0 if int(_shake_left * 60.0) % 2 == 0 else -1.0
		var amount: float = ARMOR_SHAKE_PIXELS if _shake_left > 0.0 else 0.0
		_sprite.offset = _sprite_base_offset + Vector2(round(side * amount), 0.0)


## move_and_slide with the warmth slow applied to this frame only (velocity keeps its own meaning).
func _move_slowed() -> void:
	var scale_by: float = (1.0 - _warm_slow) * _wade
	_wade = 1.0
	velocity *= scale_by
	move_and_slide()
	if court.has_area():
		var inner: Rect2 = court.grow(-COURT_EDGE)
		global_position = global_position.clamp(inner.position, inner.end)
	if scale_by > 0.0:
		velocity /= scale_by


func _tick_rise(delta: float) -> void:
	_rise_left = maxf(_rise_left - delta, 0.0)
	velocity = Vector2.ZERO
	var grown: float = 1.0 - _rise_left / maxf(_rise_time, 0.01)
	_sprite.scale = _sprite_base_scale * Vector2(1.0, lerpf(0.1, 1.0, grown))
	_sprite.modulate = Color(0.55, 0.45, 0.4).lerp(Color.WHITE, grown)
	if _rise_left <= 0.0:
		_sprite.scale = _sprite_base_scale
		_sprite.modulate = Color.WHITE
		if target != null and is_instance_valid(target) and state != State.DEAD:
			_notice_target()
