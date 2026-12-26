class_name TavernFolk
extends Node2D
## D3: the people relit in the three areas live at the inn. They sit at the tables, lean on the counter,
## stand at the window and, when the guests have eaten, gather round the fire (D4); when she is within earshot a pair
## says a few lines to each other (`talks`). New conversations come first; a heard one may come back
## another day. Nobody here blocks the way or asks for anything.

enum Part { AFTERNOON, EVENING }

const TALKS: TavernTalkTable = preload("res://data/story/tavern_talks.tres")
## D4: where they are, [place, seated, faces left] for each of two or three people, and in which part of
## the day: AFTERNOON until every guest has eaten, EVENING after. Clear of guests, stations and doors.
const PLACES: Array[Dictionary] = [
	{&"id": &"fire", &"parts": [Part.EVENING], &"spots": [[Vector2(584, 170), false, false], [Vector2(636, 188), false, false], [Vector2(690, 172), false, true]]},
	{&"id": &"long_table", &"parts": [Part.AFTERNOON], &"spots": [[Vector2(384, 297), true, false], [Vector2(344, 318), false, false]]},
	{&"id": &"corner", &"parts": [Part.AFTERNOON, Part.EVENING], &"spots": [[Vector2(700, 239), true, false], [Vector2(734, 264), false, true]]},
	{&"id": &"bar", &"parts": [Part.EVENING], &"spots": [[Vector2(92, 152), false, false], [Vector2(122, 160), false, true]]},
	{&"id": &"south_table", &"parts": [Part.AFTERNOON, Part.EVENING], &"spots": [[Vector2(248, 397), true, false], [Vector2(290, 424), false, true]]},
	{&"id": &"window", &"parts": [Part.AFTERNOON], &"spots": [[Vector2(252, 68), false, false], [Vector2(286, 74), false, true]]},
	{&"id": &"west_table", &"parts": [Part.AFTERNOON, Part.EVENING], &"spots": [[Vector2(112, 373), true, false], [Vector2(74, 398), false, false]]},
]
## The rest are upstairs or out: the hall is never a crowd to push through.
const MOST: int = 7
## Foot of the stairs to the rooms.
const STAIRS: Vector2 = Vector2(72, 214)
## Where someone stands who has something to say to a guest at a table.
const GUEST_SPOTS: Dictionary[StringName, Vector2] = {&"maeve": Vector2(532, 294), &"dorrin": Vector2(610, 302), &"halden": Vector2(648, 300)}
## The customer each of them comes with.
const GUEST_IDS: Dictionary[StringName, StringName] = {&"maeve": &"maeve", &"dorrin": &"maeve", &"halden": &"halden"}
## What the guide of the room she keeps falling in stands by (RoadAdvice): next to the map board.
const ADVISOR_SPOT: Vector2 = Vector2(446, 424)
const CELL: float = 16.0
const PART_CHECK: float = 1.0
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
var _part: Part = Part.AFTERNOON
var _part_check: float = PART_CHECK
var _roads: AStarGrid2D = null


func _ready() -> void:
	y_sort_enabled = true
	EventBus.day_changed.connect(_on_day_changed)
	EventBus.skills_changed.connect(arrange.bind(false))  # also sent when a game is loaded or started
	arrange()


static func talk_flag(id: StringName) -> StringName:
	return StringName("talk_%s" % id)


## Who is about this evening: home, thanked Maren already, and not today's guest at the bar.
static func at_home() -> Array[WorkerData]:
	var guest: WorkerData = WorkerDb.guest_of(GameState.day)
	return WorkerDb.saved().filter(func(worker: WorkerData) -> bool:
		return worker != guest and GameState.world.has(worker.thanked_flag()))


## Afternoon until every guest who came has eaten.
static func part_now(tree: SceneTree) -> Part:
	var served: bool = GameState.customer_served_day.values().has(GameState.day)
	for node: Node in tree.get_nodes_in_group(&"tavern_customers"):
		if (node as Node2D).visible:
			return Part.AFTERNOON
	return Part.EVENING if served else Part.AFTERNOON


## Puts everybody in place for this part of the day: pairs who still have something to say to each
## other first, then others, a different few each day. With `walking`, those already here walk over,
## those who have had enough go up the stairs and new ones come down.
func arrange(walking: bool = false) -> void:
	if not is_inside_tree():  # the hall is being left (menu, then another game)
		return
	_stop()
	_pause = FIRST_PAUSE
	_part = part_now(get_tree())
	var here: Dictionary[StringName, FolkFigure] = {}
	for figure: FolkFigure in get_folk():
		if walking:
			here[figure.id] = figure
		else:
			remove_child(figure)
			figure.queue_free()
	var people: Dictionary[StringName, WorkerData] = {}
	for worker: WorkerData in at_home():
		people[worker.id] = worker
	_call_advisor(people, here)
	_visit_guests(people, here)
	var pairs: Array[Array] = []
	for fresh: bool in [true, false]:
		for i: int in TALKS.talks.size():
			var talk: TavernTalk = TALKS.talks[i if fresh else (i + GameState.day * 5) % TALKS.talks.size()]
			if GameState.world.has(talk_flag(talk.id)) != fresh and talk.is_ready() and people.has(talk.who[0]) and people.has(talk.who[1]):
				pairs.append([people[talk.who[0]], people[talk.who[1]]])
				people.erase(talk.who[0])
				people.erase(talk.who[1])
	var rest: Array[WorkerData] = people.values()
	if not rest.is_empty():
		for i: int in GameState.day % rest.size():
			rest.append(rest.pop_front())
	while rest.size() > 1:
		pairs.append([rest.pop_front(), rest.pop_front()])
	var places: Array[Dictionary] = PLACES.filter(func(place: Dictionary) -> bool: return (place[&"parts"] as Array).has(_part))
	for place: Dictionary in places:
		var spots: Array = place[&"spots"]
		var who: Array = pairs.pop_front() if not pairs.is_empty() else [rest.pop_front()]
		# Three round the fire, when somebody is left over.
		if spots.size() > who.size() and not rest.is_empty():
			who.append(rest.pop_front())
		for i: int in mini(who.size(), spots.size()):
			if get_folk().size() < MOST + here.size():
				_stand(who[i], spots[i][0], spots[i][2], here, spots[i][1])
	for id: StringName in here:
		here[id].leave(_way(here[id].position, STAIRS))


## D4: somebody who knows the room Maren keeps falling in waits for her by the map board.
func _call_advisor(people: Dictionary[StringName, WorkerData], here: Dictionary[StringName, FolkFigure]) -> void:
	if not RoadAdvice.is_waiting():
		return
	var who: WorkerData = RoadAdvice.pick_worker(people.values())
	if who != null:
		people.erase(who.id)
		_stand(who, ADVISOR_SPOT, false, here)
		_figure_of(who.id).wait_with_advice()


## Whoever has a new conversation with a guest of today goes and stands by that table.
func _visit_guests(people: Dictionary[StringName, WorkerData], here: Dictionary[StringName, FolkFigure]) -> void:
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
				_stand(people[visitor], GUEST_SPOTS[guest], guest == &"dorrin", here)
				people.erase(visitor)


func get_folk() -> Array[FolkFigure]:
	var out: Array[FolkFigure] = []
	for child: Node in get_children():
		if child is FolkFigure and not child.is_queued_for_deletion():
			out.append(child as FolkFigure)
	return out


func _figure_of(id: StringName) -> FolkFigure:
	for figure: FolkFigure in get_folk():
		if figure.id == id:
			return figure
	return null


## The conversation going on, or null.
func get_talk() -> TavernTalk:
	return _talk


func _stand(worker: WorkerData, at: Vector2, faces_left: bool, here: Dictionary[StringName, FolkFigure], seated: bool = false) -> void:
	if worker == null:
		return
	if here.has(worker.id):
		here[worker.id].go(_way(here[worker.id].position, at), faces_left, seated)
		here.erase(worker.id)
		return
	var figure: FolkFigure = FolkFigure.make(worker.id, worker.name_key, worker.guest_frames, at, faces_left, seated)
	add_child(figure)


## The way through the hall, round tables and counters (one grid for the whole visit).
func _way(from: Vector2, to: Vector2) -> PackedVector2Array:
	if _roads == null:
		_roads = AStarGrid2D.new()
		_roads.cell_size = Vector2(CELL, CELL)
		_roads.region = Rect2i(0, 0, 48, 30)
		_roads.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		_roads.update()
		var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
		var foot: CircleShape2D = CircleShape2D.new()
		foot.radius = 6.0
		query.shape = foot
		query.collision_mask = 1
		for x: int in 48:
			for y: int in 30:
				query.transform = Transform2D(0.0, to_global(_cell_middle(Vector2i(x, y)) - position))
				_roads.set_point_solid(Vector2i(x, y), not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty())
	var out: PackedVector2Array = []
	for cell: Vector2i in _roads.get_id_path(_open_cell(from), _open_cell(to)):
		out.append(_cell_middle(cell) - position)
	out.append(to)
	return out


func _cell_middle(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * CELL


func _open_cell(at: Vector2) -> Vector2i:
	var cell: Vector2i = Vector2i(((at + position) / CELL).floor())
	for ring: int in 4:
		for x: int in range(-ring, ring + 1):
			for y: int in range(-ring, ring + 1):
				var near: Vector2i = cell + Vector2i(x, y)
				if _roads.is_in_boundsv(near) and not _roads.is_point_solid(near):
					return near
	return cell


func _on_day_changed(_day: int) -> void:
	_told_today.clear()
	arrange()


func _process(delta: float) -> void:
	_part_check -= delta
	if _part_check <= 0.0:
		_part_check = PART_CHECK
		if _part != part_now(get_tree()) and _talk == null:
			arrange(true)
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
		if figure.id == id and figure.is_visible_in_tree() and not figure.is_walking():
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
