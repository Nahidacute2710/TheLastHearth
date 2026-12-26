extends RefCounted
## C6.6: what the playtest bot knows about the Vael Ruins (bot_player.gd asks it): the next step of
## the statue, mirror, name and rhyme puzzles, the warm wall behind the Celebrant, the lamps, how to
## fight Watching Statues (look away, hit after their blow) and Shield Guards (go round them).
## Loaded at runtime (never preloaded by a SceneTree script: it types game classes).

const FLOOR_KEY: int = 20
const RUNS_BEFORE_BOSS: int = 1

## The goal on `node`, or {} when it is not one of the Ruins' things or nothing is left to do.
static func goal_for(bot: Node, node: Node) -> Dictionary:
	if node is ProcessionLamp:
		var lamp: ProcessionLamp = node as ProcessionLamp
		return bot.call(&"_use_goal_at", lamp, lamp.interactable) if not lamp.is_lit() else {}
	if node is StreetLamp:
		return bot.call(&"_use_goal_at", node, (node as StreetLamp).get_node(^"Interactable")) if not (node as StreetLamp).is_lit else {}
	if node is StatuePuzzle:
		return _statue_goal(bot, node as StatuePuzzle)
	if node is MirrorPuzzle:
		var mirrors: MirrorPuzzle = node as MirrorPuzzle
		if mirrors.is_solved():
			return {}
		for i: int in mirrors.angles.size():
			if mirrors.angles[i] != MirrorPuzzle.SOLUTION[i]:
				return bot.call(&"_part_goal", mirrors, i)
	elif node is NameStelePuzzle:
		return _name_goal(bot, node as NameStelePuzzle)
	elif node is ChantPuzzle:
		var chant: ChantPuzzle = node as ChantPuzzle
		if not chant.is_solved():
			var pillar: NamePillar = chant.pillars[ChantPuzzle.ORDER[chant.progress]]
			return {"kind": &"fight", "node": pillar, "at": pillar.global_position}
	elif node is WallReading and (node as WallReading).look == WallReading.Look.HEARTH_WALL and not GameState.world.has(&"seen_warm_wall"):
		return bot.call(&"_use_goal_at", node, (node as WallReading).interactable)
	return {}


## First all four toward the furnace, then the odd one away (a player with Fire Eye reads it there).
static func _statue_goal(bot: Node, puzzle: StatuePuzzle) -> Dictionary:
	if puzzle.is_solved() and GameState.world.has(puzzle.second_flag):
		return {}
	for i: int in puzzle.facings.size():
		var wanted: int = StatuePuzzle.INWARD[i]
		if puzzle.is_solved() and i == StatuePuzzle.ODD:
			wanted = (wanted + 2) % 4
		if puzzle.facings[i] != wanted:
			return bot.call(&"_part_goal", puzzle, i)
	return {}


static func _name_goal(bot: Node, puzzle: NameStelePuzzle) -> Dictionary:
	if puzzle.is_solved():
		return {}
	for row: int in NameStelePuzzle.LAST_ROW:
		if puzzle.is_row_lit(row):
			continue
		var stone: int = NameStelePuzzle.STONES.find(NameStelePuzzle.NAMES[row][0])
		return bot.call(&"_part_goal", puzzle, row if puzzle.carried == stone else NameStelePuzzle.NAMES.size() + stone)
	return {}


## Wake the fight with the Celebrant from floor 5 (his lamp stands before the door).
static func boss_room_ready(level: VaelRuins, runs: int) -> bool:
	return level.floor_number == 5 and runs > RUNS_BEFORE_BOSS and not GameState.world.has(GameState.CELEBRANT_FLAG) \
			and GameState.world.has(&"key_temple")


## The way behind the Celebrant is open: a player looks where it leads before going home.
static func wall_goal(bot: Node, level: VaelRuins) -> Dictionary:
	if level.floor_number != 5 or not GameState.world.has(GameState.CELEBRANT_FLAG) or GameState.world.has(&"seen_warm_wall"):
		return {}
	for node: Node in level.find_children("*", "WallReading", true, false):
		if (node as WallReading).look == WallReading.Look.HEARTH_WALL:
			return bot.call(&"_use_goal_at", node, (node as WallReading).interactable)
	return {}


## True while `target` is stone or a wall of iron from here and the bot has dealt with it this frame.
static func handle(bot: Node, level: Node, player: Player, target: Node2D, delta: float) -> bool:
	var input: RefCounted = bot.get(&"input")
	if target is WatchingStatue and (target as WatchingStatue).state in [Enemy.State.IDLE, Enemy.State.CHASE, Enemy.State.SEARCH, Enemy.State.RETURN]:
		var away: Vector2 = target.global_position.direction_to(player.global_position)
		if player.global_position.distance_to(target.global_position) > 60.0 and (target as Enemy).state in [Enemy.State.IDLE, Enemy.State.SEARCH]:  # it lost her behind a table: no use waiting
			bot.call(&"_walk_nav", level, player, target.global_position, delta)
		else:
			input.call(&"stop")
		input.call(&"point_world", player.global_position + away * 60.0)
		return true
	if target is ShieldGuard and (target as ShieldGuard).is_shield_up():
		return _bait_guard(bot, level, player, target as ShieldGuard, delta)
	return false


## The shield is up: stand just out of the spear's reach, step out of the red lane while he draws
## back (after the style's reaction time), and hit him while he recovers (bot_player._fight does).
static func _bait_guard(bot: Node, level: Node, player: Player, guard: ShieldGuard, delta: float) -> bool:
	if float(bot.get(&"_charge_held")) >= 0.0:
		return false  # a blow already charged is let go by bot_player._fight
	var input: RefCounted = bot.get(&"input")
	var away: Vector2 = guard.global_position.direction_to(player.global_position)
	var gap: float = guard.global_position.distance_to(player.global_position)
	input.call(&"point_world", guard.global_position + Vector2(0, -6))
	var special: WeaponSpecial = player.get_attack().get_special()
	var weapon: WeaponData = GameState.get_active_weapon()
	if weapon.special_id == &"armor_break" and special != null and special.cooldown_left <= 0.0 and not special.is_busy() and gap <= weapon.get_reach() * 1.2 and guard.state != Enemy.State.WINDUP:
		input.call(&"tap", &"special")
		return true
	if weapon.special_id == &"armor_break" and special != null and special.cooldown_left <= 0.0 and guard.state == Enemy.State.CHASE:
		bot.call(&"_walk_nav", level, player, guard.global_position, delta)
		return true
	if guard.state in [Enemy.State.WINDUP, Enemy.State.ATTACK]:
		var react: float = float((bot.get(&"_style") as Dictionary)["react"])
		if float(guard.get(&"_state_time")) >= react:
			input.call(&"move", away.orthogonal() + away)
		return true
	if guard.state in [Enemy.State.IDLE, Enemy.State.SEARCH]:
		bot.call(&"_walk_nav", level, player, guard.global_position, delta)
		return true  # he has not seen her (a vein between them): no use waiting for his thrust
	# He stands still out of his reach (something is between them): go to him like to anyone else.
	var waited: float = float(guard.get_meta(&"bot_wait", 0.0)) + delta if guard.velocity.length() < 1.0 else 0.0
	guard.set_meta(&"bot_wait", waited)
	if waited > 2.0:
		return false
	if gap > 52.0:
		bot.call(&"_walk_nav", level, player, guard.global_position, delta)
	elif gap < 40.0:
		input.call(&"move", away)
	else:
		input.call(&"stop")
	return true
