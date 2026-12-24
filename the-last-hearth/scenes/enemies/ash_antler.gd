class_name AshAntler
extends BossEnemy
## Boss of the Ash Forest, room R3-12 (C5.2, redesign/BOSSES.md §3): the Ash Antler, the forest's
## old guardian whose antlers caught fire. Three phases, each a loop that teaches itself on screen:
## 1 Lanterns (100–70 %): it roars and two of the six arena lanterns go out ("RELIGHT THE
##   LANTERNS!", a dotted trail to the nearest dark one, lantern pips over its head). Both relit in
##   the window → antlers dim: slower, no armor, takes more damage. Four or more out after the
##   window → Blazing Antlers: thicker fog and ember bolts.
## 2 Dead trees (70–35 %): every cycle a long charge wind-up with dotted lines through each dry
##   tree ("LURE IT INTO A DEAD TREE!"). A charge into a tree fells it on the Antler: stunned
##   (double damage). A miss: it turns and charges again at once.
## 3 Burning forest (35–0 %): it stomps and a ring of fire spreads ("ROLL THROUGH THE FIRE
##   RING!"). Rolled through or standing by a lit lantern → no armor for a while; burned → 1 damage
##   and Warmth frozen.
## Moves: Antler Sweep (140° fan), Charge, Call (2 Ash Wolves rise near Maren), Stomp (small ring).
## Combos phase 2: Sweep–Sweep–Charge; phase 3: Stomp–Sweep–Sweep–Charge. Feint (phase 2+):
## antlers lowered with the charge line but no glint, a freeze, then a sweep. Real hits glint.

const LIGHT_ID: StringName = &"ash_antler"
## Where the antler fire sits, from the feet (px).
const LIGHT_OFFSET: Vector2 = Vector2(0.0, -40.0)
const SWEEP_POINTS: int = 12
const EMBER_SCENE: PackedScene = preload("res://scenes/enemies/thrown_rock.tscn")
const EMBER_DATA: EnemyData = preload("res://data/enemies/hollow_thrower.tres")
const EMBER_TINT: Color = Color(1.5, 0.75, 0.3)
const PROMPT_COLOR: Color = Color(1.0, 0.7, 0.25)
const DIM_TINT: Color = Color(0.6, 0.6, 0.75)
const BLAZE_TINT: Color = Color(1.6, 0.8, 0.4)
## Over the v2 art, whose antlers already burn: enough to notice, not enough to turn white.
const BLAZE_TINT_ART: Color = Color(1.25, 1.0, 0.82)
const PIP_LIT: Color = Color(1.0, 0.85, 0.4)
const PIP_DARK: Color = Color(0.25, 0.22, 0.25)
const HINT_FLAGS: Array[StringName] = [&"hint_antler_lanterns", &"hint_antler_trees", &"hint_antler_ring"]
const HINT_KEYS: Array[StringName] = [&"MAREN_HINT_LANTERNS", &"MAREN_HINT_TREES", &"MAREN_HINT_FIRE_RING"]

## Radius of the antler light (px); smaller while the antlers are dim.
@export var light_radius: float = 84.0
@export var dim_light_radius: float = 48.0

var arena_props: AntlerArena = null
var ring: FireRing = null

var _ad: AntlerData = null
var _room_ready: bool = false
var _queue: Array[Dictionary] = []
var _windup_override: float = -1.0
var _recover_override: float = -1.0
var _pending_roar: bool = false
var _pending_lure: bool = false
var _pending_ring: bool = false
var _lure: bool = false
var _ring_stomp: bool = false
var _snuffed: Array = []
var _prompts: Array = []
var _bolt_left: float = 0.0
var _sweep_angle: float = 0.0
var _stomp_hitbox: HitboxComponent = null
var _hinted: Array[bool] = [false, false, false]


func _ready() -> void:
	super._ready()
	_ad = data as AntlerData
	if _ad == null:
		push_error("AshAntler needs AntlerData.")
		return
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = _ad.stomp_radius
	_stomp_hitbox = HitboxComponent.new()
	_stomp_hitbox.name = "StompHitbox"
	_stomp_hitbox.position = Vector2(0.0, -4.0)
	_stomp_hitbox.collision_layer = 0
	_stomp_hitbox.collision_mask = 8
	_stomp_hitbox.monitoring = false
	_stomp_hitbox.monitorable = false
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.shape = circle
	_stomp_hitbox.add_child(shape)
	add_child(_stomp_hitbox)
	_stomp_hitbox.attacker = self
	_stomp_hitbox.damage = _ad.stomp_damage
	_stomp_hitbox.knockback_force = _boss.slam_knockback


func art_phase() -> int:
	return phase


## Animation for what the states cannot tell apart (SpriteAnimator).
func art_action() -> StringName:
	if current_attack == Attack.CHARGE and state == State.ATTACK:
		return &"charge"
	if current_attack in [Attack.CALL, Attack.BASH] and state in [State.WINDUP, State.ATTACK]:
		return &"roar"
	return &""


func is_feinting() -> bool:
	return _feint


func is_luring() -> bool:
	return _lure


func is_dim() -> bool:
	return effects.has(&"dim")


func is_blazing() -> bool:
	return effects.has(&"blaze")


func queued_moves() -> int:
	return _queue.size()


func get_light_radius() -> float:
	return dim_light_radius if is_dim() else light_radius


## Direction (radians) of the current or last antler sweep.
func get_sweep_angle() -> float:
	return _sweep_angle


func get_ring() -> FireRing:
	return ring if ring != null and is_instance_valid(ring) and not ring.is_queued_for_deletion() else null


func _physics_process(delta: float) -> void:
	if _ad == null:
		return
	if not _room_ready and arena.size != Vector2.ZERO and is_inside_tree():
		_setup_room()
	super._physics_process(delta)
	if is_engaged() and not is_transitioning() and not is_dead():
		_tick_phase(delta)
	var fog: AshFog = _get_fog()
	if fog != null and not is_dead():
		fog.set_light(LIGHT_ID, global_position + LIGHT_OFFSET, get_light_radius())
		fog.thickness_factor = _ad.blaze_fog_thickness if is_blazing() else 1.0
	queue_redraw()


func _tick_phase(delta: float) -> void:
	if loop == null:
		return
	if phase == 1 and loop.is_window_open() and not _snuffed.is_empty() and _all_relit():
		loop.succeed()
	if is_blazing():
		_bolt_left -= delta
		if _bolt_left <= 0.0:
			_bolt_left = _ad.blaze_bolt_interval
			_shoot_bolts()


# --- choosing moves -------------------------------------------------------------------------------

func _process_chase(_delta: float) -> void:
	if not can_see_target(data.detection_radius):
		_walk_to(last_seen_position, _speed())
		return
	if not _queue.is_empty():
		_start_next_queued()
		return
	if _pending_roar:
		_start_roar()
		return
	if _pending_lure:
		_start_lure()
		return
	if _pending_ring:
		_start_ring_stomp()
		return
	var distance: float = global_position.distance_to(target.global_position)
	if _summon_cooldown_left <= 0.0 and get_alive_minions() < _boss.max_minions:
		_start_summon()
	elif distance <= _boss.slam_trigger_range and _slam_cooldown_left <= 0.0:
		_pick_close_move()
	elif distance >= _boss.charge_min_distance and _clear_line_to(target.global_position):
		_pick_far_move()
	else:
		_walk_to(last_seen_position, _speed())


func _pick_close_move() -> void:
	var roll: float = _rng.randf()
	if phase >= 3 and roll < _ad.combo_chance:
		_queue_combo([Attack.BASH, Attack.SLAM, Attack.SLAM, Attack.CHARGE], _ad.phase3_combo_windups)
	elif phase >= 2 and roll < _ad.combo_chance:
		_queue_combo([Attack.SLAM, Attack.SLAM, Attack.CHARGE], _ad.phase2_combo_windups)
	elif phase >= 2 and roll < _ad.combo_chance + _ad.feint_chance:
		_queue_feint()
	else:
		_queue.append({"attack": Attack.BASH if phase >= 3 and _rng.randf() < 0.4 else Attack.SLAM, "windup": -1.0, "feint": false})
	_slam_cooldown_left = _boss.slam_cooldown * _time_factor()
	_start_next_queued()


func _pick_far_move() -> void:
	if phase >= 2 and _rng.randf() < _ad.feint_chance:
		_queue_feint()
	else:
		_queue.append({"attack": Attack.CHARGE, "windup": -1.0, "feint": false})
	_start_next_queued()


## Antlers lowered as for a charge (line, no glint, no sound), a freeze, then a real sweep.
func _queue_feint() -> void:
	_queue.append({"attack": Attack.CHARGE, "windup": -1.0, "feint": true})
	_queue.append({"attack": Attack.SLAM, "windup": _ad.sweep_windup, "feint": false})


func _queue_combo(moves: Array[Attack], windups: PackedFloat32Array) -> void:
	for i: int in moves.size():
		_queue.append({"attack": moves[i], "windup": windups[i] if i < windups.size() else -1.0, "feint": false})


func _start_next_queued() -> void:
	var move: Dictionary = _queue.pop_front()
	_feint = bool(move["feint"])
	_windup_override = float(move["windup"])
	match int(move["attack"]):
		Attack.SLAM:
			_start_slam(false)
		Attack.CHARGE:
			_start_charge()
		Attack.BASH:
			_start_stomp()


# --- moves ----------------------------------------------------------------------------------------

func _start_slam(_combo: bool) -> void:
	current_attack = Attack.SLAM
	_show_slam_telegraph()
	_change_state(State.WINDUP)
	if not _feint:
		EventBus.sfx_requested.emit(_boss.slam_windup_sfx)


func _start_charge() -> void:
	if target == null or not is_instance_valid(target):
		return
	super._start_charge()


func _start_stomp() -> void:
	current_attack = Attack.BASH
	_ring_stomp = false
	var circles: Array[Vector3] = [Vector3(0.0, -4.0, _ad.stomp_radius)]
	_marker.show_circles(circles)
	_change_state(State.WINDUP)
	EventBus.sfx_requested.emit(&"boss_bash_windup")


func _start_roar() -> void:
	_pending_roar = false
	_queue.clear()
	current_attack = Attack.CALL
	_feint = false
	_windup_override = -1.0
	velocity = Vector2.ZERO
	_change_state(State.WINDUP)
	EventBus.sfx_requested.emit(_boss.roar_sfx)


func _start_lure() -> void:
	_pending_lure = false
	_queue.clear()
	_lure = true
	_feint = false
	_windup_override = _ad.lure_windup
	super._start_charge()
	if arena_props != null:
		arena_props.guide = AntlerArena.Guide.TREES
	_show_prompt(self, tr(&"ANTLER_TREE_PROMPT"), _ad.lure_windup + _boss.dash_time)
	_hint_once(1)
	if loop != null:
		loop.open_window()


func _start_ring_stomp() -> void:
	_pending_ring = false
	_queue.clear()
	_start_stomp()
	_ring_stomp = true
	_windup_override = _ad.stomp_windup * 1.5


func _show_slam_telegraph() -> void:
	var toward: Vector2 = global_position.direction_to(target.global_position) if target != null else Vector2.RIGHT
	_sweep_angle = (toward if toward != Vector2.ZERO else Vector2.RIGHT).angle()
	_slam_hitbox.rotation = _sweep_angle
	var half: float = deg_to_rad(_boss.slam_arc_degrees) * 0.5
	_marker.show_sector(_slam_hitbox.position, _boss.slam_radius, _sweep_angle - half, _sweep_angle + half)


func _setup_slam_shape() -> void:
	var half: float = deg_to_rad(_boss.slam_arc_degrees) * 0.5
	var points: PackedVector2Array = [Vector2.ZERO]
	for i: int in SWEEP_POINTS + 1:
		points.append(Vector2.from_angle(lerpf(-half, half, float(i) / SWEEP_POINTS)) * _boss.slam_radius)
	var sector: ConvexPolygonShape2D = ConvexPolygonShape2D.new()
	sector.points = points
	(_slam_hitbox.get_node("CollisionShape2D") as CollisionShape2D).shape = sector


func _windup_time() -> float:
	if _windup_override >= 0.0:
		return _windup_override * (1.0 if _lure else _time_factor())
	match current_attack:
		Attack.SLAM:
			return _ad.sweep_windup * _time_factor()
		Attack.BASH:
			return _ad.stomp_windup * _time_factor()
		Attack.CALL:
			return _ad.roar_time
	return super._windup_time()


## The roar and the call are not hits: no glint before them.
func _current_windup() -> float:
	if current_attack == Attack.CALL or current_attack == Attack.SUMMON:
		return INF
	return _windup_time()


func _process_attack(delta: float) -> void:
	match state:
		State.WINDUP:
			velocity = Vector2.ZERO
			# The lure charge follows Maren until the glint: then it is committed.
			if _lure and current_attack == Attack.CHARGE and _windup_time() - _state_time > AttackGlint.LEAD:
				_aim_charge()
			if _state_time >= _windup_time():
				if _feint:
					_end_feint()
				else:
					_release_attack()
			return
		State.RECOVER:
			velocity = Vector2.ZERO
			var wait: float = _recover_override if _recover_override >= 0.0 else _boss.attack_recover_time * _time_factor()
			if not _queue.is_empty() and _recover_override < 0.0:
				wait = minf(wait, _ad.combo_gap)
			if _state_time >= wait:
				_recover_override = -1.0
				current_attack = Attack.NONE
				_change_state(State.CHASE)
			return
	super._process_attack(delta)


func _aim_charge() -> void:
	if target == null or not is_instance_valid(target):
		return
	var toward: Vector2 = global_position.direction_to(target.global_position)
	if toward == Vector2.ZERO:
		return
	_charge_direction = toward
	var from: Vector2 = global_position + Vector2(0, -6)
	var to: Vector2 = from + _charge_direction * CHARGE_LINE_RANGE
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, WORLD_MASK, [get_rid()]))
	if not hit.is_empty():
		to = hit["position"]
	_charge_line.points = PackedVector2Array([Vector2(0, -6), to - global_position])


func _end_feint() -> void:
	_cancel_attack()
	current_attack = Attack.NONE
	_feint = false
	_recover_override = _ad.feint_hold
	_change_state(State.RECOVER)


func _release_attack() -> void:
	_windup_override = -1.0
	match current_attack:
		Attack.BASH:
			_marker.clear()
			_stomp_hitbox.activate(SLAM_ACTIVE_TIME)
			EventBus.sfx_requested.emit(&"antler_stomp")
			if _ring_stomp:
				_ring_stomp = false
				_spawn_fire_ring()
			_change_state(State.ATTACK)
		Attack.CALL:
			_snuff_lanterns()
			_change_state(State.RECOVER)
			_recover_override = 0.3
		_:
			super._release_attack()


func _after_move(delta: float) -> void:
	if state == State.ATTACK and current_attack == Attack.CHARGE:
		for i: int in get_slide_collision_count():
			var tree: DeadTree = get_slide_collision(i).get_collider() as DeadTree
			if tree != null and tree.standing:
				_hit_tree(tree)
				return
	super._after_move(delta)


func _hit_tree(tree: DeadTree) -> void:
	_body_hitbox.deactivate()
	velocity = Vector2.ZERO
	tree.fall(_charge_direction)
	var was_lure: bool = _lure
	_end_lure()
	boss_stun(_ad.tree_stun)
	if was_lure and loop != null:
		loop.succeed()


func _end_charge(hit_wall: bool) -> void:
	if _lure:
		# Missed every tree: it turns and charges again at once.
		_end_lure()
		_body_hitbox.deactivate()
		velocity = Vector2.ZERO
		if loop != null:
			loop.fail_now()
		_queue.push_front({"attack": Attack.CHARGE, "windup": _boss.windup_time * 0.7, "feint": false})
		_recover_override = 0.15
		_change_state(State.RECOVER)
		return
	if hit_wall:
		super._end_charge(true)
		return
	_body_hitbox.deactivate()
	velocity = Vector2.ZERO
	_change_state(State.RECOVER)


func _end_lure() -> void:
	_lure = false
	if arena_props != null:
		arena_props.guide = AntlerArena.Guide.NONE
	_clear_prompts()


func _cancel_attack() -> void:
	super._cancel_attack()
	if _stomp_hitbox != null:
		_stomp_hitbox.deactivate()
	if _lure:
		_end_lure()


## Charges aim through the dry trees (they are what Maren lures it into).
func _clear_line_to(point: Vector2) -> bool:
	var exclude: Array[RID] = [get_rid()]
	if arena_props != null:
		exclude.append_array(arena_props.tree_rids())
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position + EYE_OFFSET, point + EYE_OFFSET, WORLD_MASK, exclude)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _speed_factor() -> float:
	return super._speed_factor() * (_ad.dim_speed_factor if is_dim() else 1.0)


func _damage_factor() -> float:
	return _ad.dim_damage_factor if is_dim() else 1.0


func _update_tint() -> void:
	super._update_tint()
	if _sprite.modulate == PHASE2_COLOR or _sprite.modulate == Color.WHITE:
		if is_dim():
			_sprite.modulate = DIM_TINT
		elif is_blazing():
			_sprite.modulate = BLAZE_TINT_ART if ArtStyle.use_new and ArtStyle.version >= 2 else BLAZE_TINT


func _prepare_minion(minion: Enemy) -> void:
	var wolf: AshWolf = minion as AshWolf
	if wolf != null:
		wolf.pack_slot = get_alive_minions() % AshWolf.SLOT_ANGLES.size()


# --- loops ----------------------------------------------------------------------------------------

func _on_loop_cycle_started() -> void:
	if phase == 2 and arena_props != null and arena_props.standing_trees().size() < _ad.min_standing_trees:
		arena_props.raise_trees()


func _on_loop_window_due() -> void:
	match phase:
		1:
			_pending_roar = true
		2:
			_pending_lure = true
		3:
			_pending_ring = true


func _on_loop_window_closed(succeeded: bool) -> void:
	match phase:
		1:
			_clear_prompts()
			if arena_props != null:
				arena_props.guide = AntlerArena.Guide.NONE
			_snuffed.clear()
			if succeeded:
				EventBus.sfx_requested.emit(&"antler_dim")
				effects.add(&"dim", _ad.dim_time)
				drop_armor(_ad.dim_time)
			elif arena_props != null and arena_props.dark_lanterns().size() >= _ad.blaze_at_out:
				EventBus.sfx_requested.emit(&"antler_blaze")
				effects.add(&"blaze", _ad.blaze_time)
				_bolt_left = 0.5
		2:
			_end_lure()
		3:
			_clear_prompts()
			if succeeded:
				drop_armor(_ad.ring_armor_time)
				EventBus.sfx_requested.emit(&"antler_dim")


func _enter_phase(number: int) -> void:
	_queue.clear()
	_pending_roar = false
	_pending_lure = false
	_pending_ring = false
	_end_lure()
	_snuffed.clear()
	if arena_props != null:
		arena_props.guide = AntlerArena.Guide.NONE
		if number == 2:
			arena_props.raise_trees()
	_hinted = [false, false, false]


func _snuff_lanterns() -> void:
	if arena_props == null:
		return
	_snuffed.clear()
	_clear_prompts()
	var window: float = _boss.phases[0].loop_window
	for lantern: Lantern in arena_props.snuff(_ad.lanterns_per_roar, _rng):
		_snuffed.append(lantern)
		_show_prompt(lantern, tr(&"ANTLER_LANTERN_PROMPT"), window)
	arena_props.guide = AntlerArena.Guide.LANTERNS
	_hint_once(0)
	if loop != null:
		loop.window_length = window
		loop.open_window()


func _all_relit() -> bool:
	for lantern: Variant in _snuffed:
		if is_instance_valid(lantern) and not (lantern as Lantern).is_lit:
			return false
	return true


func _spawn_fire_ring() -> void:
	if target == null or not is_instance_valid(target):
		return
	ring = FireRing.new()
	ring.player = target
	ring.attacker = self
	ring.speed = _ad.ring_speed
	ring.band = _ad.ring_band
	ring.damage = _ad.ring_damage
	ring.island_radius = _ad.island_radius
	ring.max_radius = maxf(arena.size.x, arena.size.y) if arena.size != Vector2.ZERO else 240.0
	if arena_props != null:
		ring.island_source = arena_props.lit_spots
	get_parent().add_child(ring)
	ring.global_position = global_position
	ring.ended.connect(_on_ring_ended)
	_show_prompt(target, tr(&"ANTLER_RING_PROMPT"), 2.5)
	_hint_once(2)
	if loop != null:
		loop.window_length = ring.max_radius / maxf(_ad.ring_speed, 1.0) + 0.5
		loop.open_window()


func _on_ring_ended(hit: bool) -> void:
	ring = null
	if is_dead() or loop == null or phase != 3:
		return
	if hit:
		GameState.freeze_warmth(_ad.warmth_freeze_time)
		loop.fail_now()
	else:
		loop.succeed()


func _shoot_bolts() -> void:
	if target == null or not is_instance_valid(target):
		return
	EventBus.sfx_requested.emit(&"wisp_spit")
	var from: Vector2 = global_position + LIGHT_OFFSET
	var aim: Vector2 = ThrownRock.aim_at(from, target, EMBER_DATA.projectile_speed, 0.2)
	for i: int in 3:
		var bolt: ThrownRock = EMBER_SCENE.instantiate() as ThrownRock
		bolt.modulate = EMBER_TINT
		get_parent().add_child(bolt)
		bolt.launch(from, aim.rotated(deg_to_rad(_ad.blaze_bolt_spread_degrees) * float(i - 1)), EMBER_DATA, self)


func _show_prompt(over: Node2D, line: String, seconds: float) -> void:
	_prompts.append(WorldText.over(over, line, PROMPT_COLOR, seconds, true))


func _clear_prompts() -> void:
	for prompt: Variant in _prompts:
		if is_instance_valid(prompt):
			(prompt as Node).queue_free()
	_prompts.clear()


## Maren's hint the first time each loop shows itself (once per save).
func _hint_once(index: int) -> void:
	if index < 0 or index >= HINT_FLAGS.size() or _hinted[index]:
		return
	_hinted[index] = true
	MarenHint.once(target, HINT_FLAGS[index], HINT_KEYS[index])


# --- room -----------------------------------------------------------------------------------------

func _setup_room() -> void:
	_room_ready = true
	arena_props = AntlerArena.new()
	arena_props.name = "AntlerArena"
	arena_props.boss = self
	var level: Level = SceneRouter.get_current_level()
	arena_props.player = target if target != null else (level.get_player() if level != null else null)
	arena_props.fog = _get_fog()
	arena_props.light_radius = _ad.lantern_light_radius
	get_parent().add_child(arena_props)
	arena_props.build(arena, _ad.lanterns, _ad.dead_trees)


## Lantern pips over its head: how many of the six still burn (phase 1).
func _draw() -> void:
	if arena_props == null or phase != 1 or not is_engaged():
		return
	var lanterns: Array[Lantern] = arena_props.get_lanterns()
	var width: float = float(lanterns.size() - 1) * 6.0
	for i: int in lanterns.size():
		draw_circle(Vector2(-width * 0.5 + i * 6.0, -58.0), 2.0, PIP_LIT if lanterns[i].is_lit else PIP_DARK)


func _record_kill() -> bool:
	var first: bool = GameState.record_antler_kill(_boss.first_kill_letter_key)
	if first and _ad != null:
		WorldProp.give_grants(_ad.first_kill_grants)
	return first


func _on_died() -> void:
	_queue.clear()
	_end_lure()
	_clear_prompts()
	if get_ring() != null:
		ring.queue_free()
	var fog: AshFog = _get_fog()
	if fog != null:
		fog.set_light(LIGHT_ID, Vector2.ZERO, 0.0)
		fog.thickness_factor = 1.0
	if arena_props != null:
		arena_props.guide = AntlerArena.Guide.NONE
		arena_props.light_all()
	super._on_died()
	if _ad != null and _ad.death_line_key != &"":
		EventBus.toast_requested.emit(tr(_ad.death_line_key))


func _get_fog() -> AshFog:
	# Not typed AshForest: that class loads this very scene, and opening the boss alone (F6) broke.
	var forest: Node = SceneRouter.get_current_level()
	return forest.call(&"get_fog") as AshFog if forest != null and forest.is_ancestor_of(self) and forest.has_method(&"get_fog") else null
