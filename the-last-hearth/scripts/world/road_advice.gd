class_name RoadAdvice
extends RefCounted
## D4: three falls in a row in the same room, and somebody at the inn who knows the road has a word
## with Maren: how to get past what brought her down (ADVICE_<killer>), and the loan of a lifeline:
## tied on, it pulls her up once in that very room. Shop talk between people of the same trade, never
## a consolation. Kept in the world flags (saved).
##   falls:<room>     falls in a row there, 1 or 2
##   advice:<room>    somebody waits to talk about it
##   killer:<id>      what the talk is about
##   lifeline:<room>  1 = lent, 2 = Maren has been in that room with it

const FALLS: String = "falls:"
const WAITING: String = "advice:"
const KILLER: String = "killer:"
const LIFELINE: String = "lifeline:"
## D6: all falls in a room since New Game (RunSummary).
const ALL_FALLS: String = "deaths:"
const FALLS_NEEDED: int = 3
## Health after the lifeline caught her 🧪, and the breath she gets to step away.
const LIFELINE_HEALTH: int = 4
const LIFELINE_BREATH: float = 1.6
const OPENINGS: int = 3
## Id of the talk (HintBanner: once, afterwards, that the pace can be changed in the pause menu).
const TALK_ID: StringName = &"road_advice"


static func world() -> WorldFlags:
	return GameState.world


## Maren fell in `room`, brought down by `killer` (enemy id, trap script name, or empty).
static func fell(room: StringName, killer: StringName) -> void:
	if room == &"":
		return
	var all: StringName = StringName(ALL_FALLS + room)
	world().set_flag(all, world().get_value(all) + 1)
	var falls: int = world().get_value(StringName(FALLS + room)) + 1
	_erase(FALLS)
	if falls < FALLS_NEEDED:
		world().set_flag(StringName(FALLS + room), falls)
		return
	_erase(WAITING)
	_erase(KILLER)
	world().set_flag(StringName(WAITING + room))
	world().set_flag(StringName(KILLER + tip_id(killer)))


static func falls_by_room() -> Dictionary[StringName, int]:
	var rooms: Dictionary[StringName, int] = {}
	for id: StringName in world().ids():
		if String(id).begins_with(ALL_FALLS):
			rooms[StringName(String(id).trim_prefix(ALL_FALLS))] = world().get_value(id)
	return rooms


static func is_waiting() -> bool:
	return _rest_of(WAITING) != &""


static func waiting_room() -> StringName:
	return _rest_of(WAITING)


static func lifeline_room() -> StringName:
	return _rest_of(LIFELINE)


## Somebody from the area of that room if one is home, else anybody; null when nobody is.
static func pick_worker(home: Array[WorkerData]) -> WorkerData:
	if home.is_empty():
		return null
	var area: StringName = area_of(waiting_room())
	var local: Array[WorkerData] = home.filter(func(worker: WorkerData) -> bool: return worker.area == area)
	var from: Array[WorkerData] = local if not local.is_empty() else home
	return from[GameState.day % from.size()]


## &"mine", &"forest", &"ruins" or &"cellar", from the room id ("2-09", "R1-04", "V5-13", "H1-03").
static func area_of(room: StringName) -> StringName:
	match String(room).left(1):
		"R":
			return &"forest"
		"V":
			return &"ruins"
		"H":
			return &"cellar"
	return &"mine"


## The talk: a greeting, the way past it, the loan. Asking for it hands the lifeline over.
static func open_talk(speaker_key: StringName) -> void:
	if not is_waiting():
		return
	var talk: DialogueData = DialogueData.new()
	talk.id = TALK_ID
	# In the Cellar the talk is shouted down the stairs.
	var below: bool = SceneRouter.current_level_id == SceneRouter.CELLAR
	var opening: StringName = &"ADVICE_CALL_OPEN" if below else StringName("ADVICE_OPEN_%d" % (GameState.day % OPENINGS + 1))
	for key: StringName in [opening, tip_key(), &"ADVICE_CALL_LEND" if below else &"ADVICE_LEND"]:
		var line: DialogueLine = DialogueLine.new()
		line.speaker_key = speaker_key
		line.text_key = key
		talk.lines.append(line)
	var room: StringName = waiting_room()
	_erase(WAITING)
	_erase(KILLER)
	_erase(LIFELINE)
	world().set_flag(StringName(LIFELINE + room))
	EventBus.dialogue_requested.emit(talk, {}, Callable())
	EventBus.toast_requested.emit(TranslationServer.translate(&"TOAST_LIFELINE_LENT"))
	EventBus.autosave_requested.emit()


static func tip_key() -> StringName:
	return StringName("ADVICE_" + String(_rest_of(KILLER)).to_upper())


## `killer` when there is a line about it, else the general line of the area.
static func tip_id(killer: StringName) -> StringName:
	var key: StringName = StringName("ADVICE_" + String(killer).to_upper())
	if killer != &"" and TranslationServer.get_translation_object("en").get_message(key) != &"":
		return killer
	return area_of(waiting_room())


## Maren stands in `room`. True when the lifeline is tied for it.
static func has_lifeline(room: StringName) -> bool:
	if room == &"" or lifeline_room() != room:
		return false
	world().set_flag(StringName(LIFELINE + room), 2)
	return true


## The rope holds, once.
static func use_lifeline(room: StringName) -> bool:
	if not has_lifeline(room):
		return false
	_erase(LIFELINE)
	return true


## Home again: a lifeline that has been in its room goes back on its nail.
static func came_home() -> void:
	var room: StringName = lifeline_room()
	if room != &"" and world().get_value(StringName(LIFELINE + room)) == 2:
		_erase(LIFELINE)


static func _rest_of(prefix: String) -> StringName:
	for id: StringName in world().ids():
		if String(id).begins_with(prefix):
			return StringName(String(id).trim_prefix(prefix))
	return &""


static func _erase(prefix: String) -> void:
	for id: StringName in world().ids():
		if String(id).begins_with(prefix):
			world().set_flag(id, 0)
