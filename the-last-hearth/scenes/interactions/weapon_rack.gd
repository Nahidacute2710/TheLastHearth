extends Node2D
## Weapon rack in the tavern (L3). Holds every weapon; each hangs here while it is not carried
## (dark = not bought yet). With nothing owned, interacting takes the first, free weapon (the Pickaxe);
## after that it opens the WeaponPanel to buy weapons and choose the one to carry.

const SLOT_GAP: float = 12.0
const SLOT_Y: float = -12.0
const NOT_OWNED_TINT: Color = Color(0.5, 0.5, 0.56)

@export var weapons: Array[WeaponData] = []

var _sprites: Dictionary[StringName, Sprite2D] = {}

@onready var _slots: Node2D = $Slots
@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_interactable.interacted.connect(_on_interacted)
	EventBus.weapon_equipped.connect(_on_weapon_equipped)
	if weapons.is_empty():
		push_warning("WeaponRack has no weapons assigned.")
	for i: int in weapons.size():
		var sprite: Sprite2D = Sprite2D.new()
		sprite.texture = weapons[i].icon
		sprite.position = Vector2((i - (weapons.size() - 1) * 0.5) * SLOT_GAP, SLOT_Y)
		_slots.add_child(sprite)
		_sprites[weapons[i].id] = sprite
	_refresh()


## True when the weapon hangs on the rack (not carried).
func is_on_rack(id: StringName) -> bool:
	return _sprites.has(id) and _sprites[id].visible


func is_shown_as_owned(id: StringName) -> bool:
	return _sprites.has(id) and _sprites[id].modulate == Color.WHITE


func get_prompt_key() -> StringName:
	return _interactable.prompt_key


func _takes_free_weapon() -> bool:
	return GameState.owned_weapons.is_empty() and not weapons.is_empty() and weapons[0].price == 0


func _on_interacted(_actor: Node2D) -> void:
	if weapons.is_empty():
		return
	if _takes_free_weapon():
		GameState.equip_weapon(weapons[0])
		EventBus.sfx_requested.emit(&"pickup")
		return
	EventBus.weapon_rack_requested.emit(weapons)


func _refresh() -> void:
	for weapon: WeaponData in weapons:
		var sprite: Sprite2D = _sprites[weapon.id]
		sprite.visible = GameState.equipped_weapon != weapon
		sprite.modulate = Color.WHITE if GameState.owns_weapon(weapon.id) else NOT_OWNED_TINT
	_interactable.prompt_key = &"PROMPT_TAKE_PICKAXE" if _takes_free_weapon() else &"PROMPT_WEAPON_RACK"


func _on_weapon_equipped(_weapon: WeaponData) -> void:
	_refresh()
