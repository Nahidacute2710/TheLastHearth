class_name SaveCheck
extends RefCounted
## Is the "game_state" of a save what the game writes? D7: every field and what is inside it, so a file
## that was damaged but still reads as JSON goes back to the copy instead of breaking the game half-way.
## A field that is missing is fine (older saves), except those in NEEDED.

enum Kind { NUMBER, TEXT, YES_NO, TEXTS, NUMBERS_BY_ID, TEXTS_BY_ID, STACKS, ROOMS, STAFF, SKILLS }

const NEEDED: PackedStringArray = ["day", "gold", "equipped_weapon", "stash"]
const FIELDS: Dictionary[String, Kind] = {
	"day": Kind.NUMBER, "gold": Kind.NUMBER, "hearth_level": Kind.NUMBER, "max_health_buff": Kind.NUMBER,
	"play_time": Kind.NUMBER, "difficulty": Kind.NUMBER, "forge_discount_percent": Kind.NUMBER,
	"equipped_weapon": Kind.TEXT, "second_weapon": Kind.TEXT, "food_buff": Kind.TEXT,
	"foreman_defeated": Kind.YES_NO, "antler_defeated": Kind.YES_NO, "bonfire_warmth": Kind.YES_NO,
	"lunchbox": Kind.TEXTS, "owned_weapons": Kind.TEXTS, "hearth_letters": Kind.TEXTS,
	"story_flags": Kind.TEXTS, "unlocked_areas": Kind.TEXTS,
	"customer_served_day": Kind.NUMBERS_BY_ID, "affinity": Kind.NUMBERS_BY_ID, "quests": Kind.NUMBERS_BY_ID,
	"weapon_levels": Kind.NUMBERS_BY_ID, "world_flags": Kind.NUMBERS_BY_ID,
	"weapon_branches": Kind.TEXTS_BY_ID,
	"stash": Kind.STACKS, "bag": Kind.STACKS, "inn_rooms": Kind.ROOMS, "staff": Kind.STAFF, "skills": Kind.SKILLS,
	# Old (pre-S0) trade counters are still accepted, then ignored.
	"ember_trade_day": Kind.NUMBER, "ember_trade_count": Kind.NUMBER,
}
## Nothing in the game comes near these.
const MOST: float = 1.0e9
const MOST_OF_ONE_ITEM: float = 1.0e5


static func is_whole(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var state: Dictionary = value as Dictionary
	for key: String in NEEDED:
		if not state.has(key):
			return false
	for key: String in FIELDS:
		if state.has(key) and not _fits(state[key], FIELDS[key]):
			return false
	for key: String in ["equipped_weapon", "food_buff"]:
		var id: String = str(state.get(key, ""))
		if id != "" and not ItemDB.has_item(StringName(id)):
			return false
	return true


static func _fits(value: Variant, kind: Kind) -> bool:
	match kind:
		Kind.NUMBER:
			return _is_number(value)
		Kind.TEXT:
			return value is String
		Kind.YES_NO:
			return value is bool
		Kind.TEXTS:
			return value is Array and (value as Array).all(func(entry: Variant) -> bool: return entry is String)
		Kind.NUMBERS_BY_ID:
			return value is Dictionary and (value as Dictionary).values().all(func(entry: Variant) -> bool: return _is_number(entry))
		Kind.TEXTS_BY_ID:
			return value is Dictionary and (value as Dictionary).values().all(func(entry: Variant) -> bool: return entry is String)
		Kind.STACKS:
			return value is Array and (value as Array).all(_is_stack)
		Kind.ROOMS:
			return value is Array and (value as Array).all(func(entry: Variant) -> bool: return entry is Dictionary and (entry as Dictionary).get("guest") is String and _is_number((entry as Dictionary).get("state", 0)))
		Kind.STAFF:
			return value is Dictionary and _fits((value as Dictionary).get("hired", []), Kind.TEXTS) and _fits((value as Dictionary).get("off_today", []), Kind.TEXTS)
		Kind.SKILLS:
			return _are_skills(value)
	return false


static func _is_number(value: Variant, most: float = MOST) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and absf(float(value)) <= most


static func _is_stack(value: Variant) -> bool:
	return value is Dictionary and (value as Dictionary).get("id") is String and _is_number((value as Dictionary).get("count", 0), MOST_OF_ONE_ITEM)


## Before D1 "equipped" held a skill for each kind.
static func _are_skills(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var skills: Dictionary = value as Dictionary
	return _fits(skills.get("unlocked", []), Kind.TEXTS) and _fits(skills.get("slots", []), Kind.TEXTS) \
			and skills.get("branches", {}) is Dictionary and _fits(skills.get("equipped", {}), Kind.TEXTS_BY_ID)
