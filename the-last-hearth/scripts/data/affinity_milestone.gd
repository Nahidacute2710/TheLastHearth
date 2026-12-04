class_name AffinityMilestone
extends Resource
## One bond milestone of a customer (S2): reached at `points` affinity, it plays `dialogue` and gives
## a small reward once. Values 🧪.

@export var points: int = 5
@export var dialogue: DialogueData
@export var reward_item: ItemData
@export var reward_count: int = 0
@export var reward_gold: int = 0
## Forge gold costs lower by this percent from now on (the highest reached counts).
@export_range(0, 50) var forge_discount_percent: int = 0
