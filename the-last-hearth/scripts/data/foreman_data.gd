class_name ForemanData
extends BossData
## C3.2: numbers of the Hollow Foreman's three phases (redesign/BOSSES.md §2). The phase timings
## (cycle, window) are in BossData.phases; everything else is here. All values are starting
## values (🧪, tuned with the boss bot in C3.4).

@export_group("Chain sweep")
@export var sweep_range: float = 56.0
@export var sweep_arc_degrees: float = 160.0
@export var sweep_windup: float = 0.6
@export var sweep_damage: int = 1

@export_group("Phase 1: furnace loop")
## C3 playtest: the window opens only when the furnace's fuel bar is full (`fuel_needed` Coal
## Carriers reached it); then the boss walks back (return_speed_factor) and loads it.
@export var fuel_needed: int = 3
@export var return_speed_factor: float = 1.8
## A new carrier while fuel + carriers on the way < fuel_needed.
@export var carrier_interval: float = 3.0
@export var carrier_health: int = 3
@export var carrier_speed: float = 22.0
## Normal hits on the furnace that put it out (an armor-breaking hit counts as all of them).
@export var furnace_hits_needed: int = 3
@export var smash_stun: float = 2.0
@export var vulnerable_time: float = 6.0
@export var vulnerable_factor: float = 1.5
@export var red_hot_time: float = 8.0
@export var red_hot_speed_factor: float = 1.3
@export var burn_radius: float = 24.0
@export var burn_time: float = 4.0
@export var burn_damage: int = 1

@export_group("Phase 2: night shift loop")
## Anvil taps before the miners come (three taps over this time).
@export var call_time: float = 1.2
@export var shift_miners: int = 4
@export var shift_miners_after_win: int = 2
@export var back_hits_needed: int = 3
@export var dazed_time: float = 3.0
@export var combo_chance: float = 0.3
@export var night_shift_combo_chance: float = 0.6
@export var feint_chance: float = 0.25

@export_group("Phase 3: cave-in loop")
@export var bash_windup: float = 1.0
@export var bash_radius: float = 64.0
@export var bash_damage: int = 1
@export var rock_fuse: float = 2.5
@export var rock_radius: float = 22.0
@export var rock_damage: int = 1
## Seconds after the wall bash before the boss charges at Maren (so it can run under a rock).
@export var bash_charge_delay: float = 0.9
@export var cave_stun: float = 3.0
@export var chunk_warmth: int = 20
@export var rubble_time: float = 10.0
@export var throw_cooldown: float = 2.0
## Aim lead on Maren's running direction (0..1) 🧪, and the fan of rocks thrown at once.
@export var throw_lead: float = 0.5
@export var throw_fan_count: int = 3
@export var throw_fan_degrees: float = 16.0
@export var deep_combo_chance: float = 0.3
@export var feint_charge_chance: float = 0.25

@export_group("Combos")
## Wind-ups of "Night Shift" (sweep, reverse sweep, slam) and "Dig Deeper" (sweep, sweep, slam,
## charge, slam).
@export var night_shift_windups: PackedFloat32Array = PackedFloat32Array([0.6, 0.4, 0.7])
@export var dig_deeper_windups: PackedFloat32Array = PackedFloat32Array([0.5, 0.5, 0.8, 0.7, 0.9])
## Pause between two hits of a combo, and the freeze of a feint before its real follow-up.
@export var combo_gap: float = 0.15
@export var feint_hold: float = 0.4

@export_group("Defeat")
## First kill also gives these ("skill:<id>" unlocks a skill, anything else is a world flag).
@export var first_kill_grants: PackedStringArray = PackedStringArray()
@export var death_line_key: StringName = &""
