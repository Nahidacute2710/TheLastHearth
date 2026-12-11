class_name QuestData
extends Resource
## A quest (S3): find `item` in the mine and bring it back to the customer who gave it.
## Started and turned in through that customer's dialogue (actions &"quest_accept" and
## &"quest_turn_in"); every quest is listed in QuestBook. Values 🧪.

enum State { NONE, ACTIVE, DONE }

@export var id: StringName = &""
@export var title_key: StringName = &""
## Quest log text while active.
@export var summary_key: StringName = &""
## Quest log text once done.
@export var done_key: StringName = &""
## Quest item placed in a random mine room (not the start or boss room) while the quest is active and
## the player does not have it yet. Should be a quest item (kept on death).
@export var item: ItemData
## R5: the expedition level the item lies in (SceneRouter id: &"dungeon" mine, &"forest" Ash Forest).
@export var area_level_id: StringName = &"dungeon"
@export var reward_gold: int = 0
## Affinity points with the quest giver on turn-in.
@export var reward_affinity: int = 0
## Letter part added to the hearth letters on turn-in (re-readable at the hearth).
@export var letter_key: StringName = &""
## R5: offered by the same customer once this quest is done (a quest chain).
@export var next_quest: QuestData
## R5: offered only once this map board area is unlocked (&"" = always).
@export var requires_area: StringName = &""
