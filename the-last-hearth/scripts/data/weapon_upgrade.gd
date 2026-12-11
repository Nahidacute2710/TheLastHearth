class_name WeaponUpgrade
extends Resource
## One forge level of a weapon (S0). The bonuses add to the WeaponData values (cooldown multiplies);
## the cost is paid at the forge in the tavern: gold + Ember Coal from the stash. Values 🧪.

@export var gold_cost: int = 50
@export var coal_cost: int = 10
## Lowest Hearth Flame level that allows this upgrade.
@export var min_hearth_level: int = 3
## Short text of what this level gives (forge panel).
@export var description_key: StringName = &""

@export_group("Bonus")
@export var damage: int = 0
@export var charged_damage: int = 0
## Multiplies attack_cooldown (0.9 = 10 % faster swings).
@export var cooldown_factor: float = 1.0
@export var knockback: float = 0.0
@export var charged_knockback: float = 0.0
## Added to hit_radius (px).
@export var hit_radius: float = 0.0
## Added to crit_chance (0..1).
@export var crit_chance: float = 0.0
@export var mining_damage: int = 0
@export var chopping_damage: int = 0
## Added to combo_damage_bonus (R3, Woodcutter Axe).
@export var combo_damage: int = 0
