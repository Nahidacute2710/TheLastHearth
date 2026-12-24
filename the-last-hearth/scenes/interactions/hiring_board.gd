class_name HiringBoard
extends WorldProp
## The Hiring Board by the tavern door (Lô Nhân Viên): hidden until the Iron Key is found (full
## build only), sparkles until first read, opens the StaffPanel. Placeholder drawing until VS-B.


func _init() -> void:
	body_size = Vector2(18, 6)
	prompt_key = &"PROMPT_STAFF_BOARD"


func _ready() -> void:
	super()
	var marker: NewMarker = NewMarker.new()
	marker.name = "NewMarker"
	marker.flag = Unlocks.NEW_STAFF
	marker.position = Vector2(0, -30)
	add_child(marker)
	GameState.world.changed.connect(_refresh.unbind(2))
	EventBus.skills_changed.connect(_refresh)  # also sent when a game is loaded or started
	_refresh()


func is_available() -> bool:
	return visible


func _restore() -> void:
	_refresh()


func _refresh() -> void:
	var open: bool = GameState.is_staff_unlocked()
	visible = open
	set_usable(open)
	set_solid(open)


func _use(_actor: Node2D) -> void:
	if not visible:
		return
	Unlocks.seen(Unlocks.NEW_STAFF)
	GameState.world.set_flag(GameState.STAFF_BOARD_SEEN_FLAG)
	EventBus.staff_panel_requested.emit()


func _draw() -> void:
	if ArtStyle.draw(self, "res://assets/environments/tavern/env_hiring_board.png", Vector2(-16, -29)):
		return
	draw_rect(Rect2(-1, -10, 2, 10), Color(0.3, 0.22, 0.15))
	draw_rect(Rect2(-10, -24, 20, 14), Color(0.45, 0.33, 0.2))
	for i: int in 3:
		draw_rect(Rect2(-8 + i * 6, -22 + (i % 2), 5, 7), Color(0.88, 0.84, 0.72))
