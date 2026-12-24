class_name SkillAction
extends Node2D
## Base of a skill's behaviour (C1). PlayerSkills creates one child per equipped skill and calls
## `activate` after checking cooldown and Warmth. Sub-classes override the hooks below.

## Set by PlayerSkills when it creates the action.
var player: Player = null
var skill: SkillData = null


## Used toward `direction` (aim). Returns true when it started (Warmth is then spent).
func activate(_direction: Vector2) -> bool:
	return false


## True while it keeps Maren from attacking, dodging or using another skill.
func is_busy() -> bool:
	return false


## Movement speed multiplier while busy.
func move_factor() -> float:
	return 1.0


## C6.5: an awakened skill may take a second press right away, free and without cooldown.
func can_chain() -> bool:
	return false


func chain(_direction: Vector2) -> bool:
	return false


## D1: true when Maren chose this branch (SkillLoadout.BRANCH_A / BRANCH_B) at the Fire Altar.
func is_branch(branch: int) -> bool:
	return skill != null and GameState.skills.get_branch(skill.id) == branch


## Seconds before it can be used again (a branch may change it).
func get_cooldown_time() -> float:
	return skill.cooldown


## Living enemies within `radius` of `at`.
static func enemies_near(tree: SceneTree, at: Vector2, radius: float) -> Array[Enemy]:
	var found: Array[Enemy] = []
	for node: Node in tree.get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy != null and not enemy.is_queued_for_deletion() and not enemy.is_dead() \
				and enemy.global_position.distance_to(at) <= radius + enemy.get_body_radius():
			found.append(enemy)
	return found


## The enemy closest to where Maren aims, within `reach` of her, or null.
func nearest_to_aim(reach: float, wanted: Callable = Callable()) -> Enemy:
	var aim: Vector2 = player.get_aim_position()
	var best: Enemy = null
	for enemy: Enemy in enemies_near(get_tree(), player.global_position, reach):
		if wanted.is_valid() and not bool(wanted.call(enemy)):
			continue
		if best == null or enemy.global_position.distance_to(aim) < best.global_position.distance_to(aim):
			best = enemy
	return best


## `to`, or just short of the first wall on the way.
func clear_spot(from: Vector2, to: Vector2) -> Vector2:
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, to, 1, [player.get_rid()])
	var result: Dictionary = player.get_world_2d().direct_space_state.intersect_ray(query)
	return to if result.is_empty() else (result["position"] as Vector2) - from.direction_to(to) * 8.0


func is_awakened() -> bool:
	return GameState.is_skill_awakened(skill.id) if skill != null else false


## Stops at once (weapon change, death, leaving the level).
func cancel() -> void:
	pass


## Maren was hit while it runs. Returns true when it was interrupted.
func interrupt() -> bool:
	return false


var _pass_bodies: Array[PhysicsBody2D] = []


func _physics_process(delta: float) -> void:
	_tick(delta)


## Lets Maren pass through every body of these groups until clear_pass_through().
func pass_through(groups: Array[StringName]) -> void:
	for group: StringName in groups:
		for node: Node in get_tree().get_nodes_in_group(group):
			var body: PhysicsBody2D = node as PhysicsBody2D
			if body != null and not _pass_bodies.has(body):
				player.add_collision_exception_with(body)
				_pass_bodies.append(body)


func clear_pass_through() -> void:
	for body: PhysicsBody2D in _pass_bodies:
		if is_instance_valid(body) and is_instance_valid(player):
			player.remove_collision_exception_with(body)
	_pass_bodies.clear()


func _exit_tree() -> void:
	clear_pass_through()


func _tick(_delta: float) -> void:
	pass
