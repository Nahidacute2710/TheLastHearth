class_name WeaponUpgrade
extends Resource
## One forge level of a weapon (S0). The bonuses add to the WeaponData values (cooldown multiplies);
## C1 maps them onto the step-based weapon: damage → every step, charged_damage → charge levels,
## cooldown_factor → timing_factor, knockback (both) → knockback_bonus, hit_radius → radius_bonus,
## combo_damage → finisher step. Themed upgrades replace these in C4 (redesign/WEAPONS.md §5).
## the cost is paid at the forge in the tavern: gold + Ember Coal from the stash. Values 🧪.

@export var gold_cost: int = 50
@export var coal_cost: int = 10
## D2 (ECONOMY_V2): the later levels also need something of the area it is meant for.
@export var material: ItemData = null
@export var material_count: int = 0
## Lowest Hearth Flame level that allows this upgrade.
@export var min_hearth_level: int = 3
## Short text of what this level gives (forge panel).
@export var description_key: StringName = &""

@export_group("Bonus")
@export var damage: int = 0
@export var charged_damage: int = 0
## Multiplies every step time (0.9 = 10 % faster).
@export var cooldown_factor: float = 1.0
@export var knockback: float = 0.0
@export var charged_knockback: float = 0.0
## Added to every step's hit radius (px).
@export var hit_radius: float = 0.0
## Added to crit_chance (0..1).
@export var crit_chance: float = 0.0
@export var mining_damage: int = 0
@export var chopping_damage: int = 0
## Added to the finisher step's damage (Woodcutter Axe).
@export var combo_damage: int = 0
