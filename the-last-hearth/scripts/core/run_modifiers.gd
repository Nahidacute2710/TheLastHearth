class_name RunModifiers
extends RefCounted
## The Whispers of the Flame taken this run (C4.2, docs/redesign/BLESSINGS.md) and what they change.
## Pure state: Player, weapons, skills and GameState ask the getters below. Cleared when a run ends
## (back to the tavern or death); never saved (a run is never saved halfway).

const TABLE: BlessingTable = preload("res://data/blessings/blessing_table.tres")

const SMOLDERING_COAL: StringName = &"smoldering_coal"
const LIGHT_STEP: StringName = &"light_step"
const HUNGRY_FIRE: StringName = &"hungry_fire"
const MINER_HANDS: StringName = &"miner_hands"
const NIGHT_EYES: StringName = &"night_eyes"
const DEEP_CRACK: StringName = &"deep_crack"
const HIDDEN_EDGE: StringName = &"hidden_edge"
const RINGING_ANVIL: StringName = &"ringing_anvil"
const FOREST_RHYTHM: StringName = &"forest_rhythm"
const ASH_UNDERFOOT: StringName = &"ash_underfoot"
const RETURNING_FLAME: StringName = &"returning_flame"
const FALLING_EMBERS: StringName = &"falling_embers"
const KILN: StringName = &"kiln"
const LAST_BREATH: StringName = &"last_breath"
const KEEPER_MEMORY: StringName = &"keeper_memory"

## At most this many whispers per run (one per altar).
const MAX_PER_RUN: int = 3
const CHOICES: int = 3
## Draw weights 🧪: Common 3, Rare 1; a whisper suiting the carried weapon or a slotted skill ×2.
const RARITY_WEIGHT: Dictionary[BlessingData.Rarity, float] = {BlessingData.Rarity.COMMON: 3.0, BlessingData.Rarity.RARE: 1.0}
const FIT_FACTOR: float = 2.0
## The altars are cold on day 1 (BLESSINGS.md §1).
const FIRST_DAY: int = 2

# Effect numbers 🧪 (BLESSINGS.md §2).
const MAX_HEALTH_BONUS: int = 1
const DODGE_COOLDOWN_FACTOR: float = 0.75
const KILL_WARMTH: int = 5
const MINING_BONUS: int = 1
const EXTRA_COAL_CHANCE: float = 0.25
const FOG_SIGHT_FACTOR: float = 1.3
const REVEAL_TIME: float = 5.0
const ARMOR_BREAK_BONUS: float = 2.0
const BACKSTAB_BONUS: int = 1
const KNIFE_BONUS: int = 1
const RHYTHM_WINDOW_BONUS: float = 0.15
const RHYTHM_FINISHER_WARMTH: int = 2
const TRAIL_TIME: float = 2.0
const TRAIL_SLOW: float = 0.6
const PARRY_COUNTER_FACTOR: int = 2
const PARRY_HEALS_PER_RUN: int = 3
const EMBER_BURST_RADIUS_BONUS: float = 12.0
const EMBER_BURST_DAMAGE_BONUS: int = 1
const KILN_WARMTH_MAX: int = 150
const KILN_SPELL_COST_FACTOR: float = 0.8
const LAST_BREATH_INVULNERABILITY: float = 1.5
const SPECIAL_COOLDOWN_FACTOR: float = 0.65

## Ids taken this run, in order.
var taken: Array[StringName] = []
## Altars (by node path) already used this run.
var used_altars: Array[String] = []
## D1: altars whose warmth she has rested at this run.
var rested_altars: Array[String] = []
var last_breath_used: bool = false
var parry_heals: int = 0


func clear() -> void:
	taken.clear()
	used_altars.clear()
	rested_altars.clear()
	last_breath_used = false
	parry_heals = 0


func has(id: StringName) -> bool:
	return taken.has(id)


func is_full() -> bool:
	return taken.size() >= MAX_PER_RUN


func take(id: StringName) -> bool:
	if has(id) or is_full() or TABLE.get_blessing(id) == null:
		return false
	taken.append(id)
	return true


## In the pool now: its unlock condition holds (BLESSINGS.md §2, last column).
static func is_unlocked(blessing: BlessingData) -> bool:
	var rule: String = blessing.unlock
	if rule == "":
		return true
	var arg: String = rule.get_slice(":", 1)
	match rule.get_slice(":", 0):
		"owns":
			return GameState.owns_weapon(StringName(arg))
		"skill":
			return GameState.skills.is_unlocked(StringName(arg))
		"flag":
			return GameState.world.has(StringName(arg))
		"slot":
			return not GameState.skills.unlocked_of(SkillData.Kind.MOVE).is_empty()
		"spells":
			return GameState.skills.unlocked_of(SkillData.Kind.SPELL).size() >= int(arg)
		"boss":
			return GameState.foreman_defeated
	push_warning("Unknown blessing unlock rule: %s" % rule)
	return false


static func pool() -> Array[BlessingData]:
	var found: Array[BlessingData] = []
	for blessing: BlessingData in TABLE.blessings:
		if is_unlocked(blessing):
			found.append(blessing)
	return found


## Up to CHOICES different whispers from the pool, weighted, never one already taken this run.
func draw(rng: RandomNumberGenerator) -> Array[BlessingData]:
	var left: Array[BlessingData] = []
	for blessing: BlessingData in pool():
		if not has(blessing.id):
			left.append(blessing)
	var picked: Array[BlessingData] = []
	while picked.size() < CHOICES and not left.is_empty():
		var total: float = 0.0
		for blessing: BlessingData in left:
			total += weight(blessing)
		var roll: float = rng.randf() * total
		var index: int = left.size() - 1
		for i: int in left.size():
			roll -= weight(left[i])
			if roll < 0.0:
				index = i
				break
		picked.append(left[index])
		left.remove_at(index)
	return picked


static func weight(blessing: BlessingData) -> float:
	var base: float = RARITY_WEIGHT.get(blessing.rarity, 1.0)
	return base * FIT_FACTOR if fits_loadout(blessing) else base


## Suits the carried weapon or a slotted skill.
static func fits_loadout(blessing: BlessingData) -> bool:
	var weapon: WeaponData = GameState.equipped_weapon
	if weapon != null and blessing.tags.has(weapon.id):
		return true
	for slot: int in SkillLoadout.SLOT_COUNT:
		var skill: SkillData = GameState.skills.get_equipped(slot)
		if skill != null and blessing.tags.has(skill.id):
			return true
	return false


# --- What the taken whispers change ---

func max_health_bonus() -> int:
	return MAX_HEALTH_BONUS if has(SMOLDERING_COAL) else 0


func dodge_cooldown_factor() -> float:
	return DODGE_COOLDOWN_FACTOR if has(LIGHT_STEP) else 1.0


func kill_warmth() -> int:
	return KILL_WARMTH if has(HUNGRY_FIRE) else 0


func mining_bonus() -> int:
	return MINING_BONUS if has(MINER_HANDS) else 0


func extra_coal_chance() -> float:
	return EXTRA_COAL_CHANCE if has(MINER_HANDS) else 0.0


func fog_sight_factor() -> float:
	return FOG_SIGHT_FACTOR if has(NIGHT_EYES) else 1.0


func reveals_attackers() -> bool:
	return has(NIGHT_EYES)


func armor_break_bonus() -> float:
	return ARMOR_BREAK_BONUS if has(DEEP_CRACK) else 0.0


func backstab_bonus() -> int:
	return BACKSTAB_BONUS if has(HIDDEN_EDGE) else 0


func knife_bonus() -> int:
	return KNIFE_BONUS if has(HIDDEN_EDGE) else 0


func leaves_hot_ring() -> bool:
	return has(RINGING_ANVIL)


func rhythm_window_bonus() -> float:
	return RHYTHM_WINDOW_BONUS if has(FOREST_RHYTHM) else 0.0


func rhythm_finisher_warmth() -> int:
	return RHYTHM_FINISHER_WARMTH if has(FOREST_RHYTHM) else 0


func leaves_ash_trail() -> bool:
	return has(ASH_UNDERFOOT)


func parry_counter_factor() -> int:
	return PARRY_COUNTER_FACTOR if has(RETURNING_FLAME) else 1


## Lửa Phản heals 1 on a parry, PARRY_HEALS_PER_RUN times per run. True when this parry heals.
func use_parry_heal() -> bool:
	if not has(RETURNING_FLAME) or parry_heals >= PARRY_HEALS_PER_RUN:
		return false
	parry_heals += 1
	return true


func ember_burst_radius_bonus() -> float:
	return EMBER_BURST_RADIUS_BONUS if has(FALLING_EMBERS) else 0.0


func ember_burst_damage_bonus() -> int:
	return EMBER_BURST_DAMAGE_BONUS if has(FALLING_EMBERS) else 0


func warmth_max() -> int:
	return KILN_WARMTH_MAX if has(KILN) else SkillLoadout.WARMTH_MAX


func skill_cost(skill: SkillData) -> int:
	if has(KILN) and skill.kind == SkillData.Kind.SPELL:
		return roundi(skill.warmth_cost * KILN_SPELL_COST_FACTOR)
	return skill.warmth_cost


## Hơi Thở Cuối: the first fatal hit of the run leaves 1 HP. True (once) when it saves Maren.
func use_last_breath() -> bool:
	if not has(LAST_BREATH) or last_breath_used:
		return false
	last_breath_used = true
	return true


## How much faster weapon special cooldowns run (1.0 = normal).
func special_cooldown_speed() -> float:
	return 1.0 / SPECIAL_COOLDOWN_FACTOR if has(KEEPER_MEMORY) else 1.0
