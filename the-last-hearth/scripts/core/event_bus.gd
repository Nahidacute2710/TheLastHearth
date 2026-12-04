extends Node
## Global signal hub. Declares signals only: no state, no logic.

## An Interactable started or stopped detecting the player body.
signal interactable_available(interactable: Interactable)
signal interactable_unavailable(interactable: Interactable)
## The interactable the player would use when pressing interact (null when none).
signal interaction_focus_changed(interactable: Interactable)

## SceneRouter finished swapping to a new level.
signal level_changed(level_id: StringName)

## GameState equipped a weapon (null when unequipped).
signal weapon_equipped(weapon: WeaponData)

## An enemy died (loot and quests listen to this).
signal enemy_died(enemy_data: EnemyData, position: Vector2)

## Player health changed (HUD).
signal player_health_changed(current: int, maximum: int)
## Player health reached 0.
signal player_died

## Items moved from the bag into the tavern stash (toast).
signal items_stored(item: ItemData, count: int)
## Gold or day changed (HUD).
signal gold_changed(gold: int)
signal day_changed(day: int)

## Show a short, already translated message (Toast).
signal toast_requested(message: String)

## Something worth saving happened in the tavern (SaveManager writes the save).
signal autosave_requested

## Extra max health from food changed (player, HUD). 0 = no buff.
signal max_health_buff_changed(amount: int)

## Hearth Flame level changed: kindled, new game or loaded save (player, cooking, customers, HUD).
signal hearth_level_changed(level: int)
## The player kindled the Hearth Flame to `level` (feedback: sound, toast, letter).
signal hearth_kindled(level: int)
## The player used the hearth in the tavern (HearthPanel opens).
signal hearth_panel_requested
## The player used the weapon rack in the tavern (WeaponPanel opens with these weapons).
signal weapon_rack_requested(weapons: Array[WeaponData])

## Play a sound effect by id (AudioDirector; ids listed in SfxLibrary.IDS).
signal sfx_requested(id: StringName)
