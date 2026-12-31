class_name MusicDirector
extends Node
## D5: chooses the music and lets it come and go. What plays follows from what happens (level, night,
## fight, boss, dialogue); which piece that is stands in the tables of data/audio/music/. The story asks
## for a piece itself with EventBus.music_requested: an id, SILENCE, or &"" to give the choice back.
##
## Never wall to wall: calm layers rest between turns (MusicTrack.rest_time). It listens, it is never
## called; it also runs while the game is paused (menus, the ending).

const GROUP: StringName = &"music_director"
const SILENCE: StringName = &"silence"
const MUSIC_BUS: StringName = &"Music"
const LOOK_EVERY: float = 0.25
## A fight is over this long after the last enemy lost interest 🧪.
const FIGHT_HOLD: float = 3.0
const FIGHT_REACH: float = 300.0
const FIGHT_IN: float = 0.7
const FIGHT_OUT: float = 3.5
const LEAVE_TIME: float = 1.6
const BOSS_LEAVE_TIME: float = 0.7
## Of a piece's hush the one before it fades; the rest is silence.
const HUSH_SHARE: float = 0.75
## A layer going to rest or coming back.
const REST_FADE: float = 5.0
const TALK_DB: float = -7.0
const THOUGHT_DB: float = -4.0
const PAUSE_DB: float = -9.0
const DUCK_PACE: float = 24.0  # dB per second

var table: MusicTable = null
## Set by the sound page of the test room: this piece and nothing else, both layers.
var audition: StringName = &""
var audition_fight: bool = false
## Pieces only the sound page can ask for: the versions the game does not play (D7.1).
var on_trial: MusicTable = null

var _voices: Array[MusicVoice] = []
var _asked: StringName = &""
var _boss_key: StringName = &""
var _boss_mark: float = 0.5
var _boss_ratio: float = 1.0
var _fight_left: float = 0.0
var _look_in: float = 0.0
var _turn: float = 0.0
var _talking: bool = false
var _thought_left: float = 0.0
var _duck: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(GROUP)
	table = MusicTable.load_all()
	EventBus.level_changed.connect(_on_level_changed)
	EventBus.boss_fight_started.connect(_on_boss_started)
	EventBus.boss_phases_set.connect(func(marks: PackedFloat32Array) -> void: _boss_mark = marks[0] if marks.size() > 0 else 0.5)
	EventBus.boss_health_changed.connect(func(current: int, maximum: int) -> void: _boss_ratio = float(current) / maxi(maximum, 1))
	EventBus.boss_fight_ended.connect(func(_defeated: bool) -> void: _boss_key = &"")
	EventBus.music_requested.connect(func(id: StringName) -> void: _asked = id)
	EventBus.dialogue_requested.connect(func(_dialogue: DialogueData, _args: Dictionary, _action: Callable) -> void: _talking = true)
	EventBus.dialogue_finished.connect(func(_id: StringName, _skipped: bool) -> void: _talking = false)
	EventBus.maren_spoke.connect(func(_line: String, seconds: float) -> void: _thought_left = seconds)


func _process(delta: float) -> void:
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_EVERY
		_fight_left = FIGHT_HOLD if _sees_a_fight() else _fight_left - LOOK_EVERY
	_thought_left = maxf(_thought_left - delta, 0.0)
	_play(get_wanted())
	_duck = move_toward(_duck, _wanted_duck(), DUCK_PACE * delta)
	for voice: MusicVoice in _voices.duplicate():
		if voice == current_voice():
			_breathe(voice, delta)
			if not voice.track.loop and voice.track.then != &"" and _asked == voice.track.id and not voice.playing:
				_asked = voice.track.then
		voice.advance(delta, REST_FADE, FIGHT_IN if voice.fight_goal > 0.0 else FIGHT_OUT, _duck)
		if voice.is_over():
			_voices.erase(voice)
			voice.queue_free()


# --- what should play ---------------------------------------------------------------------------------

## Id of the piece that belongs to this moment (&"" = none).
func get_wanted() -> StringName:
	if audition != &"":
		return audition
	if _asked == SILENCE:
		return &""
	if _asked != &"":
		return _asked if table.find(_asked) != null else &""
	var track: MusicTrack = null
	if _boss_key != &"":
		track = table.for_boss(_boss_key)
	else:
		track = table.for_level(SceneRouter.current_level_id if SceneRouter.get_current_level() != null else &"menu", TavernNight.is_night())
	return track.id if track != null else &""


func get_playing() -> StringName:
	var voice: MusicVoice = current_voice()
	return voice.track.id if voice != null else &""


## The piece coming in or playing (not one on its way out).
func current_voice() -> MusicVoice:
	for voice: MusicVoice in _voices:
		if voice.goal > 0.0:
			return voice
	return null


func is_fight() -> bool:
	return _fight_left > 0.0


func is_resting() -> bool:
	return current_voice() != null and current_voice().calm_goal <= 0.0


func get_duck() -> float:
	return _duck


func _sees_a_fight() -> bool:
	var level: Level = SceneRouter.get_current_level()
	if level == null or not SceneRouter.is_expedition(SceneRouter.current_level_id):
		return false
	var player: Node2D = level.get_player()
	if player == null:
		return false
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy.is_dead() or enemy.state in [Enemy.State.IDLE, Enemy.State.SEARCH, Enemy.State.RETURN]:
			continue
		if enemy.global_position.distance_to(player.global_position) < FIGHT_REACH:
			return true
	return false


# --- playing ------------------------------------------------------------------------------------------

func _play(id: StringName) -> void:
	var now: MusicVoice = current_voice()
	if now != null and now.track.id == id:
		return
	var track: MusicTrack = table.find(id) if id != &"" else null
	if track == null and on_trial != null:
		track = on_trial.find(id)
	if track != null and not track.is_available():
		track = null
	if now != null:
		now.goal = 0.0
		now.fade = track.hush * HUSH_SHARE if track != null and track.hush > 0.0 else BOSS_LEAVE_TIME if track != null and not track.bosses.is_empty() else LEAVE_TIME
	if track == null:
		return
	for voice: MusicVoice in _voices:
		if voice.track.id == id:  # still on its way out: it comes back where it is
			voice.goal = 1.0
			voice.fade = track.fade_in
			return
	var voice: MusicVoice = MusicVoice.new()
	voice.bus = MUSIC_BUS
	voice.setup(track)
	voice.goal = 1.0
	add_child(voice)
	_voices.append(voice)
	if now != null and track.hush > 0.0:
		voice.wait = track.hush
	else:
		voice.play()
	_turn = 0.0


## The layers of the piece that plays: the fight over it, and its rests.
func _breathe(voice: MusicVoice, delta: float) -> void:
	var fighting: bool = is_fight()
	if not voice.track.bosses.is_empty():
		fighting = _boss_ratio <= _boss_mark + 0.001
	if audition != &"":
		fighting = audition_fight
	voice.fight_goal = 1.0 if fighting else 0.0
	if fighting or voice.track.rest_time <= 0.0 or audition != &"":
		voice.calm_goal = 1.0
		_turn = 0.0
		return
	_turn += delta
	if _turn > voice.track.play_time + voice.track.rest_time:
		_turn = 0.0
		voice.play()  # nobody hears it now: the next turn starts at its first bar
	voice.calm_goal = 1.0 if _turn <= voice.track.play_time else 0.0


func _wanted_duck() -> float:
	if audition != &"":
		return 0.0
	if _talking:
		return TALK_DB
	if get_tree().paused and SceneRouter.get_current_level() != null and _asked == &"":
		return PAUSE_DB
	return THOUGHT_DB if _thought_left > 0.0 else 0.0


# --- what happens ----------------------------------------------------------------------------------------

func _on_level_changed(_level_id: StringName) -> void:
	_boss_key = &""
	_fight_left = 0.0
	_talking = false
	if not Ending.is_playing():
		_asked = &""


func _on_boss_started(name_key: StringName, _current: int, _maximum: int) -> void:
	_boss_key = name_key
	_boss_ratio = 1.0
	_boss_mark = 0.5
