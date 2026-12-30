class_name CoalEgg
extends HitTarget
## C3.3: a coal egg of the Brood Mother. Hatches into a small Coal Beetle after `hatch_time`
## (`hatch()` does it at once). Two hits break it. Drawn in code (placeholder).

const COLOR: Color = Color(0.2, 0.18, 0.2)
const GLOW: Color = Color(1.0, 0.5, 0.2)

## The small beetle's body is a circle above its feet: its radius with a little air, and how high.
const BODY_ROOM: float = 7.0
const BODY_LIFT: Vector2 = Vector2(0.0, -5.25)

var hatch_time: float = 6.0
var beetle_health: int = 4
var beetle_scene: PackedScene = null
## C3 playtest (Brood Mother phase 2): hatches a CoalHatchling that bursts on touch.
var bursts: bool = false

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
		if bursts:
			beetle.set_script(CoalHatchling)
		beetle.data = beetle_data
		beetle.scale = Vector2.ONE * 0.75
		SummonSpot.place(self, beetle, SummonSpot.nearest(self, global_position, BODY_ROOM, BODY_LIFT), null)
	queue_free()


func _physics_process(delta: float) -> void:
	if _done:
		return
	_left -= delta
	queue_redraw()
	if _left <= 0.0:
		hatch()


func _draw() -> void:
	var heat: float = clampf(1.0 - _left / maxf(hatch_time, 0.01), 0.0, 1.0)
	if ArtStyle.draw(self, "res://assets/environments/mine/env_coal_egg_%d.png" % mini(int(heat * 4.0), 3), Vector2(-8, -13)):
		if bursts:
			draw_arc(Vector2(0, -4), radius + 1.0, 0.0, TAU, 16, Color(1.0, 0.3, 0.15), 1.0)
		return
	draw_circle(Vector2(0, -4), radius, COLOR)
	if bursts:
		draw_arc(Vector2(0, -4), radius, 0.0, TAU, 12, Color(1.0, 0.3, 0.15), 1.0)
	draw_circle(Vector2(0, -4), radius * clampf(1.0 - _left / maxf(hatch_time, 0.01), 0.1, 0.8), Color(GLOW, 0.7))
