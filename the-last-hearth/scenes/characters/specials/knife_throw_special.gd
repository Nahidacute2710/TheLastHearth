extends WeaponSpecial
## Kitchen Cleaver special "Ba Lưỡi" (D2, COMBAT_V2.md §8.5): each press throws a small knife (up to
## MAX_KNIVES); it stays where it lands, in a creature or the floor. HOLDING calls them all home,
## cutting everything on the way. The cleaver itself never leaves her hand.
## Branches: five_blades (five of them, what they are stuck in keeps losing ash); shadow_blade (one
## flies by itself after a dodge, a backstab brings one home). Values 🧪.

const MAX_KNIVES: int = 3
const MAX_KNIVES_FIVE: int = 5
const SPEED: float = 300.0
const RANGE: float = 125.0
const THROW_EVERY: float = 0.22
const HOLD_TIME: float = 0.24
const DAMAGE: int = 1
## Less than the cleaver itself: coming home, a knife nearly always comes from behind.
const BACKSTAB: int = 1
const LIFE: float = 9.0
const AUTO_RANGE: float = 115.0
const AUTO_EVERY: float = 0.7

var knives: Array[ThrownKnife] = []

var _held: float = -1.0
var _wait: float = 0.0
var _auto_wait: float = 0.0
var _recalled: bool = false


func max_knives() -> int:
	return MAX_KNIVES_FIVE if weapon.branch == &"five_blades" else MAX_KNIVES


func press(direction: Vector2) -> bool:
	_held = 0.0
	_recalled = false
	return _throw(direction)


func release() -> void:
	_held = -1.0


func in_hand() -> int:
	return maxi(max_knives() - get_knives().size(), 0)


## Knives out there (freed ones dropped first, BUG-002).
func get_knives() -> Array[ThrownKnife]:
	var out: Array[ThrownKnife] = []
	for knife: Variant in knives:
		if is_instance_valid(knife) and not (knife as Node).is_queued_for_deletion():
			out.append(knife as ThrownKnife)
	knives = out
	return out


func is_knife_out() -> bool:
	return not get_knives().is_empty()


func recall() -> void:
	for knife: ThrownKnife in get_knives():
		knife.recall()


## The share of her knives that is out (the HUD ring).
func get_cooldown_ratio() -> float:
	return float(get_knives().size()) / max_knives()


## Another weapon, death or a new level: they are back in her belt.
func cancel() -> void:
	if attack != null and attack.is_inside_tree() and attack.get_special() == self and not (attack.owner as Player).is_dead() \
			and GameState.get_active_weapon() != null and GameState.get_active_weapon().id == weapon.id:
		return
	for knife: ThrownKnife in get_knives():
		knife.queue_free()
	knives.clear()


func _exit_tree() -> void:
	for knife: ThrownKnife in get_knives():
		knife.queue_free()


func on_dodged() -> void:
	if weapon.branch != &"shadow_blade" or _auto_wait > 0.0 or in_hand() == 0:
		return
	var best: Enemy = null
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy.is_dead() or enemy.global_position.distance_to(attack.global_position) > AUTO_RANGE:
			continue
		if best == null or enemy.global_position.distance_to(attack.global_position) < best.global_position.distance_to(attack.global_position):
			best = enemy
	if best != null:
		_auto_wait = AUTO_EVERY
		_wait = 0.0
		_throw(best.global_position + Vector2(0, -8) - attack.global_position)


## Shadow blade: a backstab calls the farthest knife home (PlayerAttack tells).
func on_backstab() -> void:
	if weapon.branch == &"shadow_blade" and is_knife_out():
		get_knives()[0].recall()


func _throw(direction: Vector2) -> bool:
	if _wait > 0.0 or in_hand() == 0:
		return false
	var level: Node = SceneRouter.get_current_level()
	if level == null:
		return false
	var knife: ThrownKnife = ThrownKnife.new()
	knife.special = self
	knife.holder = attack.owner as Node2D
	knife.speed = SPEED
	knife.distance_left = RANGE
	knife.life = LIFE
	knife.damage = DAMAGE + GameState.get_food_damage_bonus() + GameState.blessings.knife_bonus()
	knife.bleeds = weapon.branch == &"five_blades"
	knife.backstab_bonus = BACKSTAB
	knife.backstab_cone = weapon.backstab_cone
	knife.caught.connect(_on_caught)
	level.add_child(knife)
	knife.launch(attack.global_position, direction)
	knives.append(knife)
	attack.rotation = knife.direction.angle()
	throws += 1
	_wait = THROW_EVERY
	EventBus.sfx_requested.emit(&"knife_throw")
	return true


func _tick(delta: float) -> void:
	_wait = maxf(_wait - delta, 0.0)
	_auto_wait = maxf(_auto_wait - delta, 0.0)
	if _held >= 0.0:
		_held += delta
		if _held >= HOLD_TIME and not _recalled:
			_recalled = true
			recall()


func _on_caught() -> void:
	EventBus.sfx_requested.emit(&"pickup")
