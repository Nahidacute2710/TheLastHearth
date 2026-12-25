class_name CelebrantData
extends BossData
## Numbers of the Hollow Celebrant (D3, docs/redesign/RUINS_ROOMS.md). Every value is 🧪 until the owner
## plays it.

@export_group("The six keepers")
## Share of every blow that one thread of fire keeps from him.
@export var thread_cover: float = 0.05
## Every keeper who lets go slows his wind-ups and steps by this share.
@export var freed_slow: float = 0.05
## Crack and pause when one lets go (worth less each time, HabitMemory "let_go").
@export var let_go_crack: float = 60.0
@export var let_go_pause: float = 1.7
@export var keepers_per_phase: int = 2
## Phase 3: seconds before another one still holding wakes, once the last two are gone.
@export var late_wake: float = 12.0
@export var keeper_health: int = 26
## Health one freed keeper gives back to Maren.
@export var freed_heal: int = 3

@export_group("Reading and drinking")
@export var read_time: float = 2.6
@export var read_hits: int = 3
@export var broken_crack: float = 80.0
@export var broken_pause: float = 1.8
@export var ring_damage: int = 1
@export var drink_share: float = 0.025

@export_group("Phase 2: ash eats names")
@export var wave_speed: float = 66.0
@export var forget_warning: float = 1.0
@export var forget_time: float = 3.0

@export_group("Phase 3: the unquenched flame")
@export var glow_time: float = 0.6
@export var glow_gap: float = 0.15
@export var answer_time: float = 9.0
@export var chant_every: float = 24.0
@export var names_crack: float = 170.0
@export var names_pause: float = 2.2
@export var oblivion_damage: int = 2
@export var oblivion_speed: float = 95.0
@export var pull_speed: float = 9.0

@export_group("First kill")
@export var first_kill_grants: PackedStringArray = PackedStringArray()
@export var death_line_key: StringName = &""
