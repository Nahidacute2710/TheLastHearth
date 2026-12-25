class_name WorkerData
extends Resource
## One of the five people named in the Shift Log (D1, COMBAT_V2.md §3.3). Turned Hollow in one fixed
## room of the Mine; only relighting brings them back. Then they visit the tavern (their
## CustomerData) with one gift, and their name lights up on the Name Wall.

@export var id: StringName = &""
@export var name_key: StringName = &""
## Where they were lost: &"mine" or &"forest" (D2).
@export var area: StringName = &"mine"
## Mine floor (1-based) and room where they are found.
@export var floor_number: int = 1
@export var room_id: StringName = &""
## The Hollow they fight as.
@export var scene: PackedScene
## Their own look: Hollow in the Mine, themselves in the tavern.
@export var hollow_frames: SpriteFrames
@export var guest: CustomerData
@export var guest_frames: SpriteFrames
@export var max_health: int = 10
@export var crack_capacity: float = 70.0
@export var speed_factor: float = 1.0
## What they say when the light reaches them.
@export var memory_key: StringName = &""
## First words in the tavern, spoken with the gift.
@export var thanks: DialogueData
@export var gift_item: ItemData
@export var gift_count: int = 0
@export var gift_gold: int = 0
## Toast naming the gift when it is neither item nor gold (Ilse's map).
@export var gift_key: StringName = &""


## World flag: relit and safe.
func saved_flag() -> StringName:
	return StringName("worker_%s" % id)


## World flag: came to the tavern and gave the gift.
func thanked_flag() -> StringName:
	return StringName("worker_%s_thanked" % id)
