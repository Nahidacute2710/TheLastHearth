extends Node2D
## Bàn Thờ Lửa (C1): a small stone altar beside the Hearth Flame where Maren chooses the skill of
## each slot. Hidden until the first skill is unlocked. Drawn placeholder (block + flame) until VS-B.

const STONE_COLOR: Color = Color(0.35, 0.32, 0.34)
const STONE_DARK: Color = Color(0.2, 0.18, 0.2)
const FLAME_COLOR: Color = Color(1.0, 0.55, 0.15)
const FLAME_CORE: Color = Color(1.0, 0.85, 0.4)

var _time: float = 0.0

@onready var _interactable: Interactable = $Interactable
@onready var _body_shape: CollisionShape2D = $Body/CollisionShape2D


func _ready() -> void:
	ArtStyle.watch(self)
	Vfx.make_emissive(self)
	LightPool.attach(self, Vector2(0, -20), 56.0, Vfx.FIRE_ORANGE, 0.6)
	_interactable.interacted.connect(_on_interacted)
	var marker: NewMarker = NewMarker.new()
	marker.name = "NewMarker"
	marker.flag = Unlocks.NEW_SKILL
	marker.position = Vector2(0, -26)
	add_child(marker)
	EventBus.skills_changed.connect(_refresh)
	_refresh()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func is_available() -> bool:
	return visible


func get_prompt_key() -> StringName:
	return _interactable.prompt_key


func _refresh() -> void:
	var unlocked: bool = GameState.skills.has_any()
	visible = unlocked
	_interactable.enabled = unlocked
	_body_shape.set_deferred(&"disabled", not unlocked)
	if not unlocked:
		EventBus.interactable_unavailable.emit(_interactable)


func _on_interacted(_actor: Node2D) -> void:
	if visible:
		Unlocks.seen(Unlocks.NEW_SKILL)
		EventBus.skill_altar_requested.emit()


func _draw() -> void:
	if not ArtStyle.draw(self, "res://assets/environments/tavern/env_fire_altar.png", Vector2(-16, -30)):
		draw_rect(Rect2(-8, -10, 16, 10), STONE_COLOR)
		draw_rect(Rect2(-10, -12, 20, 3), STONE_DARK)
	var flame: Texture2D = ArtStyle.texture(ArtStyle.FIRE_ART % (int(_time * ArtStyle.FIRE_FPS) % 4))
	if flame != null:
		draw_texture(flame, Vector2(-8, -30))
		return
	var flicker: float = 1.0 + 0.15 * sin(_time * 9.0)
	draw_circle(Vector2(0, -16), 4.0 * flicker, FLAME_COLOR)
	draw_circle(Vector2(0, -15), 2.0 * flicker, FLAME_CORE)
