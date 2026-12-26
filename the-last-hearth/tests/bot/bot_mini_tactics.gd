extends RefCounted
## Mini-boss tactics shared by the mini-boss bot (mini_boss_fighter.gd) and the playtest bot
## (bot_player.gd, C4: the bot walks the floors and meets the mini-bosses on its way). Acts only
## through BotInput like a player:
##   - dodge a real attack about 0.15 s before it lands (after the glint, style's reaction and dodge
##     chance); feints fool the style FEINT_DODGE of the time; sidestep thrown rocks and hatchlings;
##   - loop windows (style's LOOP_PLAY chance): cut the snagged whip; cut the main fuse (else the
##     nearest side fuse, else walk out of the blast); Armor Break the flipped Brood Mother's belly;
##   - hit called miners / hatchlings / eggs that are close, else the mini-boss.
## Loaded at runtime (never preloaded by a SceneTree script: it types game classes).

const ARRIVE: float = 7.0
const REPATH_TIME: float = 0.4
const DODGE_BEFORE_HIT: float = 0.15
const ROCK_DODGE_AT: float = 0.2
const FEINT_DODGE: Dictionary = {&"good": 0.1, &"normal": 0.6, &"poor": 1.0}
const LOOP_PLAY: Dictionary = {&"good": 0.95, &"normal": 0.75, &"poor": 0.45}

## D1: guard, parry, dodge, lantern, skills against creatures with a MoveRunner.
var reflex: RefCounted = null
## D2: finishers and specials (bot_weapons.gd).
var weapons: RefCounted = null
var dodges: int = 0
var feints_dodged: int = 0
## Seconds of fighting (advanced by step); reaction times are measured on it.
var time: float = 0.0

var _input: RefCounted = null
var _rng: RandomNumberGenerator = null
var _style: Dictionary = {}
var _style_name: StringName = &"normal"
var _rocks_seen: Dictionary = {}
var _seen_windup: Dictionary = {}
var _windup_serial: int = 0
var _was_winding: bool = false
var _last_swing: float = 0.0
var _plan_roll: float = 0.0
var _plan_roll_at: float = -99.0
var _hatch_dodged: Dictionary = {}
var _lines_seen: Dictionary = {}
var _marks_seen: Dictionary = {}
var _marks_way: Dictionary = {}
var _path: PackedVector2Array = PackedVector2Array()
var _path_goal: Vector2 = Vector2.INF
var _path_age: float = 0.0
var _last_pos: Vector2 = Vector2.INF
var _still: float = 0.0
var _unstick: float = 0.0
var _unstick_dir: Vector2 = Vector2.ZERO
var _page_seen: float = 0.0


var _share_tap: float = 0.0


func _init(input_ref: RefCounted, rng_ref: RandomNumberGenerator, style: Dictionary, style_name: StringName) -> void:
	_input = input_ref
	_rng = rng_ref
	_style = style
	_style_name = style_name
	reflex = (load("res://tests/bot/bot_reflex.gd") as GDScript).new(input_ref, rng_ref, style, style_name)
	weapons = (load("res://tests/bot/bot_weapons.gd") as GDScript).new(input_ref, rng_ref, {&"good": 0.9, &"normal": 0.65, &"poor": 0.3}.get(style_name, 0.65))


## One frame of fighting `boss` (a mini-boss Enemy).
func step(level: Node, player: Player, boss: Enemy, delta: float) -> void:
	time += delta
	weapons.call(&"keep", player, delta)
	if bool(reflex.call(&"think", player, func(to: Vector2) -> void: walk(level, player, to, delta), delta)):
		return
	if boss.moves == null and dodge(player, boss) or dodge_hatchling(player) or dodge_root_line(player) or dodge_wave(player) or leave_marked_ground(player):
		return
	if boss is TheBreath and (boss as TheBreath).is_hungry():
		_share_fire(level, player, boss as TheBreath, delta)
		return
	if _warm_up(level, player, boss, delta):
		return
	if follows_plan() and loop_move(level, player, boss, delta):
		return
	var other: Node2D = nearest_other(player, boss)
	if other is ShieldGuard and other.global_position.distance_to(player.global_position) < 60.0 and _flank(level, player, other as Enemy, delta):
		return
	if other != null and other.global_position.distance_to(player.global_position) < 60.0:
		hit(level, player, other, delta, boss)
		return
	hit(level, player, boss, delta, boss)


## D4: hurt, she goes to a fire that still has warmth for her (WarmSpot) and stands by it.
func _warm_up(level: Node, player: Player, boss: Enemy, delta: float) -> bool:
	if player.get_health().current_health > maxi(3, player.get_max_health() / 2):
		return false
	var fires: Array[Node2D] = []
	for node: Node in player.get_tree().get_nodes_in_group(WarmSpot.GROUP):
		var fire: WarmSpot = node as WarmSpot
		if not fire.spent and fire.global_position.distance_to(player.global_position) < 330.0 and fire.global_position.distance_to(boss.global_position) > 50.0:
			fires.append(fire)
	var warm: Node2D = _nearest(player, fires)
	if warm == null:
		return false
	if not (warm as WarmSpot).is_near(player) or warm.global_position.distance_to(player.global_position) > WarmSpot.REACH - 6.0:
		walk(level, player, warm.global_position + warm.global_position.direction_to(player.global_position) * 14.0, delta)
	else:
		_input.call(&"stop")
	return true


func follows_plan() -> bool:
	if time - _plan_roll_at > 3.0:
		_plan_roll_at = time
		_plan_roll = _rng.randf()
	return _plan_roll < float(LOOP_PLAY.get(_style_name, 0.75))


func loop_move(level: Node, player: Player, boss: Enemy, delta: float) -> bool:
	if boss is HollowForeman and _foreman_loop(level, player, boss as HollowForeman, delta):
		return true
	if boss is HollowDemolisher and _kick_a_keg(level, player, boss as HollowDemolisher, delta):
		return true
	if boss is AshAlpha:
		var alpha: AshAlpha = boss as AshAlpha
		if alpha.is_ring_up():
			var wolf: Node2D = _nearest(player, alpha.ring.get_wolves())
			if wolf != null:
				hit(level, player, wolf, delta, boss)
				return true
	elif boss is ElderRoot:
		var heart: HeartRoot = (boss as ElderRoot).get_lit_heart()
		if heart != null:
			hit(level, player, heart, delta, boss)
			return true
	elif boss is MotherWisp:
		return _mother_loop(level, player, boss as MotherWisp, delta)
	elif boss is LampSnuffer:
		var snuffer: LampSnuffer = boss as LampSnuffer
		if snuffer.state in [Enemy.State.STUNNED, Enemy.State.RECOVER] or snuffer.global_position.distance_to(player.global_position) < 44.0:
			return false
		var dark: Array[Lantern] = []
		dark.assign(snuffer.get_posts().filter(func(post: LampPost) -> bool: return not post.is_lit and post.smoke_left <= 0.0))
		return _light_nearest(level, player, dark, delta)
	elif boss is GuardCaptain:
		return _captain_loop(level, player, boss as GuardCaptain, delta)
	elif boss is NameScribe:
		return _scribe_loop(level, player, boss as NameScribe, delta)
	elif boss is BlindLibrarian:
		return _librarian_loop(level, player, boss as BlindLibrarian, delta)
	elif boss is HollowCelebrant:
		return _celebrant_loop(level, player, boss as HollowCelebrant, delta)
	elif boss is TheBreath:
		return _breath_loop(level, player, boss as TheBreath, delta)
	elif boss is AshAntler:
		return _antler_loop(level, player, boss as AshAntler, delta)
	elif boss is BroodMother:
		var brood: BroodMother = boss as BroodMother
		if brood.flipped_over:
			hit(level, player, brood, delta, boss)
			return true
		var egg: Node2D = _nearest(player, brood.get_eggs())
		if egg != null and egg.global_position.distance_to(player.global_position) < 70.0:
			hit(level, player, egg, delta, boss)
			return true
	return false


## D3 Guard-Captain: while the gate is up, a turned blow opens it (bot_reflex) or a walk round him.
func _captain_loop(level: Node, player: Player, boss: GuardCaptain, delta: float) -> bool:
	if not boss.is_shield_up() or boss.state in [Enemy.State.WINDUP, Enemy.State.ATTACK]:
		return false
	if not _flank(level, player, boss, delta):
		hit(level, player, boss, delta, boss)
	return true


## D3 Blind Librarian: with her at a distance, a bell nearby rings her away from Maren; twice.
func _librarian_loop(level: Node, player: Player, boss: BlindLibrarian, delta: float) -> bool:
	if boss.is_open() or boss.get_move() == &"to_bell" or boss.crack.habits.is_wary(&"bell"):
		return false
	if boss.global_position.distance_to(player.global_position) < 60.0:
		return false
	var ready: Array[Node2D] = []
	for bell: LibraryBell in boss.get_bells():
		if bell.can_ring() and bell.global_position.distance_to(player.global_position) < 110.0:
			ready.append(bell)
	var bell: Node2D = _nearest(player, ready)
	if bell == null:
		return false
	hit(level, player, bell, delta, boss)
	return true


## D3 Hollow Celebrant: a keeper who is awake first (freed, he takes cover away from him); hit him while
## he reads or drinks; stand in a freed flame with two marks; strike the pillars in the order they shone.
func _celebrant_loop(level: Node, player: Player, boss: HollowCelebrant, delta: float) -> bool:
	if boss.rite == null:
		return false
	# Never with the ring at her back: two steps toward the middle.
	if RiteCircle.depth(player.global_position - boss.rite.global_position) > -24.0 and boss.rite.is_arc_held(RiteCircle.arc_at(player.global_position - boss.rite.global_position)):
		walk(level, player, boss.rite.global_position, delta)
		return true
	if boss.is_answer_time():
		var pillar: NamePillar = boss.chant.next_pillar()
		if pillar != null:
			hit(level, player, pillar, delta, boss)
			return true
	if boss.is_reading() and boss.global_position.distance_to(player.global_position) < 150.0:
		hit(level, player, boss, delta, boss)
		return true
	if boss.marks != null and is_instance_valid(boss.marks) and boss.marks.marks >= 2:
		var light: Vector2 = boss.rite.nearest_light(player.global_position)
		if light != Vector2.INF:
			if light.distance_to(player.global_position) > RiteCircle.LIGHT_RADIUS - 10.0:
				walk(level, player, light + light.direction_to(boss.rite.global_position) * 14.0, delta)
			else:
				_input.call(&"stop")
			return true
	var keeper: Node2D = _nearest(player, boss.rite.awake())
	if keeper != null and boss.state != Enemy.State.STUNNED and keeper.global_position.distance_to(player.global_position) < 170.0:
		hit(level, player, keeper, delta, boss)
		return true
	return false


## D4 the Breath: into the light where a name is being called; away from its mouth while it breathes in.
func _breath_loop(level: Node, player: Player, boss: TheBreath, delta: float) -> bool:
	var calls: Array[Node2D] = []
	for node: Node in player.get_tree().get_nodes_in_group(&"name_calls"):
		if (node as NameCall).is_waiting():
			calls.append(node as Node2D)
	var call_light: Node2D = _nearest(player, calls)
	if call_light != null:
		walk(level, player, call_light.global_position, delta)
		return true
	if boss.get_move() == &"inhale" and boss.global_position.distance_to(player.global_position) < 130.0:
		_input.call(&"move", player.global_position - boss.global_position)
		return true
	return false


## Its last phase: go to it and share it out, piece by piece.
func _share_fire(level: Node, player: Player, boss: TheBreath, delta: float) -> void:
	if boss.global_position.distance_to(player.global_position) > TheBreath.SHARE_REACH - 14.0:
		walk(level, player, boss.global_position, delta)
		return
	_input.call(&"stop")
	_share_tap -= delta
	if boss.can_be_shared() and _share_tap <= 0.0:
		_share_tap = 0.4
		_input.call(&"tap", &"interact")


## A ring of ash or fire about to pass over Maren: roll through it (style's dodge chance per ring).
func dodge_wave(player: Player) -> bool:
	for node: Node in player.get_tree().get_nodes_in_group(&"ash_waves"):
		var wave: AshWave = node as AshWave
		var gap: float = wave.global_position.distance_to(player.global_position) - wave.radius
		if wave.has_met() or gap < 0.0 or gap > 16.0:
			continue
		var id: int = wave.get_instance_id()
		if not _marks_seen.has(id):
			_marks_seen[id] = 1.0 if _rng.randf() < float(_style["dodge"]) else 0.0
		if float(_marks_seen[id]) <= 0.0:
			continue
		_marks_seen[id] = 0.0
		_input.call(&"move", wave.global_position - player.global_position)
		_input.call(&"tap", &"dodge")
		dodges += 1
		return true
	return false


## Walks round a shield (not through it). False = already past its edge: hit away.
func _flank(level: Node, player: Player, holder: Enemy, delta: float) -> bool:
	var facing: Vector2 = holder.get_facing()
	var from: Vector2 = holder.global_position.direction_to(player.global_position)
	if absf(facing.angle_to(from)) > GuardCaptain.BLOCK_ANGLE + 0.2 or holder.is_stunned():
		return false
	var side: float = signf(facing.angle_to(from))
	var edge: Vector2 = holder.global_position + facing.orthogonal() * (side if side != 0.0 else 1.0) * 26.0
	walk(level, player, edge if player.global_position.distance_to(edge) > 10.0 else holder.global_position - facing * 20.0, delta)
	return true


## Name-Scribe: the book while he reads, a marked round when it is too late for that. D3: the weapon in
## her hand is on his page: change it.
func _scribe_loop(level: Node, player: Player, boss: NameScribe, delta: float) -> bool:
	var held: WeaponData = GameState.get_active_weapon()
	if boss.page != &"" and held != null and boss.page == held.id and GameState.second_weapon != null and not player.get_attack().is_swinging():
		_page_seen += delta
		if _page_seen > 1.0 + float(_style["react"]) and not boss.crack.habits.is_wary(&"swap"):
			_page_seen = 0.0
			_input.call(&"tap", &"swap_weapon")
			return true
	else:
		_page_seen = 0.0
	if not boss.is_reading() or boss.book == null or not is_instance_valid(boss.book):
		return false
	var left: float = NameScribe.READ_TIME - float(boss.get(&"_state_time")) if boss.state == Enemy.State.ATTACK else NameScribe.READ_TIME
	if left < 0.9 and boss.book.hits < boss.book.hits_needed - 1 and boss.blast != null and is_instance_valid(boss.blast):
		var spot: Vector2 = boss.blast.safe_spots[0]
		for safe: Vector2 in boss.blast.safe_spots:
			if safe.distance_to(player.global_position) < spot.distance_to(player.global_position):
				spot = safe
		walk(level, player, spot, delta)
		return true
	hit(level, player, boss.book, delta, boss)
	return true


## C6: letters of ash and burning floor: walk off them once seen (the style's reaction time).
func leave_marked_ground(player: Player) -> bool:
	for group: StringName in [&"ash_glyphs", &"rite_fires"]:
		for node: Node in player.get_tree().get_nodes_in_group(group):
			var spot: Node2D = node as Node2D
			var gap: float = spot.global_position.distance_to(player.global_position)
			if gap > float(spot.get(&"radius")) + 4.0 or (spot is AshGlyph and not (spot as AshGlyph).is_real):
				continue
			var id: int = spot.get_instance_id()
			if not _marks_seen.has(id):
				_marks_seen[id] = time if _rng.randf() < maxf(float(_style["dodge"]), 0.5) else INF
			if time - float(_marks_seen[id]) < float(_style["react"]):
				continue
			if not _marks_way.has(id):
				_marks_way[id] = _way_out(player, group, float(spot.get(&"radius")) + 10.0)
			_input.call(&"move", _marks_way[id])
			return true
	return false


## The way that leaves this mark without stepping into the one beside it, chosen once per mark (a
## new choice every frame just shook her on the spot).
func _way_out(player: Player, group: StringName, stride: float) -> Vector2:
	var best: Vector2 = Vector2.RIGHT
	var best_room: float = -INF
	var space: PhysicsDirectSpaceState2D = player.get_world_2d().direct_space_state
	for step: int in 8:
		var way: Vector2 = Vector2.RIGHT.rotated(TAU * float(step) / 8.0)
		var there: Vector2 = player.global_position + way * stride
		var room: float = _rng.randf() * 4.0
		if not space.intersect_ray(PhysicsRayQueryParameters2D.create(player.global_position, there, 1)).is_empty():
			room -= 100.0
		for node: Node in player.get_tree().get_nodes_in_group(group):
			var mark: Node2D = node as Node2D
			room += minf(mark.global_position.distance_to(there) - float(mark.get(&"radius")), 0.0)
		if room > best_room:
			best_room = room
			best = way
	return best


## Walks to the nearest of these dark lamps and lights it. False when there is none.
func _light_nearest(level: Node, player: Player, dark: Array[Lantern], delta: float) -> bool:
	var lamp: Lantern = null
	for one: Lantern in dark:
		if lamp == null or one.global_position.distance_to(player.global_position) < lamp.global_position.distance_to(player.global_position):
			lamp = one
	if lamp == null:
		return false
	if player.global_position.distance_to(lamp.global_position) > 17.0:
		walk(level, player, lamp.global_position + lamp.global_position.direction_to(player.global_position) * 11.0, delta)
	else:
		_input.call(&"stop")
		_input.call(&"tap", &"interact")
	return true


## D2 Mother Wisp: a child near → wait beside a burning lamp until it sleeps; no lamp burns → light one.
func _mother_loop(level: Node, player: Player, boss: MotherWisp, delta: float) -> bool:
	if boss.get_children_near().is_empty() or boss.state == Enemy.State.STUNNED:
		return false
	var lit: Lantern = null
	var dark: Array[Lantern] = []
	for node: Node in player.get_tree().get_nodes_in_group(&"lanterns"):
		var lamp: Lantern = node as Lantern
		if lamp.coal_cost > 0:
			continue
		if not lamp.is_lit:
			dark.append(lamp)
		elif lit == null or lamp.global_position.distance_to(player.global_position) < lit.global_position.distance_to(player.global_position):
			lit = lamp
	if lit == null:
		return _light_nearest(level, player, dark, delta)
	if lit.global_position.distance_to(player.global_position) > 40.0:
		walk(level, player, lit.global_position + lit.global_position.direction_to(player.global_position) * 30.0, delta)
		return true
	return false


## D2 Ash Antler: roll through the fire ring; keep at least two lamps burning.
func _antler_loop(level: Node, player: Player, boss: AshAntler, delta: float) -> bool:
	var ring: FireRing = boss.get_ring()
	if ring != null:
		var gap: float = ring.global_position.distance_to(player.global_position) - ring.radius
		if gap > 0.0 and gap < 14.0 and not ring.is_on_island(player.global_position):
			_input.call(&"move", ring.global_position - player.global_position)
			_input.call(&"tap", &"dodge")
			return true
	# D3: hurt, she goes to a lamp that still has warmth for her.
	if boss.arena_props != null and player.get_health().current_health <= maxi(3, player.get_max_health() / 2):
		var lamps: Array[Node2D] = []
		lamps.assign(boss.arena_props.warm_lamps())
		var warm: Node2D = _nearest(player, lamps)
		if warm != null:
			if warm.global_position.distance_to(player.global_position) > AntlerArena.WARM_REACH - 6.0:
				walk(level, player, warm.global_position + warm.global_position.direction_to(player.global_position) * 16.0, delta)
				return true
			if boss.global_position.distance_to(player.global_position) > 70.0:
				_input.call(&"stop")
				return true
	if boss.arena_props == null or boss.arena_props.lit_lanterns().size() >= 2 or boss.state == Enemy.State.STUNNED:
		return false
	return _light_nearest(level, player, boss.arena_props.dark_lanterns(), delta)


## D1 Hollow Foreman: the coal carriers first, then the furnace while it stands open, then the workers
## who shield him (freeing them makes him waver); else the man himself.
func _foreman_loop(level: Node, player: Player, boss: HollowForeman, delta: float) -> bool:
	if boss.furnace != null and is_instance_valid(boss.furnace) and boss.is_loading():
		hit(level, player, boss.furnace, delta, boss)
		return true
	var carrier: Node2D = _nearest(player, boss.get_carriers())
	if carrier != null and carrier.global_position.distance_to(player.global_position) < 140.0:
		hit(level, player, carrier, delta, boss)
		return true
	var shield: Node2D = _nearest(player, boss.guards_toward(player.global_position))
	if shield != null:
		hit(level, player, shield, delta, boss)
		return true
	return false


## A keg lying between them is Maren's shot: get behind it and strike.
func _kick_a_keg(level: Node, player: Player, boss: HollowDemolisher, delta: float) -> bool:
	if boss.crack != null and boss.crack.habits.is_wary(&"blast"):
		return false
	for keg: PowderKeg in boss.get_kegs():
		var to_boss: Vector2 = keg.global_position.direction_to(boss.global_position)
		if keg.is_lit() or keg.global_position.distance_to(boss.global_position) > 110.0 or keg.global_position.distance_to(player.global_position) > 60.0:
			continue
		var spot: Vector2 = keg.global_position - to_boss * 14.0
		if player.global_position.distance_to(spot) > 7.0:
			walk(level, player, spot, delta)
		else:
			_input.call(&"stop")
			_swing_at(player, boss.global_position, keg, boss)
		return true
	return false


## Walks into reach of `target` (or `at`) and swings; Armor Break on armoured targets when ready.
func hit(level: Node, player: Player, target: Node2D, delta: float, boss: Enemy, at: Vector2 = Vector2.INF) -> void:
	var spot: Vector2 = target.global_position if at == Vector2.INF else at
	var reach: float = GameState.get_active_weapon().get_reach() * 0.85
	var d: float = player.global_position.distance_to(spot)
	if target == boss and boss.moves == null and boss.state == Enemy.State.WINDUP and d < 70.0:
		_input.call(&"move", player.global_position - boss.global_position)
		return
	if d > reach:
		_input.call(&"point_world", spot + Vector2(0, -6))
		if at != Vector2.INF or not bool(weapons.call(&"think", player, target)):
			walk(level, player, spot, delta)
		return
	_input.call(&"stop")
	_swing_at(player, spot, target, boss)


func _swing_at(player: Player, at: Vector2, target: Node2D, boss: Enemy) -> void:
	var aim: Vector2 = at + Vector2(0, -6) + Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * float(_style["aim_error"])
	_input.call(&"point_world", aim)
	var weapon: WeaponData = GameState.get_active_weapon()
	if bool(weapons.call(&"think", player, target)):
		return
	if time - _last_swing >= weapon.get_first_step_time() + 0.02:
		_input.call(&"tap", &"attack")
		_last_swing = time


func dodge(player: Player, boss: Enemy) -> bool:
	# The Demolisher's throws are dodged as rocks; only its kick is dodged here.
	var winding: bool = boss.state == Enemy.State.WINDUP and (not boss is HollowDemolisher or bool(boss.get(&"_kicking")))
	if winding and not _was_winding:
		_windup_serial += 1
		var feint: bool = boss.has_method(&"is_feinting") and bool(boss.call(&"is_feinting"))
		var will: bool = _rng.randf() < float(_style["dodge"])
		if feint:
			will = will and _rng.randf() < float(FEINT_DODGE.get(_style_name, 0.6))
		_seen_windup[_windup_serial] = {"at": time, "will": will, "done": false, "feint": feint}
	_was_winding = winding
	if not winding:
		return false
	var w: Dictionary = _seen_windup.get(_windup_serial, {})
	if w.is_empty() or w["done"] or not w["will"]:
		return false
	var danger: float = 200.0 if boss is BroodMother else 120.0
	if boss.global_position.distance_to(player.global_position) > danger:
		return false
	var glint_seen: bool = boss.glint != null and boss.glint.is_showing()
	if glint_seen and not w.has("glint_at"):
		w["glint_at"] = time
	var glint_due: bool = w.has("glint_at") and time - float(w["glint_at"]) >= AttackGlint.LEAD - DODGE_BEFORE_HIT
	if time - float(w["at"]) < float(_style["react"]) or not (glint_due or bool(w["feint"]) and time - float(w["at"]) > 0.5):
		return false
	w["done"] = true
	dodges += 1
	if w["feint"]:
		feints_dodged += 1
	var to_player: Vector2 = player.global_position - boss.global_position
	var side: Vector2 = to_player.orthogonal().normalized() * (1.0 if _rng.randf() < 0.5 else -1.0)
	var dir: Vector2 = side if boss is BroodMother else (side + to_player.normalized()).normalized()
	_input.call(&"move", dir)
	_input.call(&"tap", &"dodge")
	return true


## A swelling hatchling next to Maren: roll away after the glint (style's dodge chance).
func dodge_hatchling(player: Player) -> bool:
	for enemy: Node in player.get_tree().get_nodes_in_group(&"enemies"):
		if not enemy is CoalHatchling or (enemy as Enemy).state != Enemy.State.WINDUP:
			continue
		var id: int = enemy.get_instance_id()
		if not _hatch_dodged.has(id):
			_hatch_dodged[id] = _rng.randf() < float(_style["dodge"])
		var young: Enemy = enemy as Enemy
		if not bool(_hatch_dodged[id]) or not young.glint.is_showing() or young.global_position.distance_to(player.global_position) > 40.0:
			continue
		_hatch_dodged[id] = false
		_input.call(&"move", player.global_position - young.global_position)
		_input.call(&"tap", &"dodge")
		dodges += 1
		return true
	return false


## The Elder's chasing roots: a marked spot under Maren about to burst → roll across the line
## (it turns slowly, so a sidestep loses it). Style's dodge chance per line.
func dodge_root_line(player: Player) -> bool:
	for node: Node in player.get_tree().get_nodes_in_group(&"root_lines"):
		var line: RootLine = node as RootLine
		var id: int = line.get_instance_id()
		if not _lines_seen.has(id):
			_lines_seen[id] = _rng.randf() < float(_style["dodge"])
		if not bool(_lines_seen[id]):
			continue
		for spot: Vector2 in line.pending_spots():
			if spot.distance_to(player.global_position) > RootLine.BURST_RADIUS + 8.0:
				continue
			_input.call(&"move", line.direction.orthogonal() * (1.0 if _rng.randf() < 0.5 else -1.0))
			_input.call(&"tap", &"dodge")
			dodges += 1
			return true
	return false


func nearest_other(player: Node2D, boss: Enemy) -> Node2D:
	var list: Array[Node2D] = []
	for node: Node in player.get_tree().get_nodes_in_group(&"enemies"):
		if node != boss and node is Enemy and not (node as Enemy).is_dead() and not (node as Enemy).is_rising():
			list.append(node as Node2D)
	return _nearest(player, list)


func _nearest(player: Node2D, list: Array[Node2D]) -> Node2D:
	var best: Node2D = null
	for node: Node2D in list:
		if not is_instance_valid(node):
			continue
		if best == null or node.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position):
			best = node
	return best


func walk(level: Node, player: Node2D, to: Vector2, delta: float) -> void:
	_path_age += delta
	if _path.is_empty() or _path_goal.distance_to(to) > 10.0 or _path_age > REPATH_TIME:
		_path = NavigationServer2D.map_get_path((level as Node2D).get_world_2d().navigation_map, player.global_position, to, true)
		_path_goal = to
		_path_age = 0.0
	while _path.size() > 1 and player.global_position.distance_to(_path[0]) < ARRIVE:
		_path.remove_at(0)
	var next: Vector2 = _path[0] if _path.size() > 1 else to
	if player.global_position.distance_to(to) < ARRIVE * 0.6:
		_input.call(&"stop")
		return
	if _unstick > 0.0:
		_unstick -= delta
		_input.call(&"move", _unstick_dir)
		return
	var moved: float = player.global_position.distance_to(_last_pos) if _last_pos != Vector2.INF else 99.0
	_last_pos = player.global_position
	_still = _still + delta if moved < 0.3 else 0.0
	if _still > 0.7:
		_still = 0.0
		var toward: Vector2 = (next - player.global_position).normalized()
		_unstick_dir = toward.orthogonal() * (1.0 if _rng.randf() < 0.5 else -1.0) - toward * 0.3
		_unstick = 0.4
		_path = PackedVector2Array()
	_input.call(&"move", _round_fire(player, next - player.global_position))


## Nobody walks into a fire they can see: steer along its edge.
func _round_fire(player: Node2D, way: Vector2) -> Vector2:
	var ahead: Vector2 = player.global_position + way.normalized() * 14.0
	for node: Node in player.get_tree().get_nodes_in_group(&"rite_fires"):
		var fire: Node2D = node as Node2D
		if fire.global_position.distance_to(ahead) < float(fire.get(&"radius")) + 4.0:
			var side: Vector2 = (player.global_position - fire.global_position).orthogonal()
			return side if side.dot(way) >= 0.0 else -side
	return way
