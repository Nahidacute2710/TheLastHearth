class_name CelebrantData
extends BossData
## C6.4: numbers of the Hollow Celebrant (redesign/RUINS_DESIGN.md §5). Every value is 🧪 until the
## owner plays it.

@export_group("Moves")
## Staff sweeps (combo hits 1 and 2): a fan toward Maren.
@export var sweep_radius: float = 58.0
@export var sweep_arc_degrees: float = 130.0
@export var sweep_damage: int = 1
## Staff smash (combo hit 3): a straight lane.
@export var smash_length: float = 72.0
@export var smash_width: float = 24.0
@export var smash_damage: int = 2
## Whirl (extra hit): a circle round him.
@export var whirl_radius: float = 54.0
@export var whirl_damage: int = 1
@export var combo_windups: PackedFloat32Array = PackedFloat32Array([0.8, 0.55, 0.75, 0.7])
## Rite Step: one step back, then a dash this long.
@export var step_length: float = 84.0
@export var step_windup: float = 0.7
@export var step_damage: int = 1
## Scatter Ash: three marked rounds that burst.
@export var ash_radius: float = 20.0
@export var ash_delay: float = 0.8
@export var feint_chance: float = 0.25
@export var feint_hold: float = 0.4

@export_group("Phase 1: four furnaces")
@export var rite_time: float = 2.0
@export var rite_hits: int = 3
@export var interrupts_needed: int = 2
@export var interrupt_stagger: float = 1.0
@export var kneel_time: float = 4.0
@export var walk_factor: float = 2.2
@export var lit_speed_factor: float = 1.3
@export var trail_time: float = 2.0
@export var devour_speed: float = 85.0
@export var devour_damage: int = 2
@export var douse_warmth: int = 10

@export_group("Phase 2: ash eats names")
@export var wave_interval: float = 7.0
@export var wave_windup: float = 1.1
@export var wave_speed: float = 60.0
@export var warm_time: float = 3.0
@export var warm_hits: int = 2
@export var burn_stun: float = 2.5
@export var heal_share: float = 0.04
@export var forget_warning: float = 1.0
@export var forget_time: float = 3.0

@export_group("Phase 3: the unquenched flame")
@export var glow_time: float = 0.6
@export var glow_gap: float = 0.15
@export var answer_time: float = 8.0
@export var broken_stun: float = 5.0
@export var oblivion_damage: int = 2
@export var pull_speed: float = 10.0
@export var phase3_speed_factor: float = 0.6

@export_group("First kill")
@export var first_kill_grants: PackedStringArray = PackedStringArray()
@export var death_line_key: StringName = &""
