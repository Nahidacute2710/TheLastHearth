class_name SkillSources
extends RefCounted
## Where each Tàn Lửa comes from (UNLOCKS.md, COMBAT_V2.md §4), as facts already kept in the save.
## Level props and bosses still hand theirs over on the spot (WorldProp.give_grants); this list
## pays what the tavern owes (hearth, bonds, quest) and catches old saves up: whoever passed a
## source before D1 put a skill there gets it on loading.

## Skill → world flag of the prop / mini-boss that gives it.
const WORLD: Dictionary[StringName, StringName] = {
	&"ash_step": &"miniboss_1_10",
	&"fire_eye": &"doc_vael_carving_1",
	&"calling": &"puzzle_1_04",
	&"coal_leap": &"chest_2_08_1",
	&"chain_hook": &"doc_vael_decree",
	&"ash_pull": &"miniboss_2_11",
	&"fire_chain": &"miniboss_3_06",
	&"memory_shade": &"chest_3_09_1",
	&"orbit_lantern": &"miniboss_r1_10",
}
const HEARTH: Dictionary[StringName, int] = {
	&"coal_blast": 2,
	&"coal_bridge": 5,
	&"warm_spread": 6,
}
## Story flags: a bond milestone.
const STORY: Dictionary[StringName, StringName] = {
	&"ember_mark": &"bond_old_miner_2",
}
const QUEST: Dictionary[StringName, StringName] = {
	&"root_torch": &"ash_road",
}
## Bosses, by the GameState field their first defeat sets.
const BOSS: Dictionary[StringName, StringName] = {
	&"fire_parry": &"foreman_defeated",
	&"fire_ring": &"antler_defeated",
}


## Every skill `state` has earned but does not know.
static func owed(state: Node) -> Array[StringName]:
	var result: Array[StringName] = []
	var world: WorldFlags = state.get("world") as WorldFlags
	for id: StringName in WORLD:
		if world.has(WORLD[id]):
			result.append(id)
	for id: StringName in HEARTH:
		if int(state.get("hearth_level")) >= HEARTH[id]:
			result.append(id)
	for id: StringName in STORY:
		if state.call("has_flag", STORY[id]):
			result.append(id)
	for id: StringName in QUEST:
		if int(state.call("get_quest_state", QUEST[id])) == QuestData.State.DONE:
			result.append(id)
	for id: StringName in BOSS:
		if bool(state.get(BOSS[id])):
			result.append(id)
	var skills: SkillLoadout = state.get("skills") as SkillLoadout
	return result.filter(func(id: StringName) -> bool: return not skills.is_unlocked(id))


static func has_source(id: StringName) -> bool:
	return WORLD.has(id) or HEARTH.has(id) or STORY.has(id) or QUEST.has(id) or BOSS.has(id)
