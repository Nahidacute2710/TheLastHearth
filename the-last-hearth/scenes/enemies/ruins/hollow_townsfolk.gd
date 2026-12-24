class_name HollowTownsfolk
extends HollowMiner
## Hollow Townsfolk (C6): one of the procession. Marches to and fro in line and pays Maren no heed
## until she comes within `wake_radius` (cuts through the line) or one of the line is hurt: then the
## whole line turns on her. Weak, but never alone. Attack: bows its head, then swings its arms.

const LINE_GROUP_PREFIX: String = "procession_line_"

## Walks this far one way before the line turns around (px); 0 = stands.
@export var march_distance: float = 0.0
@export var march_speed: float = 14.0
## Comes awake when Maren is this close (px) 🧪.
@export var wake_radius: float = 30.0

## Set by HollowProcession; the same for the whole line.
var march_direction: Vector2 = Vector2.RIGHT

var _calm: bool = true
var _marched: float = 0.0
## Freed-safe on purpose: the line is a tree group, not a list of node references (BUG-002).
var _line: StringName = &""


func join_line(id: int) -> void:
	_line = StringName(LINE_GROUP_PREFIX + str(id))
	add_to_group(_line)


func is_calm() -> bool:
	return _calm


func _process_idle(delta: float) -> void:
	if can_see_target(wake_radius):
		_notice_target()
		return
	velocity = Vector2.ZERO
	if not _calm or march_distance <= 0.0:
		return
	velocity = march_direction * march_speed
	_marched += march_speed * delta
	if _marched >= march_distance or is_on_wall():
		_marched = 0.0
		march_direction = -march_direction


func _change_state(new_state: State) -> void:
	super._change_state(new_state)
	if new_state == State.IDLE:
		_calm = true
	elif _calm:
		_wake_line()


## The whole line turns on Maren.
func _wake_line() -> void:
	_calm = false
	if _line == &"" or not is_inside_tree():
		return
	for node: Node in get_tree().get_nodes_in_group(_line):
		var other: HollowTownsfolk = node as HollowTownsfolk
		if other != null and other != self and other.is_calm() and not other.is_dead():
			other.join_fight(target)


func join_fight(enemy_target: Node2D) -> void:
	if enemy_target == null or not is_instance_valid(enemy_target):
		return
	target = enemy_target
	_calm = false
	_notice_target()
