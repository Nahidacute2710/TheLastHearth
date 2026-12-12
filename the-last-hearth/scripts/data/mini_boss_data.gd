class_name MiniBossData
extends EnemyData
## C3.3: numbers of a Mine mini-boss (redesign/BOSSES.md §4.1): its own move ("special") and its
## simple loop with one window. Each mini-boss reads the fields it needs. All values 🧪.

@export_group("Special move")
@export var special_windup: float = 0.6
## Whip length / barrel line length (px).
@export var special_range: float = 96.0
@export var special_damage: int = 1
## Seconds between two specials (the loop's rhythm).
@export var special_interval: float = 5.0

@export_group("Loop window")
## How long the window stays open (whip snagged, fuse burning, flipped on its back).
@export var window_time: float = 2.0
## Hits needed in the window (an armor-breaking hit counts as all of them).
@export var hits_needed: int = 3
@export var success_stun: float = 3.0
## Brood Mother: share of its current health a belly hit takes away.
@export var success_damage_ratio: float = 0.25

@export_group("Extras")
## Chain Overseer: speed Maren is pulled toward it by a whip hit (px/s).
@export var pull_force: float = 260.0
## Chain Overseer: radius of the spin after a missed snag.
@export var spin_radius: float = 40.0
## Demolisher: barrels per fuse, blast radius and damage, burning hole time.
@export var child_count: int = 3
@export var blast_radius: float = 32.0
@export var blast_damage: int = 2
@export var burn_time: float = 5.0
## Seconds standing on the fuse that stamp it out.
@export var stamp_time: float = 1.0
## Brood Mother: eggs hatch after this, into beetles with child_health.
@export var child_delay: float = 6.0
@export var child_health: int = 4
