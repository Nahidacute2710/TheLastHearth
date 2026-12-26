extends Node
## Debug-only hotkeys of the Cellar and the ending (D4): Alt + a letter. Freed in release builds.
## Alt+H: open the Cellar and go to floor 1, again for floor 2 · Alt+B: before the Breath's door
## Alt+N: everybody named is home, the regulars' ash at rest · Alt+E: play the ending from here
## Alt+M: the tavern after the end

const CellarScript: GDScript = preload("res://scenes/dungeon/hearth_cellar.gd")


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	process_mode = Node.PROCESS_MODE_ALWAYS


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or not key.alt_pressed or key.ctrl_pressed:
		return
	match key.physical_keycode:
		KEY_H:
			var current: HearthCellar = SceneRouter.get_current_level() as HearthCellar
			_go(current.floor_number % MineTravel.CELLAR_FLOORS + 1 if current != null else 1)
		KEY_B:
			CellarScript.set("start_at_boss_gate", true)
			_go(MineTravel.CELLAR_FLOORS)
		KEY_N:
			for worker: WorkerData in WorkerDb.all():
				GameState.world.set_flag(worker.saved_flag())
				GameState.world.set_flag(worker.thanked_flag())
			for id: StringName in [&"traveler", &"miner", &"hunter", &"courier"]:
				GameState.world.set_flag(AshGuest.flag_of(id))
			print("Debug: all twelve are home, the ash guests at rest")
		KEY_E:
			_open()
			GameState.world.set_flag(Ending.DONE_FLAG, 0)
			Ending.advance(1)
			EventBus.ending_requested.emit()
		KEY_M:
			_open()
			Ending.advance(1)
			Ending.finish()
			SceneRouter.go_to(SceneRouter.TAVERN, &"cellar_door")
			print("Debug: after the ending")


## What the door under the stairs waits for.
func _open() -> void:
	GameState.unlock_area(GameState.FOREST_AREA)
	GameState.unlock_area(GameState.RUINS_AREA)
	GameState.record_celebrant_kill()
	GameState.world.set_flag(&"root_coal_shard")
	GameState.world.set_flag(CellarCrack.SEEN_WALL)
	while GameState.hearth_level < Ending.HEARTH_NEEDED and GameState.kindle_hearth(true):
		pass


func _go(floor_index: int) -> void:
	_open()
	MineTravel.next_cellar_floor = floor_index
	SceneRouter.go_to(SceneRouter.CELLAR, &"entrance")
	print("Debug: Cellar floor %d" % floor_index)
