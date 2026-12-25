class_name MiniBossSpawn
extends Node2D
## Mini-boss of a fixed floor (C2; C3.3: the real ones are their own scenes in
## scenes/enemies/minibosses/ with health_factor 1): a bigger, red-tinted elite. While it fights it
## shows the boss bar (its name and health). The first kill sets `flag_id` and gives
## the room's rewards (keys / story / skill flags with toasts, items dropped). From the next day it
## is back with 70 % of that health and only drops Ember Coal (MINE_LEVEL_DESIGN.md §1.4).

signal defeated(first_time: bool)

const EMBER_COAL: ItemData = preload("res://data/items/ember_coal.tres")
const REMATCH_HEALTH: float = 0.7
## A guest at the door can still strike into the room.
const DOORSTEP: float = 48.0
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
## D2 (ECONOMY_V2): what the first win is worth, so that gold also comes from fighting well.
@export var first_gold: int = 60

var enemy: Enemy = null
var _first: bool = true
var _engaged: bool = false


func _ready() -> void:
	_first = not GameState.world.has(flag_id)
	call_deferred(&"_spawn")


func _spawn() -> void:
	if enemy_scene == null:
		push_error("MiniBossSpawn %s has no enemy scene." % name)
		return
	enemy = enemy_scene.instantiate() as Enemy
	enemy.scale = Vector2.ONE * size_factor
	_apply_tint()
	EventBus.art_style_changed.connect(_apply_tint.unbind(1))
	enemy.set_meta(&"mini_boss", true)
	var level: Level = SceneRouter.get_current_level()
	if level != null and level.is_ancestor_of(self):
		level.add_enemy(enemy, global_position)
		# Not typed as FixedDungeon: that closes a load cycle (level, floor data, room scene, this).
		if level.get(&"room_lock") != null:
			enemy.court = level.call(&"get_room_rect_global", level.call(&"room_index_at", global_position))
	else:
		get_parent().add_child(enemy)
		enemy.global_position = global_position
	var health: HealthComponent = enemy.get_health()
	var full: int = maxi(roundi(enemy.data.max_health * health_factor * (1.0 if _first else REMATCH_HEALTH)), 1)
	health.reset(full)
	health.died.connect(_on_died, CONNECT_ONE_SHOT)
	health.health_changed.connect(_on_health_changed)


## The red elite tint marks a mini-boss drawn with a normal enemy's look. A mini-boss with its own
## Phong cách v2 art (64 px, cold Hollow colours) stays untinted: red would undo "cold Hollow".
func _apply_tint() -> void:
	if enemy == null or not is_instance_valid(enemy):
		return
	var own_art: bool = ArtStyle.use_new and ArtStyle.version >= 2 and (ArtStyle.SCENE_FRAMES_V2.has(enemy.scene_file_path) or enemy is RuinsMiniBoss)
	enemy.modulate = Color.WHITE if own_art else ELITE_TINT


## C3.3: the boss bar shows while the mini-boss fights Maren (out of IDLE / SEARCH / RETURN).
func _physics_process(_delta: float) -> void:
	if enemy == null or not is_instance_valid(enemy) or enemy.is_dead():
		return
	var fighting: bool = enemy.state not in [Enemy.State.IDLE, Enemy.State.SEARCH, Enemy.State.RETURN]
	if fighting:
		_send_guests_home()
	if fighting == _engaged:
		return
	_engaged = fighting
	if fighting:
		enemy.add_to_group(FightCamera.BOSS_GROUP)
		var health: HealthComponent = enemy.get_health()
		EventBus.boss_fight_started.emit(name_key if name_key != &"" else enemy.data.name_key, health.current_health, health.max_health)
		var md: MiniBossData = enemy.data as MiniBossData
		var marks: PackedFloat32Array = PackedFloat32Array()
		if md != null:
			for share: float in [md.phase2_ratio, md.phase3_ratio]:
				if share > 0.0:
					marks.append(share)
		EventBus.boss_phases_set.emit(marks)
	else:
		enemy.remove_from_group(FightCamera.BOSS_GROUP)
		EventBus.boss_fight_ended.emit(false)


## D3: whoever followed Maren here from another room wants no part of this one: back to its place in a
## puff of ash. Her fight is with the one who lives here and what it calls.
func _send_guests_home() -> void:
	if not enemy.court.has_area():
		return
	var around: Rect2 = enemy.court.grow(DOORSTEP)
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var guest: Enemy = node as Enemy
		if guest != null and guest != enemy and not guest.hunts and not enemy.court.has_point(guest.home_position) and around.has_point(guest.global_position) \
				and not around.has_point(guest.home_position):
			guest.slip_home()


func is_engaged() -> bool:
	return _engaged


func _on_health_changed(current: int, maximum: int) -> void:
	if _engaged:
		EventBus.boss_health_changed.emit(0 if enemy.kneeling else current, maximum)


func is_first_fight() -> bool:
	return _first


func _on_died() -> void:
	if _engaged:
		_engaged = false
		if is_instance_valid(enemy) and enemy.is_in_group(FightCamera.BOSS_GROUP):
			enemy.remove_from_group(FightCamera.BOSS_GROUP)
		EventBus.boss_fight_ended.emit(true)
	var at: Vector2 = enemy.global_position if is_instance_valid(enemy) else global_position
	var level: Level = SceneRouter.get_current_level()
	if _first:
		GameState.world.set_flag(flag_id)
		WorldProp.give_grants(grants)
		if first_gold > 0:
			GameState.add_gold(first_gold)
			EventBus.sfx_requested.emit(&"coin")
			EventBus.toast_requested.emit(tr(&"TOAST_FIRST_WIN_GOLD") % first_gold)
		for note: String in notes:
			EventBus.toast_requested.emit(tr(&"TOAST_CHEST_FOUND") % tr(StringName(note)))
		for i: int in items.size():
			if level != null:
				level.spawn_pickup(items[i], counts[i] if i < counts.size() else 1, level.get_node("%Entities").to_local(at + Vector2(10 * i - 10, 14)))
	elif rematch_coal > 0 and level != null:
		level.spawn_pickup(EMBER_COAL, rematch_coal, level.get_node("%Entities").to_local(at + Vector2(0, 14)))
	defeated.emit(_first)
	_first = false
