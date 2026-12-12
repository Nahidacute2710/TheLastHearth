class_name BossData
extends EnemyData
## Boss stats (L4, Hollow Foreman). The charge uses EnemyData's windup_time, dash_speed, dash_time,
## wall_stun_time and attack_damage; the rest is here. All values are starting values (🧪).

@export_group("Slam")
## Starts a slam when the player is this close (px).
@export var slam_trigger_range: float = 56.0
@export var slam_radius: float = 46.0
## R4: width of the slam in degrees, aimed at the player (360 = a full circle around the boss).
@export var slam_arc_degrees: float = 360.0
@export var slam_windup: float = 0.9
@export var slam_damage: int = 2
@export var slam_knockback: float = 260.0
## Seconds after a slam before the boss may slam again (phase 2 scales it like other timings);
## in between, a player in melee range gets free hits while it only walks.
@export var slam_cooldown: float = 0.0

@export_group("Charge")
## Charges only at targets at least this far (px), with a clear line.
@export var charge_min_distance: float = 80.0

@export_group("Summon")
@export var summon_windup: float = 0.8
@export var summon_count: int = 2
@export var summon_cooldown: float = 12.0
## Seconds into the fight before the first summon.
@export var first_summon_delay: float = 6.0
@export var max_minions: int = 4
@export var minion_scene: PackedScene

@export_group("Phase 2")
## Phase 2 starts at or below this share of max health.
@export var phase2_health_ratio: float = 0.5
@export var phase2_speed_factor: float = 1.35
## Wind-ups and recovery are multiplied by this in phase 2 (shorter).
@export var phase2_time_factor: float = 0.7
## Wind-up factor of the slam that follows a charge in phase 2 (combo).
@export var combo_slam_windup_factor: float = 0.6

@export_group("Sounds")
## R4: each boss has its own sounds (defaults = the Hollow Foreman's).
@export var slam_windup_sfx: StringName = &"boss_slam_windup"
@export var slam_sfx: StringName = &"boss_slam"
@export var charge_windup_sfx: StringName = &"boss_charge_windup"
@export var summon_sfx: StringName = &"boss_summon"
@export var roar_sfx: StringName = &"boss_roar"
@export var stun_sfx: StringName = &"beetle_crash"

@export_group("Rewards")
## Extra of the first loot item on the first kill, on top of the loot table (Ember Coal for the
## Foreman, Ash Wood for the Ash Antler).
@export var first_kill_coal: int = 10
@export var first_kill_letter_key: StringName = &"LETTER_FOREMAN"
@export var first_kill_toast_key: StringName = &"BOSS_FIRST_KILL"
@export var kill_toast_key: StringName = &"BOSS_KILL"

@export_group("Phases (C3.1)")
## Phases in order (the first from 1.0). Empty = the old single phase 2 below phase2_health_ratio.
@export var phases: Array[BossPhase] = []
## Seconds of the invulnerable transition between phases.
@export var transition_time: float = 2.0
## Speed the player is pushed away with when a phase starts (px/s).
@export var transition_push: float = 260.0
