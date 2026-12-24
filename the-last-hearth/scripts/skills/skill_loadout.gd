class_name SkillLoadout
extends RefCounted
## Unlocked skills, the ones in Maren's three free slots, and the Warmth bar (C1; free slots since
## D1). Pure logic, no nodes: GameState owns one and turns its changes into EventBus signals.
## Warmth is run-only (not saved).

const WARMTH_MAX: int = 100
const SLOT_COUNT: int = 3
const NO_BRANCH: int = 0
const BRANCH_A: int = 1
const BRANCH_B: int = 2
## Slot a newly found skill of each kind takes when it is empty (else the first empty one).
const HOME_SLOT: Dictionary[SkillData.Kind, int] = {
	SkillData.Kind.COMBAT: 0,
	SkillData.Kind.SPELL: 1,
	SkillData.Kind.MOVE: 2,
}
## Names of the slots in saves from before D1.
const OLD_SLOT_KEYS: Dictionary[String, int] = {"combat": 0, "spell": 1, "move": 2}

var unlocked: Array[StringName] = []
## Skill id per slot, &"" = empty. Always SLOT_COUNT long.
var equipped: Array[StringName] = [&"", &"", &""]
## D1: branch chosen per skill at the Fire Altar: BRANCH_A or BRANCH_B (missing = none yet).
var branches: Dictionary[StringName, int] = {}
var warmth: int = 0
## C4.2: the Kiln whisper raises it for one run (RunModifiers.warmth_max).
var warmth_max: int = WARMTH_MAX


func clear() -> void:
	unlocked.clear()
	equipped = [&"", &"", &""]
	branches.clear()
	warmth = 0
	warmth_max = WARMTH_MAX


func is_unlocked(id: StringName) -> bool:
	return unlocked.has(id)


## Unlocks a skill; it goes into an empty slot when there is one. Returns false if already known.
func unlock(id: StringName) -> bool:
	var skill: SkillData = SkillDB.get_skill(id)
	if skill == null:
		push_error("SkillLoadout: unknown skill '%s'" % id)
		return false
	if unlocked.has(id):
		return false
	unlocked.append(id)
	_place_in_empty_slot(skill)
	return true


## Puts an unlocked skill into a slot; the skill that was there takes its old place (a swap).
## Returns false for a locked or passive skill or a slot that does not exist.
func equip(slot: int, id: StringName) -> bool:
	var skill: SkillData = SkillDB.get_skill(id)
	if skill == null or skill.passive or slot < 0 or slot >= SLOT_COUNT or not unlocked.has(id):
		return false
	var before: int = equipped.find(id)
	if before >= 0:
		equipped[before] = equipped[slot]
	equipped[slot] = id
	return true


func get_equipped(slot: int) -> SkillData:
	if slot < 0 or slot >= SLOT_COUNT or equipped[slot] == &"":
		return null
	return SkillDB.get_skill(equipped[slot])


## The skills in the slots, in slot order (empty slots left out).
func equipped_skills() -> Array[SkillData]:
	var skills: Array[SkillData] = []
	for slot: int in SLOT_COUNT:
		if equipped[slot] != &"":
			skills.append(get_equipped(slot))
	return skills


## Slot holding a skill, -1 when it is not equipped.
func slot_of(id: StringName) -> int:
	return equipped.find(id) if id != &"" else -1


## Every unlocked skill, in display order.
func unlocked_skills() -> Array[SkillData]:
	return SkillDB.all().filter(func(skill: SkillData) -> bool: return unlocked.has(skill.id))


func unlocked_of(kind: SkillData.Kind) -> Array[SkillData]:
	return unlocked_skills().filter(func(skill: SkillData) -> bool: return skill.kind == kind and not skill.passive)


func get_branch(id: StringName) -> int:
	return branches.get(id, NO_BRANCH)


## Sets the branch of an unlocked skill. Returns false when nothing changes.
func set_branch(id: StringName, branch: int) -> bool:
	if not unlocked.has(id) or branch < BRANCH_A or branch > BRANCH_B or get_branch(id) == branch:
		return false
	branches[id] = branch
	return true


## True once there is something to spend Warmth on.
func has_any() -> bool:
	return unlocked.any(func(id: StringName) -> bool: return not SkillDB.get_skill(id).passive)


## Adds (or with a negative amount removes) Warmth, clamped to 0..warmth_max. Returns the change.
func add_warmth(amount: int) -> int:
	var before: int = warmth
	warmth = clampi(warmth + amount, 0, warmth_max)
	return warmth - before


func can_afford(cost: int) -> bool:
	return warmth >= cost


## Spends Warmth if there is enough. Returns false (and spends nothing) otherwise.
func spend(cost: int) -> bool:
	if warmth < cost:
		return false
	warmth -= cost
	return true


func to_save() -> Dictionary:
	var branch_names: Dictionary = {}
	for id: StringName in branches:
		branch_names[String(id)] = branches[id]
	return {
		"unlocked": unlocked.map(func(id: StringName) -> String: return String(id)),
		"slots": equipped.map(func(id: StringName) -> String: return String(id)),
		"branches": branch_names,
	}


## Unknown ids are dropped. Saves from before D1 hold {"equipped": {"move", "combat", "spell"}}:
## those skills keep the key they had where the key still is a skill key.
func from_save(data: Variant) -> void:
	clear()
	if not data is Dictionary:
		return
	var dict: Dictionary = data as Dictionary
	for id: Variant in dict.get("unlocked", []) as Array:
		var skill_id: StringName = StringName(str(id))
		if SkillDB.get_skill(skill_id) != null and not unlocked.has(skill_id):
			unlocked.append(skill_id)
	var saved_branches: Variant = dict.get("branches", {})
	if saved_branches is Dictionary:
		for id: Variant in saved_branches as Dictionary:
			set_branch(StringName(str(id)), int((saved_branches as Dictionary)[id]))
	if dict.get("slots") is Array:
		var saved: Array = dict["slots"] as Array
		for slot: int in mini(saved.size(), SLOT_COUNT):
			equip(slot, StringName(str(saved[slot])))
		return
	var old: Dictionary = dict.get("equipped", {}) as Dictionary
	for key: String in OLD_SLOT_KEYS:
		if old.has(key):
			equip(OLD_SLOT_KEYS[key], StringName(str(old[key])))
	for skill: SkillData in unlocked_skills():
		if slot_of(skill.id) < 0:
			_place_in_empty_slot(skill)


func _place_in_empty_slot(skill: SkillData) -> void:
	if skill.passive:
		return
	var home: int = HOME_SLOT[skill.kind]
	if equipped[home] == &"":
		equipped[home] = skill.id
		return
	var empty: int = equipped.find(&"")
	if empty >= 0:
		equipped[empty] = skill.id
