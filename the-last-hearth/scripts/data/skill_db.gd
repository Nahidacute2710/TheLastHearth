class_name SkillDB
extends RefCounted
## Skill id -> resource path (C1). Every file in data/skills/ must be listed, in display order.

const SKILL_PATHS: Dictionary[StringName, String] = {
	&"calling": "res://data/skills/calling.tres",
	&"ash_step": "res://data/skills/ash_step.tres",
	&"coal_leap": "res://data/skills/coal_leap.tres",
	&"chain_hook": "res://data/skills/chain_hook.tres",
	&"coal_bridge": "res://data/skills/coal_bridge.tres",
	&"fire_parry": "res://data/skills/fire_parry.tres",
	&"ember_mark": "res://data/skills/ember_mark.tres",
	&"fire_ring": "res://data/skills/fire_ring.tres",
	&"coal_blast": "res://data/skills/coal_blast.tres",
	&"ash_pull": "res://data/skills/ash_pull.tres",
	&"memory_shade": "res://data/skills/memory_shade.tres",
	&"fire_chain": "res://data/skills/fire_chain.tres",
	&"orbit_lantern": "res://data/skills/orbit_lantern.tres",
	&"fire_eye": "res://data/skills/fire_eye.tres",
	&"root_torch": "res://data/skills/root_torch.tres",
	&"warm_spread": "res://data/skills/warm_spread.tres",
}


## Kept once read: the panels ask again and again, and a file nobody holds is read from disk each time.
static var _known: Dictionary[StringName, SkillData] = {}


static func get_skill(id: StringName) -> SkillData:
	if not SKILL_PATHS.has(id):
		return null
	if not _known.has(id):
		_known[id] = load(SKILL_PATHS[id]) as SkillData
	return _known[id]


static func all() -> Array[SkillData]:
	var skills: Array[SkillData] = []
	for id: StringName in SKILL_PATHS:
		skills.append(get_skill(id))
	return skills


static func of_kind(kind: SkillData.Kind) -> Array[SkillData]:
	var skills: Array[SkillData] = []
	for skill: SkillData in all():
		if skill.kind == kind:
			skills.append(skill)
	return skills
