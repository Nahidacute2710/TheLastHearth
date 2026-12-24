class_name HollowProcession
extends Node2D
## C6: places one line of Hollow Townsfolk around itself when it enters a level, then frees itself
## (like AshWolfPack). The line faces its longest free run (left-right or up-down).

const MEMBER_SCENE: PackedScene = preload("res://scenes/enemies/ruins/hollow_townsfolk.tscn")
## A9: one body and a gap, so the drawn figures do not overlap: side by side they are ~20 px wide,
## one above the other ~38 px tall (a short room squeezes the line down to MIN_SPACING).
const SPACING: float = 26.0
const SPACING_DOWN: float = 40.0
const MIN_SPACING: float = 16.0
const PROBE: float = 96.0

## The townsfolk's data (read by the economy simulation, which cannot run this node).
@export var data: EnemyData
@export var count: int = 4

var _target: Node2D = null


func _ready() -> void:
	_spawn.call_deferred()


func set_target(new_target: Node2D) -> void:
	_target = new_target


func expected_count() -> float:
	return float(count)


func _spawn() -> void:
	var parent: Node = get_parent()
	var sideways: float = _free_run(Vector2.LEFT) + _free_run(Vector2.RIGHT)
	var lengthways: float = _free_run(Vector2.UP) + _free_run(Vector2.DOWN)
	var along: Vector2 = Vector2.RIGHT if sideways >= lengthways else Vector2.DOWN
	# The line and its march fit between the walls on both sides.
	var room: float = maxf(sideways, lengthways)
	var wanted: float = SPACING if along == Vector2.RIGHT else SPACING_DOWN
	var spacing: float = clampf((room - 24.0) / maxf(float(count - 1), 1.0), MIN_SPACING, wanted)
	var line_length: float = spacing * float(count - 1)
	var march: float = clampf(room - line_length - 24.0, 0.0, 80.0)
	var middle: Vector2 = position + along * (_free_run(along) - _free_run(-along)) * 0.5
	var start: Vector2 = middle - along * (line_length + march) * 0.5
	for i: int in count:
		var walker: HollowTownsfolk = MEMBER_SCENE.instantiate() as HollowTownsfolk
		walker.position = start + along * spacing * float(i)
		walker.march_direction = along
		walker.march_distance = march
		if has_meta(&"room_index"):
			walker.set_meta(&"room_index", get_meta(&"room_index"))
		parent.add_child(walker)
		walker.join_line(get_instance_id())
		walker.reset_physics_interpolation()
		if _target != null and is_instance_valid(_target):
			walker.set_target(_target)
	queue_free()


func _free_run(direction: Vector2) -> float:
	var from: Vector2 = global_position + Vector2(0, -6)
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, from + direction * PROBE, Enemy.WORLD_MASK)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	return PROBE if hit.is_empty() else from.distance_to(hit["position"])
