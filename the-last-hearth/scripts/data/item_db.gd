class_name ItemDB
extends RefCounted
## Item id -> resource path. Saves store ids only; this turns them back into ItemData.
## Every file in data/items/ must be listed here (a test checks it).

const ITEM_PATHS: Dictionary[StringName, String] = {
	&"rusty_pickaxe": "res://data/items/rusty_pickaxe.tres",
	&"cave_mushroom": "res://data/items/cave_mushroom.tres",
	&"mushroom_stew": "res://data/items/mushroom_stew.tres",
	&"ember_coal": "res://data/items/ember_coal.tres",
	&"bat_wing": "res://data/items/bat_wing.tres",
	&"kitchen_cleaver": "res://data/items/kitchen_cleaver.tres",
	&"smith_hammer": "res://data/items/smith_hammer.tres",
}


static func get_item(id: StringName) -> ItemData:
	if not ITEM_PATHS.has(id):
		return null
	return load(ITEM_PATHS[id]) as ItemData


static func has_item(id: StringName) -> bool:
	return ITEM_PATHS.has(id)
