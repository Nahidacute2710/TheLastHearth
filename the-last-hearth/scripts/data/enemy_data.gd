class_name EnemyData
extends Resource
## Definition of an enemy type. Instances live in data/enemies/. All numbers are starting values.

@export var id: StringName = &""
@export var name_key: StringName = &""
## Drops rolled when this enemy dies.
@export var loot: Array[LootEntry] = []
@export var max_health: int = 3
## Chase speed in px/s.
@export var move_speed: float = 38.0
## Starts chasing when the target is closer than this (px).
@export var detection_radius: float = 120.0
## Stops seeing the target when it is farther than this (px).
@export var lose_interest_radius: float = 200.0
## Out of sight this long (s): walk to where it was last seen (L1).
@export var lose_sight_time: float = 0.6
## Looks around at the last seen spot this long (s) before walking home.
@export var search_time: float = 1.5
## Starts the wind-up when the target is closer than this (px, feet to feet).
@export var attack_range: float = 22.0
## Visible wind-up before the hit (s). The only way this enemy deals damage.
@export var windup_time: float = 0.6
## Seconds the attack hitbox is active.
@export var attack_active_time: float = 0.12
## Pause after an attack before chasing again (s).
@export var attack_recover_time: float = 0.6
@export var attack_damage: int = 1
## Knockback speed (px/s) given to the player.
@export var attack_knockback: float = 140.0
## Stun after being hit (s). Being hit cancels the wind-up.
@export var hurt_stun_time: float = 0.25
## Deceleration of knockback (px/s²).
@export var knockback_friction: float = 900.0
## Sound played when the wind-up starts (each enemy has its own, L2).
@export var windup_sfx: StringName = &"enemy_windup"

@export_group("Special moves (L2)")
## Ash Bat: circling distance around the target. Hollow Thrower: preferred throwing distance (px).
@export var keep_distance: float = 0.0
## Hollow Thrower: backs off when the target is closer than this (px).
@export var retreat_distance: float = 0.0
## Ash Bat: seconds of circling before a dash (random between min and max).
@export var circle_time_min: float = 0.0
@export var circle_time_max: float = 0.0
## Ash Bat dash / Coal Beetle charge: speed (px/s) and longest duration (s).
@export var dash_speed: float = 0.0
@export var dash_time: float = 0.0
## Hollow Thrower rock: speed (px/s) and longest flight (px).
@export var projectile_speed: float = 0.0
@export var projectile_range: float = 0.0
## Coal Beetle: stunned this long after charging into a wall (s).
@export var wall_stun_time: float = 0.0
## Damage taken is multiplied by this while stunned (the moment to strike).
@export var stunned_damage_factor: int = 1
## Hits do not interrupt it or push it back, except while stunned.
@export var super_armor: bool = false
## C1: a hit's stun (HitEffects.stun) and armoured flinch are ignored (bosses until C3).
@export var stun_immune: bool = false
## C1: armor break from one hit lasts at most this long (s); -1 = no cap. Bosses: 1.5.
@export var max_armor_break: float = -1.0
## C1: Warmth gained by killing it 🧪 (8; elites, mini-bosses and bosses 25).
@export var warmth_on_kill: int = 8

@export_group("Crack (D1)")
## A person turned Hollow: can be relit. Animals and things are only finished off.
@export var hollow: bool = false
## Height of its picture over its feet (px).
@export var body_height: float = 36.0
## Crack it takes to shatter; 0 = never cracks (COMBAT_V2.md §3.1).
@export var crack_capacity: float = 0.0
## Seconds it stands shattered.
@export var shatter_time: float = 4.0
## Weapons that crack it twice as fast.
@export var weak_to: Array[StringName] = []
## D2.1: roots and trunks: the axe bites deeper (WeaponData.wood_bonus).
@export var wooden: bool = false
## What it says when relit (translation keys, one picked at random).
@export var memory_lines: Array[StringName] = []
