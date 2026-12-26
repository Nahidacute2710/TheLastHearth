extends Control
## Minimal HUD: health pips (top-left; pips from the food buff are drawn in another colour), the
## Cave Mushroom and Ember Coal counts in the bag and (L5) the icon of the dish eaten for this run.
## No words, so nothing to translate.

const PIP_SIZE: Vector2 = Vector2(7.0, 7.0)
const PIP_GAP: float = 2.0
## Lô Art Thử Nghiệm: heart pips drawn for "Đồ họa: Mới" (ASSET-061).
const HEART_ART: String = "res://assets/ui/hud/ui_heart_%s.png"
const FULL_COLOR: Color = Color(0.85, 0.27, 0.2)
const EMPTY_COLOR: Color = Color(0.2, 0.16, 0.16)
const BUFF_COLOR: Color = Color(0.95, 0.7, 0.25)
const BUFF_EMPTY_COLOR: Color = Color(0.3, 0.24, 0.12)
const ROPE_COLOR: Color = Color(0.93, 0.76, 0.45)
const OUTLINE_COLOR: Color = Color(0.0862745, 0.0784314, 0.109804)

## Item counted next to the icon (Cave Mushroom in the MVP).
@export var tracked_item: ItemData
## Second counted item (Ember Coal, VS-E1).
@export var coal_item: ItemData

var current_health: int = 0
var max_health: int = 0
## How many of the last pips come from the food buff.
var buff_pips: int = 0
var heart_shards: int = 0
var lifeline: bool = false

@onready var _item_icon: TextureRect = %ItemIcon
@onready var _item_count: Label = %ItemCount
@onready var _coal_icon: TextureRect = %CoalIcon
@onready var _coal_count: Label = %CoalCount
@onready var _food_icon: TextureRect = %FoodIcon


func _ready() -> void:
	EventBus.player_health_changed.connect(_on_player_health_changed)
	EventBus.max_health_buff_changed.connect(_on_buff_changed)
	EventBus.heart_shard_changed.connect(_on_shards_changed)
	EventBus.level_changed.connect(func(_id: StringName) -> void: _on_shards_changed(0))
	ArtStyle.watch(self)
	EventBus.art_style_changed.connect(func(_on: bool) -> void: _refresh_icons())
	buff_pips = GameState.max_health_buff
	EventBus.food_buff_changed.connect(_on_food_buff_changed)
	_on_food_buff_changed(GameState.food_buff)
	GameState.bag.changed.connect(_refresh_item_count)
	GameState.world.changed.connect(func(_id: StringName, _value: int) -> void: _refresh_lifeline())
	EventBus.level_changed.connect(func(_id: StringName) -> void: _refresh_lifeline())
	EventBus.skills_changed.connect(_refresh_lifeline)  # also sent when a game is loaded or started
	_refresh_lifeline()
	_refresh_icons()
	_refresh_item_count()


## Item icons follow "Đồ họa: Mới / Tạm" (ArtStyle swaps ItemData.icon).
func _refresh_icons() -> void:
	_item_icon.texture = tracked_item.icon if tracked_item != null else null
	_coal_icon.texture = coal_item.icon if coal_item != null else null
	_on_food_buff_changed(GameState.food_buff)


func get_item_count_text() -> String:
	return _item_count.text


func get_coal_count_text() -> String:
	return _coal_count.text


## Id of the dish shown as this run's food buff (&"" = none shown).
func get_food_icon_id() -> StringName:
	return _food_icon.get_meta(&"item_id", &"") if _food_icon.visible else &""


func _on_food_buff_changed(item: ItemData) -> void:
	_food_icon.visible = item != null
	queue_redraw()
	_food_icon.texture = item.icon if item != null else null
	_food_icon.set_meta(&"item_id", item.id if item != null else &"")


## D5: a soft dark plate behind the corner, so that hearts and numbers read on shelves and bottles.
func _draw_plate() -> void:
	var wide: float = maxf(max_health * (PIP_SIZE.x + PIP_GAP) + (12.0 if heart_shards > 0 or lifeline else 0.0), 94.0 if _food_icon.visible else 78.0)
	draw_style_box(HudPlate.style(), Rect2(Vector2(-5, -4), Vector2(wide + 8.0, 38.0)))


func _draw() -> void:
	_draw_plate()
	for i: int in max_health:
		var rect: Rect2 = Rect2(Vector2(i * (PIP_SIZE.x + PIP_GAP), 0.0), PIP_SIZE)
		var is_buff: bool = i >= max_health - buff_pips
		var state: String = ("buff" if is_buff else "full") if i < current_health else ("buff_empty" if is_buff else "empty")
		if ArtStyle.draw(self, HEART_ART % state, rect.position - Vector2.ONE):
			continue
		draw_rect(rect.grow(1.0), OUTLINE_COLOR)
		if i < current_health:
			draw_rect(rect, BUFF_COLOR if is_buff else FULL_COLOR)
		else:
			draw_rect(rect, BUFF_EMPTY_COLOR if is_buff else EMPTY_COLOR)
	if lifeline:
		_draw_lifeline(Vector2(max_health * (PIP_SIZE.x + PIP_GAP) + (18.0 if heart_shards > 0 else 8.0), PIP_SIZE.y * 0.5))
	if heart_shards > 0:
		var at: Vector2 = Vector2(max_health * (PIP_SIZE.x + PIP_GAP) + PIP_SIZE.x * 0.5, PIP_SIZE.y * 0.5)
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -4), at + Vector2(3, 0), at + Vector2(0, 4), at + Vector2(-3, 0)]), OUTLINE_COLOR)
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -3), at + Vector2(2, 0), at + Vector2(0, 3), at + Vector2(-2, 0)]), Enemy.MEMORY_COLOR)


## D4: the lifeline lent for one room, a knot of rope after the hearts while Maren is under way.
func shows_lifeline() -> bool:
	return lifeline


func _refresh_lifeline() -> void:
	var tied: bool = RoadAdvice.lifeline_room() != &""
	if tied != lifeline:
		lifeline = tied
		queue_redraw()


func _draw_lifeline(at: Vector2) -> void:
	for step: Array in [[OUTLINE_COLOR, 4.0], [ROPE_COLOR, 2.0]]:
		draw_arc(at, 3.0, 0.0, TAU, 12, step[0], step[1])
		draw_line(at + Vector2(-2, 3), at + Vector2(-4, 7), step[0], step[1])
		draw_line(at + Vector2(2, 3), at + Vector2(4, 7), step[0], step[1])


## D1: half a heart gathered from freed people, after the last heart.
func _on_shards_changed(shards: int) -> void:
	heart_shards = shards
	queue_redraw()


func _refresh_item_count() -> void:
	var amount: int = GameState.bag.count_of(tracked_item) if tracked_item != null else 0
	_item_count.text = "×%d" % amount
	var coal: int = GameState.bag.count_of(coal_item) if coal_item != null else 0
	_coal_count.text = "×%d" % coal


func _on_player_health_changed(current: int, maximum: int) -> void:
	current_health = current
	max_health = maximum
	queue_redraw()


func _on_buff_changed(amount: int) -> void:
	buff_pips = amount
	queue_redraw()
