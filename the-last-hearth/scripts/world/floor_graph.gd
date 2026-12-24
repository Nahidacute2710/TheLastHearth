class_name FloorGraph
extends RefCounted
## Which rooms of a FloorData can be reached (C2): pure, used by the variant safety rule, the
## tests and the bot. A gate counts as open when its flag is set, or when its key is held, or (with
## `earn_keys`) once the room that gives the key is reachable itself.

## Room ids reachable from the floor entrance.
## `has_flag(id) -> bool` reads world flags; `skills` are the skill ids Maren can use;
## `blocked` holds links shut by today's variant (rubble).
static func reachable(floor_data: FloorData, has_flag: Callable, skills: Array[StringName], blocked: Array[FloorLink] = [], earn_keys: bool = true) -> Array[StringName]:
	var seen: Array[StringName] = [floor_data.entrance]
	var earned: Array[StringName] = []
	var grew: bool = true
	while grew:
		grew = false
		if earn_keys:
			for flag: StringName in floor_data.key_sources:
				if not earned.has(flag) and seen.has(floor_data.key_sources[flag]):
					earned.append(flag)
		for link: FloorLink in floor_data.links:
			if blocked.has(link):
				continue
			var held: Callable = func(flag: StringName) -> bool: return flag != &"" and (earned.has(flag) or bool(has_flag.call(flag)))
			for side: int in 2:
				var from: StringName = link.a if side == 0 else link.b
				var to: StringName = link.b if side == 0 else link.a
				if seen.has(from) and not seen.has(to) and passable(link, from, held, skills):
					seen.append(to)
					grew = true
	return seen

## C6.5: this key comes from the Ruins, so its doors in the Mine and the Forest are extras.
const GUILD_SEAL: StringName = &"key_guild_seal"


## True when Maren standing in `from` can go through `link` now.
static func passable(link: FloorLink, from: StringName, held: Callable, skills: Array[StringName]) -> bool:
	if bool(held.call(link.open_flag())):
		return true
	match link.kind:
		FloorLink.Kind.OPEN:
			return true
		FloorLink.Kind.ONE_WAY:
			return from == link.a
		FloorLink.Kind.KEY_GATE, FloorLink.Kind.FLAG_GATE:
			return bool(held.call(link.key))
		FloorLink.Kind.SKILL:
			var skill: StringName = skill_for(link.obstacle)
			return skills.has(skill) and (not needs_awakened(link.obstacle) or bool(held.call(StringName("awake_" + String(skill)))))
	return false


## Skill that gets past an obstacle scene (SKILLS.md §4).
static func skill_for(obstacle: StringName) -> StringName:
	match obstacle:
		&"cracked_wall":
			return &"coal_blast"
		&"ash_veil":
			return &"ash_step"
		&"illusory_wall":
			return &"fire_eye"
		&"hook_chasm":
			return &"chain_hook"
		&"ash_pit":
			return &"coal_bridge"
		&"dry_roots":
			return &"root_torch"
		&"wide_chasm":
			return &"ash_step"
		&"wide_pit":
			return &"coal_bridge"
		&"stuck_cart":
			return &"chain_hook"
	return &""


## C6.5: obstacles only an awakened skill gets past (RUINS_DESIGN.md §7.2).
static func needs_awakened(obstacle: StringName) -> bool:
	return obstacle in [&"wide_chasm", &"wide_pit", &"stuck_cart"]


## Safety rule (§1.5): with `link` shut, the stairs, the boss room and every mini-boss room stay
## reachable without any skill (keys earned on the way count).
static func is_safe_to_block(data: FloorData, link: FloorLink) -> bool:
	if link.main:
		return false
	var none: Array[StringName] = []
	var blocked: Array[FloorLink] = [link]
	var seen: Array[StringName] = reachable(data, held_from_above(data), none, blocked, true)
	for id: StringName in essential_rooms(data):
		if not seen.has(id):
			return false
	return true


## Keys earned on an upper floor count as held on this one (Maren needs them to get here anyway).
static func held_from_above(data: FloorData) -> Callable:
	return func(flag: StringName) -> bool: return flag.begins_with("key_") and flag != GUILD_SEAL and not data.key_sources.has(flag)


## C6.5: everything held once the Ruins are done: every key and every awakened skill.
static func held_after_ruins() -> Callable:
	return func(flag: StringName) -> bool: return flag.begins_with("key_") or flag.begins_with("awake_")


## Rooms a variant must never cut off: stairs down, boss, and rooms whose key opens the way on.
static func essential_rooms(data: FloorData) -> Array[StringName]:
	var result: Array[StringName] = []
	for id: StringName in [data.stairs_down, data.boss_room()]:
		if id != &"":
			result.append(id)
	for flag: StringName in data.key_sources:
		if not result.has(data.key_sources[flag]):
			result.append(data.key_sources[flag])
	return result
