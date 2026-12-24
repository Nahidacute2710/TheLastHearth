class_name MemoryShade
extends Node2D
## Maren's shape in the ash (D1, "Bóng Ký Ức"): enemies near it go for it instead of her until it
## fades or has been struck HITS times. On fire (Reactions) whoever strikes it burns.

signal struck(by: Node2D)

const GROUP: StringName = &"memory_shades"
const PLAYER_HURTBOX_LAYER: int = 8
const LURE_RANGE: float = 150.0
const HITS: int = 3
const BURST_RADIUS: float = 38.0
const BURST_DAMAGE: int = 3
const BURST_CRACK: float = 18.0
const SHADE: Color = Color(0.62, 0.7, 0.9, 0.7)

var time_left: float = 4.0
var hits_left: int = HITS
var bursts: bool = false
var on_fire: bool = false
var source: Node2D = null
var _picture: Dictionary = {}
var _age: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)
	var hurtbox: HurtboxComponent = HurtboxComponent.new()
	hurtbox.collision_layer = PLAYER_HURTBOX_LAYER
	hurtbox.collision_mask = 0
	hurtbox.monitoring = false
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 8.0
	shape.shape = circle
	shape.position = Vector2(0, -10)
	hurtbox.add_child(shape)
	hurtbox.block = _on_struck
	add_child(hurtbox)


## Takes the picture of the one who leaves it.
func copy_from(body: Node2D) -> void:
	_picture = SkillFx.picture_of(body)


func catch_fire() -> void:
	on_fire = true
	time_left = maxf(time_left, 3.0)
	if Vfx.enabled():
		Vfx.steady_light(self, Vector2(0, -14), Vfx.FIRE_ORANGE, 52.0, 0.7)


func _physics_process(delta: float) -> void:
	_age += delta
	time_left -= delta
	queue_redraw()
	if time_left <= 0.0:
		_fade()
		return
	for enemy: Enemy in SkillAction.enemies_near(get_tree(), global_position, LURE_RANGE):
		enemy.lure(self, 0.25)


func _on_struck(_damage: int, _knockback: Vector2, by: Node2D, _effects: HitEffects) -> int:
	hits_left -= 1
	struck.emit(by)
	var enemy: Enemy = by as Enemy
	if enemy != null and on_fire:
		enemy.burn.ignite(3.0)
	if bursts:
		_burst.call_deferred(enemy)
	elif hits_left <= 0:
		_fade.call_deferred()
	return -1


## Whoever struck it is always caught, even one that thrust from farther than the burst reaches.
func _burst(striker: Enemy = null) -> void:
	if is_queued_for_deletion():
		return
	var effects: HitEffects = HitEffects.new()
	effects.crack = BURST_CRACK
	effects.burn = 2.0 if on_fire else 0.0
	CombatArea.blast(self, global_position, BURST_RADIUS, BURST_DAMAGE, 140.0, source, effects)
	if is_instance_valid(striker) and striker.global_position.distance_to(global_position) > BURST_RADIUS + striker.get_body_radius():
		CombatArea.hit(striker.get_hurtbox(), BURST_DAMAGE, global_position, 140.0, source, effects)
	EventBus.sfx_requested.emit(&"armor_break")
	if Vfx.enabled():
		SkillFx.shockwave(get_parent(), global_position, BURST_RADIUS)
		Vfx.flash_light(get_parent(), global_position, Vfx.HOLLOW_GLOW, 70.0, 1.2, 0.35)
	_fade()


func _fade() -> void:
	if is_queued_for_deletion():
		return
	SkillFx.ash_puff(get_parent(), global_position + Vector2(0, -10), 12.0, 14)
	queue_free()


func _draw() -> void:
	var fade: float = clampf(minf(_age * 6.0, time_left * 2.0), 0.0, 1.0)
	draw_circle(Vector2(0, -1), 7.0, Color(0, 0, 0, 0.3 * fade))
	var texture: Texture2D = _picture.get("texture") as Texture2D
	if texture != null:
		var size: Vector2 = texture.get_size()
		var at: Vector2 = -size * 0.5 + (_picture["offset"] as Vector2)
		var rect: Rect2 = Rect2(at, size)
		if bool(_picture["flip"]):
			rect = Rect2(at + Vector2(size.x, 0), Vector2(-size.x, size.y))
		var tint: Color = Color(1.4, 0.8, 0.4, 0.85) if on_fire else SHADE
		draw_texture_rect(texture, rect, false, Color(tint, tint.a * fade * (0.8 + 0.2 * sin(_age * 9.0))))
	if on_fire:
		SkillFx.draw_flames(self, Vector2(0, -10), 9.0, 8, _age, 11.0, fade)
	for i: int in HITS:
		draw_rect(Rect2(-6.0 + i * 5.0, -42.0, 3, 2), Color(SHADE, fade) if i < hits_left else Color(0.2, 0.2, 0.26, fade))
