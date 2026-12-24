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
