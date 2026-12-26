class_name MusicTable
extends Resource
## D5: which music plays where (data/audio/music/). Two tables: music_demo.tres is in every build,
## music_story.tres holds everything heard after the demo and is left out of the demo build.
## Finds pieces; MusicDirector plays them.

const PATHS: Array[String] = ["res://data/audio/music/music_demo.tres", "res://data/audio/music/music_story.tres"]
## What a place sounds like by itself, declared the same way.
const AMBIENCE_PATHS: Array[String] = ["res://data/audio/music/ambience_demo.tres", "res://data/audio/music/ambience_story.tres"]
const ANY_BOSS: StringName = &"*"

@export var tracks: Array[MusicTrack] = []


## Both tables as one (only those this build has).
static func load_all(paths: Array[String] = PATHS) -> MusicTable:
	var all: MusicTable = MusicTable.new()
	for path: String in paths:
		if ResourceLoader.exists(path):
			all.tracks.append_array((load(path) as MusicTable).tracks)
	return all


func find(id: StringName) -> MusicTrack:
	for track: MusicTrack in tracks:
		if track.id == id:
			return track
	return null


func for_level(level_id: StringName, night: bool) -> MusicTrack:
	var found: MusicTrack = null
	for track: MusicTrack in tracks:
		if track.levels.has(level_id) and (track.at_night == night or found == null):
			found = track
			if track.at_night == night:
				break
	return found


func for_boss(name_key: StringName) -> MusicTrack:
	var shared: MusicTrack = null
	for track: MusicTrack in tracks:
		if track.bosses.has(name_key):
			return track
		if track.bosses.has(ANY_BOSS):
			shared = track
	return shared
