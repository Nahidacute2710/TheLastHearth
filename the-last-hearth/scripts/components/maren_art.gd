class_name MarenArt
extends RefCounted
## D7: which of Maren's rigged moves shows now, and how far along it is (docs/ART_BIBLE.md §10.16).
## Only READS her state; SpriteAnimator asks it every physics frame. A blow is not played by time:
## its frames belong to the phases of PlayerAttack, so the arm is out exactly while the hitbox is on:
## frames 0-1 wind-up (STARTUP), 2-3 strike (ACTIVE), 4-6 recovery (RECOVERY).

const PREFIX: Dictionary[StringName, String] = {
	&"rusty_pickaxe": "pick", &"kitchen_cleaver": "cleaver", &"smith_hammer": "hammer", &"woodcutter_axe": "axe",
}
const BLOW_FRAMES: int = 7
## Where each phase of a blow changes picture (share of the phase).
const WINDUP_AT: float = 0.45
const STRIKE_AT: float = 0.34
const REST_AT: Array[float] = [0.35, 0.7]
## Speed the run was drawn for (px/s): faster or slower steps keep the feet from sliding.
const RUN_SPEED: float = 80.0
const HURT_TIME: float = 0.22
const BLOCK_TIME: float = 0.18
const PARRY_TIME: float = 0.26
const THROW_TIME: float = 0.24
const CAST_TIME: float = 0.32
## A new direction must win by this much before she turns while standing (no flicker on diagonals).
const TURN_MARGIN: float = 1.25

var player: Player = null
## Result of the last choose(): animation name without the direction.
var action: StringName = &"idle"
## Frame to show, -1 = the animation runs by itself.
var frame: int = -1
## Seconds a one-shot must last, 0 = its own speed.
var duration: float = 0.0
var speed: float = 1.0
var facing: Vector2 = Vector2.DOWN

var _one_shot: StringName = &""
var _one_left: float = 0.0
var _one_total: float = 0.0
var _one_from: int = -1
var _blocks: int = 0
var _parries: int = 0
var _throws: int = 0
var _special_was: StringName = &""
var _seen_special: WeaponSpecial = null


func _init(of: Player) -> void:
	player = of
	if player.get_guard() != null:
		_blocks = player.get_guard().blocks
		_parries = player.get_guard().parries
	if player.get_skills() != null:
		player.get_skills().skill_used.connect(_on_skill_used)


## True when `frames` holds the D7 moves (the older looks have "attack" and "pick1" only).
static func fits(frames: SpriteFrames) -> bool:
	return frames != null and frames.has_animation(&"pick_1_side")


static func prefix() -> String:
	var weapon: WeaponData = GameState.get_active_weapon()
	return PREFIX.get(weapon.id, "pick") if weapon != null else "pick"


func choose(delta: float) -> void:
	frame = -1
	duration = 0.0
	speed = 1.0
	_one_left = maxf(_one_left - delta, 0.0)
	_watch()
	match player.state:
		Player.State.DEAD:
			action = &"death"
			return
		Player.State.KNOCKBACK:
			_one_left = 0.0
			action = &"hurt"
			duration = HURT_TIME
			return
	if player.get_relight().is_active():
		action = &"relight"
		var subject: Enemy = player.get_relight().subject
		if is_instance_valid(subject):
			facing = _turned(subject.global_position - player.global_position)
		return
	if player.state == Player.State.DODGE:
		_one_left = 0.0
		if player.is_rolling() or player.is_lifted():
			action = &"dodge"
			duration = player.data.dodge_duration if player.is_rolling() else 0.4
		else:
			action = &"cast"
		if player.velocity.length() > SpriteAnimator.MOVING_SPEED:
			facing = player.velocity
		return
	if _blow() or _held() or _event():
		return
	if player.get_lunch().is_eating():
		action = &"eat"
		return
	var pace: float = player.velocity.length()
	if pace > SpriteAnimator.MOVING_SPEED:
		action = &"walk"
		speed = clampf(pace / RUN_SPEED, 0.55, 1.7)
		facing = player.velocity
		return
	action = &"idle"
	if SceneRouter.in_expedition():
		facing = _turned(player.get_aim_position() - player.global_position)


## A blow or a special that is running. Frame by phase.
func _blow() -> bool:
	var attack: PlayerAttack = player.get_attack()
	if attack.get_phase() != PlayerAttack.Phase.IDLE:
		_one_left = 0.0
		action = StringName("%s_%s" % [prefix(), attack.get_blow_name()])
		frame = blow_frame(attack.get_phase(), attack.get_phase_progress())
		facing = Vector2.RIGHT.rotated(attack.global_rotation)
		return true
	var special: WeaponSpecial = attack.get_special()
	if special == null or special.art_move() == &"":
		return false
	var move: StringName = special.art_move()
	var along: float = special.art_progress()
	action = move if along < 0.0 else StringName("%s_%s" % [prefix(), move])
	if along >= 0.0:
		frame = clampi(floori(along * BLOW_FRAMES + 0.001), 0, BLOW_FRAMES - 1)
	if move != &"spinning":
		facing = Vector2.RIGHT.rotated(attack.global_rotation)
	return true


static func blow_frame(phase: PlayerAttack.Phase, progress: float) -> int:
	match phase:
		PlayerAttack.Phase.STARTUP:
			return 0 if progress < WINDUP_AT else 1
		PlayerAttack.Phase.ACTIVE:
			return 2 if progress < STRIKE_AT else 3
	return 4 if progress < REST_AT[0] else (5 if progress < REST_AT[1] else 6)


## Charging the hammer.
func _held() -> bool:
	var attack: PlayerAttack = player.get_attack()
	if not attack.is_charging():
		return false
	action = StringName("charge%d" % clampi(attack.get_charge_level() + 1, 1, 3))
	facing = attack.aim_provider.call() - attack.global_position if attack.aim_provider.is_valid() else facing
	return true


## Short moves something started (a throw, a skill, a held or turned blow), then the guard itself.
func _event() -> bool:
	if _one_left > 0.0:
		action = _one_shot
		if _one_from >= 0:
			frame = mini(_one_from + floori((1.0 - _one_left / _one_total) * (BLOW_FRAMES - _one_from)), BLOW_FRAMES - 1)
		else:
			duration = _one_total
		return true
	if not player.get_guard().is_up():
		return false
	action = &"guardwalk" if player.velocity.length() > SpriteAnimator.MOVING_SPEED else &"guard"
	facing = player.get_guard().facing
	return true


## Notices what happened since the last frame.
func _watch() -> void:
	var guard: PlayerGuard = player.get_guard()
	if guard.parries != _parries:
		_start(&"parry", PARRY_TIME, -1, guard.facing)
	elif guard.blocks != _blocks:
		_start(&"block", BLOCK_TIME, -1, guard.facing)
	_parries = guard.parries
	_blocks = guard.blocks
	var attack: PlayerAttack = player.get_attack()
	var special: WeaponSpecial = attack.get_special()
	if special != _seen_special:
		_seen_special = special
		_special_was = &""
		_throws = special.throws if special != null else 0
	if special == null:
		return
	var aim: Vector2 = Vector2.RIGHT.rotated(attack.global_rotation)
	if special.throws != _throws:
		_throws = special.throws
		_start(StringName(prefix() + "_special"), THROW_TIME, 2, aim)
	# The weapon has just left her hand: the arm follows it.
	var move: StringName = special.art_move()
	if _special_was != &"" and move == &"" and special.is_weapon_away():
		_start(StringName(prefix() + "_special"), THROW_TIME, 2, aim)
	_special_was = move


func _on_skill_used(slot: int) -> void:
	if not player.is_move_skill(slot):
		_start(&"cast", CAST_TIME, -1, player.get_aim_position() - player.global_position)


func _start(what: StringName, seconds: float, from: int, toward: Vector2) -> void:
	_one_shot = what
	_one_left = seconds
	_one_total = seconds
	_one_from = from
	if toward != Vector2.ZERO:
		facing = toward


## `wanted`, unless it is so close to a diagonal that she would flicker between two pictures.
func _turned(wanted: Vector2) -> Vector2:
	if wanted == Vector2.ZERO:
		return facing
	var now: StringName = SpriteAnimator.direction_name(facing)
	var next: StringName = SpriteAnimator.direction_name(wanted)
	if now == next:
		return wanted
	var long_side: float = maxf(absf(wanted.x), absf(wanted.y))
	var short_side: float = minf(absf(wanted.x), absf(wanted.y))
	return wanted if long_side > short_side * TURN_MARGIN else facing
