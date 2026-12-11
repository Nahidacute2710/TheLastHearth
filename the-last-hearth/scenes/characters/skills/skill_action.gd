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


## Stops at once (weapon change, death, leaving the level).
func cancel() -> void:
	pass


func _physics_process(delta: float) -> void:
	_tick(delta)


func _tick(_delta: float) -> void:
	pass
