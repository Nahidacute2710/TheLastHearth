class_name EmberMark
extends Node2D
## The "Vết Than" mark on an enemy (C1.5): the next hits Maren lands on it deal +1; after a while or
## when the enemy dies, the mark bursts and hurts everything around.

const GROUP: StringName = &"ember_marks"
const SPREAD_RANGE: float = 90.0
const SPREAD_COUNT: int = 2
const MARK_COLOR: Color = Color(1.0, 0.45, 0.15)

var bonus_hits_left: int = 3
var time_left: float = 4.0
var burst_damage: int = 2
var burst_radius: float = 24.0
var source: Node2D = null
var burst_count: int = 0
## D1 branch A: when it bursts it jumps to SPREAD_COUNT enemies nearby (the new marks do not).
var spreads: bool = false
## D1 branch B: half of every hit it saw is paid again at the end.
var remembers: bool = false
var debt: float = 0.0

var _enemy: Enemy = null
var _burst: bool = false


func _ready() -> void:
	add_to_group(GROUP)
	Vfx.make_emissive(self)


func attach(enemy: Enemy) -> void:
	_enemy = enemy
	enemy.add_child(self)
	position = Vector2(0, -20)
	enemy.get_hurtbox().hurt.connect(_on_hurt)
	enemy.get_health().died.connect(_on_died)


func _physics_process(delta: float) -> void:
	time_left -= delta
	queue_redraw()
	if time_left <= 0.0:
		_burst_now()


func can_bloom() -> bool:
	return not _burst and not is_queued_for_deletion() and _enemy != null


## D1 "Dấu Bùng": an explosion sets it off at once, twice as hard.
func bloom() -> void:
	burst_damage *= 2
	burst_radius *= 1.3
	_burst_now()


func _on_hurt(damage: int, _knockback: Vector2, hit_by: Node2D) -> void:
	if remembers and not _burst:
		debt += damage * 0.5
	if _burst or bonus_hits_left <= 0 or hit_by != source or _enemy == null or _enemy.is_dead():
		return
	bonus_hits_left -= 1
	_enemy.get_health().take_damage(1)


func _on_died() -> void:
	_burst_now()


func _burst_now() -> void:
	if _burst:
		return
	_burst = true
	set_physics_process(false)
	var center: Vector2 = global_position + Vector2(0, 14)
	var level: Node2D = SceneRouter.get_current_level()
	burst_count = CombatArea.blast(level if level != null else _enemy, center, burst_radius, burst_damage, 120.0, source)
	if remembers and is_instance_valid(_enemy) and not _enemy.is_dead() and int(debt) > 0 and not _enemy.is_shattered():
		_enemy.get_health().take_damage(int(debt))
	if spreads and level != null:
		_spread_from(center)
	EventBus.sfx_requested.emit(&"coal_blast")
	if Vfx.enabled() and level != null:
		SkillFx.shockwave(level, center, burst_radius)
		SkillFx.sparks(level, center, Vector2.UP, 12, 180.0)
		Vfx.flash_light(level, center, Vfx.FIRE_ORANGE, burst_radius * 2.5, 1.3, 0.3)
	queue_free()


func _spread_from(center: Vector2) -> void:
	var near: Array[Enemy] = SkillAction.enemies_near(get_tree(), center, SPREAD_RANGE)
	near.erase(_enemy)
	var left: int = SPREAD_COUNT
	for enemy: Enemy in near:
		if left <= 0 or enemy.find_children("*", "EmberMark", false, false).size() > 0:
			continue
		left -= 1
		var next: EmberMark = EmberMark.new()
		next.bonus_hits_left = 3
		next.time_left = 4.0
		next.burst_damage = 2
		next.source = source
		next.attach.call_deferred(enemy)


func _draw() -> void:
	var pulse: float = 0.7 + 0.3 * sin(time_left * 10.0)
	draw_circle(Vector2.ZERO, 3.0, Color(MARK_COLOR, pulse))
	draw_arc(Vector2.ZERO, 5.0, 0.0, TAU, 12, Color(MARK_COLOR, 0.6), 1.0)
