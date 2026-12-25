class_name AntlerData
extends BossData
## Numbers of the Ash Antler that are not one move's own (D2, COMBAT_V2.md §8.6). Every value is 🧪
## until the owner plays it; DECISION_LOG has the reasons.

@export_group("Lamps")
@export var lanterns: int = 4
@export var lanterns_per_roar: int = 2
## Angry after putting lamps out (thicker fog, faster).
@export var blaze_time: float = 6.0
@export var blaze_fog_thickness: float = 0.6
@export var blaze_bolt_spread_degrees: float = 22.0
## Light radius of a lit arena lamp in the fog (px).
@export var lantern_light_radius: float = 72.0

@export_group("Clearing")
@export var dead_trees: int = 4
@export var ring_speed: float = 70.0
@export var ring_band: float = 10.0
@export var ring_damage: int = 1
## Standing this close to a lit lamp is an island the ring passes by.
@export var island_radius: float = 24.0
@export var warmth_freeze_time: float = 5.0

@export_group("Defeat")
@export var first_kill_grants: PackedStringArray = PackedStringArray()
