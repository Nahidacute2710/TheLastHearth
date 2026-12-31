class_name FreedSoul
extends Sprite2D
## What is left when a Hollow is relit (D1): the ash falls away and the person's shape, warm and
## whole, rises a little and goes, with memory motes around it. Picture only.

const LIFE: float = 1.7
const RISE: float = 20.0
const REKINDLE: float = 0.75
const WARM: Color = Color(1.35, 0.98, 0.62)

var _life: float = LIFE
var _age: float = 0.0
var _from: Vector2 = Vector2.ZERO
## D7: the fire taking hold of the ash, picture by picture (the person's own colours at the end).
var _pictures: Array[Texture2D] = []


static func spawn(parent: Node, enemy: Enemy) -> FreedSoul:
	var soul: FreedSoul = FreedSoul.new()
	var picture: Dictionary = SkillFx.picture_of(enemy)
	soul.texture = picture["texture"]
	soul._pictures = EnemyArt.relit_pictures(enemy)
	soul.flip_h = picture["flip"]
	soul.offset = picture["offset"]
	parent.add_child(soul)
	soul.global_position = enemy.global_position
	soul._from = soul.global_position
	soul.reset_physics_interpolation()
	return soul


## Somebody who was held inside a creature: her own picture, not the creature's.
static func stand(parent: Node, picture: Texture2D, at: Vector2) -> FreedSoul:
	var soul: FreedSoul = FreedSoul.new()
	soul.texture = picture
	soul.offset = Vector2(0, -18)
	parent.add_child(soul)
	soul.global_position = at
	soul._from = at
	soul._life = LIFE * 1.7
	soul.reset_physics_interpolation()
	return soul


func _ready() -> void:
	add_to_group(&"freed_souls")
	Vfx.make_unshaded(self)
	z_as_relative = false
	z_index = Vfx.Z_FX
	if not _pictures.is_empty():
		texture = _pictures[0]
		modulate = Color(1.2, 1.1, 0.95)
	else:
		modulate = Vfx.glow(WARM, 1.4) if Vfx.enabled() else WARM
	SkillFx.ash_puff(get_parent(), global_position + Vector2(0, -12), 16.0, 22)
	if Vfx.enabled():
		SkillFx.sparks(get_parent(), global_position + Vector2(0, -14), Vector2.UP, 14, 180.0)
		Vfx.flash_light(get_parent(), global_position + Vector2(0, -14), WARM, 110.0, 1.4, 0.9)
	for i: int in 5:
		MemoryMote.spawn(get_parent(), global_position + Vector2(randf_range(-9, 9), randf_range(-24, -6)), i * 0.12)


func _process(delta: float) -> void:
	_age += delta
	if _age >= _life:
		queue_free()
		return
	var t: float = _age / _life
	if not _pictures.is_empty():
		texture = _pictures[mini(int(_age / REKINDLE * _pictures.size()), _pictures.size() - 1)]
	global_position = _from + Vector2(sin(_age * 3.0) * 1.5, -RISE * ease(t, 0.6))
	modulate.a = clampf(1.3 * (1.0 - t), 0.0, 0.9)
