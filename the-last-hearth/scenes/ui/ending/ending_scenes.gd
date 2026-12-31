class_name EndingScenes
extends RefCounted
## D4 (docs/redesign/CELLAR_DESIGN.md §5-7): the six scenes after the fire was shared out, played on an
## EndingStage. Few lines, long silences. Ysolde does not remember Maren (the price); Maren says who she
## is herself, once; Ysolde says it back, once, days later (ENDING_LAST_ASK).

const YSOLDE: SpriteFrames = preload("res://assets/characters/ysolde/chr_ysolde_v2_frames.tres")
const MAREN: SpriteFrames = preload("res://assets/characters/innkeeper/chr_innkeeper_v2_frames.tres")
## D5: Maren in a chair, seen from the side.
const MAREN_SEATED: SpriteFrames = preload("res://assets/characters/innkeeper_sit/chr_innkeeper_sit_v2_frames.tres")
const PEOPLE: String = "res://assets/characters/customers/chr_%s_v2_frames.tres"
const CELLAR: String = "res://assets/environments/cellar/rooms/env_cellar_room_%s.png"
## The hall as it is by then: the fire at its highest.
const TAVERN: String = "res://assets/environments/tavern/env_tavern_hall_8.png"
const ROOM: String = "res://assets/environments/%s/rooms/env_%s_room_%s.png"
const NAME_MAREN: StringName = &"CHAR_MAREN_NAME"
const NAME_YSOLDE: StringName = &"ENDING_YSOLDE"

const COLD: Color = Color(0.5, 0.52, 0.62)
const WARM: Color = Color(0.82, 0.7, 0.6)
const MORNING: Color = Color(1.0, 0.95, 0.86)
const FIRE: Color = Color(1.0, 0.56, 0.24)

## The regulars, for when few were brought home: customer art and name.
const REGULARS: Dictionary[StringName, Array] = {
	&"miner": ["old_miner", &"CUSTOMER_OLD_MINER_NAME"], &"traveler": ["weary_traveler", &"CUSTOMER_WEARY_TRAVELER_NAME"],
	&"courier": ["ash_courier", &"CUSTOMER_ASH_COURIER_NAME"], &"hunter": ["ash_hunter", &"CUSTOMER_HUNTER_NAME"],
}
## What each of them does the morning after: picture, middle of the view, zoom, from, to, light.
## ENDING_DO_<ID> says it in one line.
const MORNINGS: Dictionary[StringName, Array] = {
	&"harl": ["mine 1_01", Vector2(430, 110), 2.0, Vector2(392, 150), Vector2(420, 142), Vector2(438, 108)],
	&"wenna": ["tavern", Vector2(520, 100), 2.0, Vector2(498, 98), Vector2(540, 98), Vector2(520, 60)],
	&"tam": ["tavern", Vector2(190, 210), 2.0, Vector2(130, 178), Vector2(270, 252), Vector2(306, 190)],
	&"ilse": ["mine 1_04", Vector2(320, 190), 1.8, Vector2(250, 224), Vector2(330, 210), Vector2(320, 190)],
	&"corr": ["tavern", Vector2(600, 130), 2.0, Vector2(622, 152), Vector2(622, 152), Vector2(608, 60)],
	&"runa": ["forest r1_01", Vector2(400, 150), 1.8, Vector2(330, 200), Vector2(386, 186), Vector2(430, 80)],
	&"osk": ["forest r1_01", Vector2(250, 180), 1.8, Vector2(180, 196), Vector2(250, 192), Vector2(300, 90)],
	&"linnet": ["forest r3_12", Vector2(330, 170), 1.8, Vector2(230, 190), Vector2(350, 206), Vector2(440, 170)],
	&"edda": ["ruins v1_01", Vector2(250, 120), 1.9, Vector2(160, 130), Vector2(300, 130), Vector2(190, 40)],
	&"joss": ["ruins v2_06", Vector2(230, 120), 1.9, Vector2(270, 160), Vector2(232, 146), Vector2(214, 80)],
	&"pell": ["ruins v4_07", Vector2(260, 110), 1.9, Vector2(330, 150), Vector2(210, 140), Vector2(400, 108)],
	&"anselm": ["ruins v2_03", Vector2(400, 120), 1.9, Vector2(340, 160), Vector2(392, 140), Vector2(400, 150)],
	&"miner": ["mine 1_09", Vector2(400, 130), 1.9, Vector2(330, 170), Vector2(410, 156), Vector2(440, 112)],
	&"traveler": ["forest r2_09", Vector2(260, 150), 1.8, Vector2(330, 210), Vector2(230, 170), Vector2(212, 110)],
	&"courier": ["tavern", Vector2(400, 400), 2.0, Vector2(448, 432), Vector2(400, 380), Vector2(448, 440)],
	&"hunter": ["forest r1_06", Vector2(400, 150), 1.8, Vector2(330, 220), Vector2(400, 200), Vector2(430, 110)],
}
const LEAST_MORNINGS: int = 4
const MORNING_TIME: float = 5.2
const CREDITS: Array[StringName] = [&"CREDITS_TITLE", &"CREDITS_OWNER", &"CREDITS_CLAUDE", &"CREDITS_MUSIC", &"CREDITS_INSTRUMENTS", &"CREDITS_SOUND", &"CREDITS_TOOLS", &"CREDITS_FONT", &"CREDITS_NAMES", &"CREDITS_THANKS", &"CREDITS_LAST"]

var stage: EndingStage = null
## The song has begun (on the stairs, just now).
var _sung: bool = false


func _init(on: EndingStage) -> void:
	stage = on


## The meeting is next to silent; the whole song waits for the stairs (_stairs asks for it).
const MUSIC: Dictionary[int, StringName] = {1: &"silence", 2: &"ending_table", 3: &"silence", 6: &"credits"}


func play_step(number: int) -> void:
	if MUSIC.has(number):
		_music(MUSIC[number])
	elif not _sung:
		_music(&"ending_epilogue")  # taken up again after the stairs: the song is not sung twice
	match number:
		1:
			await _meeting()
		2:
			await _soup()
		3:
			await _stairs()
		4:
			await _mornings()
		5:
			await _last_morning()
		_:
			await _credits()


func _tr(key: StringName) -> String:
	return TranslationServer.translate(key)


func _music(id: StringName) -> void:
	if not stage.skipping:
		EventBus.music_requested.emit(id)


func _sound(id: StringName) -> void:
	if not stage.skipping:
		EventBus.sfx_requested.emit(id)


# --- 1: the chair between two fires -----------------------------------------------------------------------

func _meeting() -> void:
	stage.set_place(CELLAR % "h2_08", Vector2(320, 88), 2.4, COLD)
	stage.add_light(Vector2(320, 74), 74.0, FIRE, 0.5)
	var lamp: Sprite2D = stage.add_light(Vector2(296, 190), 46.0, FIRE, 0.3)
	var keeper: AnimatedSprite2D = stage.add_figure(YSOLDE, Vector2(320, 66), &"sit")
	var maren: AnimatedSprite2D = stage.add_figure(MAREN, Vector2(296, 190), &"idle_up")
	await stage.fade(0.0, 2.0)
	await stage.hold(1.6)
	_follow(lamp, maren)
	await stage.walk(maren, Vector2(288, 118), 24.0, &"walk_up", &"idle_up")
	await stage.hold(1.8)
	await stage.say(NAME_YSOLDE, &"ENDING_MEET_1")
	await stage.hold(0.9)
	await stage.say(NAME_MAREN, &"ENDING_MEET_2")
	await stage.say(NAME_YSOLDE, &"ENDING_MEET_3")
	await stage.hold(1.4)
	stage.pose_then(keeper, &"rise", &"idle_down")
	await stage.say(NAME_YSOLDE, &"ENDING_MEET_4")
	await stage.hold(1.2)
	await stage.say(NAME_MAREN, &"ENDING_MEET_5", 0.8)
	await stage.hold(3.0)
	await stage.say(NAME_YSOLDE, &"ENDING_MEET_6", 0.6)
	await stage.hold(1.6)
	await stage.say(NAME_MAREN, &"ENDING_MEET_7")
	await stage.hold(1.8)
	await stage.say(NAME_YSOLDE, &"ENDING_MEET_8")
	await stage.fade(1.0, 1.8)


## A light that stays with a figure while it walks.
func _follow(light: Sprite2D, who: AnimatedSprite2D) -> void:
	while is_instance_valid(light) and is_instance_valid(who) and stage.is_open():
		light.position = who.position + Vector2(0, -14)
		await stage.get_tree().process_frame


# --- 2: the table laid for two --------------------------------------------------------------------------

func _soup() -> void:
	stage.set_place(CELLAR % "h2_07", Vector2(320, 146), 2.8, Color(0.62, 0.58, 0.6))
	var candle: Sprite2D = stage.add_light(Vector2(320, 150), 20.0, FIRE, 0.0)
	var keeper: AnimatedSprite2D = stage.add_figure(YSOLDE, Vector2(257, 170), &"sit_side")
	var maren: AnimatedSprite2D = stage.add_figure(MAREN_SEATED, Vector2(381, 172), &"sit", true)
	await stage.fade(0.0, 1.4)
	await stage.hold(1.2)
	_sound(&"hearth_kindle")
	candle.set_meta(&"power", 0.34)
	candle.scale = Vector2.ONE * 96.0 / 32.0
	stage.world.modulate = WARM
	await stage.hold(1.6)
	stage.pose(keeper, &"eat_side")
	await stage.hold(0.8)
	stage.pose(maren, &"eat")
	await stage.hold(2.6)
	stage.pose(keeper, &"sit_side")
	stage.pose(maren, &"sit")
	await stage.say(NAME_YSOLDE, &"ENDING_SOUP_1")
	await stage.hold(1.0)
	await stage.say(NAME_MAREN, &"ENDING_SOUP_2")
	await stage.hold(1.2)
	await stage.say(NAME_YSOLDE, &"ENDING_SOUP_3")
	stage.pose(keeper, &"eat_side")
	stage.pose(maren, &"eat")
	stage.drift(Vector2(320, 142), 3.1, 7.0)
	await stage.hold(6.0)
	stage.pose(keeper, &"sit_side")
	stage.pose(maren, &"bow")
	_sound(&"name_whisper")
	await stage.say(NAME_YSOLDE, &"ENDING_SOUP_4")
	await stage.say(NAME_MAREN, &"ENDING_SOUP_5")
	await stage.hold(1.2)
	stage.pose(maren, &"sit")
	await stage.say(NAME_YSOLDE, &"ENDING_SOUP_6")
	await stage.fade(1.0, 1.4)


## She pulls the chair up: the seated figure takes the place of the standing one.
func _sit_down(maren: AnimatedSprite2D) -> void:
	if not is_instance_valid(maren):
		return
	maren.sprite_frames = MAREN_SEATED
	maren.flip_h = true
	stage.pose(maren, &"sit")
	_sound(&"pickup_soft")


func _bowl(at: Vector2) -> Sprite2D:
	var bowl: Sprite2D = Sprite2D.new()
	bowl.texture = load("res://assets/items/itm_mushroom_stew.png") as Texture2D
	bowl.position = at
	stage.figures.add_child(bowl)
	bowl.z_index = 1
	return bowl


# --- 3: up the stairs -----------------------------------------------------------------------------------

## Who comes down: those brought home, else the regulars. [frames, name key, id]
func _company() -> Array[Array]:
	var people: Array[Array] = []
	for worker: WorkerData in WorkerDb.saved():
		people.append([worker.guest_frames, worker.name_key, worker.id])
	for id: StringName in REGULARS:
		if people.size() < LEAST_MORNINGS:
			people.append([load(PEOPLE % REGULARS[id][0]), REGULARS[id][1], id])
	return people


func _stairs() -> void:
	stage.set_place(CELLAR % "h1_01", Vector2(320, 140), 2.2, WARM)
	stage.add_light(Vector2(320, 60), 130.0, Color(1.0, 0.76, 0.42), 0.6)
	var keeper: AnimatedSprite2D = stage.add_figure(YSOLDE, Vector2(300, 226), &"idle_up")
	var maren: AnimatedSprite2D = stage.add_figure(MAREN, Vector2(330, 226), &"idle_up")
	await stage.fade(0.0, 1.2)
	stage.walk(maren, Vector2(334, 176), 17.0, &"walk_up", &"idle_up")
	await stage.walk(keeper, Vector2(300, 176), 17.0, &"walk_up", &"idle_up")
	await stage.hold(0.8)
	var people: Array[Array] = _company()
	var speaker: Array = people[0]
	for person: Array in people:
		if person[2] == &"harl" or (person[2] == &"miner" and speaker[2] != &"harl"):
			speaker = person
	people.erase(speaker)
	people.push_front(speaker)
	var places: Array[Vector2] = [Vector2(318, 140), Vector2(276, 146), Vector2(362, 146), Vector2(250, 158), Vector2(388, 158), Vector2(232, 176), Vector2(406, 176), Vector2(222, 196)]
	var figures: Array[AnimatedSprite2D] = []
	for i: int in mini(people.size(), places.size()):
		var figure: AnimatedSprite2D = stage.add_figure(people[i][0], Vector2(320, 92), &"idle", i % 2 == 0)
		figures.append(figure)
		stage.walk(figure, places[i], 44.0, &"walk_down", &"idle")
		_sound(&"gate_open" if i == 0 else &"ui_click")
		await stage.hold(0.55)
	await stage.hold(1.6)
	await stage.say(speaker[1], &"ENDING_STAIRS_1", 0.4)
	await stage.hold(1.4)
	await stage.say(NAME_YSOLDE, &"ENDING_STAIRS_2")
	await stage.hold(1.6)
	await stage.say(speaker[1], &"ENDING_STAIRS_3")
	# He goes past them, down to the fire. They go up. Here, once in the whole game, the song is sung
	# to its end (it goes on over the first mornings).
	_music(&"ending_stairs")
	_sung = true
	if not figures.is_empty():
		stage.walk(figures[0], Vector2(420, 210), 30.0, &"walk_down", &"idle")
	for i: int in range(1, figures.size()):
		stage.walk(figures[i], places[i] + Vector2(signf(places[i].x - 320.0) * 14.0, 6.0), 30.0, &"walk_side", &"idle")
	await stage.hold(1.0)
	stage.set_veil_color(Color(1.0, 0.86, 0.62))
	stage.drift(Vector2(320, 100), 2.6, 5.0)
	stage.walk(maren, Vector2(332, 88), 18.0, &"walk_up", &"idle_up")
	stage.walk(keeper, Vector2(306, 88), 18.0, &"walk_up", &"idle_up")
	await stage.hold(3.0)
	await stage.fade(1.0, 2.4)
	await stage.hold(0.6)
	stage.set_veil_color(Color("0b090d"))


# --- 4: the mornings after --------------------------------------------------------------------------------

func _mornings() -> void:
	stage.caption(_tr(&"ENDING_MORNINGS"))
	await stage.hold(2.6)
	stage.hush()
	for person: Array in _company():
		if stage.skipping:
			return
		await _morning_of(person[0], person[2])


func _morning_of(frames: SpriteFrames, id: StringName) -> void:
	var shot: Array = MORNINGS[id]
	for child: Node in stage.figures.get_children():
		child.queue_free()
	stage.set_place(picture_of(shot[0]), shot[1] - Vector2(12, 0), shot[2], MORNING if shot[0] != "tavern" else Color(0.98, 0.9, 0.8))
	var light: Sprite2D = stage.add_light(shot[5], 70.0, FIRE, 0.4)
	var figure: AnimatedSprite2D = stage.add_figure(frames, shot[3], &"idle")
	stage.drift(shot[1] + Vector2(12, 0), shot[2], MORNING_TIME + 1.0)
	stage.caption(_tr(StringName("ENDING_DO_" + String(id).to_upper())))
	stage.walk(figure, shot[4], 24.0, &"walk_side", &"idle")
	await stage.fade(0.0, 0.6)
	await stage.hold(MORNING_TIME, true)
	await stage.fade(1.0, 0.5)
	stage.hush()
	light.queue_free()


static func picture_of(place: String) -> String:
	if place == "tavern":
		return TAVERN
	var parts: PackedStringArray = place.split(" ")
	return ROOM % [parts[0], parts[0], parts[1]]


# --- 5: the last morning ------------------------------------------------------------------------------------

func _last_morning() -> void:
	stage.set_place(TAVERN, Vector2(610, 134), 2.6, MORNING)
	stage.add_light(Vector2(608, 60), 110.0, FIRE, 0.4)
	var table: Sprite2D = Sprite2D.new()
	table.texture = load("res://assets/environments/tavern/env_obstacle.png") as Texture2D
	table.position = Vector2(612, 140)
	stage.figures.add_child(table)
	var keeper: AnimatedSprite2D = stage.add_figure(YSOLDE, Vector2(580, 146), &"gaze")
	var maren: AnimatedSprite2D = stage.add_figure(MAREN, Vector2(690, 150), &"idle_side", true)
	await stage.fade(0.0, 1.4)
	await stage.walk(maren, Vector2(640, 150), 34.0, &"walk_side", &"idle_side")
	var bowl: Sprite2D = _bowl(Vector2(606, 128))
	_sound(&"pickup_soft")
	await stage.hold(1.4)
	stage.pose(keeper, &"eat_side")
	await stage.hold(2.8)
	stage.pose(keeper, &"sit_side")
	await stage.say(NAME_YSOLDE, &"ENDING_LAST_TASTE")
	await stage.hold(0.8)
	bowl.modulate = Color(0.9, 0.9, 0.9)
	await stage.walk(maren, Vector2(684, 152), 30.0, &"walk_side", &"idle_side")
	await stage.hold(0.6)
	await stage.say(NAME_YSOLDE, &"ENDING_LAST_ASK", 1.0)
	maren.flip_h = true
	await stage.hold(3.4)
	await stage.say(NAME_MAREN, &"ENDING_LAST_ANSWER")
	await stage.say(NAME_YSOLDE, &"ENDING_LAST_SIT")
	await stage.walk(maren, Vector2(646, 147), 26.0, &"walk_side", &"idle_side")
	_sit_down(maren)
	bowl.modulate = Color.WHITE
	await stage.hold(1.0)
	stage.pose(keeper, &"eat_side")
	stage.pose(maren, &"eat")
	stage.drift(Vector2(610, 110), 2.0, 6.0)
	await stage.hold(4.5)
	await stage.fade(1.0, 2.2)


# --- 6: who made it -----------------------------------------------------------------------------------------

func _credits() -> void:
	stage.set_place(TAVERN, Vector2(384, 230), 1.25, Color(0.34, 0.3, 0.32))
	stage.add_light(Vector2(384, 226), 110.0, FIRE, 0.6)
	await stage.fade(0.0, 1.2)
	for key: StringName in CREDITS:
		stage.caption(_tr(key).format({"names": _names()}))
		await stage.hold(3.4 if key != &"CREDITS_NAMES" else 6.0, true)
		stage.hush()
		await stage.hold(0.35)
	await stage.fade(1.0, 1.6)


## Everybody whose name burns on the wall, and the three whose name nobody asked for.
func _names() -> String:
	var names: PackedStringArray = []
	for worker: WorkerData in WorkerDb.saved():
		names.append(_tr(worker.name_key))
	names.append("Ysolde")
	names.append("Maren")
	return ", ".join(names)
