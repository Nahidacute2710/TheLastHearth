class_name BreathData
extends BossData
## Numbers of the Breath (D4, docs/redesign/CELLAR_DESIGN.md §4). Every value is 🧪 until the owner
## plays it.

@export_group("Phase 1: it remembers every fight")
## Seconds it stays in one memory before the next one shows in the fire.
@export var memory_time: float = 11.0
@export var ring_damage: int = 1

@export_group("Phase 2: it eats names")
## Seconds between two calls from upstairs, and how long one waits for Maren to come into it.
@export var call_every: float = 7.0
@export var call_time: float = 8.0
## What one caught call does to the Breath and gives to Maren.
@export var call_health_share: float = 0.035
@export var call_crack: float = 60.0
@export var call_heal: int = 1
@export var call_warmth: int = 12
@export var wave_speed: float = 72.0
@export var wave_damage: int = 1
@export var pull_speed: float = 34.0
@export var drink_warmth: int = 15

@export_group("Phase 3: it is only hungry")
@export var pieces: int = 6
@export var hungry_speed: float = 9.0
@export var share_time: float = 0.8
