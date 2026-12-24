class_name MemoryBookStand
extends WorldProp
## The Memory Book on its lectern in the tavern (C4.3): appears with the first story item found
## (UNLOCKS.md §1), sparkles while a new page waits, opens the MemoryBookPanel.

const BOOK: StoryBook = preload("res://data/story/story_book.tres")


func _init() -> void:
	body_size = Vector2(14, 8)
	prompt_key = &"PROMPT_READ_BOOK"


func _ready() -> void:
	super()
	var marker: NewMarker = NewMarker.new()
	marker.name = "NewMarker"
	marker.flag = Unlocks.NEW_STORY
	marker.position = Vector2(0, -26)
	add_child(marker)
	GameState.world.changed.connect(_refresh.unbind(2))
	_refresh()


func is_available() -> bool:
	return visible


func _restore() -> void:
	_refresh()


func _refresh() -> void:
	var known: bool = not BOOK.found().is_empty()
	visible = known
	set_usable(known)
	set_solid(known)


func _use(_actor: Node2D) -> void:
	if not visible:
		return
	Unlocks.seen(Unlocks.NEW_STORY)
	EventBus.memory_book_requested.emit("")


func _draw() -> void:
	if ArtStyle.draw(self, "res://assets/environments/tavern/env_lectern.png", Vector2(-16, -29)):
		return
	draw_rect(Rect2(-6, -10, 12, 10), Color(0.35, 0.25, 0.18))
	draw_rect(Rect2(-8, -16, 16, 6), Color(0.6, 0.5, 0.35))
	draw_line(Vector2(0, -16), Vector2(0, -10), Color(0.3, 0.22, 0.15))
