class_name SoundPage
extends Node
## D5: the sound page of the debug test room: every piece of music with and without its fight layer,
## every ambience, every sound effect, one key each. Leaves everything as it was when the room is left.
## D7: seven pieces have a second version; either can be heard as A or B (MusicTrack.version: the one the
## game plays).

const KEYS: Array[StringName] = [&"TESTROOM_MUSIC_NEXT", &"TESTROOM_MUSIC_BACK", &"TESTROOM_MUSIC_LAYER", &"TESTROOM_AMBIENCE", &"TESTROOM_SFX_NEXT", &"TESTROOM_SFX_BACK", &"TESTROOM_SFX_AGAIN", &"TESTROOM_SOUND_OFF"]

const OTHER_VERSIONS: Array[String] = ["res://data/audio/music/music_version_b.tres"]

var music: MusicDirector = null
var ambience: AmbiencePlayer = null

var _piece: int = -1
var _place: int = -1
var _sound: int = -1
var _hears_other: bool = false


func _ready() -> void:
	name = "SoundPage"
	music = get_tree().get_first_node_in_group(MusicDirector.GROUP) as MusicDirector
	ambience = get_tree().get_first_node_in_group(AmbiencePlayer.GROUP) as AmbiencePlayer
	if music != null:
		music.on_trial = MusicTable.load_all(OTHER_VERSIONS)


func _exit_tree() -> void:
	stop()
	if is_instance_valid(music):
		music.on_trial = null


## Entry `index` of KEYS. False when there is nothing to hear (no Main around the room).
func press(index: int) -> bool:
	if music == null or ambience == null:
		return false
	match index:
		0, 1:
			_piece = wrapi(_piece + (1 if index == 0 else -1), 0, music.table.tracks.size()) if _piece >= 0 or index == 0 else music.table.tracks.size() - 1
			_hears_other = false
			music.audition = music.table.tracks[_piece].id
			music.audition_fight = false
		2:
			music.audition_fight = not music.audition_fight
		3:
			_place = (_place + 1) % ambience.table.tracks.size()
			ambience.audition = ambience.table.tracks[_place].id
		4, 5:
			_sound = wrapi(_sound + (1 if index == 4 else -1), 0, SfxLibrary.IDS.size())
			_play()
		6:
			_play()
		7:
			stop()
		_:
			return false
	return true


## The other version of the piece that plays, with the same layers. False when it has only one.
func change_version() -> bool:
	if music == null or _piece < 0 or music.audition == &"" or not has_two_versions():
		return false
	_hears_other = not _hears_other
	music.audition = _other_id() if _hears_other else music.table.tracks[_piece].id
	return true


func has_two_versions() -> bool:
	return music != null and _piece >= 0 and music.on_trial.find(_other_id()) != null


## "a" or "b": what is heard now.
func get_version() -> String:
	var plays: String = music.table.tracks[_piece].version
	return _other(plays) if _hears_other else plays


func _other_id() -> StringName:
	var track: MusicTrack = music.table.tracks[_piece]
	return StringName("%s_%s" % [track.id, _other(track.version)])


static func _other(version: String) -> String:
	return "a" if version == "b" else "b"


func stop() -> void:
	_hears_other = false
	if is_instance_valid(music):
		music.audition = &""
		music.audition_fight = false
	if is_instance_valid(ambience):
		ambience.audition = &""


func get_sound() -> StringName:
	return SfxLibrary.IDS[_sound] if _sound >= 0 else &""


## What is heard now, for the help text.
func describe() -> String:
	if music == null or ambience == null:
		return ""
	var piece: MusicTrack = music.table.tracks[_piece] if music.audition != &"" and _piece >= 0 else null
	var layers: String = ""
	if piece != null and piece.has_fight_layer():
		layers = " 2/2" if music.audition_fight else " 1/2"
	if piece != null:
		layers += " · " + (tr(&"TESTROOM_ONLY_A") if not has_two_versions() else tr(&"TESTROOM_HEARS_B" if get_version() == "b" else &"TESTROOM_HEARS_A"))
	return tr(&"TESTROOM_SOUND_NOW").format({"music": (String(piece.id) if piece != null else "–") + layers, "place": _or_dash(ambience.audition), "sound": _or_dash(get_sound())})


static func _or_dash(id: StringName) -> String:
	return String(id) if id != &"" else "–"


func _play() -> void:
	if _sound >= 0:
		EventBus.sfx_requested.emit(get_sound())
