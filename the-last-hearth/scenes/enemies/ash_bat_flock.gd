class_name AshBatFlock
extends Node2D
## Places a flock of Ash Bats (min_count..max_count) around itself when it enters a level, then
## frees itself. Rooms place one flock per "B". The count depends on the flock position, so the
## same mine seed always gives the same flocks.

const BAT_SCENE: PackedScene = preload("res://scenes/enemies/ash_bat.tscn")
const OFFSETS: Array[Vector2] = [Vector2(0, -12), Vector2(-14, 8), Vector2(14, 8), Vector2(0, 20)]

## The bats' data (read by the economy simulation, which cannot run this node).
@export var data: EnemyData
@export var min_count: int = 3
@export var max_count: int = 4

var _target: Node2D = null


func _ready() -> void:
	_spawn.call_deferred()


func set_target(new_target: Node2D) -> void:
	_target = new_target


## Average flock size (economy simulation).
func expected_count() -> float:
	return (min_count + max_count) / 2.0


func get_count() -> int:
	var spread: int = max_count - min_count + 1
	return min_count + absi(int(position.x) * 31 + int(position.y) * 17) % spread


func _spawn() -> void:
	var parent: Node = get_parent()
	for i: int in get_count():
		var bat: Enemy = BAT_SCENE.instantiate() as Enemy
		bat.position = position + OFFSETS[i % OFFSETS.size()]
		if has_meta(&"room_index"):
			bat.set_meta(&"room_index", get_meta(&"room_index"))
		parent.add_child(bat)
		bat.reset_physics_interpolation()
		if _target != null and is_instance_valid(_target):
			bat.set_target(_target)
	queue_free()
