class_name CrackBurst
extends Node2D
## D2 (COMBAT_V2.md §8.1): the ash of a boss closes and bursts outward. A ring on the ground fills up
## for WARN seconds, with the glint of every real blow, then everyone inside is thrown back. A guard
## holds it. Child of the boss; ends with it (killed, kneeling or changing phase: nothing happens).

const WARN: float = 0.65
const RADIUS: float = 58.0
const PUSH: float = 420.0
const DAMAGE: int = 1
const COLD: Color = Color(0.62, 0.85, 1.0)

var boss: Enemy = null

var _time: float = 0.0
var _glinted: bool = false


static func start(of: Enemy) -> CrackBurst:
	var burst: CrackBurst = CrackBurst.new()
	burst.boss = of
	burst.name = "CrackBurst"
	of.add_child(burst)
	return burst


func _ready() -> void:
	Vfx.make_unshaded(self)
	z_as_relative = false
	z_index = Vfx.Z_WARNING
	scale = MoveTelegraph.unscaled(boss)


func _physics_process(delta: float) -> void:
	if boss.kneeling or boss.is_dead() or boss.state != Enemy.State.STUNNED:
		queue_free()
		return
	_time += delta
	if not _glinted and WARN - _time <= AttackGlint.LEAD:
		_glinted = true
		if boss.glint != null:
			boss.glint.flash()
	queue_redraw()
	if _time >= WARN:
		_burst()
		queue_free()


func _burst() -> void:
	EventBus.sfx_requested.emit(&"ground_slam")
	EventBus.screen_shake_requested.emit(0.6)
	SkillFx.shockwave(boss.get_parent(), boss.global_position, RADIUS)
	SkillFx.ash_puff(boss.get_parent(), boss.global_position + Vector2(0, -10), RADIUS * 0.7, 26)
	var maren: Player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	if maren == null or maren.is_dead():
		return
	var offset: Vector2 = maren.global_position - boss.global_position
	if offset.length() <= RADIUS + 5.0:
		maren.get_hurtbox().receive_hit(DAMAGE, (offset.normalized() if offset != Vector2.ZERO else Vector2.DOWN) * PUSH, boss)


func _draw() -> void:
	var t: float = clampf(_time / WARN, 0.0, 1.0)
	draw_circle(Vector2.ZERO, RADIUS, Color(MoveTelegraph.RED, 0.12))
	draw_circle(Vector2.ZERO, maxf(RADIUS * t, 1.0), Color(MoveTelegraph.RED, 0.22))
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 40, Color(MoveTelegraph.RED, 0.9), 1.0)
	WarningPattern.circle(self, Vector2.ZERO, RADIUS)
	# Flakes of ash drawn in to him, then out.
	for i: int in 16:
		var angle: float = TAU * i / 16.0 + _time * 1.5
		var far: float = lerpf(RADIUS, 12.0, ease(fposmod(t * 1.5 + i * 0.37, 1.0), 0.6))
		draw_rect(Rect2((Vector2.from_angle(angle) * far).round(), Vector2(2, 2)), Color(COLD, 0.8))
