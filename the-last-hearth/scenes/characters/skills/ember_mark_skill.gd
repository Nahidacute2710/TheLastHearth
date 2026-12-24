extends SkillAction
## "Vết Than" (combat slot): mark the enemy closest to the aim, within 96 px of Maren: her next 3
## hits on it deal +1, then after 4 s (or when it dies) the mark bursts for 2 in a 24 px radius.
## No enemy in range: nothing happens and nothing is spent. Values 🧪 (SKILLS.md §3 #5).

const RANGE: float = 96.0
const BONUS_HITS: int = 3
const DURATION: float = 4.0
const BURST_DAMAGE: int = 2
const BURST_RADIUS: float = 24.0

var last_mark: EmberMark = null


func activate(_direction: Vector2) -> bool:
	var aim_point: Vector2 = player.get_aim_position()
	var best: Enemy = null
	var best_distance: float = INF
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy.is_dead() or enemy.global_position.distance_to(player.global_position) > RANGE:
			continue
		if enemy.find_children("*", "EmberMark", false, false).size() > 0:
			continue
		var distance: float = enemy.global_position.distance_to(aim_point)
		if distance < best_distance:
			best_distance = distance
			best = enemy
	if best == null:
		return false
	var mark: EmberMark = EmberMark.new()
	mark.bonus_hits_left = BONUS_HITS
	mark.time_left = DURATION
	mark.burst_damage = BURST_DAMAGE + GameState.blessings.ember_burst_damage_bonus()
	mark.burst_radius = BURST_RADIUS + GameState.blessings.ember_burst_radius_bonus()
	mark.source = player
	mark.spreads = is_branch(SkillLoadout.BRANCH_A)
	mark.remembers = is_branch(SkillLoadout.BRANCH_B)
	mark.attach(best)
	last_mark = mark
	EventBus.sfx_requested.emit(&"ember_mark")
	return true
