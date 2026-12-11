class_name InnBook
extends RefCounted
## Guest rooms of the inn (R5, Hearth level 6+). Pure logic, no nodes: GameState owns one, saves it
## and pays the rent. A room is EMPTY, BOOKED (a served customer stays the night) or BREAKFAST (the
## lodger paid this morning and waits for their breakfast dish). Each new day: BOOKED rooms pay and
## wait for breakfast; rooms still waiting from the day before are left without it (EMPTY).

signal changed

enum RoomState { EMPTY, BOOKED, BREAKFAST }

## One entry per room: {"guest": StringName (customer id), "state": RoomState}.
var rooms: Array[Dictionary] = []


func room_count() -> int:
	return rooms.size()


## Grows (or shrinks, dropping the last rooms) to `count` rooms.
func set_room_count(count: int) -> void:
	if count == rooms.size():
		return
	while rooms.size() < count:
		rooms.append({"guest": &"", "state": RoomState.EMPTY})
	rooms.resize(maxi(count, 0))
	changed.emit()


func get_state(index: int) -> RoomState:
	return rooms[index]["state"] as RoomState


func get_guest(index: int) -> StringName:
	return rooms[index]["guest"]


func has_guest(guest: StringName) -> bool:
	for room: Dictionary in rooms:
		if room["guest"] == guest and room["state"] != RoomState.EMPTY:
			return true
	return false


## Books the first empty room for `guest`. Returns the room index, or -1 (full or already staying).
func check_in(guest: StringName) -> int:
	if guest == &"" or has_guest(guest):
		return -1
	for i: int in rooms.size():
		if get_state(i) == RoomState.EMPTY:
			rooms[i] = {"guest": guest, "state": RoomState.BOOKED}
			changed.emit()
			return i
	return -1


## Morning: BOOKED → BREAKFAST (returned: the guests who pay rent now); BREAKFAST → EMPTY.
func start_new_day() -> Array[StringName]:
	var paying: Array[StringName] = []
	for i: int in rooms.size():
		match get_state(i):
			RoomState.BOOKED:
				rooms[i]["state"] = RoomState.BREAKFAST
				paying.append(get_guest(i))
			RoomState.BREAKFAST:
				rooms[i] = {"guest": &"", "state": RoomState.EMPTY}
	changed.emit()
	return paying


## Breakfast served in room `index`: the lodger leaves. Returns the guest id, or &"" when the room
## was not waiting for breakfast.
func finish_breakfast(index: int) -> StringName:
	if index < 0 or index >= rooms.size() or get_state(index) != RoomState.BREAKFAST:
		return &""
	var guest: StringName = get_guest(index)
	rooms[index] = {"guest": &"", "state": RoomState.EMPTY}
	changed.emit()
	return guest


func clear() -> void:
	rooms.clear()
	changed.emit()


func to_save() -> Array:
	var data: Array = []
	for room: Dictionary in rooms:
		data.append({"guest": String(room["guest"]), "state": int(room["state"])})
	return data


## Restores from to_save() data. Returns false (and keeps nothing) when the data is malformed.
func from_save(data: Variant) -> bool:
	rooms.clear()
	if not data is Array:
		changed.emit()
		return data == null
	for entry: Variant in data:
		if not entry is Dictionary or not (entry as Dictionary).get("guest") is String:
			rooms.clear()
			changed.emit()
			return false
		var state: int = int((entry as Dictionary).get("state", 0))
		if state < RoomState.EMPTY or state > RoomState.BREAKFAST:
			state = RoomState.EMPTY
		rooms.append({"guest": StringName((entry as Dictionary)["guest"]), "state": state})
	changed.emit()
	return true
