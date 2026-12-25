class_name GivenTorch
extends Node2D
## D3: the Torchbearer gives his torch to Maren: it leaves his hands, crosses the room upright and
## stops over hers, burning like an ordinary fire. Picture only; the relic itself is a reward.

const CROSS: float = 1.5
const HOLD: float = 1.6

var _to: Node2D = null
var _from: Vector2 = Vector2.ZERO
var _age: float = 0.0


static func pass_on(who: Node2D, maren: Node2D) -> GivenTorch:
	var torch: GivenTorch = GivenTorch.new()
	torch._to = maren
	torch._from = who.global_position + Vector2(10, -18)
	who.get_parent().add_child(torch)
	torch.global_position = torch._from
	return torch


func _ready() -> void:
	add_to_group(&"given_torch")
	Vfx.make_unshaded(self)
	z_as_relative = false
	z_index = Vfx.Z_FX
	LightPool.attach(self, Vector2(0, -26), 90.0, Vfx.FIRE_YELLOW, 0.9)


func _process(delta: float) -> void:
	_age += delta
	if _age >= CROSS + HOLD:
		queue_free()
		return
	if is_instance_valid(_to):
		var t: float = smoothstep(0.0, 1.0, clampf(_age / CROSS, 0.0, 1.0))
		global_position = _from.lerp(_to.global_position + Vector2(9, -16), t) + Vector2(0, -14.0 * sin(PI * t))
	modulate.a = clampf((CROSS + HOLD - _age) / 0.5, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	draw_line(Vector2(0, 14), Vector2(0, -20), Color("33201a"), 5.0)
	draw_line(Vector2(0, 13), Vector2(0, -19), Color("8a5a3b"), 3.0)
	draw_rect(Rect2(-5, -23, 10, 5), Color("5f6670"))
	SkillFx.draw_flames(self, Vector2(0, -24), 3.0, 4, _age, 15.0, 1.0)
	draw_circle(Vector2(0, -27), 4.0, Vfx.glow(Vfx.FIRE_CORE, 1.8))
