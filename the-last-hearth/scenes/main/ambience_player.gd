class_name AmbiencePlayer
extends Node
## D5: the sound of the place Maren is in (fire, dripping water, wind), one loop at a time, crossing over
## when she goes elsewhere. Declared like music, in data/audio/music/ambience_*.tres.

const GROUP: StringName = &"ambience_player"
const BUS: StringName = &"Ambience"
const LEAVE_TIME: float = 1.5

var table: MusicTable = null
## Sound page of the test room: this place instead of the real one.
var audition: StringName = &""

var _voices: Array[MusicVoice] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(GROUP)
	table = MusicTable.load_all(MusicTable.AMBIENCE_PATHS)


func _process(delta: float) -> void:
	var track: MusicTrack = _wanted()
	var found: bool = track == null
	for voice: MusicVoice in _voices.duplicate():
		var stays: bool = voice.track == track
		found = found or stays
		voice.goal = 1.0 if stays else 0.0
		voice.fade = track.fade_in if stays else LEAVE_TIME
		voice.advance(delta, 1.0, 1.0, 0.0)
		if voice.is_over() and not stays:
			_voices.erase(voice)
			voice.queue_free()
	if not found and track.is_available():
		var voice: MusicVoice = MusicVoice.new()
		voice.bus = BUS
		voice.setup(track)
		voice.goal = 1.0
		add_child(voice)
		_voices.append(voice)
		voice.play()


func get_playing() -> StringName:
	for voice: MusicVoice in _voices:
		if voice.goal > 0.0:
			return voice.track.id
	return &""


func _wanted() -> MusicTrack:
	if audition != &"":
		return table.find(audition)
	if SceneRouter.get_current_level() == null:
		return table.for_level(&"menu", true)
	return table.for_level(SceneRouter.current_level_id, TavernNight.is_night())
