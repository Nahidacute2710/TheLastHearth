extends Node
## Debug-only hotkeys for quick playtesting. Freed immediately in release builds.
## F1: toggle EN/VI · F2: go to the mine · F3: go to the tavern
## F4: heal to full · F9: kill the player · F10: spawn a Hollow Miner next to the player · F11: toggle god mode
## F5: spawn an Ash Bat flock · F6: spawn a Hollow Thrower · F7: spawn a Coal Beetle (next to the player)
## Shift+F1: +5 Cave Mushroom in the bag · Shift+F2: +5 in the stash · Shift+F3: next day · Shift+F4: +50 gold
## Shift+F9: delete the save file · Shift+F10: +10 Ember Coal in the stash
## Shift+F11: raise the Hearth Flame to the next level for free · Shift+F5: own every weapon
## Ctrl+F2: go to the mine again with the same layout (seed of the last mine, printed in the log)
## Ctrl+F3: go to the boss door (Hollow Foreman) of the current mine, or of a new mine from the tavern
## Shift+F6: +5 Bat Wing and +5 Glowing Moss in the stash · Shift+F7: one of every dish in the stash
## Ctrl+F4: mark the Hollow Foreman as beaten (unlocks the Ember Hotpot recipe, no reward)
## Ctrl+F5: clear this run's food buff (eat again)
## Ctrl+F6: forge the carried weapon one level up for free (S0)
## Ctrl+F7: the lost mail bag quest: start it, or (when active) put the mail bag in the bag (S3)
## Ctrl+F9: show the first-play hints again (clears the hint flags) · Ctrl+F10: replay the intro (S4)
## Alt+F keys (Lô Rừng Tro): see forest_debug_tools.gd.
## F8 (C1.6): the test room (weapons, skills, obstacles, armoured dummy); F8 again resets it.
## Ctrl+F1: reach the demo goal (Foreman beaten, Hearth level 4, screen not seen yet); the screen opens in the tavern (S5)

const MineScript: GDScript = preload("res://scenes/dungeon/abandoned_mine.gd")
const MINER_SCENE: PackedScene = preload("res://scenes/enemies/hollow_miner.tscn")
const BAT_FLOCK_SCENE: PackedScene = preload("res://scenes/enemies/ash_bat_flock.tscn")
const THROWER_SCENE: PackedScene = preload("res://scenes/enemies/hollow_thrower.tscn")
const BEETLE_SCENE: PackedScene = preload("res://scenes/enemies/coal_beetle.tscn")
const FAR_SPAWN_OFFSET: Vector2 = Vector2(90.0, 0.0)
const SPAWN_OFFSET: Vector2 = Vector2(40.0, 0.0)
const MUSHROOM: ItemData = preload("res://data/items/cave_mushroom.tres")
const EMBER_COAL: ItemData = preload("res://data/items/ember_coal.tres")
const INGREDIENTS: Array[ItemData] = [
	preload("res://data/items/bat_wing.tres"),
	preload("res://data/items/glow_moss.tres"),
]
const DEBUG_ITEM_AMOUNT: int = 5
const DEBUG_COAL_AMOUNT: int = 10
const DEBUG_GOLD_AMOUNT: int = 50


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	process_mode = Node.PROCESS_MODE_ALWAYS


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	# Alt+F keys belong to ForestDebugTools (R1).
	if key.alt_pressed:
		return
	handle_debug_key(key.physical_keycode, key.shift_pressed, key.ctrl_pressed)


## One debug key (also called by tests).
func handle_debug_key(keycode: Key, shift: bool, ctrl: bool) -> void:
	if shift:
		_handle_shift_key(keycode)
		return
	if ctrl:
		_handle_ctrl_key(keycode)
		return
	match keycode:
		KEY_F8:
			SceneRouter.go_to(SceneRouter.TEST_ROOM, &"default")
			print("Debug: test room")
		KEY_F1:
			var next_locale: String = "en" if TranslationServer.get_locale().begins_with("vi") else "vi"
			SaveManager.set_locale(next_locale)
			print("Debug: locale = %s" % next_locale)
		KEY_F2:
			SceneRouter.go_to(SceneRouter.DUNGEON, &"entrance")
		KEY_F3:
			SceneRouter.go_to(SceneRouter.TAVERN, &"cellar_door")
		KEY_F4:
			var player: Player = _get_player()
			if player != null:
				player.heal_full()
		KEY_F9:
			var player: Player = _get_player()
			if player != null:
				player.get_health().take_damage(9999)
		KEY_F10:
			_spawn_enemy(MINER_SCENE, SPAWN_OFFSET)
		KEY_F5:
			_spawn_enemy(BAT_FLOCK_SCENE, FAR_SPAWN_OFFSET)
		KEY_F6:
			_spawn_enemy(THROWER_SCENE, FAR_SPAWN_OFFSET)
		KEY_F7:
			_spawn_enemy(BEETLE_SCENE, FAR_SPAWN_OFFSET)
		KEY_F11:
			var player: Player = _get_player()
			if player != null:
				player.set_god_mode(not player.is_god_mode())
				print("Debug: god mode = %s" % player.is_god_mode())


func _handle_shift_key(keycode: Key) -> void:
	match keycode:
		KEY_F1:
			GameState.bag.add(MUSHROOM, DEBUG_ITEM_AMOUNT)
		KEY_F2:
			GameState.stash.add(MUSHROOM, DEBUG_ITEM_AMOUNT)
		KEY_F3:
			GameState.advance_day()
		KEY_F4:
			GameState.add_gold(DEBUG_GOLD_AMOUNT)
		KEY_F9:
			SaveManager.delete_save()
			print("Debug: save deleted (%s)" % SaveManager.get_save_path())
		KEY_F5:
			for id: StringName in ItemDB.ITEM_PATHS:
				var weapon: WeaponData = ItemDB.get_item(id) as WeaponData
				if weapon != null and not GameState.owns_weapon(id):
					GameState.owned_weapons.append(id)
			GameState.equip_weapon(GameState.equipped_weapon)
			print("Debug: all weapons owned")
		KEY_F10:
			GameState.stash.add(EMBER_COAL, DEBUG_COAL_AMOUNT)
		KEY_F6:
			for item: ItemData in INGREDIENTS:
				GameState.stash.add(item, DEBUG_ITEM_AMOUNT)
		KEY_F7:
			for id: StringName in ItemDB.ITEM_PATHS:
				var item: ItemData = ItemDB.get_item(id)
				if item.is_food():
					GameState.stash.add(item, 1)
		KEY_F11:
			if GameState.kindle_hearth(true):
				print("Debug: Hearth Flame level %d" % GameState.hearth_level)


func _get_player() -> Player:
	var level: Level = SceneRouter.get_current_level()
	return level.get_player() if level != null else null


func _handle_ctrl_key(keycode: Key) -> void:
	match keycode:
		KEY_F2:
			var seed_value: int = int(MineScript.get("last_seed"))
			MineScript.set("next_seed", seed_value)
			print("Debug: mine again with seed %d" % seed_value)
			SceneRouter.go_to(SceneRouter.DUNGEON, &"entrance")
		KEY_F3:
			var level: Level = SceneRouter.get_current_level()
			if level != null and level.has_method(&"move_player_to_boss_gate"):
				level.call(&"move_player_to_boss_gate")
			else:
				MineScript.set("start_at_boss_gate", true)
				SceneRouter.go_to(SceneRouter.DUNGEON, &"entrance")
			print("Debug: boss door")
		KEY_F4:
			GameState.foreman_defeated = true
			print("Debug: Hollow Foreman marked as beaten")
		KEY_F5:
			GameState.call(&"_set_food_buff", null)
			print("Debug: food buff cleared")
		KEY_F7:
			var quest: QuestData = QuestBook.get_quest(&"lost_mail_bag")
			if GameState.get_quest_state(quest.id) == QuestData.State.NONE:
				GameState.start_quest(quest)
				print("Debug: quest started")
			elif not GameState.has_quest_item(quest):
				GameState.bag.add(quest.item, 1)
				print("Debug: mail bag in the bag")
		KEY_F1:
			GameState.foreman_defeated = true
			while GameState.hearth_level < GameState.DEMO_END_HEARTH_LEVEL and GameState.kindle_hearth(true):
				pass
			GameState.story_flags.erase(GameState.DEMO_END_FLAG)
			print("Debug: demo goal reached")
		KEY_F9:
			GameState.clear_flags_with_prefix("hint_")
			print("Debug: first-play hints reset")
		KEY_F10:
			get_parent().call(&"play_intro")
			print("Debug: intro replayed")
		KEY_F6:
			if GameState.upgrade_weapon(GameState.equipped_weapon, true):
				print("Debug: carried weapon forged to level %d" % GameState.get_weapon_level(GameState.equipped_weapon.id))


## Adds an enemy (or a flock) beside the player, in the current level.
func _spawn_enemy(scene: PackedScene, offset: Vector2) -> void:
	var level: Level = SceneRouter.get_current_level()
	var player: Player = _get_player()
	if level != null and player != null:
		level.add_enemy(scene.instantiate() as Node2D, player.global_position + offset)
