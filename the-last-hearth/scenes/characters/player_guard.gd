class_name PlayerGuard
extends Node2D
## Maren's guard (D1, docs/redesign/COMBAT_V2.md §2.2). While the button is held she faces the aim,
## walks slowly and stops blows from the front arc: they cost Stance instead of health. A blow that
## lands in the first moments after the press is turned instead (parry): no cost, the attacker is
## thrown off, missiles fly back. Out of Stance the guard breaks. Unblockable blows (violet warning)
## break it at once. The Fire Parry ember upgrades it (FireParry). All values 🧪.

signal raised
signal lowered
## A blow was held on the guard; `cost` Stance spent.
signal blocked(source: Node2D, cost: float)
signal parried(source: Node2D)
signal broken(source: Node2D)
signal stance_changed(value: float, maximum: float)

const STANCE_MAX: float = 100.0
const STANCE_REGEN: float = 30.0
const STANCE_REGEN_DELAY: float = 0.8
const BLOCK_COST: float = 15.0
const BLOCK_COST_PER_DAMAGE: float = 15.0
const PARRY_WINDOW: float = 0.16
## A press only opens a new parry window when the guard was down this long (no mashing).
const PARRY_REARM: float = 0.3
const PARRY_STANCE: float = 25.0
const PARRY_WARMTH: int = 10
const PARRY_CRACK: float = 45.0
const PARRY_STAGGER: float = 0.9
## A turned missile hits its owner this many times harder.
const REFLECT_FACTOR: int = 2
const ARC_DEGREES: float = 200.0
const MOVE_FACTOR: float = 0.5
const BREAK_TIME: float = 0.8
## Part of the blow's push Maren still slides back with.
const PUSH_FACTOR: float = 0.45
const PARRY_FREEZE: float = 0.08
const FOLLOW_UP_TIME: float = 0.7

const BAR_WIDTH: float = 22.0
const BAR_OFFSET: Vector2 = Vector2(-11, 5)
const BAR_BACK: Color = Color(0.05, 0.06, 0.09, 0.8)
const BAR_COLOR: Color = Color(0.95, 0.82, 0.5)
const BAR_LOW_COLOR: Color = Color(0.95, 0.35, 0.2)
const SHIELD_COLOR: Color = Color(1.0, 0.78, 0.42)
const SHIELD_RADIUS: float = 13.0
const CENTER: Vector2 = Vector2(0, -9)

## Set by Player.
var player: Player = null
var stance: float = STANCE_MAX
var facing: Vector2 = Vector2.RIGHT
## Counts for tests, the bot and habits.
var parries: int = 0
var blocks: int = 0
var breaks: int = 0
## Seconds the guard has been up without a pause (enemies answer turtling).
var held_time: float = 0.0

var _wanted: bool = false
var _by_input: bool = false
var _up: bool = false
var _parry_left: float = 0.0
var _down_time: float = INF
var _regen_wait: float = 0.0
var _broken_left: float = 0.0
var _flash: float = 0.0
var _show_bar: float = 0.0


func _ready() -> void:
	Vfx.make_unshaded(self)
	z_index = 1


## Guard button pressed / released. `by_input`: also drops when the key is no longer down (a panel
## may swallow the release).
func press(by_input: bool = false) -> void:
	_wanted = true
	_by_input = by_input
	_try_raise()


func release() -> void:
	_wanted = false
	_lower()


func is_up() -> bool:
	return _up


func is_broken() -> bool:
	return _broken_left > 0.0


func in_parry_window() -> bool:
	return _up and _parry_left > 0.0


func is_bar_shown() -> bool:
	return _show_bar > 0.0


func move_factor() -> float:
	return MOVE_FACTOR if _up else 1.0


## Lowered for an attack, dodge or skill; comes back up by itself while the button stays down.
func drop() -> void:
	_lower()


func reset() -> void:
	_wanted = false
	_lower()
	_broken_left = 0.0
	_set_stance(STANCE_MAX)


func add_stance(amount: float) -> void:
	_set_stance(stance + amount)


## Stance shaken without a blow (bat screech, shove).
func drain(amount: float) -> void:
	_regen_wait = STANCE_REGEN_DELAY
	_set_stance(stance - amount)


func _physics_process(delta: float) -> void:
	if _wanted and _by_input and not Input.is_action_pressed(&"guard"):
		release()
	_parry_left = maxf(_parry_left - delta, 0.0)
	_flash = maxf(_flash - delta, 0.0)
	_broken_left = maxf(_broken_left - delta, 0.0)
	if _up:
		held_time += delta
		_aim()
		if not player.can_guard():
			_lower()
	else:
		_down_time += delta
		if _down_time > 0.5:
			held_time = 0.0
		# A held button brings it back after a blow, never in the middle of one.
		if _wanted and not player.get_attack().is_swinging():
			_try_raise()
	_regen_wait = maxf(_regen_wait - delta, 0.0)
	if _regen_wait <= 0.0 and stance < STANCE_MAX:
		var rate: float = STANCE_REGEN * player.stance_regen_factor * (0.4 if _up else 1.0)
		_set_stance(stance + rate * delta)
	_show_bar = 1.2 if _up or stance < STANCE_MAX else maxf(_show_bar - delta, 0.0)
	queue_redraw()


func _try_raise() -> void:
	if _up or is_broken() or not player.can_guard():
		return
	_up = true
	_aim()
	player.get_attack().cancel_for_dodge()
	if _down_time >= PARRY_REARM:
		_parry_left = PARRY_WINDOW + FireParry.window_bonus()
	EventBus.sfx_requested.emit(&"parry")
	raised.emit()


func _lower() -> void:
	if not _up:
		return
	_up = false
	_down_time = 0.0
	_parry_left = 0.0
	lowered.emit()


func _aim() -> void:
	var to_aim: Vector2 = player.get_guard_direction()
	if to_aim != Vector2.ZERO:
		facing = to_aim.normalized()


## HurtboxComponent.block: the damage left, -1 when nothing gets through.
func receive(damage: int, knockback: Vector2, source: Node2D, effects: HitEffects) -> int:
	if not _up or source == null or not is_instance_valid(source):
		return damage
	# Burning ground is under her feet: a guard is no help, but does not break either.
	if knockback == Vector2.ZERO and effects == null:
		return damage
	var from: Vector2 = player.global_position.direction_to(source.global_position)
	if source.global_position.distance_to(player.global_position) > 2.0 \
			and absf(rad_to_deg(facing.angle_to(from))) > ARC_DEGREES * 0.5:
		return damage
	if effects != null and effects.unblockable:
		EventBus.toast_requested.emit(tr(&"TOAST_UNBLOCKABLE"))
		EventBus.unblockable_struck.emit()
		_break(source)
		return damage
	if in_parry_window():
		_parry(source, damage)
		return -1
	return _block(damage, knockback, source)


func _block(damage: int, knockback: Vector2, source: Node2D) -> int:
	var cost: float = BLOCK_COST + BLOCK_COST_PER_DAMAGE * damage
	blocks += 1
	_regen_wait = STANCE_REGEN_DELAY
	_set_stance(stance - cost)
	blocked.emit(source, cost)
	if stance <= 0.0:
		_break(source)
		return damage
	player.slide(knockback * PUSH_FACTOR)
	_flash = 0.12
	EventBus.sfx_requested.emit(&"hit_pickaxe_armored")
	var toward: Vector2 = player.global_position.direction_to(source.global_position)
	SkillFx.sparks(player.get_parent(), player.global_position + CENTER + facing * SHIELD_RADIUS, toward, 8, 50.0)
	FireParry.on_block(player, source)
	var left: int = damage / 2 if damage >= 2 else 0
	return left if left > 0 else -1


func _parry(source: Node2D, damage: int) -> void:
	parries += 1
	_parry_left = maxf(_parry_left, 0.06)
	_flash = 0.3
	_set_stance(stance + PARRY_STANCE)
	GameState.add_warmth(PARRY_WARMTH)
	if GameState.blessings.use_parry_heal():
		player.get_health().heal(1)
	EventBus.sfx_requested.emit(&"parry_success")
	EventBus.sfx_requested.emit(&"impact_heavy_high")
	player.get_attack().open_follow_up(PlayerAttack.OPEN_PARRY, FOLLOW_UP_TIME)
	if source.has_method(&"reflect"):
		source.call(&"reflect", player, facing, damage * REFLECT_FACTOR)
	elif source is Enemy:
		(source as Enemy).on_parried(player, PARRY_CRACK, PARRY_STAGGER)
	FireParry.on_parry(player, source, facing)
	_parry_fx(source)
	parried.emit(source)
	EventBus.parried.emit(source)


func _break(source: Node2D) -> void:
	breaks += 1
	_set_stance(0.0)
	_regen_wait = BREAK_TIME
	_broken_left = BREAK_TIME
	_lower()
	EventBus.sfx_requested.emit(&"armor_break")
	player.stagger(BREAK_TIME)
	broken.emit(source)


func _set_stance(value: float) -> void:
	stance = clampf(value, 0.0, STANCE_MAX)
	stance_changed.emit(stance, STANCE_MAX)


## The moment stands still, a ring of light bursts from the guard, sparks fly at the attacker.
func _parry_fx(source: Node2D) -> void:
	if not Vfx.enabled():
		return
	var level: Level = SceneRouter.get_current_level() as Level
	if level != null:
		level.hit_stop(PARRY_FREEZE)
	var at: Vector2 = player.global_position + CENTER + facing * SHIELD_RADIUS
	SkillFx.shockwave(player.get_parent(), at, 26.0)
	SkillFx.sparks(player.get_parent(), at, source.global_position - player.global_position, 16, 45.0)
	Vfx.flash_light(player.get_parent(), at, Vfx.GOLD, 60.0, 1.3, 0.35)


func _draw() -> void:
	if _up or _flash > 0.0:
		var angle: float = facing.angle()
		var half: float = deg_to_rad(62.0)
		var strong: float = 1.0 if in_parry_window() or _flash > 0.0 else 0.55
		var color: Color = Color(SHIELD_COLOR if not FireParry.is_owned() else Vfx.FIRE_ORANGE, strong)
		if Vfx.enabled():
			color = Color(Vfx.glow(color, 1.0 + 0.6 * strong), strong)
		draw_arc(CENTER, SHIELD_RADIUS, angle - half, angle + half, 14, color, 3.0 if strong >= 1.0 else 2.0)
		draw_arc(CENTER, SHIELD_RADIUS - 3.0, angle - half * 0.7, angle + half * 0.7, 10, Color(color, strong * 0.4), 1.0)
		var icon: Texture2D = _weapon_icon()
		if icon != null and _up:
			draw_set_transform(CENTER + facing * 7.0, angle + PI * 0.25, Vector2.ONE * 0.9)
			draw_texture(icon, -icon.get_size() * 0.5)
			draw_set_transform(Vector2.ZERO)
	if _show_bar > 0.0:
		var alpha: float = clampf(_show_bar * 2.0, 0.0, 1.0)
		var ratio: float = stance / STANCE_MAX
		draw_rect(Rect2(BAR_OFFSET - Vector2.ONE, Vector2(BAR_WIDTH + 2.0, 4.0)), Color(BAR_BACK, BAR_BACK.a * alpha))
		draw_rect(Rect2(BAR_OFFSET, Vector2(BAR_WIDTH * ratio, 2.0)), Color(BAR_COLOR if ratio > 0.35 else BAR_LOW_COLOR, alpha))


func _weapon_icon() -> Texture2D:
	var weapon: WeaponData = GameState.get_active_weapon()
	return weapon.icon if weapon != null else null
