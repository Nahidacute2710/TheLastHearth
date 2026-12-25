class_name ThinSoup
extends RefCounted
## D2.1 (BUG-022): on a morning when the shelves cannot make a single dish, one bowl of Thin Soup is
## waiting: free, weak, for Maren only. A run of bad trips always leaves her something to go down on.
## Called by GameState.advance_day(); `gs` is the GameState autoload.

const SOUP: StringName = &"thin_soup"
## Every dish of the stove (a test compares it with the cooking station).
const RECIPES: Array[RecipeData] = [
	preload("res://data/recipes/mushroom_stew.tres"), preload("res://data/recipes/bat_wing_skewer.tres"),
	preload("res://data/recipes/glow_moss_tea.tres"), preload("res://data/recipes/moss_cake.tres"),
	preload("res://data/recipes/ember_hotpot.tres"), preload("res://data/recipes/night_berry_tart.tres"),
	preload("res://data/recipes/sap_glazed_meat.tres"), preload("res://data/recipes/smoked_wolf_stew.tres"),
	preload("res://data/recipes/lantern_bread.tres"), preload("res://data/recipes/honey_wine.tres"),
	preload("res://data/recipes/name_soup.tres"),
]


static func can_cook_something(stash: Inventory) -> bool:
	for recipe: RecipeData in RECIPES:
		if recipe.is_offered() and recipe.can_cook(stash):
			return true
	return false


## Puts one bowl on the shelf when nothing can be cooked. Never a second one. True when it did.
static func morning(gs: Node) -> bool:
	var soup: ItemData = ItemDB.get_item(SOUP)
	var stash: Inventory = gs.stash
	if can_cook_something(stash) or stash.count_of(soup) > 0:
		return false
	stash.add_ignoring_limit(soup, 1)
	EventBus.toast_requested.emit(gs.tr(&"TOAST_THIN_SOUP"))
	return true
