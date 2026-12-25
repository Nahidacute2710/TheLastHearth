class_name Aftershock
extends Node2D
## D2 (ringing hammer): the floor answers a hammer blow a moment later: a second ring, weaker.

var radius: float = 24.0
var damage: int = 2
var delay: float = 0.45
var source: Node2D = null
var attack: PlayerAttack = null

var _age: float = 0.0
var _done: bool = false


func _ready() -> void:
	z_as_relative = false
	z_index = Vfx.Z_GROUND


func _physics_process(delta: float) -> void:
	_age += delta
	queue_redraw()
	if not _done and _age >= delay:
		_done = true
		EventBus.sfx_requested.emit(&"ground_slam")
		CombatArea.blast(get_parent() as Node2D, global_position, radius, damage, 160.0, source if is_instance_valid(source) else null)
		SkillFx.shockwave(get_parent(), global_position, radius)
	if _age >= delay + 0.3:
		queue_free()


func _draw() -> void:
	var t: float = clampf(_age / delay, 0.0, 1.0)
	if _done:
		var fade: float = 1.0 - clampf((_age - delay) / 0.3, 0.0, 1.0)
		draw_arc(Vector2.ZERO, radius * (0.7 + 0.3 * (1.0 - fade)), 0.0, TAU, 28, Color(1.0, 0.85, 0.6, fade), 2.5)
		return
	for i: int in 3:
		draw_arc(Vector2.ZERO, radius * fposmod(t * 2.0 + i / 3.0, 1.0), 0.0, TAU, 24, Color(0.85, 0.8, 0.75, 0.3), 1.0)
