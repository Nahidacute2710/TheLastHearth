extends SkillAction
## "Vòng Lửa" (combat slot): a ring of fire (radius 40) around Maren for 3 s. Enemies inside lose
## 1 health every 0.5 s, projectiles flying in burn up, dry roots next to it catch after 3 s of
## heat. Maren moves and fights freely. Values 🧪 (SKILLS.md §3 #6).

const RADIUS: float = 40.0
const DURATION: float = 3.0
const TICK: float = 0.5
const DAMAGE: int = 1
const KNOCKBACK: float = 40.0
const RING_COLOR: Color = Color(1.0, 0.45, 0.15)

var time_left: float = 0.0
var ticks: int = 0
var projectiles_burnt: int = 0

var _tick_left: float = 0.0
var _area: Area2D = null


func _ready() -> void:
	_area = CombatArea.make_area(RADIUS)
	_area.monitoring = false
	_area.position = Vector2(0, -8)
	add_child(_area)
	Vfx.make_emissive(self)


func activate(_direction: Vector2) -> bool:
	time_left = DURATION
	_tick_left = TICK
	ticks = 0
	_area.monitoring = true
	EventBus.sfx_requested.emit(&"fire_ring")
	if Vfx.enabled():
		SkillFx.flame_burst(player.get_parent(), player.global_position, RADIUS)
		Vfx.flash_light(player.get_parent(), player.global_position, Vfx.FIRE_ORANGE, RADIUS * 2.5, 1.2, 0.4)
	return true


func is_active() -> bool:
	return time_left > 0.0


func cancel() -> void:
	time_left = 0.0
	_area.set_deferred(&"monitoring", false)
	queue_redraw()


func _tick(delta: float) -> void:
	if time_left <= 0.0:
		return
	time_left -= delta
	queue_redraw()
	var center: Vector2 = _area.global_position
	projectiles_burnt += CombatArea.shoot_down_projectiles(get_tree(), center, RADIUS)
	for node: Node in get_tree().get_nodes_in_group(&"dry_roots"):
		var roots: Node2D = node as Node2D
		if roots != null and roots.has_method(&"heat") and _near(roots, center):
			roots.call(&"heat", delta)
	_tick_left -= delta
	if _tick_left <= 0.0:
		_tick_left += TICK
		ticks += 1
		for hurtbox: HurtboxComponent in CombatArea.creatures_in(_area):
			CombatArea.hit(hurtbox, DAMAGE, center, KNOCKBACK, player)
	if time_left <= 0.0:
		cancel()


## Close enough to heat an obstacle: its rectangle comes within the ring.
func _near(node: Node2D, center: Vector2) -> bool:
	var obstacle: SkillObstacle = node as SkillObstacle
	if obstacle == null:
		return node.global_position.distance_to(center) <= RADIUS
	var rect: Rect2 = obstacle.get_rect()
	var closest: Vector2 = Vector2(clampf(center.x, rect.position.x, rect.end.x), clampf(center.y, rect.position.y, rect.end.y))
	return closest.distance_to(center) <= RADIUS


func _draw() -> void:
	if time_left <= 0.0:
		return
	var flicker: float = 0.6 + 0.4 * sin(time_left * 18.0)
	draw_arc(Vector2(0, -8), RADIUS, 0.0, TAU, 40, Color(RING_COLOR, flicker), 2.0)
	if Vfx.enabled():
		SkillFx.draw_flames(self, Vector2(0, -6), RADIUS, 18, time_left * -1.5, 7.0, clampf(time_left / 0.3, 0.0, 1.0))
