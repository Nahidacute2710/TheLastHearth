class_name FootSteps
extends Node
## D5: Maren's steps, one for every STRIDE px she really walked (not for a dodge or a push), on the floor
## of the place she is in.

const STRIDE: float = 27.0
## Faster than this in one frame is not walking (dodge, teleport), in px per second.
const RUN_LIMIT: float = 190.0
const FLOORS: Dictionary[StringName, StringName] = {
	&"tavern": &"step_wood", &"dungeon": &"step_stone", &"forest": &"step_leaves", &"ruins": &"step_marble", &"cellar": &"step_earth", &"test_room": &"step_stone",
}

var _walked: float = 0.0
var _last: Vector2 = Vector2.INF

@onready var _player: Player = get_parent() as Player


func _physics_process(delta: float) -> void:
	var at: Vector2 = _player.global_position
	var moved: float = at.distance_to(_last) if _last != Vector2.INF else 0.0
	_last = at
	if _player.velocity.length() < 8.0 or moved > RUN_LIMIT * delta:
		_walked = minf(_walked, STRIDE * 0.6)  # the first step after standing comes soon
		return
	_walked += moved
	if _walked >= STRIDE:
		_walked = 0.0
		EventBus.sfx_requested.emit(floor_sound())


static func floor_sound() -> StringName:
	return FLOORS.get(SceneRouter.current_level_id, &"step_stone")
