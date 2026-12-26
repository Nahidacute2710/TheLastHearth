extends Node
## Debug-only hotkeys of the Vael Ruins (C6): Alt + a digit, so no function key is taken from the
## editor. Freed immediately in release builds.
## Alt+1: open the Ruins and go to floor 1 · Alt+2: next Ruins floor (1 → … → 5 → 1)
## Alt+3: floor 5 before the boss door, opened (from anywhere)
## Alt+4 … Alt+8: townsfolk procession, Shield Guard, Drifting Lantern, Lesser Scribe, Watching
## Statue (beside Maren, any level) · Alt+9: light every Procession Lamp, give the Seal and keys
## Alt+0: count the Hollow Celebrant as defeated and give every reward of the Ruins (4 awakenings,
## Root Coal shard, Guild Seal, weapon plans, the crack under the cellar stairs)

const RuinsScript: GDScript = preload("res://scenes/dungeon/ruins.gd")
const SPAWN_OFFSET: Vector2 = Vector2(80.0, 0.0)
const SPAWNS: Dictionary[int, String] = {
	KEY_4: "res://scenes/enemies/ruins/hollow_procession.tscn",
	KEY_5: "res://scenes/enemies/ruins/shield_guard.tscn",
	KEY_6: "res://scenes/enemies/ruins/drift_lantern.tscn",
	KEY_7: "res://scenes/enemies/ruins/lesser_scribe.tscn",
	KEY_8: "res://scenes/enemies/ruins/watching_statue.tscn",
}
const REWARDS: PackedStringArray = ["awakening_1", "awakening_2", "awakening_3", "awakening_4", "root_coal_shard", "key_guild_seal",
	"blueprint3_rusty_pickaxe", "blueprint3_kitchen_cleaver", "blueprint3_smith_hammer", "blueprint3_woodcutter_axe", "seen_warm_wall"]
const KEYS: Array[StringName] = [&"key_guild_seal", &"key_hearthkeepers", &"key_storeroom", &"key_temple", &"key_temple_store"]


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
		KEY_1:
			_go(1)
		KEY_2:
			var current: VaelRuins = SceneRouter.get_current_level() as VaelRuins
			_go(current.floor_number % MineTravel.RUINS_FLOORS + 1 if current != null else 1)
		KEY_3:
			RuinsScript.set("start_at_boss_gate", true)
			_go(MineTravel.RUINS_FLOORS)
		KEY_9:
			for lamp: Array in ProcessionLamp.ROAD:
				GameState.world.set_flag(lamp[0])
			for flag: StringName in KEYS:
				GameState.world.set_flag(flag)
			print("Debug: Procession Lamps lit, Ruins keys given")
		KEY_0:
			GameState.record_celebrant_kill()
			WorldProp.give_grants(REWARDS)
			print("Debug: Hollow Celebrant counted as defeated, Ruins rewards given")
		_:
			if SPAWNS.has(key.physical_keycode):
				_spawn(SPAWNS[key.physical_keycode])


func _go(floor_index: int) -> void:
	GameState.unlock_area(GameState.RUINS_AREA)
	MineTravel.next_ruins_floor = floor_index
	SceneRouter.go_to(SceneRouter.RUINS, &"entrance")
	print("Debug: Ruins floor %d" % floor_index)


func _spawn(path: String) -> void:
	var level: Level = SceneRouter.get_current_level()
	var player: Node2D = level.get_player() if level != null else null
	if player != null:
		level.add_enemy((load(path) as PackedScene).instantiate() as Node2D, player.global_position + SPAWN_OFFSET)
