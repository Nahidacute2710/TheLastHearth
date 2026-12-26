class_name SfxLibrary
extends Resource
## Sound id -> stream (an AudioStreamRandomizer where there are several takes). Written by
## tools/audio/sounds.py. Code plays sounds by id only (EventBus.sfx_requested); swapping a placeholder for
## a real, licensed file is done here in data/audio/sfx_library.tres, with no code change.

## Ids the game plays. A test checks that each one has a stream.
const IDS: Array[StringName] = [
	&"swing", &"hit", &"enemy_windup", &"dodge", &"pickup", &"cook_done", &"coin", &"ui_click",
	&"ore_hit", &"ore_break", &"hearth_kindle",
	&"bat_screech", &"thrower_aim", &"rock_throw", &"beetle_windup", &"beetle_crash",
	&"charge_up", &"charge_ready", &"swing_heavy", &"crit_hit",
	&"boss_slam_windup", &"boss_slam", &"boss_charge_windup", &"boss_summon", &"boss_roar", &"boss_warning",
	&"armor_break_windup", &"armor_break", &"charge_lv1", &"charge_lv2", &"charge_lv3",
	&"knife_throw", &"knife_return", &"ground_slam_windup", &"ground_slam", &"axe_spin", &"rhythm_tick",
	&"skill_fail", &"coal_blast", &"ash_step", &"fire_eye", &"parry", &"parry_success", &"perfect_dodge",
	&"chain_hook", &"coal_bridge", &"ember_mark", &"fire_ring", &"root_torch", &"warm_spread", &"warm_crackle",
	&"chest_open", &"gate_open", &"lever", &"puzzle_solved", &"puzzle_fail",
	&"boss_ding", &"furnace_hit", &"furnace_fed", &"furnace_load", &"furnace_smash", &"boss_red_hot", &"boss_sweep_windup", &"boss_sweep", &"boss_anvil", &"boss_bash_windup",
	&"boss_bash", &"rock_fall", &"whip_windup", &"whip_snap", &"rope_snap", &"fuse_burn", &"barrel_blast", &"egg_lay", &"egg_hatch", &"beetle_flip",
	&"furnace_alarm",
	&"alpha_howl", &"alpha_whimper", &"alpha_snarl", &"heart_glow", &"root_retreat", &"wisp_split", &"wisp_puff", &"wisp_spit", &"wisp_recall", &"wisp_dim", &"wisp_merge", &"lantern_snuff", &"lantern_relight", &"tree_fall", &"antler_ring", &"antler_dim", &"antler_blaze", &"antler_stomp",
	&"hit_pickaxe", &"hit_cleaver", &"hit_hammer", &"hit_axe", &"hit_pickaxe_armored", &"hit_cleaver_armored", &"hit_hammer_armored", &"hit_axe_armored", &"enemy_ash", &"player_hurt", &"heartbeat", &"pickup_ore", &"pickup_wood", &"pickup_soft", &"pickup_quest",
	&"statue_scrape", &"name_whisper", &"rite_note_coal", &"rite_note_leaf", &"rite_note_sap", &"rite_note_flame",
	&"guard_block", &"relight", &"relight_breath", &"cook_start", &"door_open", &"step_wood", &"step_stone", &"step_leaves", &"step_marble", &"step_earth",
]

@export var sounds: Dictionary[StringName, AudioStream] = {}
## Optional per-sound volume offset in dB (missing = 0).
@export var volume_db: Dictionary[StringName, float] = {}
## D5: sounds that announce an attack: own bus, own players, everything else steps back for them.
@export var warnings: Array[StringName] = []


func get_stream(id: StringName) -> AudioStream:
	return sounds.get(id, null)
