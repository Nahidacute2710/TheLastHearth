class_name Ending
extends RefCounted
## How far the end of the story has gone (D4), kept in the world flags so quitting in the middle of it
## loses nothing: 0 = not begun, 1…LAST = the scene to play next (EndingStage), DONE_FLAG = all seen.

## 1 the meeting, 2 the soup, 3 the stairs, 4 the mornings after, 5 the last morning, 6 the credits.
const LAST: int = 6
const STEP_FLAG: StringName = &"ending_step"
const DONE_FLAG: StringName = &"ending_done"
## What H2-08 needs before anybody goes down: the hearth, and the other side of the wall.
const HEARTH_NEEDED: int = 8


static func step() -> int:
	return GameState.world.get_value(STEP_FLAG)


## The fire has been shared out and there is still something to see.
static func is_playing() -> bool:
	return step() > 0 and not is_done()


static func is_done() -> bool:
	return GameState.world.has(DONE_FLAG)


static func begin() -> void:
	if step() == 0:
		GameState.world.set_flag(STEP_FLAG, 1)


static func advance(to: int) -> void:
	GameState.world.set_flag(STEP_FLAG, to)


static func finish() -> void:
	GameState.world.set_flag(DONE_FLAG)


## The door under the stairs opens: hearth 8, the warm wall read, not the demo.
static func is_cellar_open() -> bool:
	return GameState.hearth_level >= HEARTH_NEEDED and GameState.world.has(&"seen_warm_wall") and not GameState.is_demo_build()
