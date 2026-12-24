extends "res://tests/test_case.gd"
## D1: every Tàn Lửa has a way to reach Maren (four of the first ten had none since C4: BUG-019),
## and an old save gets the skills whose source it already passed.


func _state() -> Node:
	return tree.root.get_node("GameState")


func test_every_skill_has_a_source() -> void:
	for skill: SkillData in SkillDB.all():
		check(SkillSources.has_source(skill.id), "%s can be earned" % skill.id)


func test_level_sources_match_what_the_rooms_hold() -> void:
	var text: String = ""
	for area: String in ["mine/floor_1", "mine/floor_2", "mine/floor_3", "forest/floor_1"]:
		var folder: String = "res://scenes/dungeon/%s" % area
		for file: String in DirAccess.get_files_at(folder):
			if file.ends_with(".tscn"):
				var scene: String = FileAccess.get_file_as_string(folder.path_join(file))
				for id: StringName in SkillSources.WORLD:
					if scene.contains('"skill:%s"' % id):
						check(scene.contains('flag_id = &"%s"' % SkillSources.WORLD[id]), "%s lies behind %s" % [id, SkillSources.WORLD[id]])
						text += String(id) + " "
	for id: StringName in SkillSources.WORLD:
		check(text.contains(String(id)), "%s is somewhere in the levels" % id)


func test_hearth_bond_and_quest_pay_their_skills() -> void:
	await start_main()
	var state: Node = _state()
	state.call("unlock_area", &"ash_forest")
	for i: int in 5:
		state.call("kindle_hearth", true)
	check_eq(int(state.get("hearth_level")), 6, "hearth 6")
	var skills: SkillLoadout = state.get("skills") as SkillLoadout
	check(skills.is_unlocked(&"coal_blast") and skills.is_unlocked(&"coal_bridge") and skills.is_unlocked(&"warm_spread"), "hearth 2, 5 and 6 give their embers")
	check(not skills.is_unlocked(&"ember_mark"), "not yet a friend")
	state.call("add_affinity", load("res://data/customers/old_miner.tres"), 200)
	check(skills.is_unlocked(&"ember_mark"), "the Old Miner's second bond gives Ember Mark")
	var quest: QuestData = load("res://data/quests/ash_road.tres") as QuestData
	state.call("start_quest", quest)
	(state.get("stash") as Inventory).add(quest.item, 1)
	check(state.call("complete_quest", quest), "Ash Road done")
	check(skills.is_unlocked(&"root_torch"), "and it gives the Root Torch")
	await wait(0.2)
	var hud: Node = tree.root.find_child("SkillHud", true, false)
	var known: Array[StringName] = []
	for slot: int in 3:
		known.append((hud.call("get_slot_state", slot) as Dictionary).get("skill", &"") as StringName)
	check(known.has(&"coal_blast") and not known.has(&""), "all three slots filled on the HUD: %s" % [known])


func test_an_old_save_is_caught_up() -> void:
	await start_main()
	var state: Node = _state()
	var world: WorldFlags = state.get("world") as WorldFlags
	world.set_flag(&"miniboss_2_11")
	world.set_flag(&"puzzle_1_04")
	state.set("foreman_defeated", true)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(state.call("to_dict"))) as Dictionary
	state.call("from_dict", saved)
	var skills: SkillLoadout = state.get("skills") as SkillLoadout
	for id: StringName in [&"ash_pull", &"calling", &"fire_parry"]:
		check(skills.is_unlocked(id), "%s caught up" % id)
	check(not skills.is_unlocked(&"fire_chain"), "nothing she has not earned")
