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
var _lure_rolled: bool = false
var _path: PackedVector2Array = PackedVector2Array()
var _path_goal: Vector2 = Vector2.INF
var _path_age: float = 0.0
var _last_pos: Vector2 = Vector2.INF
var _still: float = 0.0
var _unstick: float = 0.0
var _unstick_dir: Vector2 = Vector2.ZERO


func _init(input_ref: RefCounted, rng_ref: RandomNumberGenerator, style: Dictionary, style_name: StringName) -> void:
	_input = input_ref
	_rng = rng_ref
	_style = style
	_style_name = style_name


## One frame of fighting `boss` (a mini-boss Enemy).
func step(level: Node, player: Player, boss: Enemy, delta: float) -> void:
	time += delta
	if dodge(player, boss) or dodge_rock(player) or dodge_hatchling(player) or dodge_root_line(player) or dodge_wave(player) or leave_marked_ground(player):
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


func follows_plan() -> bool:
	if time - _plan_roll_at > 3.0:
		_plan_roll_at = time
		_plan_roll = _rng.randf()
	return _plan_roll < float(LOOP_PLAY.get(_style_name, 0.75))


func loop_move(level: Node, player: Player, boss: Enemy, delta: float) -> bool:
	if boss is ChainOverseer:
		var overseer: ChainOverseer = boss as ChainOverseer
		if overseer.is_snagged():
			hit(level, player, overseer.snag, delta, boss)
			return true
	elif boss is HollowDemolisher:
		var demolisher: HollowDemolisher = boss as HollowDemolisher
		if demolisher.has_chain():
			var chain: FuseChain = demolisher.chain
			if chain.main != null and is_instance_valid(chain.main) and chain.main.visible:
				hit(level, player, chain.main, delta, boss, chain.main.global_position + chain.main.direction * chain.main.length * 0.5)
				return true
			return _escape_barrels(level, player, chain.barrel_positions(), demolisher, delta)
		if demolisher.fuse != null and is_instance_valid(demolisher.fuse):
			var fuse: FuseLine = demolisher.fuse
			hit(level, player, fuse, delta, boss, fuse.global_position + fuse.direction * fuse.length * 0.3)
			return true
	elif boss is AshAlpha:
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
		var mother: MotherWisp = boss as MotherWisp
		if mother.split:
			var core: WispSpark = mother.get_core()
			if core != null:
				hit(level, player, core, delta, boss)
			else:
				_input.call(&"stop")
			return true
	elif boss is GuardCaptain:
		return _captain_loop(level, player, boss as GuardCaptain, delta)
	elif boss is NameScribe:
		return _scribe_loop(level, player, boss as NameScribe, delta)
	elif boss is Torchbearer:
		var bearer: Torchbearer = boss as Torchbearer
		if bearer.is_planted() and bearer.pole != null and is_instance_valid(bearer.pole):
			hit(level, player, bearer.pole, delta, boss)
			return true
	elif boss is HollowCelebrant:
		return _celebrant_loop(level, player, boss as HollowCelebrant, delta)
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


## C6.3 Guard-Captain: his shield covers the front, so get behind him while he recovers or is stuck.
func _captain_loop(level: Node, player: Player, boss: GuardCaptain, delta: float) -> bool:
	if not boss.is_shield_up() or boss.state == Enemy.State.WINDUP:
		return false
	var guard: Node2D = nearest_other(player, boss)
	if guard is ShieldGuard and not boss.is_stuck() and guard.global_position.distance_to(player.global_position) < 60.0:
		return false  # the called guards first
	if not _flank(level, player, boss, delta):
		hit(level, player, boss, delta, boss)
	return true


## C6.4 Hollow Celebrant: hit him while he reads or warms himself; stand by a lit furnace with two
## marks; strike the pillars in the order they shone; roll through the rings.
func _celebrant_loop(level: Node, player: Player, boss: HollowCelebrant, delta: float) -> bool:
	if boss.is_reading() or boss.is_warming():
		hit(level, player, boss, delta, boss)
		return true
	if boss.is_answer_time():
		var pillar: NamePillar = boss.chant.next_pillar()
		if pillar != null:
			hit(level, player, pillar, delta, boss)
			return true
	if boss.target_furnace != null and boss.state == Enemy.State.CHASE:
		walk(level, player, boss.target_furnace.global_position + Vector2(0, 26), delta)
		return true
	if boss.marks != null and is_instance_valid(boss.marks) and boss.marks.marks >= 2 and not boss.rite.lit().is_empty():
		var fire: RiteFurnace = boss.rite.lit()[0]
		if player.global_position.distance_to(fire.global_position) > RiteFurnace.LIGHT_RADIUS - 8.0:
			walk(level, player, fire.global_position + fire.global_position.direction_to(boss.arena.get_center()) * 24.0, delta)
		else:
			_input.call(&"stop")
		return true
	return false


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


## C6.3 Name-Scribe: the book while he reads; a marked round when it is too late for that.
func _scribe_loop(level: Node, player: Player, boss: NameScribe, delta: float) -> bool:
	if not boss.is_reading() or boss.book == null or not is_instance_valid(boss.book):
		return false
	if float(boss.get(&"_window_left")) < 0.9 and boss.book.hits < boss.book.hits_needed - 1 and boss.blast != null and is_instance_valid(boss.blast):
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


## Lit side fuses: cut the one nearest Maren if it is close, else walk out of the blasts.
## C5.2 Ash Antler: relight the dark lanterns in the window; stand behind a dry tree during the lure
## charge; roll through the fire ring as it reaches Maren.
func _antler_loop(level: Node, player: Player, boss: AshAntler, delta: float) -> bool:
	var props: AntlerArena = boss.arena_props
	if props == null:
		return false
	var ring: FireRing = boss.get_ring()
	if ring != null:
		var gap: float = ring.global_position.distance_to(player.global_position) - ring.radius
		if gap > 0.0 and gap < 14.0 and not ring.is_on_island(player.global_position):
			_input.call(&"move", ring.global_position - player.global_position)
			_input.call(&"tap", &"dodge")
			return true
		return false
	if boss.phase == 1 and boss.loop != null and boss.loop.is_window_open():
		var lantern: Lantern = null
		for dark: Lantern in props.dark_lanterns():
			if lantern == null or dark.global_position.distance_to(player.global_position) < lantern.global_position.distance_to(player.global_position):
				lantern = dark
		if lantern != null:
			if player.global_position.distance_to(lantern.global_position) > 16.0:
				walk(level, player, lantern.global_position + lantern.global_position.direction_to(boss.arena.get_center()) * 10.0, delta)
			else:
				_input.call(&"stop")
				_input.call(&"tap", &"interact")
			return true
	if boss.is_luring() and boss.state == Enemy.State.WINDUP:
		var best: DeadTree = null
		for tree: DeadTree in props.standing_trees():
			if best == null or tree.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position):
				best = tree
		if best != null:
			var spot: Vector2 = best.global_position + boss.global_position.direction_to(best.global_position) * 22.0
			if player.global_position.distance_to(spot) > 4.0:
				if boss.glint != null and boss.glint.is_showing() and not _lure_rolled and player.global_position.distance_to(spot) > 10.0:
					# Not behind the tree in time: the charge is locked in, roll off its line.
					_lure_rolled = true
					_input.call(&"move", (player.global_position - boss.global_position).orthogonal())
					_input.call(&"tap", &"dodge")
					dodges += 1
					return true
				walk(level, player, spot, delta)
			else:
				_input.call(&"stop")
			return true
	_lure_rolled = false
	return false


func _escape_barrels(level: Node, player: Player, spots: Array[Vector2], boss: HollowDemolisher, delta: float) -> bool:
	var radius: float = (boss.data as MiniBossData).blast_radius + 10.0
	var threat: Vector2 = Vector2.INF
	for spot: Vector2 in spots:
		if spot.distance_to(player.global_position) < radius:
			threat = spot
	if threat == Vector2.INF:
		return false
	var side: FuseLine = null
	for fuse: FuseLine in boss.chain.get_sides():
		if fuse.barrel_positions()[0] == threat:
			side = fuse
	if side != null and player.global_position.distance_to(side.global_position + side.direction * side.length * 0.5) < 26.0:
		hit(level, player, side, delta, boss, side.global_position + side.direction * side.length * 0.5)
		return true
	_input.call(&"move", player.global_position - threat)
	return true


## Walks into reach of `target` (or `at`) and swings; Armor Break on armoured targets when ready.


## Walks into reach of `target` (or `at`) and swings; Armor Break on armoured targets when ready.
func hit(level: Node, player: Player, target: Node2D, delta: float, boss: Enemy, at: Vector2 = Vector2.INF) -> void:
	var spot: Vector2 = target.global_position if at == Vector2.INF else at
	var reach: float = GameState.get_active_weapon().get_reach() * 0.85
	var d: float = player.global_position.distance_to(spot)
	if boss is HollowCelebrant and boss.state == Enemy.State.WINDUP and d < 90.0 and (boss as HollowCelebrant).move in [HollowCelebrant.SMASH, HollowCelebrant.STEP]:
		var off: Vector2 = player.global_position - boss.global_position
		var across: Vector2 = boss.get_facing().orthogonal()
		_input.call(&"move", across if off.dot(across) >= 0.0 else -across)
		return
	if target == boss and boss.state == Enemy.State.WINDUP and d < 70.0:
		_input.call(&"move", player.global_position - boss.global_position)
		return
	if d > reach:
		walk(level, player, spot, delta)
		return
	_input.call(&"stop")
	_swing_at(player, spot, target, boss)


func _swing_at(player: Player, at: Vector2, target: Node2D, boss: Enemy) -> void:
	var aim: Vector2 = at + Vector2(0, -6) + Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * float(_style["aim_error"])
	_input.call(&"point_world", aim)
	var weapon: WeaponData = GameState.get_active_weapon()
	var special: WeaponSpecial = player.get_attack().get_special()
	var wants_break: bool = target == boss or target is WhipSnag or target is ScribeBook or (target is Enemy and (target as Enemy).has_active_armor())
	if wants_break and special != null and weapon.special_id == &"armor_break" and special.cooldown_left <= 0.0 and not special.is_busy():
		_input.call(&"tap", &"special")
		_last_swing = time + 0.4
		return
	if time - _last_swing >= weapon.get_first_step_time() + 0.02:
		_input.call(&"tap", &"attack")
		_last_swing = time


func dodge(player: Player, boss: Enemy) -> bool:
	# The Demolisher's throws are dodged as rocks; only its kick is dodged here.
	var winding: bool = boss.state == Enemy.State.WINDUP and (not boss is HollowDemolisher or bool(boss.get(&"_kicking")))
	# The Antler's lure charge is met behind a tree, not dodged.
	if boss is AshAntler and (boss as AshAntler).is_luring():
		winding = false
	if boss is HollowCelebrant and (boss as HollowCelebrant).move in [HollowCelebrant.ASH, HollowCelebrant.BLOW]:
		winding = false  # shown on the floor: walked off / rolled through later
	if winding and not _was_winding:
		_windup_serial += 1
		var feint: bool = bool(boss.call(&"is_feinting"))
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
	if boss is AshAntler and (boss as AshAntler).current_attack == BossEnemy.Attack.CHARGE:
		danger = boss.data.dash_speed * boss.data.dash_time + 30.0  # the charge crosses the arena
	if boss is GuardCaptain and (boss as GuardCaptain).get_move() == GuardCaptain.CHARGE:
		danger = 230.0
	if boss is NameScribe:
		return false  # his letters are walked off, not rolled through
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
	var dir: Vector2 = side if boss is BroodMother or boss is GuardCaptain else (side + to_player.normalized()).normalized()
	if boss is HollowCelebrant and (boss as HollowCelebrant).move in [HollowCelebrant.SMASH, HollowCelebrant.STEP]:
		dir = side  # off the lane, not along it
	_input.call(&"move", dir)
	_input.call(&"tap", &"dodge")
	return true


func dodge_rock(player: Player) -> bool:
	for rock: Node in player.get_tree().get_nodes_in_group(&"enemy_projectile"):
		var id: int = rock.get_instance_id()
		if _rocks_seen.has(id) and not bool(_rocks_seen[id]):
			continue
		var dir: Vector2 = rock.get("direction")
		var speed: float = rock.get("speed")
		var to_player: Vector2 = player.global_position + Vector2(0, -6) - (rock as Node2D).global_position
		var along: float = to_player.dot(dir)
		if along <= 0.0 or speed <= 0.0 or absf(to_player.dot(dir.orthogonal())) > 12.0:
			continue
		if not _rocks_seen.has(id):
			_rocks_seen[id] = _rng.randf() < float(_style["dodge"])
			if not bool(_rocks_seen[id]):
				continue
		if along / speed > ROCK_DODGE_AT:
			continue
		_rocks_seen[id] = false
		_input.call(&"move", dir.orthogonal() * (1.0 if _rng.randf() < 0.5 else -1.0))
		_input.call(&"tap", &"dodge")
		dodges += 1
		return true
	return false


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
