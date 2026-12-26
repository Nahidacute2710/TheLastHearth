class_name FallingRock
extends Node2D
## C3.2: a rock about to fall from a cracked beam (redesign/BOSSES.md §2.4). A shadow grows on the
## floor for `fuse` seconds, then the rock lands: it hurts Maren inside `radius` and reports whether
## the boss stood under it (`landed`). A boss charging through the shadow shakes the beam: the rock
## lands at once (C3.4, so luring the charge through works, not only luring the boss to stop in it).
## Drawn in code (placeholder).

signal landed(hit_boss: bool)

const SHADOW_COLOR: Color = Color(0.05, 0.03, 0.03, 0.55)
const EDGE_COLOR: Color = Color(1.0, 0.35, 0.2, 0.8)
const BOSS_REACH: float = 10.0
const KNOCKBACK: float = 160.0

var radius: float = 22.0
var fuse: float = 2.5
var damage: int = 1
var boss: Enemy = null
var player: Node2D = null

var _left: float = 0.0


func _ready() -> void:
	Vfx.make_unshaded(self)
	# VFX batch: the red landing ring must stay readable over dust and sparks.
	z_as_relative = false
	z_index = Vfx.Z_WARNING
	_left = fuse
	add_to_group(&"danger_spots")


func time_left() -> float:
	return _left


func _physics_process(delta: float) -> void:
	_left -= delta / Difficulty.warning_factor()
	queue_redraw()
	if _left <= 0.0 or _boss_charging_under():
		_land()


func _boss_charging_under() -> bool:
	return boss is BossEnemy and is_instance_valid(boss) and (boss as BossEnemy).is_charging() \
			and boss.global_position.distance_to(global_position) <= radius


func _land() -> void:
	set_physics_process(false)
	EventBus.sfx_requested.emit(&"rock_fall")
	if player != null and is_instance_valid(player) and player.global_position.distance_to(global_position) <= radius:
		var hurtbox: HurtboxComponent = player.call(&"get_hurtbox") as HurtboxComponent
		if hurtbox != null:
			hurtbox.receive_hit(damage, global_position.direction_to(player.global_position) * KNOCKBACK, self)
	var hit: bool = boss != null and is_instance_valid(boss) and not boss.is_dead() \
			and boss.global_position.distance_to(global_position) <= radius + BOSS_REACH
	landed.emit(hit)
	# VFX batch V5: rubble and dust stay a moment where the rock fell.
	GroundMark.spawn(get_parent(), global_position, GroundMark.Kind.RUBBLE, radius * 0.6, 3.0)
	if Vfx.enabled():
		CombatFx.ash_burst(get_parent(), global_position - CombatFx.BODY_OFFSET, radius * 0.4)
	queue_free()


func _draw() -> void:
	var grown: float = radius * clampf(1.0 - _left / maxf(fuse, 0.01), 0.3, 1.0)
	draw_circle(Vector2.ZERO, grown, SHADOW_COLOR)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, EDGE_COLOR, 1.0)
