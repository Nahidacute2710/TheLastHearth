class_name Unlocks
extends RefCounted
## C4.1 gradual unlocks (docs/redesign/UNLOCKS.md): what the tavern shows is only what Maren knows.
## Recipe scrolls and weapon blueprints are world flags given by chests and mini-bosses
## (`recipe_<id>`, `blueprint_<id>`); unknown things are hidden, never shown locked. A tavern
## station with something new shows a sparkle (NEW_* flag) until its panel is opened.

## The Forge stands in the tavern from this Hearth level.
const FORGE_HEARTH_LEVEL: int = 2
const NEW_RECIPE: StringName = &"new_recipe"
const NEW_BLUEPRINT: StringName = &"new_blueprint"
const NEW_SKILL: StringName = &"new_skill"
const NEW_STORY: StringName = &"new_story"
## Lô Nhân Viên: the Hiring Board appeared (Iron Key found) and has not been read yet.
const NEW_STAFF: StringName = &"new_staff"
## World-flag prefixes of story items (Memory Book pages, C4.3).
const STORY_PREFIXES: Array[String] = ["doc_", "mem_", "relic_"]
const RECIPE_PREFIX: String = "recipe_"
const BLUEPRINT_PREFIX: String = "blueprint_"


## The sparkle flag a granted world flag / skill raises (&"" = none).
static func new_flag_for(grant: String) -> StringName:
	if grant.begins_with(RECIPE_PREFIX):
		return NEW_RECIPE
	if grant.begins_with(BLUEPRINT_PREFIX) or grant.begins_with("blueprint3_"):
		return NEW_BLUEPRINT
	if grant.begins_with("skill:") or grant.begins_with("awakening_"):
		return NEW_SKILL
	if is_story_flag(grant):
		return NEW_STORY
	return &""


static func is_story_flag(flag: String) -> bool:
	for prefix: String in STORY_PREFIXES:
		if flag.begins_with(prefix):
			return true
	return false


static func is_recipe_known(recipe: RecipeData) -> bool:
	return recipe.unlock_flag == &"" or GameState.world.has(recipe.unlock_flag)


## Owned, or its blueprint found (a weapon without a blueprint flag is known once its area opens).
static func is_blueprint_known(weapon: WeaponData) -> bool:
	return GameState.owns_weapon(weapon.id) or weapon.blueprint_flag == &"" or GameState.world.has(weapon.blueprint_flag)


static func is_forge_open() -> bool:
	return GameState.hearth_level >= FORGE_HEARTH_LEVEL


## Weapons the Forge lists: offered (area open) and owned (upgrades) or with a known blueprint.
static func forge_weapons(list: Array[WeaponData]) -> Array[WeaponData]:
	var shown: Array[WeaponData] = []
	for weapon: WeaponData in GameState.offered_weapons(list):
		if is_blueprint_known(weapon):
			shown.append(weapon)
	return shown


## Weapons the rack lists: only the ones forged (owned).
static func rack_weapons(list: Array[WeaponData]) -> Array[WeaponData]:
	var shown: Array[WeaponData] = []
	for weapon: WeaponData in list:
		if GameState.owns_weapon(weapon.id):
			shown.append(weapon)
	return shown


## Clears a station's sparkle (its panel was opened).
static func seen(flag: StringName) -> void:
	GameState.world.set_flag(flag, 0)
