class_name MineTravel
extends RefCounted
## Where the next mine visit starts (C2). Kept apart from AbandonedMine so stairs and lifts inside
## the floor scenes do not reference the level script that preloads those scenes (load cycle).

const FLOOR_COUNT: int = 3

## Floor of the next mine built (0 = floor 1). Set by stairs, lifts, tests and debug keys.
static var next_floor: int = 0
