extends WeaponSpecial
## Rusty Pickaxe special "Cắm Mỏ" (D2, COMBAT_V2.md §8.5): hurl the pickaxe; it bites into the first
## creature, the wall or the floor. Pressed again within STICK_TIME Maren flies to it and brings it
## down: armour broken, stunned. Attack calls it home; after STICK_TIME it comes home by itself.
## Branches: ember_tip blows up where she lands; anchor drags a light creature to her instead (a heavy
## one: she flies) and the next blow is critical. Values 🧪.

const WINDUP: float = 0.12
const RANGE: float = 135.0
const SPEED: float = 380.0
const STICK_TIME: float = 3.0
const THROW_KNOCKBACK: float = 60.0
const FLY_SPEED: float = 430.0
const FLY_MIN: float = 0.1
const ACTIVE: float = 0.1
const RECOVERY: float = 0.26
const REACH: float = 10.0
const RADIUS: float = 18.0
## Added to WeaponData.damage when she comes down.
const DAMAGE_BONUS: int = 2
const KNOCKBACK: float = 160.0
const ARMOR_BREAK: float = 4.0
const STUN: float = 1.0
const CRACK: float = 18.0
const INTERRUPTED_COOLDOWN: float = 2.0
const HIT_STOP: float = 0.08
const TINT: Color = Color(1.0, 0.7, 0.35)
const BLAST_RADIUS: float = 36.0
const BLAST_DAMAGE: int = 3
const PULL_TO: float = 24.0

enum Stage { IDLE, WINDUP, AWAY, FLY, STRIKE, RECOVERY }

var stage: Stage = Stage.IDLE
var pick: ThrownPick = null

var _left: float = 0.0
var _direction: Vector2 = Vector2.RIGHT


func press(direction: Vector2) -> bool:
	if stage == Stage.AWAY:
		return _go_to_it()
	if stage != Stage.IDLE or cooldown_left > 0.0:
		return false
	_direction = direction.normalized() if direction != Vector2.ZERO else Vector2.RIGHT
	attack.rotation = _direction.angle()
	stage = Stage.WINDUP
	_left = WINDUP
	EventBus.sfx_requested.emit(&"armor_break_windup")
	return true


## Empty hands: attack whistles the pickaxe back.
func on_attack_pressed() -> void:
	if stage == Stage.AWAY and pick != null and is_instance_valid(pick):
		pick.come_home()


func takes_every_press() -> bool:
	return stage == Stage.AWAY


func is_busy() -> bool:
	return stage in [Stage.WINDUP, Stage.FLY, Stage.STRIKE, Stage.RECOVERY]


func blocks_attack() -> bool:
	return stage != Stage.IDLE


func is_uninterruptible() -> bool:
	return stage == Stage.FLY or stage == Stage.STRIKE


func move_factor() -> float:
	return 1.0 if stage in [Stage.IDLE, Stage.AWAY] else 0.3


func interrupt() -> bool:
	if stage != Stage.WINDUP:
		return false
	stage = Stage.IDLE
	cooldown_left = INTERRUPTED_COOLDOWN
	return true


func cancel() -> void:
	if stage == Stage.AWAY and attack != null and attack.is_inside_tree() and _keeps_away():
		return
	if stage != Stage.IDLE:
		cooldown_left = maxf(cooldown_left, weapon.special_cooldown if stage != Stage.WINDUP else INTERRUPTED_COOLDOWN)
	_drop_pick()
	stage = Stage.IDLE


## A dodge does not lose the pickaxe; death, a level change or another weapon in hand does.
func _keeps_away() -> bool:
	return attack.get_special() == self and not (attack.owner as Player).is_dead() and GameState.get_active_weapon() != null \
			and GameState.get_active_weapon().id == weapon.id


func _exit_tree() -> void:
	_drop_pick()


func _drop_pick() -> void:
	if pick != null and is_instance_valid(pick):
		pick.queue_free()
	pick = null


func art_move() -> StringName:
	match stage:
		Stage.WINDUP:
			return &"special"
		Stage.FLY, Stage.STRIKE, Stage.RECOVERY:
			return &"f3"
	return &""


func art_progress() -> float:
	match stage:
		Stage.WINDUP:
			return (1.0 - _left / WINDUP) * 2.0 / 7.0
		Stage.FLY:
			return 2.0 / 7.0
		Stage.STRIKE:
			return 3.0 / 7.0
	return lerpf(4.0 / 7.0, 1.0, clampf(1.0 - _left / RECOVERY, 0.0, 0.99))


func is_weapon_away() -> bool:
	return stage in [Stage.AWAY, Stage.FLY]


func _tick(delta: float) -> void:
	if stage == Stage.IDLE:
		return
	if stage == Stage.AWAY:
		if pick == null or not is_instance_valid(pick):
			_home()
		return
	_left -= delta
	if _left > 0.0:
		return
	match stage:
		Stage.WINDUP:
			_throw()
		Stage.FLY:
			_come_down()
		Stage.STRIKE:
			stage = Stage.RECOVERY
			_left = RECOVERY
		Stage.RECOVERY:
			stage = Stage.IDLE


func _throw() -> void:
	var level: Node = SceneRouter.get_current_level()
	if level == null:
		stage = Stage.IDLE
		return
	stage = Stage.AWAY
	pick = ThrownPick.new()
	pick.special = self
	pick.holder = attack.owner as Node2D
	pick.damage = weapon.damage + GameState.get_food_damage_bonus()
	pick.came_home.connect(_home)
	level.add_child(pick)
	pick.launch(attack.global_position + _direction * 8.0, _direction)
	EventBus.sfx_requested.emit(&"knife_throw")


func _home() -> void:
	pick = null
	if stage == Stage.AWAY:
		stage = Stage.IDLE
		cooldown_left = weapon.special_cooldown
		EventBus.sfx_requested.emit(&"pickup")


## Second press. The anchor drags what is light enough to her; otherwise she goes.
func _go_to_it() -> bool:
	if pick == null or not is_instance_valid(pick) or not pick.is_stuck():
		return false
	var maren: Player = attack.owner as Player
	if maren == null or maren.state != Player.State.NORMAL:
		return false
	var to: Vector2 = pick.global_position - maren.global_position
	if weapon.branch == &"anchor" and _drag(to):
		return true
	var gap: float = maxf(to.length() - 12.0, 0.0)
	_direction = to.normalized() if to != Vector2.ZERO else _direction
	var seconds: float = maxf(gap / FLY_SPEED, FLY_MIN)
	attack.rotation = _direction.angle()
	attack.lunge(_direction, gap, seconds, true)
	stage = Stage.FLY
	_left = seconds
	EventBus.sfx_requested.emit(&"swing_heavy")
	return true


func _drag(to: Vector2) -> bool:
	var caught: Enemy = pick.get_caught()
	if caught == null or caught.is_big() or caught.is_dead():
		return false
	var maren: Node2D = attack.owner as Node2D
	SkillFx.sparks(maren.get_parent(), caught.global_position + Vector2(0, -8), -to, 8, 120.0)
	caught.yank_to(maren.global_position + to.normalized() * PULL_TO)
	EventBus.sfx_requested.emit(&"chain_hook")
	attack.rotation = to.angle()
	attack.open_crit()
	_drop_pick()
	stage = Stage.IDLE
	cooldown_left = weapon.special_cooldown
	return true


func _come_down() -> void:
	var at: Vector2 = pick.global_position if pick != null and is_instance_valid(pick) else attack.global_position + _direction * REACH
	_drop_pick()
	stage = Stage.STRIKE
	_left = ACTIVE
	cooldown_left = weapon.special_cooldown
	var effects: HitEffects = HitEffects.new()
	effects.armor_break = ARMOR_BREAK + GameState.blessings.armor_break_bonus()
	effects.stun = STUN
	effects.crack = CRACK
	effects.weapon_id = weapon.id
	attack.strike(at - attack.global_position, minf(attack.global_position.distance_to(at), REACH), RADIUS, weapon.damage + DAMAGE_BONUS + GameState.get_food_damage_bonus(), KNOCKBACK, effects, ACTIVE, TINT, -1, HIT_STOP)
	EventBus.sfx_requested.emit(&"ground_slam")
	var world: Node = SceneRouter.get_current_level()
	if world == null:
		return
	GroundMark.spawn(world, at, GroundMark.Kind.CRACK, RADIUS, 2.0)
	SkillFx.rocks(world, at, 6)
	if weapon.branch == &"ember_tip":
		var burning: HitEffects = HitEffects.new()
		burning.burn = 2.0
		CombatArea.blast(world as Node2D, at, BLAST_RADIUS, BLAST_DAMAGE, 200.0, attack.owner as Node2D, burning)
		SkillFx.flame_burst(world, at, BLAST_RADIUS)
		EventBus.sfx_requested.emit(&"coal_blast")
