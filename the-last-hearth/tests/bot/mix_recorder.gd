extends RefCounted
## D5: records what the player would hear during a bot run, whole and by bus, to WAV files that
## tools/audio/measure_mix.py reads. Needs real time: run the bot WITHOUT --fixed-fps.
##   boss_bot.gd -- target=overseer seed=1 tries=1 record=/tmp/mix/overseer

const BUSES: Array[StringName] = [&"Master", &"Music", &"Blows", &"Warning", &"Ambience"]

var _path: String = ""
var _taps: Dictionary[StringName, AudioEffectRecord] = {}


func start(path: String) -> void:
	_path = path
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	for bus: StringName in BUSES:
		var tap: AudioEffectRecord = AudioEffectRecord.new()
		tap.format = AudioStreamWAV.FORMAT_16_BITS
		AudioServer.add_bus_effect(AudioServer.get_bus_index(bus), tap)
		tap.set_recording_active(true)
		_taps[bus] = tap


func stop() -> void:
	for bus: StringName in _taps:
		_taps[bus].set_recording_active(false)
		var sound: AudioStreamWAV = _taps[bus].get_recording()
		if sound != null:
			sound.save_to_wav("%s_%s.wav" % [_path, String(bus).to_lower()])
