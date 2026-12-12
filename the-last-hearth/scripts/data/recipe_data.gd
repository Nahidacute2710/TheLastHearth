class_name RecipeData
extends Resource
## A dish: ingredients taken from the tavern stash, result put back into the stash. Instances in data/recipes/.

@export var id: StringName = &""
@export var ingredients: Array[RecipeIngredient] = []
@export var result: ItemData
@export var result_count: int = 1
## Seconds to cook.
@export var cook_time: float = 1.5
## L5: shown locked on the stove until the Hollow Foreman has been defeated once.
@export var requires_foreman: bool = false
## R3: hidden from the stove until this map board area is unlocked (&"" = always shown).
@export var requires_area: StringName = &""
## R4: shown locked until the Ash Antler has been defeated once.
@export var requires_antler: bool = false
## C4.1: world flag of the recipe scroll that teaches it (&"" = known from the start).
@export var unlock_flag: StringName = &""


## False while the stove should not list it at all: its area is still locked (R3), or Maren does not
## know it yet (C4.1: unknown dishes are hidden, never shown locked).
func is_offered() -> bool:
	return GameState.is_area_id_unlocked(requires_area) and is_unlocked() and Unlocks.is_recipe_known(self)


func is_unlocked() -> bool:
	return (not requires_foreman or GameState.foreman_defeated) and (not requires_antler or GameState.antler_defeated)


func can_cook(from: Inventory) -> bool:
	for ingredient: RecipeIngredient in ingredients:
		if from.count_of(ingredient.item) < ingredient.count:
			return false
	return true


## Removes the ingredients. Returns false (and removes nothing) when something is missing.
func take_ingredients(from: Inventory) -> bool:
	if not can_cook(from):
		return false
	for ingredient: RecipeIngredient in ingredients:
		from.remove(ingredient.item, ingredient.count)
	return true
