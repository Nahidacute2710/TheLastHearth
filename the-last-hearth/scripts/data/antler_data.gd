class_name AntlerData
extends BossData
## C5.2: numbers of the Ash Antler's three looping phases (redesign/BOSSES.md §3). Every value is 🧪
## until the owner plays it; DECISION_LOG has the reasons.

@export_group("Moves")
## Antler sweep: a 140° fan toward Maren (the base slam hitbox, shaped as a sector).
@export var sweep_windup: float = 0.8
## Stomp: a small ring around its hooves.
@export var stomp_radius: float = 40.0
@export var stomp_windup: float = 0.6
@export var stomp_damage: int = 1
@export var combo_gap: float = 0.25
## Phase 2: Sweep – Sweep – Charge. Phase 3: Stomp – Sweep – Reverse Sweep – Charge.
@export var phase2_combo_windups: PackedFloat32Array = PackedFloat32Array([0.7, 0.5, 0.8])
@export var phase3_combo_windups: PackedFloat32Array = PackedFloat32Array([0.55, 0.6, 0.45, 0.8])
@export var combo_chance: float = 0.35
## Feint (phase 2+): antlers lowered and the charge line, no glint; it freezes, then sweeps.
@export var feint_chance: float = 0.25
@export var feint_hold: float = 0.4

@export_group("Phase 1: lantern loop")
@export var lanterns: int = 6
@export var roar_time: float = 1.0
@export var lanterns_per_roar: int = 2
## Both relit within the window: antlers dim (slower, no armor, more damage taken).
@export var dim_time: float = 6.0
@export var dim_speed_factor: float = 0.7
@export var dim_damage_factor: float = 1.5
## This many lanterns out at once: Blazing Antlers (thicker fog, ember bolts).
@export var blaze_at_out: int = 4
@export var blaze_time: float = 8.0
@export var blaze_fog_thickness: float = 0.6
@export var blaze_bolt_interval: float = 1.6
@export var blaze_bolt_spread_degrees: float = 25.0
## Light radius of a lit arena lantern in the fog (px).
@export var lantern_light_radius: float = 56.0

@export_group("Phase 2: dead tree loop")
@export var dead_trees: int = 4
## The loop charge: a longer wind-up (the window) with the guide lines to the trees.
@export var lure_windup: float = 0.9
@export var tree_stun: float = 3.0
## Trees raised again when fewer than this stand at the start of a cycle.
@export var min_standing_trees: int = 2

@export_group("Phase 3: burning forest loop")
@export var ring_speed: float = 70.0
@export var ring_band: float = 10.0
@export var ring_damage: int = 1
## Standing this close to a lit lantern is an island the ring passes by.
@export var island_radius: float = 24.0
@export var ring_armor_time: float = 5.0
@export var warmth_freeze_time: float = 5.0

@export_group("Defeat")
@export var first_kill_grants: PackedStringArray = PackedStringArray()
@export var death_line_key: StringName = &""
