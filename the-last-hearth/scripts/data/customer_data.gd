class_name CustomerData
extends Resource
## A tavern customer type. Instances in data/customers/.

@export var id: StringName = &""
@export var name_key: StringName = &""
@export var sprite: Texture2D
## Dish the customer orders.
@export var wanted_item: ItemData
## Gold paid when served.
@export var payment: int = 15
## Prompt shown when standing next to the customer.
@export var prompt_key: StringName = &"PROMPT_SERVE_STEW"
## Hearth Flame level from which this customer visits the tavern (L5).
@export_range(1, 5) var min_hearth_level: int = 1
## S1: dialogue opened with E. Choices with the action &"serve" hand over the dish.
@export var dialogue: DialogueData
