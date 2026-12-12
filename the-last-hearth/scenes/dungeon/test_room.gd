class_name TestRoom
extends Level
## Debug test room (C1.6, debug builds only, ` backtick): an open arena to try every weapon, special and
## skill. Six alcoves along the top wall are each closed by one skill obstacle; an armoured
## training dummy and a lantern stand in the arena; a Fire Altar picks the skills. Hits show
## floating damage numbers (only here). Keys (shown on screen):
## 1–7 spawn one enemy of each kind · 8 new training dummy · 0 clear enemies
## R next weapon (all owned) · T unlock every skill, Warmth 100, cooldowns reset · ` reset the room
## Dying here just refills health.

const SIZE: Vector2i = Vector2i(40, 22)
const FLOOR_ATLAS: Vector2i = Vector2i(0, 0)
const WALL_ATLAS: Vector2i = Vector2i(1, 0)
const TILE: int = 16
## Alcoves: first column, width (tiles), depth (tiles), gap between alcoves.
const ALCOVE_X: int = 13
const ALCOVE_W: int = 3
const ALCOVE_DEPTH: int = 4
const ALCOVE_GAP: int = 1
const OBSTACLE_DIR: String = "res://scenes/dungeon/obstacles/"
## Obstacle per alcove, left to right.
const ALCOVES: Array[String] = ["ash_veil", "cracked_wall", "illusory_wall", "hook_chasm", "ash_pit", "dry_roots"]
const ENEMY_SCENES: Array[String] = [
	"res://scenes/enemies/hollow_miner.tscn",
	"res://scenes/enemies/ash_bat_flock.tscn",
	"res://scenes/enemies/hollow_thrower.tscn",
	"res://scenes/enemies/coal_beetle.tscn",
	"res://scenes/enemies/ash_wolf_pack.tscn",
	"res://scenes/enemies/hollow_root.tscn",
	"res://scenes/enemies/ash_wisp.tscn",
]
const DUMMY_SCENE: PackedScene = preload("res://scenes/enemies/training_dummy.tscn")
const LANTERN_SCENE: PackedScene = preload("res://scenes/dungeon/lantern.tscn")
const ALTAR_SCENE: PackedScene = preload("res://scenes/interactions/fire_altar.tscn")
const RING_SCENE: PackedScene = preload("res://scenes/dungeon/obstacles/hook_ring.tscn")
const WEAPON_PATHS: Array[String] = [
	"res://data/items/rusty_pickaxe.tres",
	"res://data/items/kitchen_cleaver.tres",
	"res://data/items/smith_hammer.tres",
	"res://data/items/woodcutter_axe.tres",
]
const SPAWN_DISTANCE: float = 72.0
const DUMMY_SPOT: Vector2 = Vector2(5.5 * TILE, 15 * TILE)
const LANTERN_SPOT: Vector2 = Vector2(5.5 * TILE, 19 * TILE)
const ALTAR_SPOT: Vector2 = Vector2(9.5 * TILE, 19 * TILE)

var dummy: TrainingDummy = null
var obstacles: Array[Node2D] = []
var damage_numbers_shown: int = 0

@onready var _walls: TileMapLayer = %Walls
@onready var _help: Label = %Help


func _ready() -> void:
	_build_tiles()
	_entities.child_entered_tree.connect(_on_entity_added)
	super._ready()
	_build_props()
	spawn_dummy()
	_help.text = tr(&"TESTROOM_HELP")


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_help.text = tr(&"TESTROOM_HELP")


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or key.ctrl_pressed or key.alt_pressed or key.shift_pressed:
		return
	if handle_key(key.physical_keycode):
		get_viewport().set_input_as_handled()


## One test-room key. Returns true when it did something.
func handle_key(keycode: Key) -> bool:
	if keycode >= KEY_1 and keycode <= KEY_7:
		spawn_enemy(keycode - KEY_1)
		return true
	match keycode:
		KEY_8:
			spawn_dummy()
		KEY_0:
			clear_enemies()
		KEY_R:
			next_weapon()
		KEY_T:
			unlock_everything()
		_:
			return false
	return true


## Spawns enemy kind `index` (0–6) beside Maren, on the arena side.
func spawn_enemy(index: int) -> Node2D:
	if index < 0 or index >= ENEMY_SCENES.size():
		return null
	var enemy: Node2D = (load(ENEMY_SCENES[index]) as PackedScene).instantiate() as Node2D
	var side: float = 1.0 if _player.global_position.x < SIZE.x * TILE * 0.5 else -1.0
	add_enemy(enemy, _player.global_position + Vector2(SPAWN_DISTANCE * side, 0.0))
	return enemy


func spawn_dummy() -> TrainingDummy:
	if dummy != null and is_instance_valid(dummy):
		dummy.queue_free()
	dummy = DUMMY_SCENE.instantiate() as TrainingDummy
	add_enemy(dummy, DUMMY_SPOT)
	dummy.set_target(null)
	return dummy


func clear_enemies() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		if is_ancestor_of(node) and node != dummy:
			node.queue_free()
	for child: Node in _entities.get_children():
		if child.name.begins_with("AshBatFlock") or child.name.begins_with("AshWolfPack"):
			child.queue_free()


func next_weapon() -> WeaponData:
	var current: int = -1
	for i: int in WEAPON_PATHS.size():
		if GameState.equipped_weapon != null and GameState.equipped_weapon.resource_path == WEAPON_PATHS[i]:
			current = i
	var weapon: WeaponData = load(WEAPON_PATHS[(current + 1) % WEAPON_PATHS.size()]) as WeaponData
	GameState.equip_weapon(weapon)
	EventBus.toast_requested.emit(tr(weapon.name_key))
	return weapon


func unlock_everything() -> void:
	for skill: SkillData in SkillDB.all():
		GameState.unlock_skill(skill.id)
	GameState.set_warmth(SkillLoadout.WARMTH_MAX)
	_player.get_skills().reset_cooldowns()
	EventBus.toast_requested.emit(tr(&"TESTROOM_UNLOCKED"))


## Every enemy that enters the room (also pack members) shows floating damage numbers.
func _on_entity_added(node: Node) -> void:
	if node is Enemy:
		_watch.call_deferred(node)


func _watch(node: Node) -> void:
	var enemy: Enemy = node as Enemy
	if enemy != null and is_instance_valid(enemy) and enemy.get_hurtbox() != null and not enemy.get_hurtbox().hurt.is_connected(_on_enemy_hurt):
		enemy.get_hurtbox().hurt.connect(_on_enemy_hurt.bind(enemy))


func _on_enemy_hurt(damage: int, _knockback: Vector2, _source: Node2D, enemy: Enemy) -> void:
	if not is_instance_valid(enemy):
		return
	var number: DamageNumber = DamageNumber.new()
	number.amount = damage
	_entities.add_child(number)
	number.global_position = enemy.global_position + Vector2(randf_range(-4.0, 4.0), -26.0)
	damage_numbers_shown += 1


## Dying in the test room refills health instead of going home.
func _on_player_died() -> void:
	await get_tree().create_timer(0.6, false).timeout
	if is_instance_valid(_player):
		_player.call(&"revive_for_debug")


func _build_tiles() -> void:
	for x: int in SIZE.x:
		for y: int in SIZE.y:
			_floor.set_cell(Vector2i(x, y), 0, FLOOR_ATLAS)
			if x == 0 or y == 0 or x == SIZE.x - 1 or y == SIZE.y - 1:
				_walls.set_cell(Vector2i(x, y), 0, WALL_ATLAS)
	# Alcoves along the top wall: walls between them reach down to the obstacle row.
	var bottom: int = ALCOVE_DEPTH + 2
	for i: int in ALCOVES.size() + 1:
		var x: int = ALCOVE_X - 1 + i * (ALCOVE_W + ALCOVE_GAP)
		for y: int in range(1, bottom + 1):
			_walls.set_cell(Vector2i(x, y), 0, WALL_ATLAS)


func _build_props() -> void:
	for i: int in ALCOVES.size():
		var left: float = (ALCOVE_X + i * (ALCOVE_W + ALCOVE_GAP)) * TILE
		var kind: String = ALCOVES[i]
		var obstacle: Node2D = (load(OBSTACLE_DIR + kind + ".tscn") as PackedScene).instantiate() as Node2D
		var wide: float = ALCOVE_W * TILE
		var deep: bool = kind == "hook_chasm" or kind == "ash_pit"
		obstacle.set("size", Vector2(wide, TILE * (2.0 if deep else 1.0)))
		_entities.add_child(obstacle)
		obstacle.position = Vector2(left + wide * 0.5, (ALCOVE_DEPTH + (2.0 if deep else 1.5)) * TILE)
		obstacles.append(obstacle)
		if kind == "hook_chasm":
			# One ring inside the alcove, one outside to hook back out.
			for y: float in [1.5 * TILE + 4.0, (ALCOVE_DEPTH + 5.0) * TILE]:
				var ring: Node2D = RING_SCENE.instantiate() as Node2D
				_entities.add_child(ring)
				ring.position = Vector2(left + wide * 0.5, y)
	var lantern: Node2D = LANTERN_SCENE.instantiate() as Node2D
	_entities.add_child(lantern)
	lantern.position = LANTERN_SPOT
	var altar: Node2D = ALTAR_SCENE.instantiate() as Node2D
	_entities.add_child(altar)
	altar.position = ALTAR_SPOT
