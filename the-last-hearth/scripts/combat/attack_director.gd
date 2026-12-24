class_name AttackDirector
extends RefCounted
## Turns in a crowd (D1, COMBAT_V2.md §5.1): at most MAX_ATTACKERS enemies wind up or strike at the
## same time around one target; the others circle and trade places. Bosses never wait, but count.

const MAX_ATTACKERS: int = 2
const REACH: float = 320.0


## How many others are attacking near `enemy` now.
static func busy_around(enemy: Enemy) -> int:
	var count: int = 0
	for node: Node in enemy.get_tree().get_nodes_in_group(&"enemies"):
		var other: Enemy = node as Enemy
		if other == null or other == enemy or other.is_dead() or not other.state in [Enemy.State.WINDUP, Enemy.State.ATTACK]:
			continue
		if other.global_position.distance_to(enemy.global_position) <= REACH:
			count += 1
	return count


static func may_attack(enemy: Enemy) -> bool:
	if enemy.data is BossData or enemy.data is MiniBossData:
		return true
	return busy_around(enemy) < MAX_ATTACKERS


## Others awake near `enemy`, closest first.
static func allies_of(enemy: Enemy, reach: float = REACH) -> Array[Enemy]:
	var found: Array[Enemy] = []
	for node: Node in enemy.get_tree().get_nodes_in_group(&"enemies"):
		var other: Enemy = node as Enemy
		if other != null and other != enemy and not other.is_dead() and not other.is_shattered() \
				and other.state != Enemy.State.IDLE and other.global_position.distance_to(enemy.global_position) <= reach:
			found.append(other)
	found.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.global_position.distance_squared_to(enemy.global_position) < b.global_position.distance_squared_to(enemy.global_position))
	return found
