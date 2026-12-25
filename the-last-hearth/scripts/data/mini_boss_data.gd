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

@export_group("Phase 2 (C3 playtest)")
## Health share where phase 2 starts (roar, 1 s invulnerable). 0 = no phase 2.
@export var phase2_ratio: float = 0.5
## D2: health share where a third phase starts. 0 = none.
@export var phase3_ratio: float = 0.0
## Chance that a phase-2 special is a feint (no glint, stops short, then a real move).
@export var feint_chance: float = 0.3
## Pause after a feint before the real move.
@export var feint_pause: float = 0.4
## Wind-up of a follow-up move (second whip, second charge): still longer than the glint lead.
@export var follow_windup: float = 0.45
## Chain Overseer: Chain Spin wind-up and how often it may spin when Maren is close.
@export var spin_windup: float = 0.6
@export var spin_interval: float = 5.0
## Chain Overseer: Hollow Miners called every `summon_interval` (at most `summon_max` alive).
@export var summon_count: int = 2
@export var summon_interval: float = 15.0
@export var summon_max: int = 4
## Demolisher: barrels of the phase-2 chain, hub distance and hub-to-barrel spread.
@export var chain_barrels: int = 5
@export var chain_reach: float = 64.0
@export var chain_spread: float = 40.0
## Demolisher: rocks per throw in phase 2 and their spread; backs off faster when Maren is close.
@export var fan_count: int = 3
@export var fan_degrees: float = 16.0
@export var retreat_speed_factor: float = 1.5
## Demolisher phase 2: Maren this close → it hops back `hop_distance` in `hop_time` (cooldown).
@export var hop_distance: float = 64.0
@export var hop_time: float = 0.25
@export var hop_cooldown: float = 2.5
## Demolisher: Maren right next to it → a kick (glints, `kick_damage`, pushes her away).
@export var kick_range: float = 26.0
@export var kick_windup: float = 0.5
@export var kick_damage: int = 1
@export var kick_push: float = 260.0
@export var kick_cooldown: float = 2.0
## Brood Mother: egg hatch time in phase 2 (hatchlings burst on touch).
@export var child_delay_phase2: float = 4.0
