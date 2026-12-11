class_name SkillDB
extends RefCounted
## Skill id -> resource path (C1). Every file in data/skills/ must be listed, in display order.

const SKILL_PATHS: Dictionary[StringName, String] = {
	&"ash_step": "res://data/skills/ash_step.tres",
	&"chain_hook": "res://data/skills/chain_hook.tres",
	&"coal_bridge": "res://data/skills/coal_bridge.tres",
	&"fire_parry": "res://data/skills/fire_parry.tres",
	&"ember_mark": "res://data/skills/ember_mark.tres",
	&"fire_ring": "res://data/skills/fire_ring.tres",
	&"coal_blast": "res://data/skills/coal_blast.tres",
	&"fire_eye": "res://data/skills/fire_eye.tres",
	&"root_torch": "res://data/skills/root_torch.tres",
	&"warm_spread": "res://data/skills/warm_spread.tres",
}


static func get_skill(id: StringName) -> SkillData:
	if not SKILL_PATHS.has(id):
		return null
	return load(SKILL_PATHS[id]) as SkillData


static func all() -> Array[SkillData]:
	var skills: Array[SkillData] = []
	for id: StringName in SKILL_PATHS:
		skills.append(get_skill(id))
	return skills


static func for_slot(slot: SkillData.Slot) -> Array[SkillData]:
	var skills: Array[SkillData] = []
	for skill: SkillData in all():
		if skill.slot == slot:
			skills.append(skill)
	return skills
