class_name TestRoom
extends Level
## Debug test room (C1.6, debug builds only, ` backtick): an open arena to try every weapon, special and
## skill. Six alcoves along the top wall are each closed by one skill obstacle; an armoured
## training dummy and a lantern stand in the arena; a Fire Altar picks the skills. Hits show
## floating damage numbers (only here). Keys (shown on screen):
## 2–9 spawn from the shown page (X turns it: enemies / Mine bosses and named workers / traps /
## forest mini-bosses / the Cellar / music and sounds)
## - new training dummy · 0 clear · G next weapon (all owned) · L fill the lunch box
## T unlock every skill, Warmth 100, cooldowns reset · ` reset the room
## D1 moved the keys: 1 eats lunch and R is the third skill slot in the game itself.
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
	"res://scenes/enemies/hollow_burner.tscn",
]
## Page 4 (D2).
const FOREST_BOSSES: Array[String] = ["ash_alpha", "lamp_snuffer", "elder_root", "mother_wisp"]
const MINI_DIR: String = "res://scenes/enemies/minibosses/"
const FOREMAN_SCENE: String = "res://scenes/enemies/hollow_foreman.tscn"
const TRAP_DIR: String = "res://scenes/dungeon/traps/"
## Pages of the number keys: 2 is the first entry. Names are translation keys for the help text.
const PAGES: Array[Array] = [
	[&"ENEMY_HOLLOW_MINER_NAME", &"ENEMY_ASH_BAT_NAME", &"ENEMY_HOLLOW_THROWER_NAME", &"ENEMY_COAL_BEETLE_NAME", &"ENEMY_ASH_WOLF_NAME", &"ENEMY_HOLLOW_ROOT_NAME", &"ENEMY_ASH_WISP_NAME", &"ENEMY_HOLLOW_BURNER_NAME"],
	[&"MINIBOSS_CHAIN_OVERSEER", &"MINIBOSS_DEMOLITION", &"MINIBOSS_BROOD_MOTHER", &"ENEMY_HOLLOW_FOREMAN_NAME", &"TESTROOM_WORKER"],
	[&"TESTROOM_PROP", &"TESTROOM_CART", &"TESTROOM_GAS", &"TESTROOM_STEAM", &"TESTROOM_POOL", &"TESTROOM_KEG", &"TESTROOM_PIT"],
	[&"MINIBOSS_ASH_ALPHA", &"MINIBOSS_LAMP_SNUFFER", &"MINIBOSS_ELDER_ROOT", &"MINIBOSS_MOTHER_WISP"],
	[&"ENEMY_GREY_EMBER_NAME", &"TESTROOM_GUEST_TRAVELER", &"TESTROOM_GUEST_MINER", &"TESTROOM_GUEST_COURIER", &"TESTROOM_GUEST_HUNTER", &"ENEMY_THE_BREATH_NAME"],
	SoundPage.KEYS,
]
## Page 5 (D5), scenes/enemies/cellar/.
const CELLAR_DIR: String = "res://scenes/enemies/cellar/"
const CELLAR_SCENES: Array[String] = ["grey_ember", "ash_guest_traveler", "ash_guest_miner", "ash_guest_courier", "ash_guest_hunter", "the_breath"]
const SOUND_PAGE: int = 5
const TRAP_SCRIPTS: Array[String] = ["roof_prop.gd", "push_cart.gd", "gas_vein.gd", "steam_pipe.gd", "shallow_pool.gd", "", "pit.gd"]
const LUNCH: Array[StringName] = [&"mushroom_stew", &"bat_wing_skewer"]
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
var page: int = 0
var sounds: SoundPage = null

var _next_worker: int = 0

@onready var _walls: TileMapLayer = %Walls
@onready var _help: Label = %Help


func _ready() -> void:
	_build_tiles()
	_entities.child_entered_tree.connect(_on_entity_added)
	super._ready()
	_build_props()
	spawn_dummy()
	sounds = SoundPage.new()
	add_child(sounds)
	_show_help()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_show_help()


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or key.ctrl_pressed or key.alt_pressed or key.shift_pressed:
		return
	if handle_key(key.physical_keycode):
		get_viewport().set_input_as_handled()


## One test-room key. Returns true when it did something.
func handle_key(keycode: Key) -> bool:
	if page == SOUND_PAGE and keycode >= KEY_2 and keycode <= KEY_9:
		var heard: bool = sounds.press(keycode - KEY_2)
		_show_help()
		return heard
	if page == SOUND_PAGE and keycode == KEY_B:
		var changed: bool = sounds.change_version()
		_show_help()
		return changed
	if keycode >= KEY_2 and keycode <= KEY_9:
		return spawn_from_page(page, keycode - KEY_2) != null
	match keycode:
		KEY_X:
			page = (page + 1) % PAGES.size()
			_show_help()
		KEY_L:
			fill_lunch_box()
		KEY_MINUS:
			spawn_dummy()
		KEY_0:
			clear_enemies()
		KEY_G:
			next_weapon()
		KEY_T:
			unlock_everything()
		_:
			return false
	return true


func spawn_from_page(which: int, index: int) -> Node2D:
	if index < 0 or index >= PAGES[which].size():
		return null
	match which:
		0:
			return spawn_enemy(index)
		1:
			return spawn_mine_boss(index)
		3:
			var boss: Enemy = (load(MINI_DIR + FOREST_BOSSES[index] + ".tscn") as PackedScene).instantiate() as Enemy
			add_enemy(boss, _beside_player(SPAWN_DISTANCE * 1.4))
			return boss
		4:
			return spawn_from_cellar(index)
	return spawn_trap(index)


## Page 5: who walks in the Cellar, and the Breath with the whole arena to itself.
func spawn_from_cellar(index: int) -> Enemy:
	var enemy: Enemy = (load(CELLAR_DIR + CELLAR_SCENES[index] + ".tscn") as PackedScene).instantiate() as Enemy
	if enemy is BossEnemy:
		(enemy as BossEnemy).arena = Rect2(Vector2(TILE, 7 * TILE), Vector2((SIZE.x - 2) * TILE, (SIZE.y - 8) * TILE))
	add_enemy(enemy, _beside_player(SPAWN_DISTANCE * (1.4 if enemy is BossEnemy else 1.0)))
	return enemy


## Page 2: the three mini-bosses and the Foreman of the Mine, then the named workers in turn.
func spawn_mine_boss(index: int) -> Enemy:
	var enemy: Enemy = null
	match index:
		0, 1, 2:
			enemy = (load(MINI_DIR + ["chain_overseer", "hollow_demolisher", "brood_mother"][index] + ".tscn") as PackedScene).instantiate() as Enemy
		3:
			var foreman: HollowForeman = (load(FOREMAN_SCENE) as PackedScene).instantiate() as HollowForeman
			foreman.arena = Rect2(Vector2(TILE, 7 * TILE), Vector2((SIZE.x - 2) * TILE, (SIZE.y - 8) * TILE))
			enemy = foreman
		_:
			var workers: Array[WorkerData] = WorkerDb.all()
			enemy = NamedWorker.make(workers[_next_worker % workers.size()])
			_next_worker += 1
	add_enemy(enemy, _beside_player(SPAWN_DISTANCE * 1.4))
	return enemy


## Page 3: the usable traps of the Mine rooms, a little ahead of her.
func spawn_trap(index: int) -> Node2D:
	var trap: Node2D = PowderKeg.new() if TRAP_SCRIPTS[index] == "" else (load(TRAP_DIR + TRAP_SCRIPTS[index]) as GDScript).new() as Node2D
	trap.add_to_group(&"test_traps")
	trap.position = _entities.to_local(_beside_player(SPAWN_DISTANCE * 0.7))
	_entities.add_child(trap)
	trap.reset_physics_interpolation()
	return trap


func fill_lunch_box() -> void:
	GameState.lunchbox.clear()
	for id: StringName in LUNCH:
		GameState.lunchbox.append(ItemDB.get_item(id))
	EventBus.lunchbox_changed.emit()


## Spawns enemy kind `index` (0–7) beside Maren, on the arena side.
func spawn_enemy(index: int) -> Node2D:
	if index < 0 or index >= ENEMY_SCENES.size():
		return null
	var enemy: Node2D = (load(ENEMY_SCENES[index]) as PackedScene).instantiate() as Node2D
	add_enemy(enemy, _beside_player(SPAWN_DISTANCE))
	return enemy


func _beside_player(distance: float) -> Vector2:
	var side: float = 1.0 if _player.global_position.x < SIZE.x * TILE * 0.5 else -1.0
	return _player.global_position + Vector2(distance * side, 0.0)


func _show_help() -> void:
	var names: PackedStringArray = []
	for i: int in PAGES[page].size():
		names.append("%d %s" % [i + 2, tr(PAGES[page][i] as StringName)])
	_help.text = "%s\n%s" % [tr(&"TESTROOM_HELP"), " · ".join(names)]
	if page == SOUND_PAGE and sounds != null:
		_help.text += "\n" + sounds.describe()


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
	for trap: Node in get_tree().get_nodes_in_group(&"test_traps"):
		trap.queue_free()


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
