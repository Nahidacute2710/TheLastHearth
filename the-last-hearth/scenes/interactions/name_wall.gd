class_name NameWall
extends WorldProp
## The Name Wall (D1): a board on the tavern's wall. The names of those who went down, dark until
## their owner is relit, and a small flame for every nameless person set free. Opens NameWallPanel.

const ART: String = "res://assets/environments/tavern/env_name_wall.png"
const ART_SIZE: Vector2 = Vector2(76, 40)
const BOARD: Vector2 = Vector2(68, 27)
const LIT: Color = Color(1.0, 0.8, 0.42)
const DARK: Color = Color(0.2, 0.13, 0.1)
const MAX_SPARKS: int = 30
const COLUMNS: int = 3
const SCRIBE_FLAG: StringName = &"miniboss_t2_12"
const LIBRARIAN_FLAG: StringName = &"miniboss_v4_12"
const PAGES_SEEN: StringName = &"name_wall_pages"
## Where the pages are pinned, from the middle of the board.
const PAGE_SPOTS: Array[Vector2] = [
	Vector2(-41, -8), Vector2(42, -5), Vector2(-42, 6), Vector2(40, 8), Vector2(-49, -2), Vector2(50, 2),
	Vector2(-50, 9), Vector2(49, -10), Vector2(-46, -14), Vector2(56, 7), Vector2(-57, 4), Vector2(57, -6),
]


func _init() -> void:
	body_size = Vector2.ZERO
	prompt_key = &"PROMPT_NAME_WALL"


func _ready() -> void:
	super()
	interactable.position = Vector2(0, 32)
	GameState.world.changed.connect(_refresh.unbind(2))
	EventBus.skills_changed.connect(_refresh)  # also sent when a game is loaded or started
	_refresh()
	_welcome_pages.call_deferred()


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
	if not ArtStyle.draw(self, ART, (-ART_SIZE * 0.5).round()):
		draw_rect(Rect2(from - Vector2(2, 2), BOARD + Vector2(4, 5)), Color(0.11, 0.07, 0.06))
		draw_rect(Rect2(from, BOARD), Color(0.42, 0.27, 0.17))
	# Carved names in three columns: strokes as wide as the letters, burning once their owner is home.
	var people: Array[WorkerData] = WorkerDb.on_the_wall()
	for i: int in people.size():
		var id: String = people[i].id
		var saved: bool = WorkerDb.is_saved(people[i].id)
		var at: Vector2 = from + Vector2(3.0 + (i % COLUMNS) * 22.0, 2.0 + (i / COLUMNS) * 5.0)
		var ink: Color = Vfx.glow(LIT, 1.4) if saved and Vfx.enabled() else (LIT if saved else DARK)
		for letter: int in id.length():
			draw_rect(Rect2(at + Vector2(letter * 3.0, 0), Vector2(1, 4)), ink)
			draw_rect(Rect2(at + Vector2(letter * 3.0 + 1.0, (letter + i) % 3), Vector2(1, 1)), ink)
	for spark: int in mini(relit_count(), MAX_SPARKS):
		draw_rect(Rect2(from + Vector2(4.0 + (spark % 15) * 4.2, BOARD.y - 5.0 + (spark / 15) * 2.0), Vector2(1, 2)), LIT)
	for i: int in PAGE_SPOTS.size() * page_count() / 2:
		draw_set_transform(PAGE_SPOTS[i], 0.12 * ((i * 5) % 7 - 3))
		draw_rect(Rect2(-3, -4, 6, 8), Color(0.93, 0.9, 0.82))
		draw_rect(Rect2(-2, -1, 4, 1), Vfx.glow(Vfx.EMBER_RED, 1.2) if Vfx.enabled() else Vfx.EMBER_RED)
		draw_rect(Rect2(-1, -4, 1, 1), LIT)
	draw_set_transform(Vector2.ZERO)


## D3: how many of the two keepers of names in Vael have let theirs go (0-2): the Name Scribe's book
## and the Blind Librarian's cards. Their pages hang around the board.
static func page_count() -> int:
	return int(GameState.world.has(SCRIBE_FLAG)) + int(GameState.world.has(LIBRARIAN_FLAG))


## The first evening after the names were let go, they come in over the hall and settle on the board.
func _welcome_pages() -> void:
	if GameState.world.get_value(PAGES_SEEN) >= page_count():
		return
	GameState.world.set_flag(PAGES_SEEN, page_count())
	FreedPages.settle(self, 14)
	EventBus.toast_requested.emit(tr(&"TOAST_PAGES_HOME"))
	EventBus.sfx_requested.emit(&"hearth_kindle")
