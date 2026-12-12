class_name SkillLoadout
extends RefCounted
## Unlocked skills, the one chosen for each slot, and the Warmth bar (C1). Pure logic, no nodes:
## GameState owns one and turns its changes into EventBus signals. Warmth is run-only (not saved).

const WARMTH_MAX: int = 100
const SLOT_KEYS: Dictionary[SkillData.Slot, String] = {
	SkillData.Slot.MOVE: "move",
	SkillData.Slot.COMBAT: "combat",
	SkillData.Slot.SPELL: "spell",
}

var unlocked: Array[StringName] = []
var equipped: Dictionary[SkillData.Slot, StringName] = {}
var warmth: int = 0
## C4.2: the Kiln whisper raises it for one run (RunModifiers.warmth_max).
var warmth_max: int = WARMTH_MAX


func clear() -> void:
	unlocked.clear()
	equipped.clear()
	warmth = 0
	warmth_max = WARMTH_MAX


func is_unlocked(id: StringName) -> bool:
	return unlocked.has(id)


## Unlocks a skill; it goes into its slot when that slot is empty. Returns false if already known.
func unlock(id: StringName) -> bool:
	var skill: SkillData = SkillDB.get_skill(id)
	if skill == null:
		push_error("SkillLoadout: unknown skill '%s'" % id)
		return false
	if unlocked.has(id):
		return false
	unlocked.append(id)
	if not equipped.has(skill.slot):
		equipped[skill.slot] = id
	return true


## Puts an unlocked skill into its own slot. Returns false for a locked skill or the wrong slot.
func equip(slot: SkillData.Slot, id: StringName) -> bool:
	var skill: SkillData = SkillDB.get_skill(id)
	if skill == null or skill.slot != slot or not unlocked.has(id):
		return false
	equipped[slot] = id
	return true


func get_equipped(slot: SkillData.Slot) -> SkillData:
	return SkillDB.get_skill(equipped.get(slot, &""))


func unlocked_in(slot: SkillData.Slot) -> Array[SkillData]:
	var skills: Array[SkillData] = []
	for skill: SkillData in SkillDB.for_slot(slot):
		if unlocked.has(skill.id):
			skills.append(skill)
	return skills


func has_any() -> bool:
	return not unlocked.is_empty()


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
	var slots: Dictionary = {}
	for slot: SkillData.Slot in equipped:
		slots[SLOT_KEYS[slot]] = String(equipped[slot])
	return {
		"unlocked": unlocked.map(func(id: StringName) -> String: return String(id)),
		"equipped": slots,
	}


## Unknown ids and skills put in the wrong slot are dropped.
func from_save(data: Variant) -> void:
	clear()
	if not data is Dictionary:
		return
	var dict: Dictionary = data as Dictionary
	for id: Variant in dict.get("unlocked", []) as Array:
		var skill_id: StringName = StringName(str(id))
		if SkillDB.get_skill(skill_id) != null and not unlocked.has(skill_id):
			unlocked.append(skill_id)
	var slots: Dictionary = dict.get("equipped", {}) as Dictionary
	for slot: SkillData.Slot in SLOT_KEYS:
		var key: String = SLOT_KEYS[slot]
		if slots.has(key):
			equip(slot, StringName(str(slots[key])))
	# A slot left empty takes the first unlocked skill of its kind.
	for slot: SkillData.Slot in SLOT_KEYS:
		if not equipped.has(slot):
			var options: Array[SkillData] = unlocked_in(slot)
			if not options.is_empty():
				equipped[slot] = options[0].id
