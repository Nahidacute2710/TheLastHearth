class_name CoalEgg
extends HitTarget
## C3.3: a coal egg of the Brood Mother. Hatches into a small Coal Beetle after `hatch_time`
## (`hatch()` does it at once). Two hits break it. Drawn in code (placeholder).

const COLOR: Color = Color(0.2, 0.18, 0.2)
const GLOW: Color = Color(1.0, 0.5, 0.2)

var hatch_time: float = 6.0
var beetle_health: int = 4
var beetle_scene: PackedScene = null

var _left: float = 0.0


func _ready() -> void:
	hits_needed = 2
	radius = 6.0
	super._ready()
	_left = hatch_time
	broken.connect(queue_free)


func time_left() -> float:
	return _left


func hatch() -> void:
	if _done or is_queued_for_deletion():
		return
	_done = true
	EventBus.sfx_requested.emit(&"egg_hatch")
	if beetle_scene != null:
		var beetle: Enemy = beetle_scene.instantiate() as Enemy
		var beetle_data: EnemyData = beetle.data.duplicate()
		beetle_data.max_health = beetle_health
		beetle_data.loot = []
		beetle.data = beetle_data
		beetle.scale = Vector2.ONE * 0.75
		var level: Level = SceneRouter.get_current_level()
		if level != null and level.is_ancestor_of(self):
			level.add_enemy(beetle, global_position)
		else:
			get_parent().add_child(beetle)
			beetle.global_position = global_position
	queue_free()


func _physics_process(delta: float) -> void:
	if _done:
		return
	_left -= delta
	queue_redraw()
	if _left <= 0.0:
		hatch()


func _draw() -> void:
	draw_circle(Vector2(0, -4), radius, COLOR)
	draw_circle(Vector2(0, -4), radius * clampf(1.0 - _left / maxf(hatch_time, 0.01), 0.1, 0.8), Color(GLOW, 0.7))
