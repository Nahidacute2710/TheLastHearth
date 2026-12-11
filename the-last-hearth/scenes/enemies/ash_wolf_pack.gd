class_name AshWolfPack
extends Node2D
## Places a pack of Ash Wolves (min_count..max_count) around itself when it enters a level, then
## frees itself. Each wolf gets its own flank slot (behind, left, right). The count depends on the
## pack position, so the same forest seed always gives the same packs.

const WOLF_SCENE: PackedScene = preload("res://scenes/enemies/ash_wolf.tscn")
const OFFSETS: Array[Vector2] = [Vector2(0, -10), Vector2(-16, 8), Vector2(16, 8)]

## The wolves' data (read by the economy simulation, which cannot run this node).
@export var data: EnemyData
@export var min_count: int = 2
@export var max_count: int = 3

var _target: Node2D = null


func _ready() -> void:
	_spawn.call_deferred()


func set_target(new_target: Node2D) -> void:
	_target = new_target


## Average pack size (economy simulation).
func expected_count() -> float:
	return (min_count + max_count) / 2.0


func get_count() -> int:
	var spread: int = max_count - min_count + 1
	return min_count + absi(int(position.x) * 31 + int(position.y) * 17) % spread


func _spawn() -> void:
	var parent: Node = get_parent()
	for i: int in get_count():
		var wolf: AshWolf = WOLF_SCENE.instantiate() as AshWolf
		wolf.position = position + OFFSETS[i % OFFSETS.size()]
		wolf.pack_slot = i
		if has_meta(&"room_index"):
			wolf.set_meta(&"room_index", get_meta(&"room_index"))
		parent.add_child(wolf)
		wolf.reset_physics_interpolation()
		if _target != null and is_instance_valid(_target):
			wolf.set_target(_target)
	queue_free()
