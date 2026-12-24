class_name StoryNote
extends WorldProp
## A story item lying on a fixed floor (C2): a shift-log page, a Vael carving, a memory fragment.
## Picking it up sets its world flag (never lost on death) and toasts its title; C4 adds the reading
## (Memory Book, C4.3: the tavern lectern sparkles; a Memory Fragment opens the book at once).
## Drawn as a torn page with a red seal (a plain pale page with "Tạm").

@export var title_key: StringName = &""
## Also given on pickup (e.g. "skill:fire_eye" for a Tàn Lửa lying with the note).
@export var grants: PackedStringArray = []
## C6: lies there only once this world flag is set (a memory freed by a puzzle). &"" = always.
@export var needs_flag: StringName = &""


func _init() -> void:
	body_size = Vector2.ZERO
	prompt_key = &"PROMPT_PICK_UP"


func _ready() -> void:
	super._ready()
	if needs_flag != &"" and not GameState.world.has(needs_flag):
		GameState.world.changed.connect(_on_world_changed)


func is_there() -> bool:
	return not is_done() and (needs_flag == &"" or GameState.world.has(needs_flag))


func _on_world_changed(id: StringName, _value: int) -> void:
	if id == needs_flag:
		_restore()


func _restore() -> void:
	visible = is_there()
	set_usable(is_there())


func _use(_actor: Node2D) -> void:
	if not is_there():
		return
	EventBus.toast_requested.emit(tr(&"TOAST_STORY_FOUND") % tr(title_key))
	EventBus.sfx_requested.emit(&"pickup")
	WorldProp.give_grants(grants)
	mark_done()
	GameState.world.set_flag(Unlocks.NEW_STORY)
	if String(flag_id).begins_with("mem_"):
		EventBus.memory_book_requested.emit.call_deferred(String(flag_id))


func _draw() -> void:
	if ArtStyle.draw(self, "res://assets/environments/world/env_story_note.png", Vector2(-8, -11)):
		return
	draw_rect(Rect2(-5, -7, 10, 12), Color(0.85, 0.8, 0.65))
	draw_line(Vector2(-3, -3), Vector2(3, -3), Color(0.4, 0.35, 0.3))
	draw_line(Vector2(-3, 0), Vector2(3, 0), Color(0.4, 0.35, 0.3))
