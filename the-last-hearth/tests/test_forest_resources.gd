extends "res://tests/test_case.gd"
## R3 (Lô Rừng Tro): Ash Wood from fallen trunks, Night Berries from bushes, the Woodcutter Axe
## (fast chopping, every third swing in a row hits harder, 3 forge levels) and two forest dishes
## (sight in the Ash Fog, less blast damage). Forest things stay hidden in the tavern until the
## forest is unlocked, so the demo is unchanged.

const AshForestScript: GDScript = preload("res://scenes/dungeon/ash_forest.gd")
const TRUNK_SCENE: String = "res://scenes/dungeon/ash_trunk.tscn"
const BUSH_SCENE: String = "res://scenes/dungeon/berry_bush.tscn"
const WISP_SCENE: String = "res://scenes/enemies/ash_wisp.tscn"
const PICKAXE: String = "res://data/items/rusty_pickaxe.tres"
const CLEAVER: String = "res://data/items/kitchen_cleaver.tres"
const HAMMER: String = "res://data/items/smith_hammer.tres"
const AXE: String = "res://data/items/woodcutter_axe.tres"
const RACK_POS: Vector2 = Vector2(708, 386)
const FORGE_POS: Vector2 = Vector2(592, 392)
const STOVE_POS: Vector2 = Vector2(520, 110)


func _state() -> Node:
	return tree.root.get_node("GameState")


func _item(id: String) -> ItemData:
	return load("res://data/items/%s.tres" % id) as ItemData


func _unlock_forest() -> void:
	_state().call("unlock_area", &"ash_forest")


func _bag_texts() -> PackedStringArray:
	return main.find_child("InventoryPanel", true, false).call("get_slot_texts", &"bag")


func _empty_forest_start(player_at: Vector2) -> void:
	await start_main()
	_unlock_forest()
	AshForestScript.set("next_seed", 5)
	router().call("go_to", &"forest", &"entrance")
	await wait(0.8)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	await wait_physics(2)
	player().global_position = player_at
	player().reset_physics_interpolation()


func _use_at(at: Vector2) -> void:
	player().global_position = at
	player().reset_physics_interpolation()
	await wait_physics(5)
	await tap(&"interact")
	await wait_physics(2)


func test_chopping_speed_depends_on_the_weapon() -> void:
	for pair: Array in [[CLEAVER, 8], [PICKAXE, 4], [HAMMER, 3], [AXE, 2]]:
		var trunk: OreVein = (load(TRUNK_SCENE) as PackedScene).instantiate() as OreVein
		tree.root.add_child(trunk)
		var weapon: WeaponData = load(pair[0])
		var hitbox: HitboxComponent = HitboxComponent.new()
		hitbox.damage = weapon.damage
		hitbox.mining_damage = weapon.mining_damage
		hitbox.chopping_damage = weapon.get_chopping_damage()
		var hurtbox: HurtboxComponent = trunk.get_node("%Hurtbox")
		var swings: int = 0
		while not trunk.is_broken() and swings < 12:
			hurtbox.receive_hit(hitbox.call("_damage_for", hurtbox), Vector2.ZERO, null)
			swings += 1
		check_eq(swings, pair[1], "%s fells a trunk in %d swings" % [weapon.id, pair[1]])
		hitbox.free()
		trunk.queue_free()
	var axe: WeaponData = load(AXE)
	check(axe.mining_damage < (load(PICKAXE) as WeaponData).mining_damage, "the axe is poor at mining coal")
	await wait_physics(1)


func test_felling_a_trunk_drops_ash_wood_into_the_bag() -> void:
	await _empty_forest_start(Vector2(200, 130))
	var trunk: OreVein = (load(TRUNK_SCENE) as PackedScene).instantiate() as OreVein
	trunk.position = Vector2(222, 132)
	level().get_node("Entities").add_child(trunk)
	await wait_physics(2)
	_state().call("equip_weapon", load(AXE))
	var audio: Node = main.find_child("Audio", true, false)
	(audio.get("played") as Array).clear()
	for i: int in 2:
		player().call("attack_towards", Vector2.RIGHT)
		await wait(0.5)
	check(not is_instance_valid(trunk), "two axe swings fell it")
	check((audio.get("played") as Array).has(&"wood_chop"), "wood sound on the hit")
	check((audio.get("played") as Array).has(&"wood_break"), "split sound")
	await wait_physics(2)
	var pickups: Array[Node2D] = []
	for child: Node in level().get_node("Entities").get_children():
		if child is Pickup:
			pickups.append(child as Node2D)
	for pickup: Node2D in pickups:
		if is_instance_valid(pickup):
			player().global_position = pickup.global_position
			player().reset_physics_interpolation()
			await wait_physics(3)
	var wood: int = (_state().get("bag") as Inventory).count_of(_item("ash_wood"))
	check(wood >= 2 and wood <= 3, "2–3 Ash Wood in the bag (%d)" % wood)
	var coal: int = (_state().get("bag") as Inventory).count_of(_item("ember_coal"))
	check(coal >= 1 and coal <= 2, "and 1–2 Ember Coal still alive inside (%d)" % coal)
	check(_bag_texts().has(str(wood)), "the bag panel shows the wood (%s)" % str(_bag_texts()))


func test_berry_bush_is_picked_once() -> void:
	await _empty_forest_start(Vector2(200, 130))
	var bush: BerryBush = null
	for child: Node in level().get_node("Entities").get_children():
		if child is BerryBush and int(child.get_meta(&"room_index", -1)) == 0:
			bush = child as BerryBush
	check(bush != null, "the start room has a berry bush")
	if bush == null:
		return
	check_eq(bush.get_prompt_key(), &"PROMPT_PICK_BERRIES", "prompt")
	player().global_position = bush.global_position + Vector2(0, 12)
	player().reset_physics_interpolation()
	await wait_physics(5)
	check(str(main.find_child("InteractionPrompt", true, false).get("text")).ends_with(tr(&"PROMPT_PICK_BERRIES")), "the prompt offers to pick")
	await tap(&"interact")
	await wait_physics(2)
	check(bush.is_picked, "picked with E")
	check((bush.get_node("%Sprite").get("texture") as Texture2D).resource_path == BerryBush.PICKED_ART, "the bush looks bare")
	await wait_physics(40)
	var berries: int = (_state().get("bag") as Inventory).count_of(_item("night_berry"))
	check(berries >= 2 and berries <= 3, "2–3 berries picked up (%d)" % berries)
	check(_bag_texts().has(str(berries)), "the bag panel shows them (%s)" % str(_bag_texts()))
	check_eq(bush.pick(), 0, "a bare bush gives nothing")
	check(not (bush.get_node("Interactable") as Interactable).enabled, "no prompt on a bare bush")


func test_forest_rooms_have_trunks_and_bushes() -> void:
	var trunks: int = 0
	var bushes: int = 0
	for scene: PackedScene in AshForestScript.call("all_room_scenes"):
		var room: Node = scene.instantiate()
		for child: Node in room.get_node("Entities").get_children():
			if child.scene_file_path == TRUNK_SCENE:
				trunks += 1
			elif child.scene_file_path == BUSH_SCENE:
				bushes += 1
		room.free()
	check(trunks >= 6, "trunks in the forest rooms (%d)" % trunks)
	check(bushes >= 4, "bushes in the forest rooms (%d)" % bushes)


func test_axe_third_swing_on_the_beat_hits_harder() -> void:
	await start_main()
	_state().call("equip_weapon", load(AXE))
	var attack: PlayerAttack = player().get_node("WeaponPivot") as PlayerAttack
	var hitbox: HitboxComponent = attack.get_node("Hitbox") as HitboxComponent
	var audio: Node = main.find_child("Audio", true, false)
	var damages: Array[int] = []
	var combos: Array[bool] = []
	(audio.get("played") as Array).clear()
	for i: int in 4:
		check(attack.attack_towards(Vector2.RIGHT), "swing %d" % (i + 1))
		await wait(0.2)
		damages.append(hitbox.damage)
		combos.append(attack.last_swing_combo)
		await wait(0.4)
	check_eq(damages, [2, 2, 4, 2] as Array[int], "on the beat: third swing +2 damage, then the combo starts again")
	check_eq(combos, [false, false, true, false] as Array[bool], "only the third is a finisher")
	check((audio.get("played") as Array).has(&"axe_combo"), "the finisher has its own sound")
	check((audio.get("played") as Array).has(&"rhythm_tick"), "an on-beat swing ticks")
	await wait(1.0)
	attack.attack_towards(Vector2.RIGHT)
	await wait(0.15)
	check_eq(attack.last_step_index, 0, "a pause off the beat starts over")
	# Eager: pressing again too early (before rhythm_min) restarts at step 1 with extra recovery.
	await wait(1.0)
	attack.attack_towards(Vector2.RIGHT)
	await wait(0.05)
	check(not attack.press_attack(Vector2.RIGHT), "an early press is buffered")
	attack.release_attack(Vector2.RIGHT)
	await wait(0.5)
	check_eq(attack.last_step_index, 0, "an eager press does not continue the combo")
	var pickaxe: WeaponData = load(PICKAXE)
	_state().call("equip_weapon", pickaxe)
	await wait(0.8)
	var pickaxe_damage: Array[int] = []
	for i: int in 3:
		attack.attack_towards(Vector2.RIGHT)
		await wait(0.2)
		pickaxe_damage.append(hitbox.damage)
		await wait(0.25)
	check_eq(pickaxe_damage, [2, 2, 3] as Array[int], "the pickaxe chains in its window: 2 / 2 / 3")


func test_axe_forges_three_levels() -> void:
	await start_main()
	var axe: WeaponData = load(AXE)
	check_eq(axe.max_forge_level(), 3, "three forge levels")
	var forged: WeaponData = _state().call("forged_weapon", axe, 3)
	check_eq(forged.get_chopping_damage(), 5, "chopping 4 + 1")
	check_eq(forged.finisher_damage_bonus, 2, "finisher bonus +1 +1")
	check_eq(forged.damage, 3, "damage 2 + 1")
	check(forged.timing_factor < axe.timing_factor, "faster swings")
	check_eq(axe.get_chopping_damage(), 4, "the base weapon is unchanged")
	var last_gold: int = 0
	for i: int in 3:
		var upgrade: WeaponUpgrade = axe.get_upgrade(i)
		check(upgrade.gold_cost > last_gold, "rising cost")
		last_gold = upgrade.gold_cost
		check(tr(upgrade.description_key) != String(upgrade.description_key), "level %d described" % (i + 1))
	TranslationServer.set_locale("vi")
	check_eq(tr(&"ITEM_WOODCUTTER_AXE_NAME"), "Rìu Tiều Phu", "Vietnamese name")


func test_axe_is_forged_only_after_the_forest_opens() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	_state().call("equip_weapon", load(PICKAXE))
	var rack: Node = level().find_child("WeaponRack", true, false)
	check_eq((rack.call("get_offered_weapons") as Array).size(), 1, "C4.1: the rack holds only owned weapons")
	_state().call("set", "hearth_level", 4)
	tree.root.get_node("EventBus").hearth_level_changed.emit(4)
	await _use_at(FORGE_POS)
	var forge_panel: Node = main.find_child("ForgePanel", true, false)
	check_eq(forge_panel.call("get_row_count"), 1, "no axe at the forge before the forest")
	forge_panel.call("close")
	await wait_physics(2)
	_unlock_forest()
	await wait_physics(1)
	var stash: Inventory = _state().get("stash")
	stash.add(_item("ember_coal"), 30)
	stash.add(_item("ash_wood"), 6)
	_state().call("add_gold", 250)
	await _use_at(FORGE_POS)
	check_eq(forge_panel.call("get_row_count"), 1, "C5.1: the forest alone does not teach the axe")
	forge_panel.call("close")
	await wait_physics(2)
	(_state().get("world") as WorldFlags).set_flag(&"blueprint_woodcutter_axe")
	await _use_at(FORGE_POS)
	check_eq(forge_panel.call("get_row_count"), 2, "the forge lists the axe once its blueprint is found")
	check_eq(forge_panel.call("get_level_text", 1), "Blueprint: Woodcutter Axe", "axe craft row")
	check_eq(forge_panel.call("get_cost_text", 1), "100 gold + 10 Ember Coal (have 30) + 6 Ash Wood (have 6)", "axe cost with wood")
	forge_panel.call("press_upgrade", 1)
	check_eq(_state().get("gold"), 150, "paid 100 gold")
	check_eq(stash.count_of(_item("ash_wood")), 0, "paid 6 wood")
	check_eq(main.find_child("DayGoldDisplay", true, false).call("get_gold_text"), "150 gold", "HUD gold updated")
	check_eq((_state().get("equipped_weapon") as WeaponData).id, &"woodcutter_axe", "carrying the axe")
	check_eq(forge_panel.call("get_level_text", 1), "Woodcutter Axe · level 0/3", "axe forge row")
	forge_panel.call("press_upgrade", 1)
	check_eq(forge_panel.call("get_level_text", 1), "Woodcutter Axe · level 1/3", "forged once")
	forge_panel.call("close")
	await wait_physics(2)
	check_eq((rack.call("get_offered_weapons") as Array).size(), 2, "the axe joins the rack")


func test_forest_dishes_appear_after_the_forest_and_cook() -> void:
	await start_main()
	TranslationServer.set_locale("en")
	var stove: Node = level().find_child("CookingStation", true, false)
	check_eq((stove.call("get_offered_recipes") as Array).size(), 1, "C4.1: only the stew before the forest")
	_unlock_forest()
	check_eq((stove.call("get_offered_recipes") as Array).size(), 2, "the tart after the forest opens (C5.1: glazed meat needs its scroll)")
	(_state().get("world") as WorldFlags).set_flag(&"recipe_sap_glazed")
	check_eq((stove.call("get_offered_recipes") as Array).size(), 3, "tart + glazed meat with the scroll (Antler's stew hidden until it falls)")
	var stash: Inventory = _state().get("stash")
	stash.add(_item("night_berry"), 4)
	await _use_at(STOVE_POS)
	var panel: Node = main.find_child("CookPanel", true, false)
	check_eq(panel.call("get_row_count"), 3, "the cook panel lists three")
	check(panel.call("is_button_enabled", 1), "the tart can be cooked")
	await cook_in_panel(1)
	await wait(2.5)
	check_eq(stash.count_of(_item("night_berry_tart")), 1, "tart in the stash")
	check_eq(stash.count_of(_item("night_berry")), 0, "berries used")
	check_eq(_item("night_berry_tart").get_buff_text(), "+2 max health, +3 tiles of sight in the Ash Fog", "tart buff text")
	check_eq(_item("sap_glazed_meat").get_buff_text(), "-1 damage from blasts", "glazed meat buff text")
	TranslationServer.set_locale("vi")
	check_eq(tr(&"ITEM_NIGHT_BERRY_TART_NAME"), "Bánh Quả Mọng Đêm", "Vietnamese name")
	check_eq(tr(&"ITEM_SAP_GLAZED_MEAT_NAME"), "Thịt Sói Nướng Nhựa", "Vietnamese name")


func test_tart_widens_sight_in_the_fog() -> void:
	await start_main()
	_unlock_forest()
	(_state().get("stash") as Inventory).add(_item("night_berry_tart"), 1)
	check(_state().call("eat_from_stash", _item("night_berry_tart")), "ate the tart")
	check_eq(main.find_child("HUD", true, false).call("get_food_icon_id"), &"night_berry_tart", "HUD shows the tart")
	AshForestScript.set("next_seed", 5)
	router().call("go_to", &"forest", &"entrance")
	await wait(0.8)
	var fog: AshFog = level().call("get_fog")
	check_eq(fog.get_vision_radius(), fog.vision_radius + 40.0, "sight radius +40 px")


func test_glazed_meat_softens_wisp_blasts() -> void:
	await start_main()
	_unlock_forest()
	(_state().get("stash") as Inventory).add(_item("sap_glazed_meat"), 1)
	check(_state().call("eat_from_stash", _item("sap_glazed_meat")), "ate the glazed meat")
	AshForestScript.set("next_seed", 5)
	router().call("go_to", &"forest", &"entrance")
	await wait(0.8)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	player().global_position = Vector2(200, 130)
	player().reset_physics_interpolation()
	await wait_physics(2)
	var wisp: AshWisp = (load(WISP_SCENE) as PackedScene).instantiate() as AshWisp
	level().call("add_enemy", wisp, Vector2(230, 130))
	wisp.moves.moves.assign([wisp.moves.get_move(&"burst")])  # not its dart: the blast is measured
	var health: HealthComponent = player().call("get_health")
	var before: int = health.current_health
	for i: int in 300:
		await tree.physics_frame
		if not is_instance_valid(wisp) or wisp.exploded:
			break
	await wait(0.3)
	check_eq(health.current_health, before - 1, "the blast (2) does only 1")
	check_eq(int(main.find_child("HUD", true, false).get("current_health")), health.current_health, "HUD shows it")


func test_debug_alt_f9_fills_the_stash_with_forest_ingredients() -> void:
	await start_main()
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_F9
	key.keycode = KEY_F9
	key.alt_pressed = true
	key.pressed = true
	Input.parse_input_event(key)
	await tree.process_frame
	key = key.duplicate() as InputEventKey
	key.pressed = false
	Input.parse_input_event(key)
	await tree.process_frame
	var stash: Inventory = _state().get("stash")
	for id: String in ["ash_wood", "night_berry", "ash_wolf_meat", "tree_sap"]:
		check_eq(stash.count_of(_item(id)), 5, "+5 %s" % id)
	check_eq(int(player().call("get_health").get("current_health")), int(player().call("get_health").get("max_health")), "Alt+F9 is not the F9 death key")
