class_name MiniBossSpawn
extends Node2D
## Placeholder mini-boss of a fixed floor (C2; the real ones with their own moves come in C3):
## a bigger, tougher, red-tinted copy of a normal enemy. The first kill sets `flag_id` and gives
## the room's rewards (keys / story / skill flags with toasts, items dropped). From the next day it
## is back with 70 % of that health and only drops Ember Coal (MINE_LEVEL_DESIGN.md §1.4).

signal defeated(first_time: bool)

const EMBER_COAL: ItemData = preload("res://data/items/ember_coal.tres")
const REMATCH_HEALTH: float = 0.7
const ELITE_TINT: Color = Color(1.0, 0.55, 0.5)

@export var enemy_scene: PackedScene
@export var flag_id: StringName = &""
@export var health_factor: float = 4.0
@export var size_factor: float = 1.5
@export var name_key: StringName = &""
@export var grants: PackedStringArray = []
@export var notes: PackedStringArray = []
@export var items: Array[ItemData] = []
@export var counts: PackedInt32Array = []
@export var rematch_coal: int = 3

var enemy: Enemy = null
var _first: bool = true


func _ready() -> void:
	_first = not GameState.world.has(flag_id)
	call_deferred(&"_spawn")


func _spawn() -> void:
	if enemy_scene == null:
		push_error("MiniBossSpawn %s has no enemy scene." % name)
		return
	enemy = enemy_scene.instantiate() as Enemy
	enemy.scale = Vector2.ONE * size_factor
	enemy.modulate = ELITE_TINT
	enemy.set_meta(&"mini_boss", true)
	var level: Level = SceneRouter.get_current_level()
	if level != null and level.is_ancestor_of(self):
		level.add_enemy(enemy, global_position)
	else:
		get_parent().add_child(enemy)
		enemy.global_position = global_position
	var health: HealthComponent = enemy.get_health()
	var full: int = maxi(roundi(enemy.data.max_health * health_factor * (1.0 if _first else REMATCH_HEALTH)), 1)
	health.reset(full)
	health.died.connect(_on_died, CONNECT_ONE_SHOT)


func is_first_fight() -> bool:
	return _first


func _on_died() -> void:
	var at: Vector2 = enemy.global_position if is_instance_valid(enemy) else global_position
	var level: Level = SceneRouter.get_current_level()
	if _first:
		GameState.world.set_flag(flag_id)
		WorldProp.give_grants(grants)
		for note: String in notes:
			EventBus.toast_requested.emit(tr(&"TOAST_CHEST_FOUND") % tr(StringName(note)))
		for i: int in items.size():
			if level != null:
				level.spawn_pickup(items[i], counts[i] if i < counts.size() else 1, level.get_node("%Entities").to_local(at + Vector2(10 * i - 10, 14)))
	elif rematch_coal > 0 and level != null:
		level.spawn_pickup(EMBER_COAL, rematch_coal, level.get_node("%Entities").to_local(at + Vector2(0, 14)))
	defeated.emit(_first)
	_first = false
