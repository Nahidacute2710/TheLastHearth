class_name MineTravel
extends RefCounted
## Where the next mine / forest visit starts (C2, C5.1). Kept apart from the level scripts so stairs
## and stations inside the floor scenes do not reference the level script that preloads those
## scenes (load cycle).

const FLOOR_COUNT: int = 3

## Floor of the next mine built (0 = floor 1). Set by stairs, lifts, tests and debug keys.
static var next_floor: int = 0
## Floor of the next Ash Forest built (0 = floor 1). Set by forest stairs, campfires, tests, debug.
static var next_forest_floor: int = 0


## Sets the next floor of the area behind `level_id` (SceneRouter.DUNGEON or FOREST).
static func set_next(level_id: StringName, floor_index: int) -> void:
	if level_id == &"forest":
		next_forest_floor = floor_index
	else:
		next_floor = floor_index
