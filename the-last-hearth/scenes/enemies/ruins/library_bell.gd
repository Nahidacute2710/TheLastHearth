class_name LibraryBell
extends Node2D
## D3: a reading-room bell on a bracket. Struck by Maren (blow, thrown blade or skill) it rings; the
## Blind Librarian runs to it. It swings itself still before it can ring again.

signal rang(bell: LibraryBell)

const STILL_AFTER: float = 5.0
const BRONZE: Color = Color("c98e5a")
const DARK: Color = Color("33201a")

var _swing: float = 0.0
var _time: float = 0.0
var _quiet_left: float = 0.0
var _warm: float = 0.0
var _hurtbox: HurtboxComponent = null


func _ready() -> void:
	add_to_group(&"library_bells")
	_hurtbox = HurtboxComponent.new()
	_hurtbox.name = "Hurtbox"
	_hurtbox.collision_layer = CombatArea.ENEMY_HURTBOX_MASK
	_hurtbox.collision_mask = 0
	_hurtbox.monitoring = false
	_hurtbox.hit_sfx = &"hit_pickaxe_armored"
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 12.0
	shape.shape = circle
	shape.position = Vector2(0, -10)
	_hurtbox.add_child(shape)
	add_child(_hurtbox)
	_hurtbox.hurt.connect(func(_damage: int, _knockback: Vector2, _source: Node2D) -> void: ring())


func get_hurtbox() -> HurtboxComponent:
	return _hurtbox


func can_ring() -> bool:
	return _quiet_left <= 0.0


func ring() -> void:
	if not can_ring():
		return
	_quiet_left = STILL_AFTER
	_swing = 1.0
	EventBus.sfx_requested.emit(&"puzzle_solved")
	if Vfx.enabled():
		SkillFx.shockwave(get_parent(), global_position + Vector2(0, -18), 40.0)
	rang.emit(self)


## Her hands are on it.
func hold() -> void:
	_swing = 0.15


func ring_softly(after: float) -> void:
	_hurtbox.set_deferred(&"monitorable", false)
	get_tree().create_timer(after, false).timeout.connect(func() -> void:
		if is_instance_valid(self):
			_swing = 0.6
			_warm = 1.0
			EventBus.sfx_requested.emit(&"hearth_kindle")
			MemoryMote.spawn(get_parent(), global_position + Vector2(0, -22), 0.1))


func _process(delta: float) -> void:
	_time += delta
	_quiet_left = maxf(_quiet_left - delta, 0.0)
	_swing = move_toward(_swing, 0.0, delta * 0.32)
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2(0, 2), 8.0, Color(0, 0, 0, 0.3))
	draw_line(Vector2(-9, 2), Vector2(-9, -40), DARK, 4.0)
	draw_line(Vector2(-9, 1), Vector2(-9, -39), Color("6e4a3a"), 2.0)
	draw_line(Vector2(-10, -38), Vector2(4, -38), DARK, 4.0)
	draw_line(Vector2(-9, -38), Vector2(3, -38), Color("6e4a3a"), 2.0)
	draw_set_transform(Vector2(2, -36), sin(_time * 9.0) * _swing * 0.7)
	var body: Color = BRONZE.lerp(Vfx.glow(Vfx.FIRE_YELLOW, 1.5), _warm) if can_ring() or _warm > 0.0 else BRONZE.darkened(0.45)
	draw_colored_polygon(PackedVector2Array([Vector2(-4, 1), Vector2(4, 1), Vector2(6, 11), Vector2(10, 17), Vector2(-10, 17), Vector2(-6, 11)]), DARK)
	draw_colored_polygon(PackedVector2Array([Vector2(-3, 2), Vector2(3, 2), Vector2(5, 11), Vector2(8, 16), Vector2(-8, 16), Vector2(-5, 11)]), body)
	draw_line(Vector2(-3, 4), Vector2(-5, 13), Color(1, 0.95, 0.8, 0.7), 1.0)
	draw_circle(Vector2(0, 19), 2.0, DARK)
