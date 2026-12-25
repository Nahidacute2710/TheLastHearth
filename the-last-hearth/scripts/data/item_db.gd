class_name ItemDB
extends RefCounted
## Item id -> resource path. Saves store ids only; this turns them back into ItemData.
## Every file in data/items/ must be listed here (a test checks it).

const ITEM_PATHS: Dictionary[StringName, String] = {
	&"rusty_pickaxe": "res://data/items/rusty_pickaxe.tres",
	&"cave_mushroom": "res://data/items/cave_mushroom.tres",
	&"mushroom_stew": "res://data/items/mushroom_stew.tres",
	&"thin_soup": "res://data/items/thin_soup.tres",
	&"ember_coal": "res://data/items/ember_coal.tres",
	&"bat_wing": "res://data/items/bat_wing.tres",
	&"kitchen_cleaver": "res://data/items/kitchen_cleaver.tres",
	&"smith_hammer": "res://data/items/smith_hammer.tres",
	&"glow_moss": "res://data/items/glow_moss.tres",
	&"bat_wing_skewer": "res://data/items/bat_wing_skewer.tres",
	&"glow_moss_tea": "res://data/items/glow_moss_tea.tres",
	&"moss_cake": "res://data/items/moss_cake.tres",
	&"ember_hotpot": "res://data/items/ember_hotpot.tres",
	&"lost_mail_bag": "res://data/items/lost_mail_bag.tres",
	&"ash_wolf_meat": "res://data/items/ash_wolf_meat.tres",
	&"tree_sap": "res://data/items/tree_sap.tres",
	&"ash_wood": "res://data/items/ash_wood.tres",
	&"night_berry": "res://data/items/night_berry.tres",
	&"night_berry_tart": "res://data/items/night_berry_tart.tres",
	&"sap_glazed_meat": "res://data/items/sap_glazed_meat.tres",
	&"woodcutter_axe": "res://data/items/woodcutter_axe.tres",
	&"smoked_wolf_stew": "res://data/items/smoked_wolf_stew.tres",
	&"ash_road_tin": "res://data/items/ash_road_tin.tres",
	&"ash_rye": "res://data/items/ash_rye.tres",
	&"temple_honey": "res://data/items/temple_honey.tres",
	&"lantern_bread": "res://data/items/lantern_bread.tres",
	&"honey_wine": "res://data/items/honey_wine.tres",
	&"name_soup": "res://data/items/name_soup.tres",
}


static func get_item(id: StringName) -> ItemData:
	if not ITEM_PATHS.has(id):
		return null
	return load(ITEM_PATHS[id]) as ItemData


static func has_item(id: StringName) -> bool:
	return ITEM_PATHS.has(id)
