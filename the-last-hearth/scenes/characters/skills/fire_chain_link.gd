class_name FireChainLink
extends Node2D
## The burning chain of "Xích Lửa" (D1): what one end suffers the others feel, damage and crack
## alike (SHARE). One end burning sets all of them alight ("Cháy Lan"). Ends that die or are freed
## drop out; with fewer than two left it breaks.

const SHARE: float = 0.5
const BREAK_RANGE: float = 190.0
const SNAP_TIME: float = 0.4
const SNAP_DAMAGE: int = 2
const SNAP_CRACK: float = 22.0

var time_left: float = 6.0
var snaps: bool = false
var source: Node2D = null
var ends: Array[Enemy] = []
var shared: int = 0

var _sharing: bool = false
var _carry: float = 0.0
var _age: float = 0.0
var _spread: bool = false


func _ready() -> void:
	add_to_group(&"fire_chains")
	Vfx.make_emissive(self)
	z_index = 1


func bind(who: Array[Enemy]) -> void:
	ends = who
	for enemy: Enemy in who:
		enemy.get_hurtbox().hurt.connect(_on_hurt.bind(enemy))
		if enemy.crack != null:
			enemy.crack.gained.connect(_on_cracked.bind(enemy))


func _physics_process(delta: float) -> void:
	_age += delta
	time_left -= delta
	ends = ends.filter(func(enemy: Variant) -> bool: return is_instance_valid(enemy) and not (enemy as Enemy).is_dead())
	if time_left <= 0.0 or ends.size() < 2 or ends[0].global_position.distance_to(ends[1].global_position) > BREAK_RANGE:
		queue_free()
		return
	queue_redraw()
	if snaps and _age >= SNAP_TIME:
		snaps = false
		_snap()
	if not _spread and ends.any(func(enemy: Enemy) -> bool: return enemy.burn.is_burning()):
		_spread = true
		for enemy: Enemy in ends:
			enemy.burn.ignite(BurnStatus.MAX_TIME)
		Reactions.happened(Reactions.SPREADING_FIRE, (ends[0].global_position + ends[1].global_position) * 0.5)
		if Vfx.enabled():
			for enemy: Enemy in ends:
				SkillFx.flame_burst(get_parent(), enemy.global_position, 18.0)


func _on_hurt(damage: int, _knockback: Vector2, _source: Node2D, from: Enemy) -> void:
	if _sharing or is_queued_for_deletion():
		return
	_carry += damage * SHARE
	var part: int = int(_carry)
	_carry -= part
	if part <= 0:
		return
	_sharing = true
	for enemy: Enemy in _others(from):
		if not enemy.is_shattered():
			enemy.get_health().take_damage(part)
			enemy.shake(0.12)
			shared += part
	_sharing = false


func _on_cracked(amount: float, from: Enemy) -> void:
	if _sharing or is_queued_for_deletion():
		return
	_sharing = true
	for enemy: Enemy in _others(from):
		enemy.add_crack(amount * SHARE)
	_sharing = false


func _others(from: Enemy) -> Array[Enemy]:
	return ends.filter(func(enemy: Variant) -> bool: return is_instance_valid(enemy) and enemy != from and not (enemy as Enemy).is_dead())


## "Siết": everyone is slammed into the middle.
func _snap() -> void:
	var middle: Vector2 = Vector2.ZERO
	for enemy: Enemy in ends:
		middle += enemy.global_position / ends.size()
	var effects: HitEffects = HitEffects.new()
	effects.crack = SNAP_CRACK
	effects.stun = 0.6
	effects.trick = &"chain_snap"
	_sharing = true
	for enemy: Enemy in ends.duplicate():
		if not (enemy.data is BossData):
			var way: Vector2 = middle - enemy.global_position
			var weight: float = 0.4 if enemy.data is MiniBossData else 1.0
			enemy.move_and_collide(way.normalized() * maxf(way.length() - 8.0, 0.0) * weight)
			enemy.reset_physics_interpolation()
		enemy.get_hurtbox().receive_hit(SNAP_DAMAGE, Vector2.ZERO, source, effects)
	_sharing = false
	EventBus.sfx_requested.emit(&"armor_break")
	if Vfx.enabled():
		SkillFx.sparks(get_parent(), middle, Vector2.UP, 18, 180.0)
		Vfx.flash_light(get_parent(), middle, Vfx.FIRE_ORANGE, 70.0, 1.2, 0.3)


func _draw() -> void:
	var fade: float = clampf(time_left * 2.0, 0.0, 1.0)
	for i: int in ends.size() - 1:
		if not is_instance_valid(ends[i]) or not is_instance_valid(ends[i + 1]):
			continue
		var from: Vector2 = to_local(ends[i].global_position) + Vector2(0, -12)
		var to: Vector2 = to_local(ends[i + 1].global_position) + Vector2(0, -12)
		var links: int = maxi(int(from.distance_to(to) / 5.0), 1)
		for n: int in links + 1:
			var t: float = float(n) / links
			var at: Vector2 = from.lerp(to, t) + Vector2(0, 7.0 * sin(PI * t) + sin(_age * 8.0 + n))
			var hot: float = 0.5 + 0.5 * sin(_age * 10.0 - n * 0.8)
			var size: Vector2 = Vector2(6, 4) if n % 2 == 0 else Vector2(3, 5)
			draw_rect(Rect2(at - size * 0.5 - Vector2.ONE, size + Vector2(2, 2)), Color(0.16, 0.08, 0.07, fade))
			draw_rect(Rect2(at - size * 0.5, size), Color(Color(0.72, 0.2, 0.1).lerp(Vfx.FIRE_ORANGE, hot), fade))
			draw_rect(Rect2(at - Vector2(1, 1), Vector2(2, 1)), Color(Vfx.FIRE_YELLOW, fade * hot))
			if n % 3 == 0:
				var up: float = fposmod(_age * 1.5 + n * 0.3, 1.0)
				draw_rect(Rect2(at + Vector2(0, -8.0 * up), Vector2.ONE), Color(Vfx.FIRE_YELLOW, fade * (1.0 - up)))
