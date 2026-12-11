class_name RootTorch
extends Node2D
## The "Đuốc Gốc" torch planted on the ground (C1.5): clears the Ash Fog around it, lights lanterns
## and burns dry roots within reach, for a while.

signal burnt_out

const LIGHT_ID: StringName = &"root_torch"
const POLE_COLOR: Color = Color(0.35, 0.25, 0.15)
const FLAME_COLOR: Color = Color(1.0, 0.55, 0.15)

var time_left: float = 30.0
var light_radius: float = 96.0
var reach: float = 64.0
var lanterns_lit: int = 0
var roots_burnt: int = 0


func _ready() -> void:
	z_index = AshFog.ABOVE_FOG_Z
	_reach_out()


func _physics_process(delta: float) -> void:
	time_left -= delta
	queue_redraw()
	var fog: AshFog = _fog()
	if time_left <= 0.0:
		put_out()
		return
	if fog != null:
		fog.set_light(LIGHT_ID, global_position, light_radius)
	_reach_out()


func put_out() -> void:
	var fog: AshFog = _fog()
	if fog != null:
		fog.set_light(LIGHT_ID, Vector2.ZERO, 0.0)
	set_physics_process(false)
	burnt_out.emit()
	queue_free()


## Lights unlit lanterns and burns dry roots within reach (every frame: things can come in reach).
func _reach_out() -> void:
	if not is_inside_tree():
		return
	for node: Node in get_tree().get_nodes_in_group(&"lanterns"):
		var lantern: Lantern = node as Lantern
		if lantern != null and not lantern.is_lit and lantern.global_position.distance_to(global_position) <= reach:
			if lantern.light(true):
				lanterns_lit += 1
				EventBus.fire_lit.emit(lantern.global_position)
	for node: Node in get_tree().get_nodes_in_group(&"dry_roots"):
		var roots: SkillObstacle = node as SkillObstacle
		if roots == null or roots.is_cleared or (roots.has_method(&"is_burning") and bool(roots.call(&"is_burning"))):
			continue
		var rect: Rect2 = roots.get_rect()
		var closest: Vector2 = Vector2(clampf(global_position.x, rect.position.x, rect.end.x), clampf(global_position.y, rect.position.y, rect.end.y))
		if closest.distance_to(global_position) <= reach:
			roots.call(&"burn")
			roots_burnt += 1


func _fog() -> AshFog:
	var forest: AshForest = SceneRouter.get_current_level() as AshForest
	return forest.get_fog() if forest != null else null


func _draw() -> void:
	draw_line(Vector2.ZERO, Vector2(0, -12), POLE_COLOR, 2.0)
	var flicker: float = 1.0 + 0.2 * sin(time_left * 12.0)
	draw_circle(Vector2(0, -14), 3.0 * flicker, FLAME_COLOR)
