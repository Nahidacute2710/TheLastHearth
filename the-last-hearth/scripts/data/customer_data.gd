class_name CustomerData
extends Resource
## A tavern customer type. Instances in data/customers/.

@export var id: StringName = &""
@export var name_key: StringName = &""
@export var sprite: Texture2D
## D3: the drawn figure for "Đồ họa: Mới" (null = looked up from `sprite` in ArtStyle).
@export var frames: SpriteFrames
## Dish the customer orders.
@export var wanted_item: ItemData
## Gold paid when served.
@export var payment: int = 15
## Prompt shown when standing next to the customer.
@export var prompt_key: StringName = &"PROMPT_SERVE_STEW"
## Hearth Flame level from which this customer visits the tavern (L5).
@export_range(1, 7) var min_hearth_level: int = 1
## R5: visits only once this map board area is unlocked (&"" = always).
@export var requires_area: StringName = &""
## D3: visits only once this world flag is set (someone Maren relit in the dungeon; &"" = always).
@export var requires_flag: StringName = &""
## R5: dish this customer asks for at breakfast when staying at the inn (null = never stays).
@export var breakfast_item: ItemData
## S1: dialogue opened with E. Choices with the action &"serve" hand over the dish,
## &"serve_other" another dish from the stash (S2).
@export var dialogue: DialogueData

## S3: quest this customer gives (dialogue actions &"quest_accept" / &"quest_turn_in"), or null.
@export var quest: QuestData

@export_group("Affinity (S2)")
## Affinity points for being served the wanted dish 🧪.
@export var favorite_points: int = 3
## Affinity points for any other dish 🧪.
@export var other_points: int = 1
## Share of `payment` paid for another dish, in percent (rounded up) 🧪.
@export_range(0, 100) var other_pay_percent: int = 50
## Bond milestones, lowest points first.
@export var milestones: Array[AffinityMilestone] = []
