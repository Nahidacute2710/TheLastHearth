class_name HeldWeapon
extends Sprite2D
## D7: the weapon in Maren's hand, drawn over (or behind) her rigged pictures. Her SpriteFrames carry
## where the hand is in every frame (metadata "holds": x, y, angle, flags; tools/pixel_art/
## draw_maren_rig.py); the weapon has one sheet per forge step, turned to 32 directions
## (draw_held_weapons.py). A picture only: the hitbox belongs to PlayerAttack.

const SHEET: String = "res://assets/items/held/held_%s_%d.png"
const LOOKS: int = 5
const TURNS: int = 32
const COLUMNS: int = 8
## Flags of a hold.
const IN_FRONT: int = 1
const SHOWN: int = 2
const EDGE_BACK: int = 4
## How a weapon hangs in a resting hand (degrees; the pictures carry one angle for all).
const CARRY: Dictionary[StringName, float] = {&"rusty_pickaxe": 58.0, &"kitchen_cleaver": 40.0, &"smith_hammer": 66.0, &"woodcutter_axe": 52.0}
const TEMPERED: Color = Color(1.35, 1.12, 0.9)

static var _sheets: Dictionary[StringName, Texture2D] = {}

var _art: SpriteAnimator = null


func _init() -> void:
	name = "HeldWeapon"
	hframes = COLUMNS
	vframes = TURNS / COLUMNS
	use_parent_material = true
	visible = false


func _ready() -> void:
	_art = get_parent() as SpriteAnimator
	_art.frame_changed.connect(place)
	_art.animation_changed.connect(place)
	# Read while the level loads, not at the first swap in a fight (TECH-015).
	for weapon: StringName in CARRY:
		for look: int in LOOKS:
			sheet(weapon, look)


static func sheet(weapon: StringName, look: int) -> Texture2D:
	var key: StringName = StringName("%s_%d" % [weapon, look])
	if not _sheets.has(key):
		var path: String = SHEET % [weapon, look]
		_sheets[key] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _sheets[key]


## 0 as found, 1 forged once, 2 forged further, 3 and 4 the two branches.
static func look_of(weapon: WeaponData) -> int:
	if weapon == null:
		return 0
	var branch: int = weapon.branches.find(GameState.get_weapon_branch(weapon))
	return 3 + branch if branch >= 0 else mini(GameState.get_weapon_level(weapon.id), 2)


## Puts the weapon where the hand of the shown frame is.
func place() -> void:
	var weapon: WeaponData = GameState.get_active_weapon()
	var spot: PackedInt32Array = _hold()
	if spot.is_empty() or weapon == null or not CARRY.has(weapon.id) or spot[3] & SHOWN == 0 or not _wanted():
		visible = false
		return
	texture = sheet(weapon.id, look_of(weapon))
	visible = texture != null
	if not visible:
		return
	var angle: float = float(spot[2])
	if String(_art.animation).begins_with("idle"):
		angle = CARRY[weapon.id] if not String(_art.animation).ends_with("down") else 180.0 - CARRY[weapon.id]
	var back: bool = spot[3] & EDGE_BACK != 0
	frame = posmod(roundi((-angle if back else angle) / 360.0 * TURNS), TURNS)
	flip_v = back
	flip_h = _art.flip_h
	show_behind_parent = spot[3] & IN_FRONT == 0
	var size: Vector2 = _art.sprite_frames.get_frame_texture(_art.animation, _art.frame).get_size()
	var at: Vector2 = Vector2(spot[0], spot[1]) - size * 0.5
	position = _art.offset + Vector2(-at.x if _art.flip_h else at.x, at.y)
	self_modulate = TEMPERED if GameState.is_weapon_tempered(weapon.id) else Color.WHITE


func _hold() -> PackedInt32Array:
	if _art == null or _art.sprite_frames == null or not _art.sprite_frames.has_meta(&"holds"):
		return PackedInt32Array()
	var all: PackedInt32Array = (_art.sprite_frames.get_meta(&"holds") as Dictionary).get(String(_art.animation), PackedInt32Array())
	var first: int = _art.frame * 4
	return all.slice(first, first + 4) if first + 4 <= all.size() else PackedInt32Array()


## At home she carries nothing unless she swings; out there not while it flies.
func _wanted() -> bool:
	var player: Player = _art.get_player()
	if player == null:
		return false
	var attack: PlayerAttack = player.get_attack()
	if attack.get_special() != null and attack.get_special().is_weapon_away():
		return false
	return SceneRouter.in_expedition() or attack.is_swinging() or attack.is_charging() or player.get_guard().is_up()
