extends RefCounted
## D2: the right mouse button for every bot: which finisher to end a combo with, and how each weapon's
## special is played (fly to the pickaxe, call the knives home, let the axe go and catch it).

const CROWD_RADIUS: float = 42.0

var counts: Dictionary[String, int] = {"finisher": 0, "special": 0, "caught": 0, "gathered": 0}
var time: float = 0.0

var _input: RefCounted = null
var _rng: RandomNumberGenerator = null
## How often it uses what it could (0..1) and how sure its catch is.
var _skill: float = 0.7
var _release_at: float = -1.0
var _blow_at: float = -1.0
var _next_gather: float = 0.0
var _next_special: float = 0.8
var _answered_step: int = -1
var _catch_rolled: bool = false


func _init(input_ref: RefCounted, rng_ref: RandomNumberGenerator, skill: float) -> void:
	_input = input_ref
	_rng = rng_ref
	_skill = skill


func release() -> void:
	if _release_at >= 0.0:
		_input.call(&"release", &"special")
	_release_at = -1.0
	if _blow_at >= 0.0:
		_input.call(&"release", &"attack")
	_blow_at = -1.0


## Every frame, wherever she is: let go of a held special, fly to the pickaxe, catch the axe.
func keep(player: Player, delta: float) -> void:
	time += delta
	if _release_at >= 0.0 and time >= _release_at:
		release()
	# The foe died while she gathered: nobody asks think() any more, so let go here.
	if _blow_at >= 0.0 and time >= _blow_at + 0.1:
		_input.call(&"release", &"attack")
		_blow_at = -1.0
	var weapon: WeaponData = GameState.get_active_weapon()
	var special: WeaponSpecial = player.get_attack().get_special()
	if weapon == null or special == null:
		return
	if weapon.special_id == &"axe_spin":
		_catch(special)
	elif weapon.special_id == &"armor_break" and time >= _next_special:
		_fly(player, special)


## True when it used the frame (the caller must not swing).
func think(player: Player, target: Node2D) -> bool:
	var attack: PlayerAttack = player.get_attack()
	var weapon: WeaponData = GameState.get_active_weapon()
	var special: WeaponSpecial = attack.get_special()
	if weapon == null or special == null:
		return false
	if _release_at >= 0.0 or special.is_busy() or special.blocks_attack():
		return true
	if _finish(attack, player, target):
		return true
	if weapon.can_charge() and _gather(attack, player, target, weapon):
		return true
	if attack.is_swinging() or attack.is_charging() or time < _next_special or attack.finisher_ready() > 0:
		return false
	return _special(player, target, weapon, special)


## After blow 2 against a crowd, after blow 3 against one: once decided per blow.
func _finish(attack: PlayerAttack, player: Player, target: Node2D) -> bool:
	var ready: int = attack.finisher_ready()
	if ready == 0:
		_answered_step = -1
		return false
	if ready == _answered_step or attack.get_phase() != PlayerAttack.Phase.RECOVERY:
		return false
	_answered_step = ready
	var wanted: int = 2 if crowd(player, CROWD_RADIUS) >= 2 else 3
	if ready != wanted or _rng.randf() > _skill or player.global_position.distance_to(target.global_position) > 46.0:
		return false
	_input.call(&"tap", &"special")
	counts["finisher"] += 1
	return true


func _catch(special: WeaponSpecial) -> void:
	var flying: Variant = special.get(&"flight")
	if not is_instance_valid(flying):
		_catch_rolled = false
		return
	if not _catch_rolled and (flying as AxeFlight).time_to_hand() < 0.1:
		_catch_rolled = true
		if _rng.randf() < _skill:
			_input.call(&"tap", &"attack")
			counts["caught"] += 1


## The pickaxe stands somewhere: to a creature beside it she flies, else she whistles it home.
func _fly(player: Player, special: WeaponSpecial) -> void:
	var stuck: Variant = special.get(&"pick")
	if not is_instance_valid(stuck) or not (stuck as ThrownPick).is_stuck():
		return
	_next_special = time + 0.4
	for node: Node in player.get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy != null and not enemy.is_dead() and enemy.global_position.distance_to((stuck as ThrownPick).global_position) < 30.0:
			_input.call(&"tap", &"special")
			return
	_input.call(&"tap", &"attack")


func _special(player: Player, target: Node2D, weapon: WeaponData, special: WeaponSpecial) -> bool:
	var d: float = player.global_position.distance_to(target.global_position)
	var enemy: Enemy = target as Enemy
	if special.cooldown_left > 0.0:
		return false
	match weapon.special_id:
		&"armor_break":
			if d > 105.0 or not (d > 34.0 or (enemy != null and enemy.has_active_armor())):
				return false
		&"knife_throw":
			var out: int = (special.call(&"get_knives") as Array).size()
			if int(special.call(&"in_hand")) == 0 or (out > 0 and _rng.randf() < 0.3):
				_hold(0.3, 1.0)
				return true
			if d < 26.0 or d > 110.0:
				return false
			_input.call(&"tap", &"special")
			_next_special = time + 0.25
			counts["special"] += 1
			return true
		&"ground_slam":
			if d > 100.0:
				return false
			var calm: bool = enemy == null or enemy.state != Enemy.State.WINDUP
			_hold(0.75 if calm else 0.35, 0.8)
			return true
		&"axe_spin":
			if d > 30.0:
				return false
			_hold(0.8 if crowd(player, 34.0) >= 2 else 0.35, 0.6)
			return true
	if _rng.randf() > _skill:
		_next_special = time + 0.8
		return false
	_input.call(&"tap", &"special")
	_next_special = time + 0.4
	counts["special"] += 1
	return true


## The hammer: gathered blows when the target is calm, more often against a shell.
func _gather(attack: PlayerAttack, player: Player, target: Node2D, weapon: WeaponData) -> bool:
	if _blow_at >= 0.0:
		if time >= _blow_at or not attack.is_charging():
			_input.call(&"release", &"attack")
			_blow_at = -1.0
			_next_gather = time + 0.9
		return true
	var enemy: Enemy = target as Enemy
	if enemy == null or time < _next_gather or attack.is_swinging() or attack.finisher_ready() > 0:
		return false
	if player.global_position.distance_to(target.global_position) > 44.0 or enemy.state == Enemy.State.WINDUP:
		return false
	if _rng.randf() > _skill * (1.0 if enemy.has_active_armor() else 0.5):
		_next_gather = time + 0.9
		return false
	_input.call(&"press", &"attack")
	_blow_at = time + weapon.charge_levels[1 if enemy.has_active_armor() else 0] + 0.05
	counts["gathered"] += 1
	return true


func _hold(seconds: float, rest: float) -> void:
	_input.call(&"press", &"special")
	_release_at = time + seconds
	_next_special = _release_at + rest
	counts["special"] += 1


func crowd(player: Player, radius: float) -> int:
	var count: int = 0
	for node: Node in player.get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy != null and not enemy.is_dead() and enemy.global_position.distance_to(player.global_position) <= radius:
			count += 1
	return count
