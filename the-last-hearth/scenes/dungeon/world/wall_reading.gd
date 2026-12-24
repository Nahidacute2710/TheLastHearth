class_name WallReading
extends WorldProp
## Something to read or look at in the Vael Ruins (C6): a notice board, portraits, a school slate, a
## scratched wall. E opens its text in the dialogue box; nothing is collected. `needs_fire_eye`: the
## ink only shows while Mắt Lửa burns, before that Maren only sees that something was there.

enum Look { BOOK, BOARD, WALL, ROOT_COAL, HEARTH_WALL }

const ART: PackedStringArray = ["book", "board", "carving", "root_coal", "warm_wall"]
const REVEAL_GROUP: StringName = &"fire_eye_reveal"

@export var text_key: StringName = &""
@export var look: Look = Look.BOOK
@export var needs_fire_eye: bool = false
## World flags given by the first reading (e.g. the crack at the cellar stairs, §9).
@export var grants: PackedStringArray = []

var _revealed: bool = false


func _init() -> void:
	body_size = Vector2.ZERO
	prompt_key = &"PROMPT_READ"


func _ready() -> void:
	super._ready()
	if needs_fire_eye:
		add_to_group(REVEAL_GROUP)


func set_revealed(value: bool) -> void:
	_revealed = value
	queue_redraw()


## Opens `key` as one page of narration.
static func show_text(key: StringName, speaker: StringName = &"") -> void:
	var line: DialogueLine = DialogueLine.new()
	line.text_key = key
	line.speaker_key = speaker
	var page: DialogueData = DialogueData.new()
	page.id = key
	page.lines = [line]
	EventBus.dialogue_requested.emit(page, {}, Callable())


func get_text_key() -> StringName:
	return StringName(String(text_key) + "_HIDDEN") if needs_fire_eye and not _revealed else text_key


func _use(_actor: Node2D) -> void:
	show_text(get_text_key())
	if not grants.is_empty():
		WorldProp.give_grants(grants)


func _draw() -> void:
	if not ArtStyle.draw(self, "res://assets/environments/ruins/env_ruins_%s.png" % ART[look], Vector2(-16, -30)):
		draw_rect(Rect2(-9, -16, 18, 14), Color(0.62, 0.62, 0.66) if look != Look.HEARTH_WALL else Color(0.75, 0.45, 0.25))
		for i: int in 3:
			draw_line(Vector2(-6, -12 + i * 4), Vector2(6, -12 + i * 4), Color(0.3, 0.3, 0.35))
	if _revealed:
		draw_rect(Rect2(-12, -26, 24, 26), Color(1.0, 0.85, 0.35), false, 1.0)
