class_name Level
extends Node2D
## Base script for a playable room scene. Expected children (unique names):
## %Floor (TileMapLayer), %Player (Player), %Entities (y-sorted Node2D), %Spawns (Node2D with Marker2D children).
## The level owns its player instance and passes the room bounds down to the player camera.

const DEFAULT_SPAWN: StringName = &"default"
const PICKUP_SCENE: PackedScene = preload("res://scenes/items/pickup.tscn")
## Random offset of dropped loot around the enemy (px).
const LOOT_SCATTER: float = 6.0
## D2.1: how far from where a boss ended his things lie (px, added to his own radius), and how many
## fit side by side in the arc below that place.
const ENDING_CLEAR: float = 20.0
const ENDING_ARC: int = 7
## D1: floor, walls and what lies on them, under every mark on the ground (Vfx.Z_GROUND = -1).
const Z_FLOOR: int = -10

@onready var _floor: TileMapLayer = %Floor
@onready var _player: Player = %Player
@onready var _spawns: Node2D = %Spawns
@onready var _entities: Node2D = %Entities

var _hit_stop_active: bool = false
## D2.1: a boss's last scene is playing. What he leaves, and the words about it, wait for its end.
var _ending: bool = false
var _ending_at: Vector2 = Vector2.ZERO
var _ending_clear: float = 0.0
var _held: Array[Pickup] = []
var _after_ending: Array[Callable] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_sink_floor.call_deferred()
	# Phong cách v2: the level's ambient light (dark cold dungeons, warm tavern); off in v1 / Tạm.
	var light: SceneLight = SceneLight.new()
	light.place = SceneLight.place_of(self)
	add_child(light)
	# A10: Maren shows through whatever stands in front of her.
	var glow: PlayerGlow = PlayerGlow.new()
	add_child(glow)
	glow.setup(_player, _entities)
	_player.set_camera_limits(_get_room_rect_px())
	_player.attack_landed.connect(_on_player_attack_landed)
	_player.died.connect(_on_player_died)
	EventBus.enemy_died.connect(_on_enemy_died)
	for child: Node in _entities.get_children():
		if child.has_method(&"set_target"):
			child.call(&"set_target", _player)


## Burning ground, cracks and mines are drawn at Z_GROUND: with the tiles at 0 they were under the
## floor and nobody ever saw them (BUG-018). Everything placed before the entities goes down.
func _sink_floor() -> void:
	for i: int in _entities.get_index():
		var item: CanvasItem = get_child(i) as CanvasItem
		if item != null and item.z_index == 0:
			item.z_index = Z_FLOOR


## Called by SceneRouter right after the level enters the tree.
func place_player(spawn_id: StringName) -> void:
	var id: StringName = spawn_id if spawn_id != &"" else DEFAULT_SPAWN
	var marker: Marker2D = _spawns.get_node_or_null(NodePath(id)) as Marker2D
	if marker == null:
		push_warning("Level %s has no spawn '%s', using '%s'." % [name, id, DEFAULT_SPAWN])
		marker = _spawns.get_node_or_null(NodePath(DEFAULT_SPAWN)) as Marker2D
	if marker == null:
		push_error("Level %s has no default spawn." % name)
		return
	_player.global_position = marker.global_position
	_player.velocity = Vector2.ZERO
	# Physics interpolation (TECH-008): a teleport must not be drawn as a slide from the old position.
	_player.reset_physics_interpolation()


## get_used_rect() is in tile coordinates; convert to pixels before using it for the camera.
func _get_room_rect_px() -> Rect2i:
	var used_tiles: Rect2i = _floor.get_used_rect()
	var tile_size: Vector2i = _floor.tile_set.tile_size
	var layer_origin: Vector2i = Vector2i(_floor.position)
	return Rect2i(layer_origin + used_tiles.position * tile_size, used_tiles.size * tile_size)


## Freezes every entity (player and enemies) for a short time. UI and fade keep running.
func hit_stop(duration: float) -> void:
	if duration <= 0.0 or _hit_stop_active:
		return
	_hit_stop_active = true
	_entities.set_deferred(&"process_mode", Node.PROCESS_MODE_DISABLED)
	await get_tree().create_timer(duration, true, false, true).timeout
	_entities.process_mode = Node.PROCESS_MODE_INHERIT
	_hit_stop_active = false


func is_hit_stop_active() -> bool:
	return _hit_stop_active


func get_player() -> Player:
	return _player


## Adds an enemy (or any entity with set_target) to the room, targeting the player.
func add_enemy(enemy: Node2D, at: Vector2) -> void:
	_entities.add_child(enemy)
	enemy.global_position = at
	enemy.reset_physics_interpolation()
	if enemy.has_method(&"set_target"):
		enemy.call(&"set_target", _player)


func _on_player_attack_landed(_hurtbox: HurtboxComponent) -> void:
	if GameState.equipped_weapon != null:
		hit_stop(_player.get_attack().get_hit_stop_time())


## Death: short pause, then wake up in the tavern with full health (new player instance).
func _on_player_died() -> void:
	await get_tree().create_timer(_player.data.death_delay, false).timeout
	SceneRouter.go_to(SceneRouter.TAVERN, DEFAULT_SPAWN)


## Drops one pickup on the floor (used for enemy loot).
func spawn_pickup(item: ItemData, count: int, at: Vector2) -> Pickup:
	var pickup: Pickup = PICKUP_SCENE.instantiate() as Pickup
	pickup.item = item
	pickup.count = count
	pickup.position = at
	if in_ending():
		_held.append(pickup)
	else:
		_entities.add_child.call_deferred(pickup)
	return pickup


## `boss` begins his last scene: until he is gone from the room nothing falls and nothing is said.
func begin_ending(boss: Enemy) -> void:
	if in_ending():
		_end_ending()
	_ending = true
	_ending_at = boss.global_position
	_ending_clear = boss.get_body_radius() + ENDING_CLEAR
	boss.tree_exited.connect(func() -> void: _end_ending.call_deferred(), CONNECT_ONE_SHOT)


func in_ending() -> bool:
	return _ending


## Runs `then` when the scene is over (now, when none is playing).
func after_ending(then: Callable) -> void:
	if in_ending():
		_after_ending.append(then)
	else:
		then.call()


## Maren leaves before the end of the scene: what was hers is in her bag, not lost.
func collect_held() -> void:
	for pickup: Pickup in _held:
		# Dying during the ending costs it like the rest of the bag.
		if _player == null or not _player.get_health().is_dead() or pickup.item.is_quest_item:
			GameState.bag.add(pickup.item, pickup.count)
		pickup.free()
	_held.clear()
	_say_waiting()


func _end_ending() -> void:
	if not is_inside_tree() or not _ending:
		return
	_ending = false
	for i: int in _held.size():
		_held[i].position = _entities.to_local(_beside_ending(i))
		_entities.add_child(_held[i])
		_held[i].reset_physics_interpolation()
	_held.clear()
	_say_waiting()


func _say_waiting() -> void:
	_ending = false
	var waiting: Array[Callable] = _after_ending.duplicate()
	_after_ending.clear()
	for then: Callable in waiting:
		then.call()


## Rows of an arc in front of the place, clear of walls.
func _beside_ending(i: int) -> Vector2:
	var row: int = i / ENDING_ARC
	var column: int = i % ENDING_ARC
	var angle: float = PI * 0.5 + ceilf(column * 0.5) * (1.0 if column % 2 == 0 else -1.0) * (PI / ENDING_ARC)
	var way: Vector2 = Vector2.from_angle(angle)
	var spot: Vector2 = _ending_at + way * (_ending_clear + row * 12.0 + _rng.randf_range(-2.0, 5.0))
	return Pickup.clear_spot(get_world_2d().direct_space_state, _ending_at, spot)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for pickup: Pickup in _held:
			if is_instance_valid(pickup):
				pickup.free()


func _on_enemy_died(enemy_data: EnemyData, at: Vector2) -> void:
	var from: Vector2 = Pickup.ashore(get_world_2d().direct_space_state, at, _player.global_position) if _player != null else at
	for entry: LootEntry in enemy_data.loot:
		var amount: int = entry.roll(_rng)
		if amount > 0:
			var offset: Vector2 = Vector2(_rng.randf_range(-LOOT_SCATTER, LOOT_SCATTER), _rng.randf_range(-LOOT_SCATTER, LOOT_SCATTER))
			var spot: Vector2 = Pickup.clear_spot(get_world_2d().direct_space_state, from, from + offset)
			spawn_pickup(entry.item, amount, _entities.to_local(spot))
