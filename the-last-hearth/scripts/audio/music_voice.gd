class_name MusicVoice
extends AudioStreamPlayer
## D5: one piece while it sounds: its two layers side by side, sample for sample, each with its own
## volume that glides. MusicDirector keeps two or three of these alive while pieces cross over.

const SILENT_DB: float = -60.0

var track: MusicTrack = null
## 0..1: where the whole piece, the calm layer and the fight layer are going.
var goal: float = 0.0
var calm_goal: float = 1.0
var fight_goal: float = 0.0
## Seconds for a full glide of the piece itself.
var fade: float = 1.5
## Seconds until it begins (MusicTrack.hush).
var wait: float = 0.0

var _share: float = 0.0
var _calm: float = 1.0
var _fight: float = 0.0
var _layers: AudioStreamSynchronized = null


func setup(new_track: MusicTrack) -> void:
	track = new_track
	_layers = AudioStreamSynchronized.new()
	var files: Array[String] = [track.calm]
	if track.has_fight_layer():
		files.append(track.fight)
	_layers.stream_count = files.size()
	for index: int in files.size():
		var ogg: AudioStreamOggVorbis = load(files[index]) as AudioStreamOggVorbis
		if ogg == null:
			push_error("MusicVoice: %s of piece '%s' cannot be played." % [files[index], track.id])
			continue
		ogg.loop = track.loop
		_layers.set_sync_stream(index, ogg)
	stream = _layers
	fade = track.fade_in
	_apply(0.0)


func layer_count() -> int:
	return _layers.stream_count if _layers != null else 0


## What the player hears of it now, 0..1 (tests, the sound page of the test room).
func get_share() -> float:
	return _share


func get_fight_share() -> float:
	return _fight


func get_calm_share() -> float:
	return _calm


func is_over() -> bool:
	return goal <= 0.0 and _share <= 0.0


## `calm_pace`/`fight_pace`: seconds of a full glide of the layers. `trim`: dB on top (ducking).
func advance(delta: float, calm_pace: float, fight_pace: float, trim: float) -> void:
	if wait > 0.0 and goal > 0.0:
		wait -= delta
		if wait > 0.0:
			return
		play()
	_share = move_toward(_share, goal, delta / maxf(fade, 0.05))
	_calm = move_toward(_calm, calm_goal, delta / maxf(calm_pace, 0.05))
	_fight = move_toward(_fight, fight_goal, delta / maxf(fight_pace, 0.05))
	_apply(trim)


func _apply(trim: float) -> void:
	volume_db = _to_db(_share) + track.volume_db + trim
	if _layers == null:
		return
	_layers.set_sync_stream_volume(0, _to_db(_calm))
	if _layers.stream_count > 1:
		_layers.set_sync_stream_volume(1, _to_db(_fight))


## Equal steps of power: two crossing pieces never leave a hole or a hump.
static func _to_db(share: float) -> float:
	return maxf(linear_to_db(sin(clampf(share, 0.0, 1.0) * PI * 0.5)), SILENT_DB)
