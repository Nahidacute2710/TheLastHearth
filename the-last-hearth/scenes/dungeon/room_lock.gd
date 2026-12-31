class_name RoomLock
extends Node2D
## D1: going into a room where somebody still stands shuts its doors until the fight is over. What
## was killed today stays gone (FixedDungeon run memory), so a cleared room is walked through freely.

signal shut(index: int)
signal cleared(index: int)

## Doors shut once Maren is this far from every one of them (never on top of her).
const INSIDE: float = 58.0
const CALM_TIME: float = 0.35
## Nobody hurt anybody for this long: the doors give way (an enemy stuck somewhere must not trap her) 🧪.
const GIVE_UP_TIME: float = 40.0

## Room whose doors are shut, -1 = none.
var locked_room: int = -1
var doors: Array[DoorShutter] = []

var _level: FixedDungeon = null
var _calm: float = 0.0
var _quiet: float = 0.0
var _score: int = 0
## Room whose doors gave way with somebody still in it: not shut again until she has left it.
var _let_go: int = -1


func setup(level: FixedDungeon) -> void:
	name = "RoomLock"
	_level = level


func is_locked() -> bool:
	return locked_room >= 0


func _physics_process(delta: float) -> void:
	var player: Player = _level.get_player() as Player
	if player == null or player.is_dead():
		return
	if locked_room >= 0:
		_watch(player, delta)
		return
	var index: int = _level.room_index_at(player.global_position)
	if index != _let_go:
		_let_go = -1
	if index < 0 or index == _let_go or foes_in(index).is_empty():
		return
	for spot: Array in _level.open_doorways(index):
		if (spot[0] as Vector2).distance_to(_level.to_local(player.global_position)) < INSIDE:
			return
	_shut(index, player)


## True for a place inside the room that is shut now.
func holds(at: Vector2) -> bool:
	return locked_room >= 0 and _level.get_room_rect_global(locked_room).has_point(at)


## Everyone still standing in room `index`.
func foes_in(index: int) -> Array[Enemy]:
	var found: Array[Enemy] = []
	var rect: Rect2 = _level.get_room_rect_global(index)
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy != null and not enemy.is_dead() and not enemy.is_queued_for_deletion() and rect.has_point(enemy.global_position):
			found.append(enemy)
	return found


func _shut(index: int, player: Player) -> void:
	locked_room = index
	_calm = 0.0
	_quiet = 0.0
	_score = -1
	for spot: Array in _level.open_doorways(index):
		var door: DoorShutter = DoorShutter.new()
		door.along = spot[1]
		door.roots = _level.has_method(&"get_fog")
		var art: PackedStringArray = _level.shutter_art()
		if art.size() == 2:
			door.own_art = art[0]
			door.own_art_side = art[1]
		# On this side of the border line, so the whole grate is on the screen.
		door.position = (spot[0] as Vector2) - Vector2(door.along) * (26.0 if door.along.y < 0 else 10.0)
		_level.get_node("%Entities").add_child(door)
		doors.append(door)
	if not doors.is_empty():
		EventBus.sfx_requested.emit(&"gate_open")
	var foes: Array[Enemy] = foes_in(index)
	for enemy: Enemy in foes:
		enemy.wake(player)
	_let_in(foes)
	shut.emit(index)


## D7 (BUG-037): whoever is caught under a grate or behind it joins the fight inside.
func _let_in(foes: Array[Enemy]) -> void:
	for enemy: Enemy in foes:
		for door: DoorShutter in doors:
			if is_instance_valid(door) and door.shuts_out(enemy):
				door.let_in(enemy)


func _watch(player: Player, delta: float) -> void:
	var foes: Array[Enemy] = foes_in(locked_room)
	_calm = _calm + delta if foes.is_empty() else 0.0
	_let_in(foes)
	var score: int = player.get_health().current_health
	for enemy: Enemy in foes:
		score += enemy.get_health().current_health * 7 + int(enemy.crack.value if enemy.crack != null else 0.0)
	_quiet = _quiet + delta if score == _score else 0.0
	_score = score
	var out: bool = _level.room_index_at(player.global_position) != locked_room
	if _calm >= CALM_TIME or _quiet >= GIVE_UP_TIME or out:
		_open(foes.is_empty())


func _open(won: bool) -> void:
	var index: int = locked_room
	locked_room = -1
	_let_go = -1 if won else index
	for door: DoorShutter in doors:
		if is_instance_valid(door):
			door.open()
	if won and not doors.is_empty():
		EventBus.sfx_requested.emit(&"puzzle_solved")
	doors.clear()
	if won:
		cleared.emit(index)
