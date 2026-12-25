extends Node
## Debug-only hotkeys of the Ash Forest batch (Lô Rừng Tro). Alt+F keys; Alt+F4 is never used (it
## closes the window on Windows) and F11 stays god mode. Freed immediately in release builds.
## Alt+F1: unlock the Ash Forest and go there · Alt+F2: next forest floor (1 → 2 → 3 → 1, C5.1)
## Alt+F3: forest floor 3 before the boss door, opened (from anywhere)
## Alt+F5: +3 Ember Coal in the bag (lanterns) · Alt+F12: light every lantern of this forest
## Alt+F6: an Ash Wolf pack · Alt+F7: a Hollow Root · Alt+F8: an Ash Wisp (beside Maren, any level)
## Alt+F9: +5 Ash Wood, Night Berry, Ash Wolf Meat and Tree Sap in the stash
## Alt+F10: count the Ash Antler as defeated (letter part, smoked stew recipe)
## Alt+F11 (Lô Nhân Viên): the Iron Key (opens the Hiring Board), then every staff member hired free
## Ctrl+F8: a lodger in every free guest room (R5) · Ctrl+F12: Ash Road quest step (R5: mail bag
## quest done → quest started → tin in the bag)

const ForestScript: GDScript = preload("res://scenes/dungeon/ash_forest.gd")
const EMBER_COAL: ItemData = preload("res://data/items/ember_coal.tres")
const DEBUG_COAL_IN_BAG: int = 3
const WOLF_PACK_SCENE: PackedScene = preload("res://scenes/enemies/ash_wolf_pack.tscn")
const ROOT_SCENE: PackedScene = preload("res://scenes/enemies/hollow_root.tscn")
const WISP_SCENE: PackedScene = preload("res://scenes/enemies/ash_wisp.tscn")
const SPAWN_OFFSET: Vector2 = Vector2(72.0, 0.0)
const FOREST_INGREDIENTS: Array[StringName] = [&"ash_wood", &"night_berry", &"ash_wolf_meat", &"tree_sap"]
const DEBUG_ITEM_AMOUNT: int = 5
const INN_DEBUG_GUESTS: Array[StringName] = [&"weary_traveler", &"old_miner", &"ash_courier", &"hunter"]


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	process_mode = Node.PROCESS_MODE_ALWAYS


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.alt_pressed:
		_handle_alt_key(key.physical_keycode)
	elif key.ctrl_pressed and not key.shift_pressed:
		_handle_ctrl_key(key.physical_keycode)


func _handle_alt_key(keycode: Key) -> void:
	match keycode:
		KEY_F1:
			GameState.unlock_area(GameState.FOREST_AREA)
			SceneRouter.go_to(SceneRouter.FOREST, &"entrance")
			print("Debug: Ash Forest")
		KEY_F2:
			GameState.unlock_area(GameState.FOREST_AREA)
			var current: AshForest = SceneRouter.get_current_level() as AshForest
			var target: int = current.floor_number % AshForest.FLOORS.size() + 1 if current != null else 1
			MineTravel.next_forest_floor = target
			SceneRouter.go_to(SceneRouter.FOREST, &"entrance")
			print("Debug: forest floor %d" % target)
		KEY_F3:
			GameState.unlock_area(GameState.FOREST_AREA)
			ForestScript.set("start_at_boss_gate", true)
			SceneRouter.go_to(SceneRouter.FOREST, &"entrance")
			print("Debug: forest boss door")
		KEY_F5:
			GameState.bag.add(EMBER_COAL, DEBUG_COAL_IN_BAG)
			print("Debug: +%d Ember Coal in the bag" % DEBUG_COAL_IN_BAG)
		KEY_F6:
			_spawn_enemy(WOLF_PACK_SCENE)
		KEY_F7:
			_spawn_enemy(ROOT_SCENE)
		KEY_F8:
			_spawn_enemy(WISP_SCENE)
		KEY_F9:
			for id: StringName in FOREST_INGREDIENTS:
				GameState.stash.add(ItemDB.get_item(id), DEBUG_ITEM_AMOUNT)
			print("Debug: +%d of each forest ingredient in the stash" % DEBUG_ITEM_AMOUNT)
		KEY_F10:
			GameState.record_antler_kill(&"LETTER_ANTLER")
			print("Debug: Ash Antler counted as defeated")
		KEY_F11:
			GameState.world.set_flag(GameState.DEMO_KEY_FLAG)
			for data: StaffData in GameState.STAFF_TABLE.staff:
				GameState.hire_staff(data, true)
			print("Debug: Hiring Board open, every staff member hired")
		KEY_F12:
			var forest: AshForest = SceneRouter.get_current_level() as AshForest
			if forest != null:
				for lantern: Lantern in forest.get_lanterns():
					lantern.light(true)
				print("Debug: every lantern lit")


func _handle_ctrl_key(keycode: Key) -> void:
	match keycode:
		KEY_F8:
			for id: StringName in INN_DEBUG_GUESTS:
				GameState.inn.check_in(id)
			print("Debug: lodgers in the free rooms")
		KEY_F12:
			var first: QuestData = QuestBook.get_quest(&"lost_mail_bag")
			var quest: QuestData = QuestBook.get_quest(&"ash_road")
			if GameState.get_quest_state(first.id) != QuestData.State.DONE:
				GameState.start_quest(first)
				GameState.bag.add(first.item, 1)
				GameState.complete_quest(first)
				print("Debug: mail bag quest done")
			elif GameState.get_quest_state(quest.id) == QuestData.State.NONE:
				GameState.unlock_area(GameState.FOREST_AREA)
				GameState.start_quest(quest)
				print("Debug: Ash Road quest started")
			elif not GameState.has_quest_item(quest):
				GameState.bag.add(quest.item, 1)
				print("Debug: courier's tin in the bag")


func _spawn_enemy(scene: PackedScene) -> void:
	var level: Level = SceneRouter.get_current_level()
	var player: Node2D = level.get_player() if level != null else null
	if player != null:
		level.add_enemy(scene.instantiate() as Node2D, player.global_position + SPAWN_OFFSET)
