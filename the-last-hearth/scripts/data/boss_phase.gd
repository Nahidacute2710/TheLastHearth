class_name BossPhase
extends Resource
## C3.1: one phase of a boss fight (redesign/BOSSES.md §1): where it starts on the health bar, its
## loop timing, the short line said when it starts and the icon shown under the boss bar. The
## moveset of each phase lives in the boss script (behaviour, not numbers). All values 🧪.

## The phase starts at or below this share of max health (the first phase uses 1.0).
@export var from_ratio: float = 1.0
@export var loop_cycle: float = 18.0
## Seconds into the cycle when the window opens, and how long it stays open.
@export var loop_window_at: float = 10.0
@export var loop_window: float = 2.5
## The window waits for the boss (BossLoop.hold_at_window): it opens when the boss is in place.
@export var loop_holds: bool = false
## Line shown when the phase starts (translation key; empty = none).
@export var line_key: StringName = &""
## Short label of the loop under the boss bar (translation key).
@export var loop_label_key: StringName = &""
