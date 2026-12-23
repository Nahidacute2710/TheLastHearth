extends SkillAction
## "Đỡ Lửa" (combat slot): a flaming hand for 0.2 s. A melee hit landing then is parried: the
## attacker is stunned 1.5 s (armour or not; bosses that ignore stuns still take the counter) and
## takes a 3-damage counter, and 15 Warmth comes back. A miss leaves Maren open for 0.4 s. Values 🧪.

const WINDOW: float = 0.2
const MISS_RECOVERY: float = 0.4
const STUN: float = 1.5
const COUNTER_DAMAGE: int = 3
const COUNTER_KNOCKBACK: float = 160.0
const REFUND: int = 15
const MISS_MOVE_FACTOR: float = 0.3
const HAND_COLOR: Color = Color(1.0, 0.6, 0.2)
## VFX batch V6: the freeze of a timed parry (owner 2026-12-23: "đứng hình 0,1 s").
const PARRY_FREEZE: float = 0.1

enum Stage { IDLE, GUARD, MISS }

var stage: Stage = Stage.IDLE
var parried: int = 0

var _left: float = 0.0


func activate(_direction: Vector2) -> bool:
	stage = Stage.GUARD
	_left = WINDOW
	player.get_hurtbox().guard = _guard
	EventBus.sfx_requested.emit(&"parry")
	queue_redraw()
	return true


func is_busy() -> bool:
	return stage != Stage.IDLE


func move_factor() -> float:
	return 0.0 if stage == Stage.GUARD else MISS_MOVE_FACTOR


func cancel() -> void:
	stage = Stage.IDLE
	_clear_guard()
	queue_redraw()


func _tick(delta: float) -> void:
	if stage == Stage.IDLE:
		return
	if stage == Stage.GUARD:
		queue_redraw()
	_left -= delta
	if _left > 0.0:
		return
	if stage == Stage.GUARD:
		_clear_guard()
		stage = Stage.MISS
		_left = MISS_RECOVERY
	else:
		stage = Stage.IDLE
	queue_redraw()


## HurtboxComponent.guard: true = the hit is parried (no damage).
func _guard(_damage: int, _knockback: Vector2, source: Node2D, _effects: HitEffects) -> bool:
	var enemy: Enemy = source as Enemy
	if stage != Stage.GUARD or enemy == null or enemy is AshWisp or not is_instance_valid(enemy):
		return false
	var hurtbox: HurtboxComponent = enemy.get_hurtbox()
	var effects: HitEffects = HitEffects.new()
	effects.stun = STUN
	if hurtbox == null or not CombatArea.hit(hurtbox, COUNTER_DAMAGE * GameState.blessings.parry_counter_factor(), player.global_position, COUNTER_KNOCKBACK, player, effects):
		enemy.stun(STUN)
	GameState.add_warmth(REFUND)
	if GameState.blessings.use_parry_heal():
		player.get_health().heal(1)
	parried += 1
	EventBus.sfx_requested.emit(&"parry_success")
	_parry_fx(enemy)
	# One parry per use: the guard ends, no miss recovery.
	_clear_guard()
	stage = Stage.IDLE
	queue_redraw()
	return true


func _clear_guard() -> void:
	if is_instance_valid(player) and player.get_hurtbox().guard == Callable(self, &"_guard"):
		player.get_hurtbox().guard = Callable()


func _exit_tree() -> void:
	super._exit_tree()
	_clear_guard()


func _draw() -> void:
	if stage == Stage.GUARD:
		if Vfx.enabled():
			SkillFx.draw_flames(self, Vector2(0, -4), 11.0, 10, Time.get_ticks_msec() / 1000.0, 6.0, 0.9)
		draw_arc(Vector2(0, -8), 12.0, 0.0, TAU, 20, Vfx.glow(HAND_COLOR, 1.5) if Vfx.enabled() else HAND_COLOR, 2.0)


## VFX batch V6: a timed parry freezes the moment 0.1 s (both sides, like a hit-stop) and a ring of
## fire bursts out, with sparks toward the attacker, a gold flash and the hard "clang" layer.
func _parry_fx(enemy: Enemy) -> void:
	if not Vfx.enabled():
		return
	var level: Level = SceneRouter.get_current_level() as Level
	if level != null:
		level.hit_stop(PARRY_FREEZE)
	var at: Vector2 = player.global_position
	SkillFx.flame_burst(player.get_parent(), at, 26.0)
	SkillFx.sparks(player.get_parent(), at + Vector2(0, -8), enemy.global_position - at, 14, 40.0)
	Vfx.flash_light(player.get_parent(), at + Vector2(0, -8), Vfx.GOLD, 48.0, 1.1, 0.35)
	EventBus.sfx_requested.emit(&"impact_heavy_high")
