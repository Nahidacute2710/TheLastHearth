class_name PaperWard
extends Node2D
## D3: a shield written for somebody else by the Lesser Scribe: three pages turning round them. The
## next blow tears it instead of hurting; fire takes it at once.

const LIFE: float = 7.0
const NODE_NAME: String = "PaperWard"

var _enemy: Enemy = null
var _before: Callable = Callable()
var _left: float = LIFE
var _time: float = 0.0
var _torn: bool = false


static func is_on(enemy: Enemy) -> bool:
	return enemy.has_node(NODE_NAME)


static func write_on(enemy: Enemy) -> PaperWard:
	var ward: PaperWard = PaperWard.new()
	ward.name = NODE_NAME
	ward._enemy = enemy
	ward._before = enemy.get_hurtbox().guard
	enemy.get_hurtbox().guard = ward._stop
	enemy.add_child(ward)
	return ward


func _ready() -> void:
	Vfx.make_unshaded(self)
	z_index = 1


func _stop(damage: int, knockback: Vector2, source: Node2D, effects: HitEffects) -> bool:
	if _torn:
		return _before.is_valid() and bool(_before.call(damage, knockback, source, effects))
	tear()
	EventBus.sfx_requested.emit(&"egg_hatch")
	return true


func tear() -> void:
	if _torn:
		return
	_torn = true
	if is_instance_valid(_enemy):
		_enemy.get_hurtbox().guard = _before
		SkillFx.ash_puff(_enemy.get_parent(), _enemy.global_position + Vector2(0, -16), 14.0, 12)
	queue_free()


func _physics_process(delta: float) -> void:
	_time += delta
	_left -= delta
	if _left <= 0.0 or _enemy.is_dead() or _enemy.burn.is_burning():
		tear()
	queue_redraw()


func _draw() -> void:
	for i: int in 3:
		var angle: float = _time * 2.6 + TAU * float(i) / 3.0
		var at: Vector2 = Vector2(cos(angle) * 15.0, -16.0 + sin(angle) * 5.0)
		var wide: float = 2.0 + 3.0 * absf(cos(angle))
		draw_rect(Rect2(at - Vector2(wide * 0.5 + 1.0, 5.0), Vector2(wide + 2.0, 10.0)), Color(0.1, 0.12, 0.2, 0.9))
		draw_rect(Rect2(at - Vector2(wide * 0.5, 4.0), Vector2(wide, 8.0)), Color(0.93, 0.89, 0.78))
		draw_line(at + Vector2(-wide * 0.3, -1.0), at + Vector2(wide * 0.3, -1.0), Color(0.25, 0.4, 0.75), 1.0)
