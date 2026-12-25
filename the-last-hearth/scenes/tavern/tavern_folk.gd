class_name TavernFolk
extends Node2D
## D3: the people relit in the three areas live at the inn. Each evening they stand about in twos, near
## the fire and the tables, more of them the more Maren brings home; when she is within earshot a pair
## says a few lines to each other (`talks`). New conversations come first; a heard one may come back
## another day. Nobody here blocks the way or asks for anything.

const TALKS: TavernTalkTable = preload("res://data/story/tavern_talks.tres")
## Where two people stand together, best places first. Clear of every guest, station and door.
const PAIR_SPOTS: Array[Vector2] = [
	Vector2(310, 236), Vector2(460, 236), Vector2(628, 162), Vector2(248, 432), Vector2(112, 404), Vector2(98, 178),
]
## Where someone stands who has something to say to a guest at a table.
const GUEST_SPOTS: Dictionary[StringName, Vector2] = {&"maeve": Vector2(530, 274), &"dorrin": Vector2(618, 278), &"halden": Vector2(644, 292)}
## The customer each of them comes with.
const GUEST_IDS: Dictionary[StringName, StringName] = {&"maeve": &"maeve", &"dorrin": &"maeve", &"halden": &"halden"}
const PAIR_GAP: float = 30.0
const HEARING: float = 150.0
const FIRST_PAUSE: float = 2.5
const PAUSE: float = 12.0
const LINE_TIME: float = 1.5
const TIME_PER_LETTER: float = 0.045
const VOICES: Array[Color] = [Color(1.0, 0.9, 0.7), Color(0.78, 0.9, 1.0)]

## Conversations already told today.
var _told_today: Array[StringName] = []
var _pause: float = FIRST_PAUSE
var _talk: TavernTalk = null
var _line: int = 0
var _line_left: float = 0.0


func _ready() -> void:
	y_sort_enabled = true
	EventBus.day_changed.connect(_on_day_changed)
	EventBus.skills_changed.connect(arrange)  # also sent when a game is loaded or started
	arrange()


static func talk_flag(id: StringName) -> StringName:
	return StringName("talk_%s" % id)


## Who is about this evening: home, thanked Maren already, and not today's guest at the bar.
static func at_home() -> Array[WorkerData]:
	var guest: WorkerData = WorkerDb.guest_of(GameState.day)
	return WorkerDb.saved().filter(func(worker: WorkerData) -> bool:
		return worker != guest and GameState.world.has(worker.thanked_flag()))


## Puts everybody in place for today: pairs who still have something to say to each other first.
func arrange() -> void:
	_stop()
	_pause = FIRST_PAUSE
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	var people: Dictionary[StringName, WorkerData] = {}
	for worker: WorkerData in at_home():
		people[worker.id] = worker
	_visit_guests(people)
	var pairs: Array[Array] = []
	for fresh: bool in [true, false]:
		for i: int in TALKS.talks.size():
			var talk: TavernTalk = TALKS.talks[i if fresh else (i + GameState.day * 5) % TALKS.talks.size()]
			if GameState.world.has(talk_flag(talk.id)) != fresh and talk.is_ready() and people.has(talk.who[0]) and people.has(talk.who[1]):
				pairs.append([people[talk.who[0]], people[talk.who[1]]])
				people.erase(talk.who[0])
				people.erase(talk.who[1])
	var rest: Array[WorkerData] = people.values()
	while not rest.is_empty():
		pairs.append([rest.pop_front(), rest.pop_front()])
	for i: int in mini(pairs.size(), PAIR_SPOTS.size()):
		_stand(pairs[i][0], PAIR_SPOTS[i] - Vector2(PAIR_GAP * 0.5, 0), false)
		_stand(pairs[i][1], PAIR_SPOTS[i] + Vector2(PAIR_GAP * 0.5, 0), true)


## Whoever has a new conversation with a guest of today goes and stands by that table.
func _visit_guests(people: Dictionary[StringName, WorkerData]) -> void:
	var taken: Array[StringName] = []
	for talk: TavernTalk in TALKS.talks:
		if GameState.world.has(talk_flag(talk.id)) or not talk.is_ready():
			continue
		for i: int in 2:
			var guest: StringName = talk.who[i]
			var visitor: StringName = talk.who[1 - i]
			if GUEST_SPOTS.has(guest) and people.has(visitor) and not taken.has(guest) \
					and CustomerDB.comes_today(CustomerDB.get_customer(GUEST_IDS[guest])):
				taken.append(guest)
				_stand(people[visitor], GUEST_SPOTS[guest], guest == &"dorrin")
				people.erase(visitor)


func get_folk() -> Array[FolkFigure]:
	var out: Array[FolkFigure] = []
	for child: Node in get_children():
		if child is FolkFigure and not child.is_queued_for_deletion():
			out.append(child as FolkFigure)
	return out


## The conversation going on, or null.
func get_talk() -> TavernTalk:
	return _talk


func _stand(worker: WorkerData, at: Vector2, faces_left: bool) -> void:
	if worker != null:
		add_child(FolkFigure.make(worker.id, worker.name_key, worker.guest_frames, at, faces_left))


func _on_day_changed(_day: int) -> void:
	_told_today.clear()
	arrange()


func _process(delta: float) -> void:
	if _talk != null:
		_line_left -= delta
		if _line_left <= 0.0:
			_line += 1
			_say()
		return
	_pause -= delta
	if _pause <= 0.0:
		_pause = 1.0
		_begin(_next_talk())


## The first conversation both of whose people are here and close enough to Maren: new ones first.
func _next_talk() -> TavernTalk:
	var maren: Node2D = get_tree().get_first_node_in_group(Player.GROUP) as Node2D
	if maren == null:
		return null
	for fresh: bool in [true, false]:
		for i: int in TALKS.talks.size():
			var talk: TavernTalk = TALKS.talks[i if fresh else (i + GameState.day * 5) % TALKS.talks.size()]
			if GameState.world.has(talk_flag(talk.id)) == fresh or _told_today.has(talk.id) or not talk.is_ready():
				continue
			var one: Node2D = _figure(talk.who[0])
			var other: Node2D = _figure(talk.who[1])
			if one == null or other == null or one.global_position.distance_to(other.global_position) > HEARING:
				continue
			if maren.global_position.distance_to((one.global_position + other.global_position) * 0.5) < HEARING:
				return talk
	return null


## Someone of the talk: one of the folk, or a guest or companion who is in the room now.
func _figure(id: StringName) -> Node2D:
	for node: Node in get_tree().get_nodes_in_group(&"tavern_folk"):
		var figure: FolkFigure = node as FolkFigure
		if figure.id == id and figure.is_visible_in_tree():
			return figure
	for node: Node in get_tree().get_nodes_in_group(&"tavern_customers"):
		var customer: Node2D = node as Node2D
		if customer.is_visible_in_tree() and (customer.get(&"data") as CustomerData).id == id:
			return customer
	return null


func _begin(talk: TavernTalk) -> void:
	if talk == null:
		return
	_talk = talk
	_line = 0
	_told_today.append(talk.id)
	_say()


func _say() -> void:
	var speaker: Node2D = _figure(_talk.who[_line % 2]) if _line < _talk.lines.size() else null
	if speaker == null:
		if _line >= _talk.lines.size():
			GameState.world.set_flag(talk_flag(_talk.id))
		_stop()
		return
	var text: String = tr(_talk.lines[_line])
	_line_left = LINE_TIME + text.length() * TIME_PER_LETTER
	WorldText.over(speaker, text, VOICES[_line % 2], _line_left + 0.2)


func _stop() -> void:
	_talk = null
	_pause = PAUSE
