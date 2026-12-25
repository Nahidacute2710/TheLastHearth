class_name WeaponBranchLook
extends RefCounted
## D2 (COMBAT_V2.md §8.6): what a forge branch looks like: its own icon and the colour of its edge
## (slash trails, thrown pickaxe, knives and axe). Looks only.

const ICON: String = "res://assets/items/itm_%s.png"
const TINTS: Dictionary[StringName, Color] = {
	&"ember_tip": Color(1.0, 0.45, 0.15),
	&"anchor": Color(0.62, 0.74, 0.85),
	&"five_blades": Color(1.0, 0.98, 0.9),
	&"shadow_blade": Color(0.52, 0.5, 0.85),
	&"furnace_hammer": Color(1.0, 0.55, 0.2),
	&"ringing_hammer": Color(0.95, 0.92, 0.75),
	&"wind_axe": Color(0.75, 0.95, 1.0),
	&"beat_axe": Color(0.95, 0.3, 0.28),
}


## Icon of `weapon` as Maren has it now.
static func icon(weapon: WeaponData) -> Texture2D:
	if weapon == null:
		return null
	var branch: StringName = GameState.get_weapon_branch(weapon)
	var own: Texture2D = ArtStyle.texture(ICON % branch) if branch != &"" else null
	return own if own != null else weapon.icon


static func has_tint(branch: StringName) -> bool:
	return TINTS.has(branch)


## Edge colour of `branch`, or `plain` without one.
static func tint(branch: StringName, plain: Color) -> Color:
	return TINTS.get(branch, plain)
