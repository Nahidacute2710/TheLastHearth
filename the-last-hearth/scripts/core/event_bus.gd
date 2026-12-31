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
signal lunchbox_changed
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
## L5: the dish eaten for the next run changed (null = none).
signal food_buff_changed(item: ItemData)
## The player used the stove (CookPanel opens).
signal cook_panel_requested(stove: Node2D)

## Hearth Flame level changed: kindled, new game or loaded save (player, cooking, customers, HUD).
signal hearth_level_changed(level: int)
## The player kindled the Hearth Flame to `level` (feedback: sound, toast, letter).
signal hearth_kindled(level: int)
## The player used the hearth in the tavern (HearthPanel opens).
signal hearth_panel_requested
## L4 boss fight: the boss noticed the player in its room (the HUD shows its health bar).
signal boss_fight_started(name_key: StringName, current: int, maximum: int)
signal boss_health_changed(current: int, maximum: int)
## C3.1: health shares where later phases start (marks on the boss bar).
signal boss_phases_set(ratios: PackedFloat32Array)
## C3.1: the boss loop clock under the bar: its label, 0..1 through the cycle, window open now.
signal boss_loop_changed(label_key: StringName, progress: float, window_open: bool)
## The fight stopped: defeated = the boss died; false = the player left its room.
signal boss_crack_changed(ratio: float, shattered: bool)
## D1: two skills answered each other (Reactions id).
signal reaction_happened(id: StringName)
## D1: Maren used Ash Step toward `direction`.
signal ash_stepped(direction: Vector2)
signal enemy_shattered(enemy: Enemy)
## D2: a boss who is a person is out of strength and waits for the lantern.
signal boss_knelt(boss: Enemy)
signal enemy_relit(enemy_data: EnemyData, at: Vector2)
signal heart_shard_changed(shards: int)
signal boss_fight_ended(defeated: bool)
## The Hollow Foreman died; first = the first time in this game.
signal foreman_defeated(first: bool)
## R4: the Ash Antler was defeated (first = first time in this game).
signal antler_defeated(first: bool)
## C6.4: the Hollow Celebrant was defeated (first = first time in this game).
signal celebrant_defeated(first: bool)
## The player used the weapon rack in the tavern (WeaponPanel opens with these weapons).
signal weapon_rack_requested(weapons: Array[WeaponData])
## S0: the player used the forge in the tavern (ForgePanel opens with these weapons).
signal forge_panel_requested(weapons: Array[WeaponData])
## S0: a weapon was upgraded at the forge to `level` (1..3).
signal weapon_upgraded(weapon: WeaponData, level: int)

## S1: show `dialogue` in the DialogueBox. `args` fills `{name}` placeholders (Strings) and may hold
## "disabled_actions" (Array of action ids shown greyed out). `on_action` (may be empty) is called
## with the action of each choice the player picks.
signal dialogue_requested(dialogue: DialogueData, args: Dictionary, on_action: Callable)
## The DialogueBox closed `dialogue_id`; skipped = closed early with Esc.
signal dialogue_finished(dialogue_id: StringName, skipped: bool)

## S3: a quest started or was turned in (state = QuestData.State).
signal quest_changed(quest_id: StringName, state: int)
## S4: a story flag was set for the first time (e.g. `hearth_lit` during the intro).
signal story_flag_set(flag: StringName)
## S2: affinity of a customer changed (total points).
signal affinity_changed(customer_id: StringName, points: int)

## Play a sound effect by id (AudioDirector; ids listed in SfxLibrary.IDS).
signal map_board_requested(areas: Array[AreaData])
signal area_unlocked(area_id: StringName)
## R5: the guest-room desk was used (InnPanel opens).
signal inn_panel_requested()
signal sfx_requested(id: StringName)
## D5: the story asks for a piece of music by id (MusicTable); &"silence" = none; &"" = the music
## follows the game again. Everything else is chosen by MusicDirector itself.
signal music_requested(id: StringName)
## A9: Maren thinks aloud (translated line): shown on the band at the bottom of the screen.
signal maren_spoke(line: String, seconds: float)

## C1: Warmth bar changed (run-only resource spent on skills).
signal warmth_changed(value: int, maximum: int)
## C5: Warmth stops filling for `seconds` (the Ash Antler's fire ring hit Maren).
signal warmth_frozen(seconds: float)
## C1: unlocked or equipped skills changed (altar, unlock, load).
signal skills_changed
## C1: the "Mắt Lửa" skill started or ended.
signal fire_eye_changed(active: bool)
## C1: a skill slot was used (HUD starts the cooldown sweep) or a press failed (HUD flashes it).
signal skill_used(slot: int, cooldown: float)
signal skill_failed(slot: int)
## C6.4: the third Ash Mark: `slot` will be forgotten in `seconds` (0 = called off, marks wiped).
signal skill_slot_fading(slot: int, seconds: float)
## C6.4: Maren cannot use the skill in `slot` for `seconds`.
signal skill_slot_forgotten(slot: int, seconds: float)
## C1: the Fire Altar in the tavern was used: open the skill panel.
signal unblockable_struck
signal parried(source: Node2D)
signal skill_altar_requested
## C4.2: a floor altar offers whispers (BlessingPanel opens with `choices`; `altar_key` marks it used).
signal blessing_altar_requested(altar_key: String, choices: Array[BlessingData])
## C4.2: a whisper was taken for this run / all were dropped at the end of a run.
signal blessing_taken(id: StringName)
signal blessings_cleared
## C4.3: open the Memory Book (on `page` when not empty, MemoryBookPanel page id).
signal memory_book_requested(page: String)
## Lô Nhân Viên: open the Hiring Board panel.
signal staff_panel_requested()
## C6.5: Maren looks at the crack under the cellar stairs (area 4, not open yet).
signal cellar_panel_requested()
signal name_wall_requested()
## Lô Nhân Viên: someone was hired or dismissed, wages were paid, or a game was loaded.
signal staff_changed()
## Lô Nhân Viên: the server carried `dish` to a customer (or a lodger) for `gold` (tip included).
signal staff_served(dish: ItemData, gold: int)
## C1: Maren lit a fire on an expedition (lantern, furnace, torch): +Warmth.
signal fire_lit(at: Vector2)

## P2: the player switched between keyboard/mouse and a gamepad (button labels change).
signal input_device_changed(using_gamepad: bool)
## Lô Art Thử Nghiệm: "Đồ họa: Mới / Tạm" switched (ArtStyle.use_new).
signal art_style_changed(use_new: bool)
## VFX batch: a very heavy hit (hammer charge 3, Ground Slam, boss slam/charge, phase change, barrel
## blast) asks for screen shake; `strength` 0..1. ScreenShake obeys GameSettings.shake_level.
signal screen_shake_requested(strength: float)
## D4: the Breath has eaten the names of these HUD slots (SkillHud: special, skill_0…, second, lunch):
## they go grey, the buttons still work. Each comes back when somebody upstairs calls.
signal names_eaten(slots: Array[StringName])
signal name_returned(slot: StringName)
## D5: the last fight is over and the fire is being shared out: `done` of `total` pieces given (-1 = the
## names are still being called, nothing to do yet). The boss bar turns into a row of hearths.
signal fire_share_changed(done: int, total: int)
## D4: piece `number` (from 1) of the great fire has left the Cellar for a cold hearth.
signal fire_shared(number: int)
## D4: the ending plays from its saved step on (EndingStage).
signal ending_requested
## D6: every guest of the day got the dish they had asked for.
signal full_table_served
## D7: the save did not reach the disk (what was saved before is still there); game_saved ends it.
signal save_failed(error: Error)
signal game_saved
