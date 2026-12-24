class_name BerryBush
extends StaticBody2D
## Night Berry bush in the Ash Forest (R3). Interacting picks it once per run: its berries drop as
## pickups around it (the bag rules apply as for any pickup) and the bush turns bare.

const PICKUP_SCENE: PackedScene = preload("res://scenes/items/pickup.tscn")
const DROP_SCATTER: float = 10.0
## A9: drawn art (the exported textures are the placeholders of "Tạm").
const PICKED_ART: String = "res://assets/environments/forest/env_berry_bush_picked.png"
const FULL_ART: String = "res://assets/environments/forest/env_berry_bush_full.png"

@export var loot: LootEntry
@export var full_texture: Texture2D
@export var picked_texture: Texture2D

var is_picked: bool = false

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

@onready var _sprite: Sprite2D = %Sprite
@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_rng.randomize()
	_interactable.interacted.connect(_on_interacted)
	EventBus.art_style_changed.connect(_refresh.unbind(1))
	_refresh()


## Picks the berries. Returns the number dropped (0 when already picked).
func pick() -> int:
	if is_picked:
		return 0
	is_picked = true
	var amount: int = loot.roll(_rng) if loot != null else 0
	for i: int in amount:
		var pickup: Pickup = PICKUP_SCENE.instantiate() as Pickup
		pickup.item = loot.item
		pickup.count = 1
		var offset: Vector2 = Vector2(_rng.randf_range(-DROP_SCATTER, DROP_SCATTER), _rng.randf_range(4.0, DROP_SCATTER + 4.0))
		var spot: Vector2 = Pickup.clear_spot(get_world_2d().direct_space_state, global_position, global_position + offset, [get_rid()])
		pickup.position = position + (spot - global_position)
		get_parent().add_child.call_deferred(pickup)
	EventBus.sfx_requested.emit(&"berry_pick")
	_refresh()
	return amount


func get_prompt_key() -> StringName:
	return _interactable.prompt_key


func _on_interacted(_actor: Node2D) -> void:
	pick()


func _refresh() -> void:
	var art: Texture2D = ArtStyle.texture(PICKED_ART if is_picked else FULL_ART)
	_sprite.texture = art if art != null else picked_texture if is_picked else full_texture
	_interactable.enabled = not is_picked
	if is_picked:
		EventBus.interactable_unavailable.emit(_interactable)
