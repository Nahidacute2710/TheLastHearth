class_name NameWall
extends WorldProp
## The Name Wall (D1): a board on the tavern's wall. The five names of the Shift Log, dark until
## their owner is relit, and a small flame for every nameless person set free. Opens NameWallPanel.

const BOARD: Vector2 = Vector2(68, 27)
const LIT: Color = Color(1.0, 0.8, 0.42)
const DARK: Color = Color(0.2, 0.13, 0.1)
const MAX_SPARKS: int = 30


func _init() -> void:
	body_size = Vector2.ZERO
	prompt_key = &"PROMPT_NAME_WALL"


func _ready() -> void:
	super()
	interactable.position = Vector2(0, 32)
	GameState.world.changed.connect(_refresh.unbind(2))
	EventBus.skills_changed.connect(_refresh)  # also sent when a game is loaded or started
	_refresh()


## Names burning on the board now.
func lit_count() -> int:
	return WorkerDb.saved().size()


static func relit_count() -> int:
	return GameState.world.get_value(GameState.RELIT_COUNT)


func _refresh() -> void:
	queue_redraw()


func _use(_actor: Node2D) -> void:
	EventBus.name_wall_requested.emit()


func _draw() -> void:
	var from: Vector2 = Vector2(-BOARD.x * 0.5, -BOARD.y * 0.5)
	draw_rect(Rect2(from - Vector2(2, 2), BOARD + Vector2(4, 5)), Color(0.11, 0.07, 0.06))
	draw_rect(Rect2(from, BOARD), Color(0.42, 0.27, 0.17))
	for row: int in 3:
		draw_rect(Rect2(from + Vector2(0, 8 + row * 9), Vector2(BOARD.x, 1)), Color(0.3, 0.19, 0.12))
	draw_rect(Rect2(from, Vector2(BOARD.x, 1)), Color(0.6, 0.42, 0.26))
	for corner: Vector2 in [from + Vector2(2, 2), from + Vector2(BOARD.x - 4, 2), from + Vector2(2, BOARD.y - 4), from + BOARD - Vector2(4, 4)]:
		draw_rect(Rect2(corner, Vector2(2, 2)), Color(0.75, 0.68, 0.55))
	# Five carved names: strokes as wide as the letters, burning once their owner is home.
	for i: int in WorkerDb.IDS.size():
		var saved: bool = WorkerDb.is_saved(WorkerDb.IDS[i])
		var at: Vector2 = from + Vector2(8.0 + (i % 2) * 31.0, 3.0 + (i / 2) * 7.0)
		if i == 4:
			at.x = from.x + 23.0
		var letters: int = String(WorkerDb.IDS[i]).length()
		for letter: int in letters:
			var ink: Color = Vfx.glow(LIT, 1.4) if saved and Vfx.enabled() else (LIT if saved else DARK)
			draw_rect(Rect2(at + Vector2(letter * 4.0, 0), Vector2(1, 4)), ink)
			draw_rect(Rect2(at + Vector2(letter * 4.0 + 1.0, (letter + i) % 3), Vector2(2, 1)), ink)
	for spark: int in mini(relit_count(), MAX_SPARKS):
		draw_rect(Rect2(from + Vector2(4.0 + (spark % 15) * 4.2, BOARD.y - 5.0 + (spark / 15) * 2.0), Vector2(1, 2)), LIT)
