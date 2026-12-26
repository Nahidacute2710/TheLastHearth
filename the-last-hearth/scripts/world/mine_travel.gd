class_name MineTravel
extends RefCounted
## Where the next mine / forest visit starts (C2, C5.1). Kept apart from the level scripts so stairs
## and stations inside the floor scenes do not reference the level script that preloads those
## scenes (load cycle).

const FLOOR_COUNT: int = 3
## D2: the Ash Forest has four.
const FOREST_FLOORS: int = 4
const RUINS_FLOORS: int = 5
const CELLAR_FLOORS: int = 2

## Floor of the next mine built (0 = floor 1). Set by stairs, lifts, tests and debug keys.
static var next_floor: int = 0
## Floor of the next Ash Forest built (0 = floor 1). Set by forest stairs, campfires, tests, debug.
static var next_forest_floor: int = 0
## Floor of the next Ruins built (0 = floor 1). Set by ruins stairs, Procession Lamps, tests, debug.
static var next_ruins_floor: int = 0
## Floor of the next Cellar built (0 = floor 1). Set by its stairs, the tavern door, tests, debug (D4).
static var next_cellar_floor: int = 0
## Room whose station the "lift" spawn stands beside (&"" = the entrance). Read and cleared by
## FixedDungeon when the next floor is built.
static var next_room: StringName = &""


## Sets the next floor of the area behind `level_id` (SceneRouter.DUNGEON, FOREST, RUINS or CELLAR).
static func set_next(level_id: StringName, floor_index: int) -> void:
	if level_id == &"forest":
		next_forest_floor = floor_index
	elif level_id == &"ruins":
		next_ruins_floor = floor_index
	elif level_id == &"cellar":
		next_cellar_floor = floor_index
	else:
		next_floor = floor_index
