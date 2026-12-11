extends Node
## Debug-only hotkeys of the Ash Forest batch (Lô Rừng Tro). Alt+F keys; Alt+F4 is never used (it
## closes the window on Windows) and F11 stays god mode. Freed immediately in release builds.
## Alt+F1: unlock the Ash Forest and go there · Alt+F2: the forest again with the same layout
## Alt+F3: the boss door of the forest (from anywhere)
## Alt+F5: +3 Ember Coal in the bag (lanterns) · Alt+F12: light every lantern of this forest

const ForestScript: GDScript = preload("res://scenes/dungeon/ash_forest.gd")
const EMBER_COAL: ItemData = preload("res://data/items/ember_coal.tres")
const DEBUG_COAL_IN_BAG: int = 3


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	process_mode = Node.PROCESS_MODE_ALWAYS


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or not key.alt_pressed:
		return
	match key.physical_keycode:
		KEY_F1:
			GameState.unlock_area(GameState.FOREST_AREA)
			SceneRouter.go_to(SceneRouter.FOREST, &"entrance")
			print("Debug: Ash Forest")
		KEY_F2:
			var seed_value: int = int(ForestScript.get("last_seed"))
			ForestScript.set("next_seed", seed_value)
			SceneRouter.go_to(SceneRouter.FOREST, &"entrance")
			print("Debug: forest again with seed %d" % seed_value)
		KEY_F3:
			var level: Level = SceneRouter.get_current_level()
			if level is AshForest:
				(level as AshForest).move_player_to_boss_gate()
			else:
				ForestScript.set("start_at_boss_gate", true)
				SceneRouter.go_to(SceneRouter.FOREST, &"entrance")
			print("Debug: forest boss door")
		KEY_F5:
			GameState.bag.add(EMBER_COAL, DEBUG_COAL_IN_BAG)
			print("Debug: +%d Ember Coal in the bag" % DEBUG_COAL_IN_BAG)
		KEY_F12:
			var forest: AshForest = SceneRouter.get_current_level() as AshForest
			if forest != null:
				for lantern: Lantern in forest.get_lanterns():
					lantern.light(true)
				print("Debug: every lantern lit")
