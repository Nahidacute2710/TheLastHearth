extends "res://tests/test_case.gd"
## C6.5 (RUINS_DESIGN.md §7, §9): what the Ruins give back to the old places: Guild Seal doors,
## awakened skills, tempered weapons, Hearth level 8 and the crack under the cellar stairs.

const MINE: String = "res://scenes/dungeon/abandoned_mine.gd"
const FOREST: String = "res://scenes/dungeon/ash_forest.gd"
const COAL: String = "res://data/items/ember_coal.tres"
const WOOD: String = "res://data/items/ash_wood.tres"
const PICKAXE: String = "res://data/items/rusty_pickaxe.tres"
const OBSTACLES: String = "res://scenes/dungeon/obstacles/"
const FORGE_POS: Vector2 = Vector2(592, 392)


func _state() -> Node:
	return tree.root.get_node("GameState")


func _bus() -> Node:
	return tree.root.get_node("EventBus")


func _world() -> WorldFlags:
	return _state().get("world") as WorldFlags


func _body() -> Player:
	return player() as Player


func _ui(node_name: String) -> Control:
	return main.find_child(node_name, true, false) as Control


func _enter(place: StringName, number: int) -> FixedDungeon:
	if main == null:
		await start_main()
	TranslationServer.set_locale("en")
	_state().call("unlock_area", &"ash_forest", false)
	if place == &"forest":
		MineTravel.next_forest_floor = number
	else:
		MineTravel.next_floor = number
	router().call("go_to", place, &"entrance")
	await wait(0.8)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	await wait_physics(2)
	return level() as FixedDungeon


func _doorway(floor_level: FixedDungeon, a: StringName, b: StringName) -> Node2D:
	return floor_level.doorway_nodes.get(floor_level.floor_data.link_between(a, b)) as Node2D


func _in_room(floor_level: FixedDungeon, type_name: String, room: StringName) -> Node2D:
	for node: Node in floor_level.find_children("*", type_name, true, false):
		if floor_level.room_index_at((node as Node2D).global_position) == floor_level.room_index_of(room):
			return node as Node2D
	return null


func _place(at: Vector2) -> void:
	player().global_position = at
	player().reset_physics_interpolation()
	await wait_physics(3)


# --- the map --------------------------------------------------------------------------------------

func test_new_rooms_need_the_seal_or_an_awakened_skill() -> void:
	var skills: Array[StringName] = [&"ash_step", &"coal_bridge", &"chain_hook", &"root_torch", &"coal_blast", &"fire_eye"]
	var cases: Array = [
		[MINE, 2, &"3-V", &"key_guild_seal"], [MINE, 2, &"3-C", &"awake_chain_hook"], [FOREST, 0, &"R1-G", &"awake_ash_step"],
		[FOREST, 1, &"R2-V", &"key_guild_seal"], [FOREST, 2, &"R3-W", &"awake_coal_bridge"], [FOREST, 3, &"R4-V", &"key_guild_seal"],
	]
	for case: Array in cases:
		var data: FloorData = ((load(case[0]) as GDScript).get("FLOORS") as Array)[case[1]]
		var before: Array[StringName] = FloorGraph.reachable(data, FloorGraph.held_from_above(data), skills)
		check(not before.has(case[2]), "%s: closed before the Ruins, even with every plain skill" % case[2])
		var above: Callable = FloorGraph.held_from_above(data)
		var held: Callable = func(flag: StringName) -> bool: return flag == case[3] or above.call(flag)
		check(FloorGraph.reachable(data, held, skills).has(case[2]), "%s: opens with %s" % [case[2], case[3]])
	for i: int in 2:
		var demo: FloorData = ((load(MINE) as GDScript).get("FLOORS") as Array)[i]
		check_eq(demo.rooms.size(), [13, 14][i], "demo floor %d keeps its rooms" % (i + 1))
		for link: FloorLink in demo.links:
			check(link.key != &"key_guild_seal" and not FloorGraph.needs_awakened(link.obstacle), "demo floor %d has nothing new" % (i + 1))


func test_mine_three_seal_door_and_stuck_cart() -> void:
	var mine: FixedDungeon = await _enter(&"dungeon", 3)
	var gate: FloorGate = _doorway(mine, &"3-05", &"3-V") as FloorGate
	check(gate != null and gate.is_solid(), "the seal door is shut")
	gate.call("_use", player())
	check("\n".join(_ui("Toast").call("get_messages") as PackedStringArray).contains("seal"), "the door says what it wants")
	check(gate.is_solid(), "and stays shut")
	_world().set_flag(&"key_guild_seal")
	gate.call("_use", player())
	await wait_physics(3)
	check(not gate.is_solid(), "the Guild Seal opens it")
	var note: Node2D = _in_room(mine, "StoryNote", &"3-V")
	check(note != null and note.get("flag_id") == &"doc_root_coal_shipment", "the shipment ledger lies behind")
	check(_in_room(mine, "Chest", &"3-V") != null, "with a chest")

	var cart: SkillObstacle = _doorway(mine, &"3-10", &"3-C") as SkillObstacle
	_state().call("unlock_skill", &"chain_hook")
	await _place(cart.global_position + Vector2(-60, 0))
	for awake: bool in [false, true]:
		if awake:
			_world().set_flag(&"awake_chain_hook")
		_state().call("set_warmth", 100)
		(_body().get_skills() as PlayerSkills).reset_cooldowns()
		_body().set("_pointer", _body().get_canvas_transform() * cart.global_position)
		check(_body().use_skill(2), "chain thrown (awakened: %s)" % awake)
		await wait(1.2)
		check_eq(cart.is_cleared, awake, "the cart moves only for the awakened chain")
	check(not cart.is_blocking(), "the way is free")


func test_forest_seal_campfire_is_a_second_way_down() -> void:
	var forest: FixedDungeon = await _enter(&"forest", 4)
	var camp: CampfireStation = _in_room(forest, "CampfireStation", &"R4-V") as CampfireStation
	check(camp != null, "a campfire behind the seal door")
	camp.call("_use", player())
	check(_world().has(&"camp_seal"), "lit")
	forest = await _enter(&"forest", 1)
	(_in_room(forest, "CampfireStation", &"R1-01") as CampfireStation).call("_use", player())
	await wait(1.0)
	forest = level() as FixedDungeon
	check_eq(forest.floor_data.number, 4, "the first campfire leads to floor 4")
	check_eq(forest.room_index_at(player().global_position), forest.room_index_of(&"R4-V"), "right by the campfire behind the seal door")


# --- awakened skills --------------------------------------------------------------------------------

func _chasm_try(kind: String, skill: StringName, size: Vector2, presses: int, awake: bool) -> bool:
	await _enter(&"dungeon", 1)
	_state().call("unlock_skill", skill)
	_state().call("set_warmth", 100)
	_world().set_flag(StringName("awake_" + String(skill)), 1 if awake else 0)
	var start: Vector2 = level().call("get_room_rect_global", 0).position + Vector2(110, 140)
	var obstacle: SkillObstacle = (load(OBSTACLES + kind + ".tscn") as PackedScene).instantiate() as SkillObstacle
	obstacle.size = size
	level().add_child(obstacle)
	obstacle.global_position = start + Vector2(10 + size.x * 0.5, -4)
	await _place(start)
	_body().set("_pointer", _body().get_canvas_transform() * (_body().global_position + Vector2(150, 0)))
	Input.action_press(&"movement_right")
	for i: int in presses:
		_body().use_skill(2)
		await wait(0.22)
	await wait(1.6)
	Input.action_release(&"movement_right")
	var rect: Rect2 = obstacle.get_rect()
	check(not rect.has_point(_body().global_position), "%s: never left standing inside" % kind)
	var over: bool = _body().global_position.x > rect.end.x
	obstacle.queue_free()
	return over


func test_awakened_ash_step_crosses_a_wide_chasm_in_two_dashes() -> void:
	var size: Vector2 = Vector2(88, 200)
	check(not await _chasm_try("wide_chasm", &"ash_step", size, 2, false), "plain Ash Step: no")
	check(not await _chasm_try("wide_chasm", &"ash_step", size, 1, true), "one awakened dash: back to the start")
	check(await _chasm_try("wide_chasm", &"ash_step", size, 2, true), "two dashes in a row: across")


func test_second_ash_step_is_free() -> void:
	await _enter(&"dungeon", 1)
	_state().call("unlock_skill", &"ash_step")
	_world().set_flag(&"awake_ash_step")
	_state().call("set_warmth", 100)
	await wait_physics(2)
	check(_body().use_skill(2), "first dash")
	var warmth: int = (_state().get("skills") as SkillLoadout).warmth
	await wait(0.2)
	check(_body().use_skill(2), "second dash right away")
	check_eq(int((_state().get("skills") as SkillLoadout).warmth), warmth, "costs nothing")
	await wait(0.2)
	check(not _body().use_skill(2), "no third dash")


func test_awakened_coal_bridge_spans_a_wide_pit() -> void:
	var size: Vector2 = Vector2(80, 200)
	check(not await _chasm_try("wide_pit", &"coal_bridge", size, 1, false), "plain bridge: too short")
	check(await _chasm_try("wide_pit", &"coal_bridge", size, 1, true), "awakened bridge: across")


func test_carvings_need_the_awakened_fire_eye() -> void:
	var mine: FixedDungeon = await _enter(&"dungeon", 3)
	var stone: GuildCarving = _in_room(mine, "GuildCarving", &"3-07") as GuildCarving
	check(stone != null, "a carving in 3-07")
	check_eq(stone.get_text_key(), &"GUILD_CARVING_HIDDEN", "dark: a smooth stone")
	stone.set_revealed(true)
	check_eq(stone.get_text_key(), &"GUILD_CARVING_DIM", "Fire Eye alone: letters, not meaning")
	stone.call("_use", player())
	check(not _world().has(&"doc_hearthkeeper_carving_1"), "nothing learnt")
	await wait_physics(2)
	while _ui("DialogueBox") != null and bool(_ui("DialogueBox").call("is_open")):
		await tap(&"interact")
		await wait(0.1)
	_state().call("unlock_skill", &"fire_eye")
	_world().set_flag(&"awake_fire_eye")
	check_eq(stone.get_text_key(), &"DOC_HEARTHKEEPER_CARVING_1_BODY", "awakened: she reads it")
	stone.call("_use", player())
	check(_world().has(&"doc_hearthkeeper_carving_1"), "and the page joins the Memory Book")
	stone.set_revealed(false)
	check_eq(stone.get_text_key(), &"DOC_HEARTHKEEPER_CARVING_1_BODY", "it can be read again")


func test_altar_awakens_one_skill_per_awakening_and_saves_it() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	for id: StringName in [&"ash_step", &"coal_blast", &"root_torch"]:
		_state().call("unlock_skill", id)
	var panel: SkillAltarPanel = _ui("SkillAltarPanel") as SkillAltarPanel
	panel.open()
	check(panel.get_awaken_ids().is_empty(), "no awakening yet: no row")
	panel.close()
	WorldProp.give_grants(["awakening_1"])
	check(_world().has(Unlocks.NEW_SKILL), "the altar sparkles")
	panel.open()
	check_eq(panel.get_awaken_ids(), [&"ash_step", &"root_torch"] as Array[StringName], "only unlocked skills with an awakening")
	panel.awaken(&"ash_step")
	check(bool(_state().call("is_skill_awakened", &"ash_step")), "awake")
	await wait_physics(2)
	check(panel.get_awaken_ids().is_empty(), "spent: the row is gone")
	check(panel.get_description_text().contains("dash once more"), "the panel says what changed")
	panel.awaken(&"root_torch")
	check(not bool(_state().call("is_skill_awakened", &"root_torch")), "no second one for free")
	panel.close()
	var saved: Dictionary = _state().call("to_dict")
	_world().clear()
	_state().call("from_dict", JSON.parse_string(JSON.stringify(saved)))
	check(bool(_state().call("is_skill_awakened", &"ash_step")), "kept in the save")
	check_eq(int(_state().call("get_awakenings_left")), 0, "and still spent")


# --- forge ------------------------------------------------------------------------------------------

func test_temper_row_needs_level_three_and_the_old_plan() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	var pickaxe: WeaponData = load(PICKAXE)
	_state().call("equip_weapon", pickaxe)
	_state().set("hearth_level", 5)
	_bus().hearth_level_changed.emit(5)
	_state().call("add_gold", 5000)
	(_state().get("stash") as Inventory).add(load(COAL), 200)
	for item: String in ["bat_wing", "tree_sap"]:
		(_state().get("stash") as Inventory).add(load("res://data/items/%s.tres" % item), 50)
	_world().set_flag(&"blueprint3_rusty_pickaxe")
	check(not bool(_state().call("can_temper", pickaxe)), "not before level 3")
	for i: int in 3:
		check(bool(_state().call("upgrade_weapon", pickaxe)), "forged to %d" % (i + 1))
	_world().set_flag(&"blueprint3_rusty_pickaxe", 0)
	var panel: Control = _ui("ForgePanel")
	await _place(FORGE_POS)
	await wait_physics(5)
	await tap(&"interact")
	await wait_physics(2)
	check(bool(panel.call("is_open")), "forge open")
	check(not _all_text(panel).contains("Temper"), "no word of tempering without the plan (demo unchanged)")
	await tap(&"pause")
	_world().set_flag(&"blueprint3_rusty_pickaxe")
	await tap(&"interact")
	await wait_physics(2)
	check(_all_text(panel).contains("Temper"), "with the plan the row offers it")
	var gold: int = _state().get("gold")
	var before: WeaponData = _state().get("equipped_weapon")
	var damage: int = before.combo[0].damage_bonus + before.damage
	for button: Node in panel.find_children("*", "Button", true, false):
		if (button as Button).text == "Temper":
			(button as Button).pressed.emit()
			break
	await wait_physics(2)
	check(bool(_state().call("is_weapon_tempered", &"rusty_pickaxe")), "tempered")
	check_eq(int(_state().get("gold")), gold - 200, "paid")
	check(str(_ui("DayGoldDisplay").call("get_gold_text")).contains(str(gold - 200)), "HUD gold follows")
	check_eq((_state().get("equipped_weapon") as WeaponData).combo[0].damage_bonus + (_state().get("equipped_weapon") as WeaponData).damage, damage, "no stronger")
	check(_all_text(panel).contains("tempered in fire"), "the row says so")
	check(not _all_text(panel).contains("\nTemper\n"), "and offers nothing more")
	await tap(&"pause")
	var trail: SwingTrail = SwingTrail.new()
	level().add_child(trail)
	trail.play(pickaxe, 14.0, 10.0, 0.1, 0, 0)
	check(trail.tempered, "the swing burns")
	trail.queue_free()


func _all_text(node: Node) -> String:
	var text: String = "\n"
	for child: Node in node.find_children("*", "Control", true, false):
		if (child is Label or child is Button) and (child as Control).is_visible_in_tree():
			text += str(child.get("text")) + "\n"
	return text


# --- hearth 8 and the cellar --------------------------------------------------------------------------

func test_hearth_eight_waits_for_the_root_coal_shard() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	_state().call("unlock_area", &"ash_forest", false)
	_state().call("unlock_area", &"ashen_ruins", false)
	for i: int in 6:
		check(bool(_state().call("kindle_hearth", true)), "level %d" % (i + 2))
	check_eq(int(_state().get("hearth_level")), 7, "level 7")
	check(_state().call("get_next_hearth_level") == null, "level 8 is not offered without the shard")
	var health: int = _ui("HUD").get("max_health") if _ui("HUD") != null else 0
	WorldProp.give_grants(["root_coal_shard"])
	var next: HearthLevelData = _state().call("get_next_hearth_level")
	check(next != null and next.level == 8, "the shard offers level 8")
	(_state().get("stash") as Inventory).add(load(COAL), next.ember_cost)
	(_state().get("stash") as Inventory).add(load(WOOD), next.wood_cost)
	_state().call("add_gold", next.gold_cost)
	check(bool(_state().call("kindle_hearth")), "kindled")
	check_eq(int(_state().get("hearth_level")), 8, "level 8")
	await wait_physics(2)
	if health > 0:
		check_eq(int(_ui("HUD").get("max_health")), health + 1, "HUD shows one more health")


## D3: the sign gets clearer: nothing, a glowing crack after the Celebrant (it wakes the first evening,
## once), a whole door once the warm wall of Vael was read too.
func test_the_cellar_wakes_after_the_celebrant_then_shows_its_door() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	var crack: CellarCrack = level().find_child("CellarCrack", true, false) as CellarCrack
	check_eq(crack.look, CellarCrack.Look.NONE, "a plain stone at first")
	_world().set_flag(GameState.CELEBRANT_FLAG)
	router().call("go_to", &"tavern")
	await wait(0.7)
	crack = level().find_child("CellarCrack", true, false) as CellarCrack
	check_eq(crack.look, CellarCrack.Look.CRACKED, "split after the Celebrant")
	check(not _world().has(CellarCrack.WOKE), "not in the first second")
	await wait(1.6)
	check(_world().has(CellarCrack.WOKE), "it wakes with Maren in the room")
	check(main.find_children("*", "ThoughtBand", true, false).any(func(band: ThoughtBand) -> bool: return band.visible), "and she hears it")
	var panel: CellarPanel = _ui("CellarPanel") as CellarPanel
	panel.open()
	check(_shown(panel).contains("CELLAR_BODY") and not _shown(panel).contains("CELLAR_BODY_DOOR"), "the panel tells of a crack")
	panel.close()
	_world().set_flag(CellarCrack.SEEN_WALL)
	check_eq(crack.look, CellarCrack.Look.DOOR, "a door once she knows the other side")
	panel.open()
	check(_shown(panel).contains("CELLAR_BODY_DOOR"), "the panel tells of a door")
	panel.close()


func _shown(panel: Control) -> String:
	var texts: PackedStringArray = []
	for label: Node in panel.find_children("*", "Label", true, false):
		texts.append((label as Label).text)
	return " ".join(texts)


func test_cellar_crack_only_after_the_warm_wall_and_blocks_nothing() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	var crack: CellarCrack = level().find_child("CellarCrack", true, false) as CellarCrack
	check(not crack.visible, "no crack in a normal game")
	check_eq(crack.find_children("*", "CollisionObject2D", true, false).filter(func(n: Node) -> bool: return n is PhysicsBody2D).size(), 0, "nothing to bump into")
	_world().set_flag(&"seen_warm_wall")
	check(crack.visible, "the stone has split")
	await _place(crack.global_position + Vector2(0, 8))
	await tap(&"interact")
	await wait_physics(2)
	var panel: CellarPanel = _ui("CellarPanel") as CellarPanel
	check(panel.is_open() and tree.paused, "E shows the closed way down")
	check(level().scene_file_path.contains("tavern"), "Maren is still in the tavern, not in the mine")
	await tap(&"pause")
	check(not panel.is_open() and not tree.paused, "Esc closes it")
	_world().set_flag(&"seen_warm_wall", 0)
	check(not crack.visible, "gone in a game without it")
