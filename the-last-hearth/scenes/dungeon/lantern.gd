class_name Lantern
extends StaticBody2D
## Lantern standing in an Ash Forest room (R1). Lighting it costs Ember Coal from the bag; then the
## whole room stays lit for the rest of the run (the level listens to `lit`). Always drawn above
## the fog so it can be found in the dark.

signal lit
## C5: put out by the Ash Antler.
signal snuffed

const EMBER_COAL: ItemData = preload("res://data/items/ember_coal.tres")
## A9: drawn art (the exported textures are the placeholders of "Tạm").
const LIT_ART: String = "res://assets/environments/forest/env_forest_lantern_lit.png"
const UNLIT_ART: String = "res://assets/environments/forest/env_forest_lantern_unlit.png"

@export var coal_cost: int = 1
@export var unlit_texture: Texture2D
@export var lit_texture: Texture2D

var is_lit: bool = false

@onready var _sprite: Sprite2D = %Sprite
@onready var _glow: Sprite2D = %Glow
@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	add_to_group(&"lanterns")
	add_to_group(AshWisp.CALLING_LIGHTS)
	z_index = AshFog.ABOVE_FOG_Z
	Vfx.make_emissive(self)
	LightPool.attach(self, Vector2(0, -10), 46.0, Vfx.FIRE_YELLOW, 0.55, func() -> bool: return is_lit)
	_interactable.interacted.connect(_on_interacted)
	EventBus.art_style_changed.connect(_refresh.unbind(1))
	_refresh()


## Lights it (taking the coal from the bag unless `free`). Returns false when it cannot.
func light(free: bool = false) -> bool:
	if is_lit:
		return false
	if not free:
		if GameState.bag.count_of(EMBER_COAL) < coal_cost:
			return false
		GameState.bag.remove(EMBER_COAL, coal_cost)
	is_lit = true
	_refresh()
	EventBus.sfx_requested.emit(&"hearth_kindle")
	if not free:
		EventBus.fire_lit.emit(global_position)
	lit.emit()
	return true


## C5: the Ash Antler's roar puts it out; it can be lit again (coal or Root Torch).
func snuff() -> bool:
	if not is_lit:
		return false
	is_lit = false
	_refresh()
	EventBus.sfx_requested.emit(&"lantern_snuff")
	snuffed.emit()
	return true


func get_prompt_key() -> StringName:
	return _interactable.prompt_key


func _on_interacted(_actor: Node2D) -> void:
	if light():
		EventBus.toast_requested.emit(tr(&"TOAST_LANTERN_LIT"))
	elif not is_lit:
		EventBus.toast_requested.emit(tr(&"TOAST_LANTERN_NEED_COAL"))


func _refresh() -> void:
	var art: Texture2D = ArtStyle.texture(LIT_ART if is_lit else UNLIT_ART)
	_sprite.texture = art if art != null else lit_texture if is_lit else unlit_texture
	_glow.visible = is_lit
	_interactable.enabled = not is_lit
	if is_lit:
		EventBus.interactable_unavailable.emit(_interactable)
