class_name AchievementData
extends Resource
## One achievement (D6). `condition` is read by Achievements.is_met(): "<what>:<value>", or "event:<id>"
## for something that happens in a moment and leaves nothing behind in the save.

@export var id: StringName = &""
@export var condition: String = ""
@export var icon: Texture2D = null
## Can be earned inside the demo. The demo does not even name the others.
@export var in_demo: bool = false
## The name shows from the start, what to do only once it is done.
@export var secret: bool = false


func name_key() -> StringName:
	return StringName("ACH_%s_NAME" % String(id).to_upper())


func text_key() -> StringName:
	return StringName("ACH_%s_TEXT" % String(id).to_upper())
