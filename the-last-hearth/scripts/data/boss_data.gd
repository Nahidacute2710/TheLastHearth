class_name BossData
extends EnemyData
## Boss stats (L4, Hollow Foreman). The charge uses EnemyData's windup_time, dash_speed, dash_time,
## wall_stun_time and attack_damage; the rest is here. All values are starting values (🧪).

@export_group("Slam")
## Starts a slam when the player is this close (px).
@export var slam_trigger_range: float = 56.0
@export var slam_radius: float = 46.0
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

@export_group("Rewards")
## Extra Ember Coal on the first kill (on top of the loot table).
@export var first_kill_coal: int = 10
@export var first_kill_letter_key: StringName = &"LETTER_FOREMAN"
