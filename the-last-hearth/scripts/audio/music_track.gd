class_name MusicTrack
extends Resource
## D5: one piece of music, as the music table declares it. To replace a piece (a composer's version), put
## the new OGG in assets/audio/music/ and change the path here: no code knows a file name.
## `calm` always plays. `fight` is optional: a second layer of exactly the same length laid over `calm`
## when Maren fights (areas) or when a boss is past its first phase mark (bosses).

## Name of the piece. Code asks for a piece by this id only where the story does (EventBus.music_requested).
@export var id: StringName = &""
@export_file("*.ogg") var calm: String = ""
@export_file("*.ogg") var fight: String = ""
@export var volume_db: float = 0.0
@export var loop: bool = true
## When a piece that does not loop is over: the piece that follows (&"" = silence).
@export var then: StringName = &""
## SceneRouter level ids where the piece plays by itself.
@export var levels: Array[StringName] = []
## Only once the day's guests are served (TavernNight).
@export var at_night: bool = false
## Name keys (EventBus.boss_fight_started) of the bosses it belongs to; "*" = every boss without one.
@export var bosses: Array[StringName] = []
## Silence is part of the music: after `play_time` seconds the calm layer rests for `rest_time` (0 = never).
@export var play_time: float = 0.0
@export var rest_time: float = 0.0
## Seconds the piece needs to come in.
@export var fade_in: float = 1.5
## > 0: the piece before is gone within this time and only then this one begins, on its first beat. For two
## pieces of the same fight in different keys or tempi (D7.1: the Breath).
@export var hush: float = 0.0
## Which version this is, when the test room has another (D7.1: Thanh chose; music_version_b.tres holds
## the ones the game does not play, named <id>_a or <id>_b).
@export_enum("a", "b") var version: String = "a"


func has_fight_layer() -> bool:
	return fight != ""


## The files that are really there (the demo build leaves out what is only heard later).
func is_available() -> bool:
	return calm != "" and ResourceLoader.exists(calm)
