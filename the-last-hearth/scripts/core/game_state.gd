extends Node
## Session data: day, gold, bag, tavern stash, equipped gear.
## Bag = items picked up during a dungeon run. Stash = tavern storage (cooking reads from it).
## Rules (DECISION_LOG, CP-C): safe return moves the bag into the stash; death empties the bag
## except quest items; every return from the dungeon to the tavern starts a new day.

const BAG_SLOTS: int = 12
const STASH_SLOTS: int = 30
const HEARTH_TABLE: HearthTable = preload("res://data/hearth/hearth_levels.tres")
const STAFF_TABLE: StaffTable = preload("res://data/staff/staff_table.tres")
## Lô Nhân Viên: set once the Hiring Board has been read (its sparkle does not come back).
const STAFF_BOARD_SEEN_FLAG: StringName = &"staff_board_seen"
## S4 intro flags and the letter Maren reads in the intro.
const INTRO_SEEN_FLAG: StringName = &"intro_seen"
const HEARTH_LIT_FLAG: StringName = &"hearth_lit"
const INTRO_LETTER: StringName = &"LETTER_INTRO"
## S4: first-play hint ids (flag `hint_<id>` once shown).
## S5: the "End of demo" screen shows once, back in the tavern, after the first Foreman kill with
## the Hearth at this level or more 🧪.
const DEMO_END_HEARTH_LEVEL: int = 4
## R0: area unlocked by the first Hollow Foreman kill.
const FOREST_AREA: StringName = &"ash_forest"
## C6: the Vael Ruins open once the Ash Antler fell AND the Hearth Flame reached this level.
const RUINS_AREA: StringName = &"ashen_ruins"
const RUINS_HEARTH_LEVEL: int = 7
## The unsigned letter that falls out of the hearth when they open.
const RUINS_LETTER: StringName = &"LETTER_RUINS_OPEN"
## World flag set by the first Hollow Celebrant kill (opens the Root Coal Road, V5-14).
const CELEBRANT_FLAG: StringName = &"celebrant_down"
## C6.5 (RUINS_DESIGN.md §7.2): skills the Ruins can awaken: one more way to use them on the road.
## D1: Ember Coal for the first branch of a skill, and for changing it later 🧪.
const BRANCH_FIRST_COST: int = 2
const BRANCH_CHANGE_COST: int = 1
const AWAKENABLE: Array[StringName] = [&"chain_hook", &"ash_step", &"fire_eye", &"coal_bridge", &"root_torch"]
## C6.5: price of tempering a weapon at the Forge 🧪.
## D2: changing the branch of a fully forged weapon 🧪.
const FORGE_BRANCH_GOLD: int = 40
const TEMPER_GOLD: int = 200
const TEMPER_COAL: int = 15
const EMBER_COAL_ID: StringName = &"ember_coal"
const DEMO_END_FLAG: StringName = &"demo_end_seen"
## C4 (MIGRATION.md §6): the demo goal = the Hollow Demolisher beaten (Iron Key) and the stairs of
## 2-13 taken: the Foreman roars from below, then the "End of the demo" screen.
const DEMO_GOAL_FLAG: StringName = &"demo_goal_reached"
const DEMO_KEY_FLAG: StringName = &"key_iron"
## Last floor of the demo; deeper floors only in the full game (and debug builds).
const DEMO_LAST_FLOOR: int = 2
## The next level of the Hearth asks for wood from beyond the demo.
const DEMO_LAST_HEARTH: int = 5
## D1: people relit so far (world flag; the Name Wall shows it).
const RELIT_COUNT: StringName = &"relit_count"
const LUNCH_SLOTS: int = 2
const DEMO_FEATURE: String = "demo"
## C1 Warmth 🧪 (docs/redesign/SKILLS.md §1).
const WARMTH_START: int = 25
const WARMTH_START_HIGH: int = 40
const WARMTH_HIGH_HEARTH_LEVEL: int = 4
const WARMTH_PER_KILL: int = 8
const WARMTH_PER_FIRE: int = 15
const WARMTH_PER_SPECIAL_HIT: int = 6
const WARMTH_PER_NEAR_MISS: int = 10
const HINT_IDS: Array[StringName] = [
	&"take_weapon", &"go_down", &"pick_up", &"return", &"cook", &"kindle", &"charge", &"dodge",
	&"special", &"skills", &"altar", &"guard", &"unblockable", &"relight", &"swap", &"lunch",
]

## Why the Hearth Flame cannot be kindled (see get_kindle_block()).
const KINDLE_OK: StringName = &""
const KINDLE_MAX_LEVEL: StringName = &"max_level"
const KINDLE_NEED_GOLD: StringName = &"need_gold"
const KINDLE_NEED_EMBER: StringName = &"need_ember"
const KINDLE_NEED_WOOD: StringName = &"need_wood"
const BONFIRE_OK: StringName = &"ok"
const BONFIRE_LOCKED: StringName = &"locked"
const BONFIRE_WARM: StringName = &"warm"
const BONFIRE_NEED_GOLD: StringName = &"need_gold"
const BONFIRE_NEED_WOOD: StringName = &"need_wood"

## Why a weapon cannot be upgraded at the forge (see get_upgrade_block()).
const UPGRADE_OK: StringName = &""
const UPGRADE_NOT_OWNED: StringName = &"not_owned"
const UPGRADE_MAX_LEVEL: StringName = &"max_level"
const UPGRADE_NEED_HEARTH: StringName = &"need_hearth"
const UPGRADE_NEED_GOLD: StringName = &"need_gold"
const UPGRADE_NEED_EMBER: StringName = &"need_ember"
const UPGRADE_NEED_MATERIAL: StringName = &"need_material"
## D2 (ECONOMY_V2): gold per guest when everybody of the day got the very dish they asked for.
const FULL_TABLE_GOLD: int = 6
## C4.1: forging a new weapon from its blueprint (get_craft_block).
const CRAFT_OK: StringName = &""
const CRAFT_OWNED: StringName = &"owned"
const CRAFT_NO_BLUEPRINT: StringName = &"no_blueprint"
const CRAFT_NEED_GOLD: StringName = &"need_gold"
const CRAFT_NEED_EMBER: StringName = &"need_ember"
const CRAFT_NEED_WOOD: StringName = &"need_wood"
const HIRE_OK: StringName = &""
const HIRE_LOCKED: StringName = &"locked"
const HIRE_HIRED: StringName = &"hired"
const HIRE_NEED_GOLD: StringName = &"need_gold"

var equipped_weapon: WeaponData = null
## Weapons bought (or taken) at the rack: kept for good, also after death. Ids, in order of getting them.
var owned_weapons: Array[StringName] = []
## D1: the other weapon on Maren's back, swapped in with `swap_weapon`.
var second_weapon: WeaponData = null
## D1: dishes packed for the trip (at most LUNCH_SLOTS); eaten underground with `lunch`.
var lunchbox: Array[ItemData] = []
var bag: Inventory = Inventory.new(BAG_SLOTS)
var stash: Inventory = Inventory.new(STASH_SLOTS)
## R5: guest rooms of the inn (Hearth level 6+).
var inn: InnBook = InnBook.new()
## Lô Nhân Viên: hired tavern staff (full build, after the demo goal).
var staff: StaffRoster = StaffRoster.new()
var day: int = 1
var gold: int = 0
## Extra max health from food eaten in the tavern, for the next dungeon run (0 = none).
## Cleared when the player comes back to the tavern (safe or dead). One meal per run.
## Mirrors food_buff.buff_max_health (kept as its own field: HUD, player and old saves use it).
var max_health_buff: int = 0
## Bonfire Night lit: +max health on the next expedition (cleared on return or death).
var bonfire_warmth: bool = false
## L5: the dish eaten for the next dungeon run (null = none). All its buffs apply in the mine.
var food_buff: ItemData = null
## Customer id -> last day it was served.
var customer_served_day: Dictionary[StringName, int] = {}
## Hearth Flame level, 1 (start) to HEARTH_TABLE.max_level().
var hearth_level: int = 1
## Letter parts revealed so far (translation keys), in the order they were revealed.
var hearth_letters: Array[StringName] = []
## L4: the Hollow Foreman (boss) has been defeated at least once in this game.
var foreman_defeated: bool = false
## R4: the Ash Antler (forest boss) has been defeated at least once in this game.
var antler_defeated: bool = false
## S3: quest id -> QuestData.State (missing = NONE).
var quest_states: Dictionary[StringName, int] = {}
## S2: affinity points per customer id (not per seat).
var affinity: Dictionary[StringName, int] = {}
## S2: forge gold costs lower by this percent (a bond reward).
var forge_discount_percent: int = 0
## S1: story flags set by dialogues and events, in the order they were set.
var story_flags: Array[StringName] = []
## S0: forge level per weapon id (missing = 0, not upgraded).
var weapon_levels: Dictionary[StringName, int] = {}
## S5: seconds played in this save (counted by Main's PlayClock while a level is loaded).
var play_time: float = 0.0
## C5: play_time until which Warmth does not fill (Ash Antler fire ring).
var _warmth_frozen_until: float = -1.0
## R0: map board areas unlocked by story events (AreaData.id). Areas open from the start are not listed.
var unlocked_areas: Array[StringName] = []
## C1: unlocked skills, the one in each slot, and the run-only Warmth bar.
var skills: SkillLoadout = SkillLoadout.new()
## C4.2: the Whispers of the Flame taken this run (never saved).
var blessings: RunModifiers = RunModifiers.new()
## C2: lasting state of the fixed dungeon floors (chests, gates, keys, story items...).
var world: WorldFlags = WorldFlags.new()
## Bumped by every new game / load: per-run memories (the mine's) know a different game started.
var session_serial: int = 0

var _last_level_id: StringName = &""
## D2 (COMBAT_V2.md §8.6): the branch chosen for a fully forged weapon, by weapon id.
var weapon_branches: Dictionary[StringName, StringName] = {}
## Upgraded copy of the carried weapon (get_active_weapon), rebuilt when the weapon or its level changes.
var _active_weapon: WeaponData = null
var _active_source: WeaponData = null
var _active_level: int = -1


func _ready() -> void:
	EventBus.level_changed.connect(_on_level_changed)
	EventBus.player_died.connect(_on_player_died)
	EventBus.enemy_died.connect(_on_enemy_died_warmth)
	EventBus.fire_lit.connect(_on_fire_lit)
	EventBus.enemy_relit.connect(func(_data: EnemyData, _at: Vector2) -> void: world.set_flag(RELIT_COUNT, world.get_value(RELIT_COUNT) + 1))
	world.changed.connect(_on_world_flag_changed)


## Carries `weapon` in hand (and owns it from now on). The weapon it replaces goes on her back when
## that place is empty or held `weapon` itself.
func equip_weapon(weapon: WeaponData) -> void:
	if weapon != null and equipped_weapon != null and weapon != equipped_weapon \
			and (second_weapon == null or second_weapon == weapon):
		second_weapon = equipped_weapon
	equipped_weapon = weapon
	if weapon != null and not owned_weapons.has(weapon.id):
		owned_weapons.append(weapon.id)
	EventBus.weapon_equipped.emit(weapon)


## D1: puts an owned weapon on Maren's back (null = nothing). The one in hand is swapped with it.
func set_second_weapon(weapon: WeaponData) -> void:
	if weapon == second_weapon or (weapon != null and not owns_weapon(weapon.id)):
		return
	if weapon != null and weapon == equipped_weapon:
		if second_weapon != null:
			swap_weapons()
		return
	second_weapon = weapon
	EventBus.weapon_equipped.emit(equipped_weapon)


## The weapon on her back comes to hand. False when there is only one.
func swap_weapons() -> bool:
	if second_weapon == null or equipped_weapon == null:
		return false
	var other: WeaponData = second_weapon
	second_weapon = equipped_weapon
	equipped_weapon = other
	EventBus.weapon_equipped.emit(equipped_weapon)
	return true


func owns_weapon(id: StringName) -> bool:
	return owned_weapons.has(id)


## C4.1: why `weapon` cannot be forged from its blueprint now (CRAFT_OK when it can).
func get_craft_block(weapon: WeaponData) -> StringName:
	if weapon == null or owns_weapon(weapon.id):
		return CRAFT_OWNED
	if not Unlocks.is_blueprint_known(weapon):
		return CRAFT_NO_BLUEPRINT
	if gold < weapon.craft_gold:
		return CRAFT_NEED_GOLD
	if stash.count_of(HEARTH_TABLE.cost_item) < weapon.craft_coal:
		return CRAFT_NEED_EMBER
	if weapon.craft_wood > 0 and stash.count_of(HEARTH_TABLE.wood_item) < weapon.craft_wood:
		return CRAFT_NEED_WOOD
	return CRAFT_OK


## Forges `weapon` from its blueprint (gold + Ember Coal + Ash Wood from the stash) and carries it.
## `free` skips the cost (debug, tests), not the blueprint. Returns false and changes nothing when
## it cannot.
func craft_weapon(weapon: WeaponData, free: bool = false) -> bool:
	var block: StringName = get_craft_block(weapon)
	if block != CRAFT_OK and not (free and block != CRAFT_OWNED and block != CRAFT_NO_BLUEPRINT):
		return false
	if not free:
		stash.remove(HEARTH_TABLE.cost_item, weapon.craft_coal)
		if weapon.craft_wood > 0:
			stash.remove(HEARTH_TABLE.wood_item, weapon.craft_wood)
		add_gold(-weapon.craft_gold)
	equip_weapon(weapon)
	EventBus.autosave_requested.emit()
	return true


## True when the item is an owned weapon, in the bag or in the stash.
func owns_item_id(id: StringName) -> bool:
	if owns_weapon(id) or (equipped_weapon != null and equipped_weapon.id == id):
		return true
	return bag.has_item_id(id) or stash.has_item_id(id)


func is_customer_served_today(customer_id: StringName) -> bool:
	return customer_served_day.get(customer_id, 0) >= day


## Somebody had to take another dish today: no full-table tip (not saved; a reload forgives it).
var _other_dish_day: int = 0
## D5: the day whose guests are all served (TavernNight). Not saved: worked out again after loading.
var guests_gone_day: int = 0
## D5: Difficulty.Level, kept in the save. Change it with set_difficulty().
var difficulty: int = Difficulty.Level.NORMAL


func mark_customer_served(customer_id: StringName, right_dish: bool = true) -> void:
	customer_served_day[customer_id] = day
	if not right_dish:
		_other_dish_day = day
	EventBus.autosave_requested.emit()


## True when `item` can be eaten now: it is food, it is in the stash, the player is in the tavern
## and has not eaten this run yet.
func can_eat(item: ItemData) -> bool:
	return item != null and item.is_food() and food_buff == null \
		and SceneRouter.current_level_id == SceneRouter.TAVERN and stash.count_of(item) > 0


## Eats one `item` from the stash. Returns false (and changes nothing) when can_eat() is false.
func eat_from_stash(item: ItemData) -> bool:
	if not can_eat(item) or not stash.remove(item, 1):
		return false
	_set_food_buff(item)
	EventBus.autosave_requested.emit()
	return true


## D1 lunch box: only food, only from the stash in the tavern, while there is room.
func can_pack_lunch(item: ItemData) -> bool:
	return item != null and item.is_food() and lunchbox.size() < LUNCH_SLOTS \
		and SceneRouter.current_level_id == SceneRouter.TAVERN and stash.count_of(item) > 0


func pack_lunch(item: ItemData) -> bool:
	if not can_pack_lunch(item) or not stash.remove(item, 1):
		return false
	lunchbox.append(item)
	EventBus.lunchbox_changed.emit()
	EventBus.autosave_requested.emit()
	return true


func unpack_lunch(index: int) -> bool:
	if index < 0 or index >= lunchbox.size() or SceneRouter.current_level_id != SceneRouter.TAVERN:
		return false
	if stash.add(lunchbox[index], 1) > 0:
		return false
	lunchbox.remove_at(index)
	EventBus.lunchbox_changed.emit()
	EventBus.autosave_requested.emit()
	return true


## Eats the first packed dish underground: its buff replaces the one running, for the rest of the
## trip (one dish works at a time, as with the meal eaten at home). Returns the dish, null when none.
func eat_lunch() -> ItemData:
	if lunchbox.is_empty() or not SceneRouter.in_expedition():
		return null
	var item: ItemData = lunchbox.pop_front()
	_set_food_buff(item)
	EventBus.lunchbox_changed.emit()
	return item


## Dishes brought home go back on the shelf.
func _return_lunch() -> void:
	for i: int in range(lunchbox.size() - 1, -1, -1):
		if stash.add(lunchbox[i], 1) == 0:
			lunchbox.remove_at(i)
	EventBus.lunchbox_changed.emit()


func has_food_buff() -> bool:
	return food_buff != null


## Extra weapon damage from the dish eaten for this run.
func get_food_damage_bonus() -> int:
	return food_buff.buff_damage if food_buff != null else 0


## Move speed multiplier from the dish eaten for this run.
func get_food_speed_factor() -> float:
	return 1.0 + food_buff.buff_speed_percent / 100.0 if food_buff != null else 1.0


## Dodge cooldown multiplier from the dish eaten for this run.
func get_food_dodge_cooldown_factor() -> float:
	return maxf(1.0 - food_buff.buff_dodge_cooldown_percent / 100.0, 0.1) if food_buff != null else 1.0


## Seconds per healed health point in the mine (0 = no healing).
func get_food_regen_interval() -> float:
	return food_buff.buff_regen_interval if food_buff != null else 0.0


## R3: extra clear sight in the Ash Fog (px) from the dish eaten for this run.
func get_food_fog_vision_bonus() -> float:
	return food_buff.buff_fog_vision if food_buff != null else 0.0


## Kills per 1 health healed this run (R4 dish; 0 = none).
func get_food_heal_on_kill() -> int:
	return food_buff.buff_heal_on_kill if food_buff != null else 0


## D3: how much more everything cracks the Hollow this run.
func get_food_crack_factor() -> float:
	return 1.0 + food_buff.buff_crack_percent / 100.0 if food_buff != null else 1.0


## Damage less taken from blasts this run (R3).
func get_food_blast_resist() -> int:
	return food_buff.buff_blast_resist if food_buff != null else 0


func _set_food_buff(item: ItemData) -> void:
	if food_buff == item:
		return
	food_buff = item
	EventBus.food_buff_changed.emit(food_buff)
	var amount: int = item.buff_max_health if item != null else 0
	if max_health_buff != amount:
		max_health_buff = amount
		EventBus.max_health_buff_changed.emit(max_health_buff)


func get_hearth_table() -> HearthTable:
	return HEARTH_TABLE


## Data of the next level, or null at the maximum level offered now (R5: levels 6–7 need the Ash Forest).
func get_next_hearth_level() -> HearthLevelData:
	return HEARTH_TABLE.get_level(hearth_level + 1) if hearth_level < get_hearth_level_cap() else null


func is_hearth_max_level() -> bool:
	return hearth_level >= get_hearth_level_cap()


## Highest Hearth level offered now: 5 until the Ash Forest is unlocked, then 7 (R5).
func get_hearth_level_cap() -> int:
	return HEARTH_TABLE.offered_max_level(is_area_id_unlocked, world.has)


## KINDLE_OK when the next level can be paid now, else the first reason it cannot
## (max level, then gold, then Ember Coal in the stash).
func get_kindle_block() -> StringName:
	var next: HearthLevelData = get_next_hearth_level()
	if next == null:
		return KINDLE_MAX_LEVEL
	if gold < next.gold_cost:
		return KINDLE_NEED_GOLD
	if stash.count_of(HEARTH_TABLE.cost_item) < next.ember_cost:
		return KINDLE_NEED_EMBER
	if next.wood_cost > 0 and stash.count_of(HEARTH_TABLE.wood_item) < next.wood_cost:
		return KINDLE_NEED_WOOD
	return KINDLE_OK


## Pays the next level (gold + Ember Coal from the stash) and raises the Hearth Flame.
## `free` skips the cost (debug key). Returns false and changes nothing when it cannot.
func kindle_hearth(free: bool = false) -> bool:
	var next: HearthLevelData = get_next_hearth_level()
	if next == null or (not free and get_kindle_block() != KINDLE_OK):
		return false
	if not free:
		stash.remove(HEARTH_TABLE.cost_item, next.ember_cost)
		if next.wood_cost > 0:
			stash.remove(HEARTH_TABLE.wood_item, next.wood_cost)
		add_gold(-next.gold_cost)
	hearth_level = next.level
	_sync_inn_rooms()
	pay_owed_skills()
	if next.letter_key != &"" and not hearth_letters.has(next.letter_key):
		hearth_letters.append(next.letter_key)
	open_ruins_if_ready()
	EventBus.hearth_level_changed.emit(hearth_level)
	EventBus.hearth_kindled.emit(hearth_level)
	EventBus.autosave_requested.emit()
	return true


func get_weapon_level(id: StringName) -> int:
	return weapon_levels.get(id, 0)


## The next forge upgrade of `weapon`, or null at its maximum level.
func get_next_upgrade(weapon: WeaponData) -> WeaponUpgrade:
	return weapon.get_upgrade(get_weapon_level(weapon.id)) if weapon != null else null


## UPGRADE_OK when the next upgrade of `weapon` can be paid now, else the first reason it cannot
## (not owned, max level, Hearth Flame level, gold, then Ember Coal in the stash).
func get_upgrade_block(weapon: WeaponData) -> StringName:
	if weapon == null or not owns_weapon(weapon.id):
		return UPGRADE_NOT_OWNED
	var next: WeaponUpgrade = get_next_upgrade(weapon)
	if next == null:
		return UPGRADE_MAX_LEVEL
	if hearth_level < next.min_hearth_level:
		return UPGRADE_NEED_HEARTH
	if gold < get_upgrade_gold_cost(next):
		return UPGRADE_NEED_GOLD
	if stash.count_of(HEARTH_TABLE.cost_item) < next.coal_cost:
		return UPGRADE_NEED_EMBER
	if next.material != null and stash.count_of(next.material) < next.material_count:
		return UPGRADE_NEED_MATERIAL
	return UPGRADE_OK


## Pays the next forge upgrade of `weapon` (gold + Ember Coal from the stash) and raises its level.
## `free` skips the cost and the hearth requirement (debug key), not ownership. Returns false and
## changes nothing when it cannot.
func upgrade_weapon(weapon: WeaponData, free: bool = false) -> bool:
	var next: WeaponUpgrade = get_next_upgrade(weapon)
	if next == null or not owns_weapon(weapon.id):
		return false
	if not free:
		if get_upgrade_block(weapon) != UPGRADE_OK:
			return false
		stash.remove(HEARTH_TABLE.cost_item, next.coal_cost)
		if next.material != null:
			stash.remove(next.material, next.material_count)
		add_gold(-get_upgrade_gold_cost(next))
	weapon_levels[weapon.id] = get_weapon_level(weapon.id) + 1
	EventBus.weapon_upgraded.emit(weapon, weapon_levels[weapon.id])
	EventBus.autosave_requested.emit()
	return true


## D2: the branch of a fully forged weapon; &"" = not forged that far, or not chosen yet.
func get_weapon_branch(weapon: WeaponData) -> StringName:
	if weapon == null or get_weapon_level(weapon.id) < weapon.max_forge_level():
		return &""
	var chosen: StringName = weapon_branches.get(weapon.id, &"")
	return chosen if weapon.branches.has(chosen) else &""


## The first choice is free, changing it later costs FORGE_BRANCH_GOLD.
func get_forge_branch_cost(weapon: WeaponData) -> int:
	return 0 if get_weapon_branch(weapon) == &"" else FORGE_BRANCH_GOLD


func can_choose_forge_branch(weapon: WeaponData, branch: StringName) -> bool:
	return weapon != null and owns_weapon(weapon.id) and get_weapon_level(weapon.id) >= weapon.max_forge_level() \
			and weapon.branches.has(branch) and get_weapon_branch(weapon) != branch and gold >= get_forge_branch_cost(weapon)


func choose_forge_branch(weapon: WeaponData, branch: StringName) -> bool:
	if not can_choose_forge_branch(weapon, branch):
		return false
	var cost: int = get_forge_branch_cost(weapon)
	if cost > 0:
		add_gold(-cost)
	weapon_branches[weapon.id] = branch
	EventBus.weapon_upgraded.emit(weapon, get_weapon_level(weapon.id))
	EventBus.autosave_requested.emit()
	return true


## The carried weapon with its forge upgrades applied (null when nothing is carried). Combat reads
## this; `equipped_weapon` stays the plain resource (rack, save, HUD compare by it).
func get_active_weapon() -> WeaponData:
	if equipped_weapon == null:
		return null
	var level: int = get_weapon_level(equipped_weapon.id)
	if level <= 0:
		return equipped_weapon
	if _active_source != equipped_weapon or _active_level != level or _active_weapon == null or _active_weapon.branch != get_weapon_branch(equipped_weapon):
		_active_weapon = forged_weapon(equipped_weapon, level)
		_active_weapon.branch = get_weapon_branch(equipped_weapon)
		_active_source = equipped_weapon
		_active_level = level
	return _active_weapon


## A copy of `weapon` with its first `level` forge upgrades applied; `weapon` is never changed.
## (Lives here, not in WeaponData: a script naming its own class leaks at exit.)
func forged_weapon(weapon: WeaponData, level: int) -> WeaponData:
	var copy: WeaponData = weapon.duplicate() as WeaponData
	for i: int in mini(level, weapon.max_forge_level()):
		var upgrade: WeaponUpgrade = weapon.get_upgrade(i)
		copy.damage += upgrade.damage
		copy.charge_damage_bonus += upgrade.charged_damage
		copy.timing_factor *= upgrade.cooldown_factor
		copy.knockback_bonus += upgrade.knockback + upgrade.charged_knockback
		copy.radius_bonus += upgrade.hit_radius
		copy.crit_chance += upgrade.crit_chance
		copy.mining_damage += upgrade.mining_damage
		if upgrade.chopping_damage != 0:
			copy.chopping_damage = copy.get_chopping_damage() + upgrade.chopping_damage
		copy.finisher_damage_bonus += upgrade.combo_damage
	return copy


## Gold price of a forge upgrade after the bond discount (S2), rounded up.
func get_upgrade_gold_cost(upgrade: WeaponUpgrade) -> int:
	return ceili(upgrade.gold_cost * (100 - forge_discount_percent) / 100.0)


func get_affinity(customer_id: StringName) -> int:
	return affinity.get(customer_id, 0)


## Milestones of `customer` reached so far (0..3).
func get_bond_level(customer: CustomerData) -> int:
	var reached: int = 0
	for milestone: AffinityMilestone in customer.milestones:
		if get_affinity(customer.id) >= milestone.points:
			reached += 1
	return reached


## Story flag set when milestone `index` (0-based) of `customer_id` is reached / its dialogue seen.
static func bond_flag(customer_id: StringName, index: int, seen: bool = false) -> StringName:
	return StringName("bond_%s_%d%s" % [customer_id, index + 1, "_seen" if seen else ""])


## Adds affinity points; every milestone reached for the first time gives its reward now (items to the
## stash, gold, forge discount), sets its flag and shows a toast. Returns the indexes newly reached.
func add_affinity(customer: CustomerData, points: int) -> Array[int]:
	var before: int = get_bond_level(customer)
	affinity[customer.id] = get_affinity(customer.id) + maxi(points, 0)
	var reached: Array[int] = []
	for i: int in range(before, get_bond_level(customer)):
		if has_flag(bond_flag(customer.id, i)):
			continue
		set_flag(bond_flag(customer.id, i))
		_give_bond_reward(customer, customer.milestones[i])
		reached.append(i)
	if not reached.is_empty():
		pay_owed_skills()
	EventBus.affinity_changed.emit(customer.id, get_affinity(customer.id))
	# Serving saves before the points are added; save again so they and any gift are not lost (BUG-007).
	EventBus.autosave_requested.emit()
	return reached


## The first milestone of `customer` reached but whose dialogue was not seen yet (-1 = none).
func get_unseen_bond(customer: CustomerData) -> int:
	for i: int in customer.milestones.size():
		if has_flag(bond_flag(customer.id, i)) and not has_flag(bond_flag(customer.id, i, true)):
			return i
	return -1


func _give_bond_reward(customer: CustomerData, milestone: AffinityMilestone) -> void:
	var parts: PackedStringArray = []
	if milestone.reward_item != null and milestone.reward_count > 0:
		if stash.can_add(milestone.reward_item, milestone.reward_count):
			stash.add(milestone.reward_item, milestone.reward_count)
		else:
			stash.add_ignoring_limit(milestone.reward_item, milestone.reward_count)
		parts.append("%d %s" % [milestone.reward_count, tr(milestone.reward_item.name_key)])
	if milestone.reward_gold > 0:
		add_gold(milestone.reward_gold)
		parts.append(tr(&"BOND_REWARD_GOLD") % milestone.reward_gold)
	if milestone.forge_discount_percent > forge_discount_percent:
		forge_discount_percent = milestone.forge_discount_percent
		parts.append(tr(&"BOND_REWARD_FORGE") % forge_discount_percent)
	EventBus.toast_requested.emit(tr(&"BOND_REWARD") % [tr(customer.name_key), ", ".join(parts)])
	EventBus.sfx_requested.emit(&"hearth_kindle")


func get_quest_state(id: StringName) -> int:
	return quest_states.get(id, QuestData.State.NONE)


## Quests in the given state, in QuestBook order (for the quest log and the mine).
func get_quests(state: int) -> Array[QuestData]:
	var result: Array[QuestData] = []
	for quest: QuestData in QuestBook.all():
		if get_quest_state(quest.id) == state:
			result.append(quest)
	return result


## True when the player carries the quest's item (bag or stash).
func has_quest_item(quest: QuestData) -> bool:
	return quest.item != null and (bag.count_of(quest.item) > 0 or stash.count_of(quest.item) > 0)


## Starts `quest` (no-op unless not started yet). Sets the flag quest_<id>_started.
func start_quest(quest: QuestData) -> bool:
	if get_quest_state(quest.id) != QuestData.State.NONE:
		return false
	quest_states[quest.id] = QuestData.State.ACTIVE
	set_flag(StringName("quest_%s_started" % quest.id))
	EventBus.toast_requested.emit(tr(&"QUEST_STARTED") % tr(quest.title_key))
	EventBus.quest_changed.emit(quest.id, QuestData.State.ACTIVE)
	EventBus.autosave_requested.emit()
	return true


## Turns `quest` in: takes its item (bag first, then stash), gives the gold and the letter part.
## The giver adds the affinity. Returns false and changes nothing when it is not active or the item
## is missing.
func complete_quest(quest: QuestData) -> bool:
	if get_quest_state(quest.id) != QuestData.State.ACTIVE or not has_quest_item(quest):
		return false
	if not bag.remove(quest.item, 1):
		stash.remove(quest.item, 1)
	quest_states[quest.id] = QuestData.State.DONE
	set_flag(StringName("quest_%s_done" % quest.id))
	pay_owed_skills()
	add_gold(quest.reward_gold)
	if quest.letter_key != &"" and not hearth_letters.has(quest.letter_key):
		hearth_letters.append(quest.letter_key)
	EventBus.toast_requested.emit(tr(&"QUEST_DONE") % [tr(quest.title_key), quest.reward_gold])
	EventBus.sfx_requested.emit(&"hearth_kindle")
	EventBus.quest_changed.emit(quest.id, QuestData.State.DONE)
	EventBus.autosave_requested.emit()
	return true


func has_flag(flag: StringName) -> bool:
	return story_flags.has(flag)


## Sets a story flag (no-op for an empty or already set flag).
func set_flag(flag: StringName) -> void:
	if flag != &"" and not story_flags.has(flag):
		story_flags.append(flag)
		EventBus.story_flag_set.emit(flag)


## Removes every flag that starts with `prefix` (debug key: show the first-play hints again).
func clear_flags_with_prefix(prefix: String) -> void:
	story_flags = story_flags.filter(func(flag: StringName) -> bool: return not String(flag).begins_with(prefix))


## S4: the intro is over (watched, skipped, or not played). Lights the Hearth Flame. `add_letter`
## keeps the intro letter at the hearth (only when the intro was actually shown).
func mark_intro_seen(add_letter: bool) -> void:
	set_flag(INTRO_SEEN_FLAG)
	set_flag(HEARTH_LIT_FLAG)
	if add_letter and not hearth_letters.has(INTRO_LETTER):
		hearth_letters.insert(0, INTRO_LETTER)


## The fireplace burns once the intro lit it (or any save past level 1).
func is_hearth_lit() -> bool:
	return has_flag(HEARTH_LIT_FLAG) or hearth_level > 1


## C4: the demo goal is reached (stairs of 2-13 after the floor-2 mini-boss) and its screen not
## shown yet.
func should_show_demo_end() -> bool:
	return has_flag(DEMO_GOAL_FLAG) and not has_flag(DEMO_END_FLAG)


## An exported demo (export feature "demo"): floors below DEMO_LAST_FLOOR stay shut. Debug builds and
## the full game go on.
static func is_demo_build() -> bool:
	return OS.has_feature(DEMO_FEATURE) and not OS.is_debug_build()


## "12:05" under an hour, "1:02:03" from one hour.
static func format_play_time(seconds: float) -> String:
	var total: int = maxi(int(seconds), 0)
	var hours: int = total / 3600
	var minutes: int = (total / 60) % 60
	if hours > 0:
		return "%d:%02d:%02d" % [hours, minutes, total % 60]
	return "%d:%02d" % [minutes, total % 60]


## Records a Hollow Foreman kill. The first one also reveals `letter_key` (a letter part shown at
## the hearth). Returns true for the first kill.
func record_foreman_kill(letter_key: StringName) -> bool:
	var first: bool = not foreman_defeated
	foreman_defeated = true
	unlock_area(FOREST_AREA)
	if first and letter_key != &"" and not hearth_letters.has(letter_key):
		hearth_letters.append(letter_key)
	EventBus.foreman_defeated.emit(first)
	return first


## R4: saves an Ash Antler kill. Returns true on the first kill (then the letter part is revealed).
func record_antler_kill(letter_key: StringName) -> bool:
	var first: bool = not antler_defeated
	antler_defeated = true
	if first and letter_key != &"" and not hearth_letters.has(letter_key):
		hearth_letters.append(letter_key)
	open_ruins_if_ready()
	EventBus.antler_defeated.emit(first)
	return first


## C6 (RUINS_DESIGN §1.1): the Ruins appear on the map board after the Ash Antler and Hearth level 7,
## with an unsigned letter from the hearth. Never in the exported demo. Returns true when they open now.
func open_ruins_if_ready(notify: bool = true) -> bool:
	if not antler_defeated or hearth_level < RUINS_HEARTH_LEVEL or is_demo_build():
		return false
	if not hearth_letters.has(RUINS_LETTER):
		hearth_letters.append(RUINS_LETTER)
	return unlock_area(RUINS_AREA, notify)


## C6: counts a Hollow Celebrant kill (world flag, saved with the others). True for the first one.
func record_celebrant_kill() -> bool:
	var first: bool = world.set_flag(CELEBRANT_FLAG)
	EventBus.celebrant_defeated.emit(first)
	return first


## C6 (RUINS_DESIGN §7.2): the skill was awakened at the Fire Altar (one more way to use it on the
## road, never more damage). Kept as world flag `awake_<skill>`.
func is_skill_awakened(id: StringName) -> bool:
	return world.has(StringName("awake_" + String(id)))


## C6.5: awakenings won from the Ruins' mini-bosses and boss (world flags `awakening_1`..4), not spent.
func get_awakenings_left() -> int:
	var left: int = 0
	for i: int in range(1, 5):
		left += 1 if world.has(StringName("awakening_%d" % i)) else 0
	for id: StringName in AWAKENABLE:
		left -= 1 if is_skill_awakened(id) else 0
	return maxi(left, 0)


## Unlocked skills that can still be awakened.
func get_awakenable_skills() -> Array[SkillData]:
	var list: Array[SkillData] = []
	for id: StringName in AWAKENABLE:
		if skills.is_unlocked(id) and not is_skill_awakened(id):
			list.append(SkillDB.get_skill(id))
	return list


func awaken_skill(id: StringName) -> bool:
	if get_awakenings_left() <= 0 or not id in AWAKENABLE or not skills.is_unlocked(id) or is_skill_awakened(id):
		return false
	world.set_flag(StringName("awake_" + String(id)))
	EventBus.skills_changed.emit()
	EventBus.autosave_requested.emit()
	return true


## C6.5: a fully forged weapon whose old plan was found in the Ruins can be tempered in fire: only
## its look changes (SwingTrail embers), never its numbers.
func is_weapon_tempered(id: StringName) -> bool:
	return world.has(StringName("tempered_" + String(id)))


func can_temper(weapon: WeaponData) -> bool:
	return owns_weapon(weapon.id) and get_next_upgrade(weapon) == null and not is_weapon_tempered(weapon.id) \
			and world.has(StringName("blueprint3_" + String(weapon.id)))


func get_temper_block(weapon: WeaponData) -> StringName:
	if not can_temper(weapon):
		return UPGRADE_MAX_LEVEL
	if gold < TEMPER_GOLD:
		return UPGRADE_NEED_GOLD
	return UPGRADE_OK if stash.count_of(HEARTH_TABLE.cost_item) >= TEMPER_COAL else UPGRADE_NEED_EMBER


func temper_weapon(weapon: WeaponData) -> bool:
	if get_temper_block(weapon) != UPGRADE_OK:
		return false
	stash.remove(HEARTH_TABLE.cost_item, TEMPER_COAL)
	add_gold(-TEMPER_GOLD)
	world.set_flag(StringName("tempered_" + String(weapon.id)))
	EventBus.weapon_upgraded.emit(weapon, get_weapon_level(weapon.id))
	EventBus.autosave_requested.emit()
	return true


## True when content tied to the area id (ItemData/RecipeData.requires_area) is offered: &"" or unlocked.
func is_area_id_unlocked(id: StringName) -> bool:
	return id == &"" or unlocked_areas.has(id)


## The weapons of `list` that are offered now (requires_area unlocked), in order.
func offered_weapons(list: Array[WeaponData]) -> Array[WeaponData]:
	var offered: Array[WeaponData] = []
	for weapon: WeaponData in list:
		if is_area_id_unlocked(weapon.requires_area):
			offered.append(weapon)
	return offered


## R0: an area can be chosen on the map board when it is open from the start or was unlocked.
func is_area_unlocked(area: AreaData) -> bool:
	return area != null and (area.unlocked_from_start or unlocked_areas.has(area.id))


## Unlocks a map board area. Returns true when it was locked before (then area_unlocked is emitted
## unless `notify` is false, as when loading a save).
func unlock_area(id: StringName, notify: bool = true) -> bool:
	if id == &"" or unlocked_areas.has(id):
		return false
	unlocked_areas.append(id)
	if notify:
		EventBus.area_unlocked.emit(id)
		EventBus.toast_requested.emit(tr(&"TOAST_AREA_UNLOCKED") % tr(StringName("AREA_" + String(id).to_upper())))
	return true


## R0/R1: packs what an area needs into the bag when setting out from the map board: up to
## `pack_ember_coal` Ember Coal from the stash (for lanterns). The bag follows the usual rules:
## lost on death, stored back in the stash on return. Returns how much coal was packed.
func pack_for_area(area: AreaData) -> int:
	if area == null or area.pack_ember_coal <= 0:
		return 0
	var coal: ItemData = ItemDB.get_item(EMBER_COAL_ID)
	var wanted: int = mini(area.pack_ember_coal, stash.count_of(coal))
	if wanted <= 0:
		return 0
	var not_packed: int = bag.add(coal, wanted)
	var packed: int = wanted - not_packed
	stash.remove(coal, packed)
	return packed


func get_cook_batch_size() -> int:
	return HEARTH_TABLE.cook_batch_size(hearth_level)


func get_cook_time_factor() -> float:
	var cook: StaffData = STAFF_TABLE.get_role(StaffData.Role.COOK)
	var helped: bool = cook != null and staff.is_working(cook.id)
	return HEARTH_TABLE.cook_time_factor(hearth_level) * (cook.cook_time_factor if helped else 1.0)


func get_customer_slots() -> int:
	return HEARTH_TABLE.customer_slots(hearth_level)


func get_hearth_max_health_bonus() -> int:
	return HEARTH_TABLE.max_health_bonus(hearth_level) + (HEARTH_TABLE.bonfire_max_health if bonfire_warmth else 0)


## BONFIRE_OK when the Bonfire Night can be lit now, else why not.
func get_bonfire_block() -> StringName:
	if hearth_level < HEARTH_TABLE.bonfire_level:
		return BONFIRE_LOCKED
	if bonfire_warmth:
		return BONFIRE_WARM
	if gold < HEARTH_TABLE.bonfire_gold:
		return BONFIRE_NEED_GOLD
	if stash.count_of(HEARTH_TABLE.wood_item) < HEARTH_TABLE.bonfire_wood:
		return BONFIRE_NEED_WOOD
	return BONFIRE_OK


## D5: Ash Wood left after a Bonfire Night when that is too little for the next hearth level (which can
## be worked towards now); -1 when burning it costs nothing she will miss.
func get_bonfire_shortfall() -> int:
	var next: HearthLevelData = get_next_hearth_level()
	if next == null or next.wood_cost <= 0:
		return -1
	var left: int = stash.count_of(HEARTH_TABLE.wood_item) - HEARTH_TABLE.bonfire_wood
	return left if left < next.wood_cost else -1


## Pays the Bonfire Night (gold + Ash Wood from the stash): +max health on the next expedition.
func light_bonfire() -> bool:
	if get_bonfire_block() != BONFIRE_OK:
		return false
	stash.remove(HEARTH_TABLE.wood_item, HEARTH_TABLE.bonfire_wood)
	add_gold(-HEARTH_TABLE.bonfire_gold)
	_set_bonfire_warmth(true)
	EventBus.sfx_requested.emit(&"hearth_kindle")
	EventBus.toast_requested.emit(tr(&"TOAST_BONFIRE_LIT") % HEARTH_TABLE.bonfire_max_health)
	EventBus.autosave_requested.emit()
	return true


func _set_bonfire_warmth(on: bool) -> void:
	if bonfire_warmth == on:
		return
	bonfire_warmth = on
	EventBus.max_health_buff_changed.emit(max_health_buff)


func get_dodge_distance_factor() -> float:
	return HEARTH_TABLE.dodge_distance_factor(hearth_level)


## The last guest of the day is served: everybody got their own dish, so they leave a tip together.
func pay_full_table() -> int:
	var guests: int = customer_served_day.values().count(day)
	if guests < 2 or _other_dish_day == day:
		return 0
	add_gold(guests * FULL_TABLE_GOLD)
	EventBus.full_table_served.emit()
	return guests * FULL_TABLE_GOLD


func add_gold(amount: int) -> void:
	gold = maxi(gold + amount, 0)
	EventBus.gold_changed.emit(gold)


func advance_day() -> void:
	day += 1
	_settle_inn()
	StaffWork.start_day(self)
	ThinSoup.morning(self)
	EventBus.day_changed.emit(day)


## R5: a served customer takes a free room for the night (when the inn has rooms and they stay at
## inns: CustomerData.breakfast_item). Returns true when they checked in.
func check_in_lodger(customer: CustomerData) -> bool:
	if customer == null or customer.breakfast_item == null or inn.check_in(customer.id) < 0:
		return false
	EventBus.toast_requested.emit(tr(&"TOAST_INN_CHECK_IN") % tr(customer.name_key))
	return true


## R5: serves the breakfast of room `index` from the stash: tip + affinity, the lodger leaves.
## `extra_tip`: the server's tip when they carried it (Lô Nhân Viên).
## Returns false (and changes nothing) when the room is not waiting or the dish is missing.
func serve_breakfast(index: int, extra_tip: int = 0) -> bool:
	if index < 0 or index >= inn.room_count() or inn.get_state(index) != InnBook.RoomState.BREAKFAST:
		return false
	var customer: CustomerData = CustomerDB.get_customer(inn.get_guest(index))
	if customer == null or customer.breakfast_item == null or not stash.remove(customer.breakfast_item, 1):
		return false
	inn.finish_breakfast(index)
	add_gold(HEARTH_TABLE.breakfast_tip + extra_tip)
	add_affinity(customer, HEARTH_TABLE.breakfast_points)
	EventBus.sfx_requested.emit(&"coin")
	EventBus.toast_requested.emit(tr(&"TOAST_INN_BREAKFAST") % [tr(customer.name_key), HEARTH_TABLE.breakfast_tip + extra_tip])
	return true


## Morning: lodgers pay rent (warm rooms burn 1 Ash Wood each for more), yesterday's leave.
func _settle_inn() -> void:
	var paying: Array[StringName] = inn.start_new_day()
	if paying.is_empty():
		return
	var total: int = 0
	var warm: bool = HEARTH_TABLE.has_warm_rooms(hearth_level)
	for guest: StringName in paying:
		total += HEARTH_TABLE.room_rent
		if warm and stash.remove(HEARTH_TABLE.wood_item, 1):
			total += HEARTH_TABLE.warm_room_bonus
	add_gold(total)
	EventBus.toast_requested.emit(tr(&"TOAST_INN_RENT") % [paying.size(), total])


func _sync_inn_rooms() -> void:
	inn.set_room_count(HEARTH_TABLE.inn_rooms(hearth_level))


## Moves everything from the bag into the stash. Items that do not fit stay in the bag.
func store_bag_in_stash() -> void:
	for stack: ItemStack in bag.get_stacks():
		var not_stored: int = stash.add(stack.item, stack.count)
		var stored: int = stack.count - not_stored
		if stored > 0:
			bag.remove(stack.item, stored)


## Death penalty: the bag is lost except quest items. Equipped gear is kept.
func set_difficulty(level: int) -> void:
	difficulty = level if Difficulty.NAME_KEYS.has(level) else Difficulty.Level.NORMAL
	Difficulty.reset()


func apply_death_penalty() -> void:
	bag.clear_except_quest_items()


## The ONLY way to start a new game: resets every part of the session (day, gold, bag, stash,
## equipped weapon, served customers, level tracking) and notifies every listener (HUD, weapon rack...).
## Settings such as the locale are not session data and are kept.
## In-progress cooking lives in the tavern level, which is unloaded before a new game starts.
func start_new_game() -> void:
	_clear_session()
	_notify_session_changed()


## Wipes session fields without notifying. Used by start_new_game() and from_dict().
## Any new session field must be cleared here (a test checks the common ones).
func _clear_session() -> void:
	equipped_weapon = null
	second_weapon = null
	lunchbox.clear()
	owned_weapons.clear()
	bag.clear()
	stash.clear()
	day = 1
	gold = 0
	customer_served_day.clear()
	_other_dish_day = 0
	guests_gone_day = 0
	set_difficulty(Difficulty.Level.NORMAL)
	max_health_buff = 0
	food_buff = null
	bonfire_warmth = false
	hearth_level = 1
	hearth_letters.clear()
	foreman_defeated = false
	antler_defeated = false
	weapon_levels.clear()
	weapon_branches.clear()
	story_flags.clear()
	affinity.clear()
	quest_states.clear()
	forge_discount_percent = 0
	play_time = 0.0
	_warmth_frozen_until = -1.0
	unlocked_areas.clear()
	inn.clear()
	staff.clear()
	skills.clear()
	_end_run_blessings()
	world.clear()
	session_serial += 1
	_active_weapon = null
	_active_source = null
	_active_level = -1
	_last_level_id = &""


## Pushes the whole state to listeners after a reset or a load (bag/stash emit their own `changed`).
func _notify_session_changed() -> void:
	EventBus.day_changed.emit(day)
	EventBus.gold_changed.emit(gold)
	EventBus.weapon_equipped.emit(equipped_weapon)
	EventBus.lunchbox_changed.emit()
	EventBus.max_health_buff_changed.emit(max_health_buff)
	EventBus.food_buff_changed.emit(food_buff)
	EventBus.hearth_level_changed.emit(hearth_level)
	EventBus.skills_changed.emit()
	EventBus.warmth_changed.emit(skills.warmth, skills.warmth_max)
	EventBus.staff_changed.emit()


func _on_level_changed(level_id: StringName) -> void:
	var from_dungeon: bool = SceneRouter.is_expedition(_last_level_id)
	var from_test_room: bool = _last_level_id == SceneRouter.TEST_ROOM
	_last_level_id = level_id
	if not from_dungeon and SceneRouter.is_expedition(level_id):
		_end_run_blessings()
		set_warmth(get_run_start_warmth())
	elif from_dungeon and not SceneRouter.is_expedition(level_id):
		_end_run_blessings()
		set_warmth(0)
	# The debug test room is outside the game's days: leaving it stores nothing and passes no day.
	if from_dungeon and level_id == SceneRouter.TAVERN and not from_test_room:
		_report_stored(_store_and_count())
		if not bag.is_empty():
			EventBus.toast_requested.emit(tr(&"TOAST_STASH_FULL"))
		_return_lunch()
		_set_food_buff(null)
		_set_bonfire_warmth(false)
		RoadAdvice.came_home()
		advance_day()
		EventBus.autosave_requested.emit()


func _store_and_count() -> Dictionary[ItemData, int]:
	var before: Dictionary[ItemData, int] = bag.get_totals()
	store_bag_in_stash()
	var after: Dictionary[ItemData, int] = bag.get_totals()
	var moved: Dictionary[ItemData, int] = {}
	for item: ItemData in before:
		var amount: int = before[item] - after.get(item, 0)
		if amount > 0:
			moved[item] = amount
	return moved


func _report_stored(moved: Dictionary[ItemData, int]) -> void:
	for item: ItemData in moved:
		EventBus.items_stored.emit(item, moved[item])


func _on_player_died() -> void:
	# D4: the last fight of the Cellar: she wakes at the table beside it with all she carried.
	var level: Level = SceneRouter.get_current_level()
	if level != null and level.has_method(&"forgives_fall") and bool(level.call(&"forgives_fall")):
		set_warmth(maxi(get_warmth(), get_run_start_warmth()))
		return
	_end_run_blessings()
	set_warmth(0)
	apply_death_penalty()
	lunchbox.clear()
	EventBus.lunchbox_changed.emit()
	_set_food_buff(null)
	_set_bonfire_warmth(false)


# --- C1: skills and Warmth (docs/redesign/SKILLS.md) ---

## Warmth at the start of a run 🧪: 25, or 40 from Hearth level 4.
func get_run_start_warmth() -> int:
	return WARMTH_START_HIGH if hearth_level >= WARMTH_HIGH_HEARTH_LEVEL else WARMTH_START


func get_warmth() -> int:
	return skills.warmth


func set_warmth(value: int) -> void:
	skills.warmth = clampi(value, 0, skills.warmth_max)
	EventBus.warmth_changed.emit(skills.warmth, skills.warmth_max)


## C5: the Ash Antler's fire ring stops Warmth filling for `seconds` (play time).
func freeze_warmth(seconds: float) -> void:
	_warmth_frozen_until = maxf(_warmth_frozen_until, play_time + seconds)
	EventBus.warmth_frozen.emit(seconds)


func is_warmth_frozen() -> bool:
	return play_time < _warmth_frozen_until


## Adds Warmth (only on an expedition: the bar does not exist in the tavern). Returns the change.
## While frozen (freeze_warmth) only spending works.
func add_warmth(amount: int) -> int:
	if amount == 0 or not SceneRouter.in_expedition():
		return 0
	if amount > 0 and is_warmth_frozen():
		return 0
	var changed: int = skills.add_warmth(amount)
	if changed != 0:
		EventBus.warmth_changed.emit(skills.warmth, skills.warmth_max)
	return changed


func can_afford_warmth(cost: int) -> bool:
	return skills.can_afford(cost)


func spend_warmth(cost: int) -> bool:
	if not skills.spend(cost):
		return false
	EventBus.warmth_changed.emit(skills.warmth, skills.warmth_max)
	return true


## D1: hands over every skill whose source is already behind her (SkillSources): hearth levels,
## bonds and quests at once, the rest when an old save is loaded.
func pay_owed_skills(announce: bool = true) -> void:
	for id: StringName in SkillSources.owed(self):
		if not unlock_skill(id):
			continue
		world.set_flag(Unlocks.NEW_SKILL)
		if announce:
			EventBus.toast_requested.emit(tr(&"TOAST_STORY_FOUND") % tr(SkillDB.get_skill(id).name_key))


## Unlocks a skill (a Tàn Lửa picked up, C4). Returns false if unknown or already known.
func unlock_skill(id: StringName) -> bool:
	if not skills.unlock(id):
		return false
	EventBus.skills_changed.emit()
	return true


func equip_skill(slot: int, id: StringName) -> bool:
	if not skills.equip(slot, id):
		return false
	EventBus.skills_changed.emit()
	return true


## D1: branch of a skill (SkillLoadout.BRANCH_A / BRANCH_B, 0 = none).
func get_skill_branch(id: StringName) -> int:
	return skills.get_branch(id)


## Ember Coal a branch costs: more for the first choice, little to change your mind.
func get_branch_cost(id: StringName) -> int:
	return BRANCH_FIRST_COST if skills.get_branch(id) == SkillLoadout.NO_BRANCH else BRANCH_CHANGE_COST


func can_choose_branch(id: StringName, branch: int) -> bool:
	return skills.is_unlocked(id) and skills.get_branch(id) != branch \
			and stash.count_of(HEARTH_TABLE.cost_item) >= get_branch_cost(id)


## Takes a branch at the Fire Altar, paid from the stash (`free`: debug, tests).
func choose_skill_branch(id: StringName, branch: int, free: bool = false) -> bool:
	if not free and not can_choose_branch(id, branch):
		return false
	var cost: int = 0 if free else get_branch_cost(id)
	if not skills.set_branch(id, branch):
		return false
	if cost > 0:
		stash.remove(HEARTH_TABLE.cost_item, cost)
	EventBus.skills_changed.emit()
	EventBus.autosave_requested.emit()
	return true


func _on_enemy_died_warmth(data: EnemyData, _at: Vector2) -> void:
	add_warmth((data.warmth_on_kill if data != null else WARMTH_PER_KILL) + blessings.kill_warmth())


# --- C4.2: Whispers of the Flame (docs/redesign/BLESSINGS.md) ---

## Takes a whisper at an altar for this run. Returns false when it cannot (taken, full, unknown).
func take_blessing(id: StringName, altar_key: String = "") -> bool:
	if not blessings.take(id):
		return false
	if altar_key != "":
		blessings.used_altars.append(altar_key)
	if skills.warmth_max != blessings.warmth_max():
		skills.warmth_max = blessings.warmth_max()
		EventBus.warmth_changed.emit(skills.warmth, skills.warmth_max)
	EventBus.blessing_taken.emit(id)
	return true


func _end_run_blessings() -> void:
	var had: bool = not blessings.taken.is_empty()
	blessings.clear()
	skills.warmth_max = SkillLoadout.WARMTH_MAX
	skills.warmth = mini(skills.warmth, skills.warmth_max)
	if had:
		EventBus.blessings_cleared.emit()


func _on_fire_lit(_at: Vector2) -> void:
	add_warmth(WARMTH_PER_FIRE)


## Saved data (see SaveManager). The bag is not saved: saves only happen in the tavern, where it is empty.
func to_dict() -> Dictionary:
	return GameStateCodec.encode(self)


## Applies data that SaveManager already validated. Replaces the whole session: nothing from the
## game that was running is kept.
func from_dict(data: Dictionary) -> void:
	_clear_session()
	GameStateCodec.decode(self, data)
	_sync_inn_rooms()
	StaffWork.after_load(self)
	pay_owed_skills(false)
	_notify_session_changed()


# --- Lô Nhân Viên: the Hiring Board (GAMEPLAY_SYSTEMS §4.5) ---

## The board shows up after the demo goal (the Iron Key), in the full build only.
func is_staff_unlocked() -> bool:
	return world.has(DEMO_KEY_FLAG) and not is_demo_build()


func get_hire_block(data: StaffData) -> StringName:
	if not is_staff_unlocked():
		return HIRE_LOCKED
	if staff.is_hired(data.id):
		return HIRE_HIRED
	if gold < data.hire_cost:
		return HIRE_NEED_GOLD
	return HIRE_OK


## Hires `data` for its hire cost (free: debug). They start working at once; wages from tomorrow.
func hire_staff(data: StaffData, free: bool = false) -> bool:
	if data == null or (not free and get_hire_block(data) != HIRE_OK) or not staff.hire(data.id):
		return false
	if not free:
		add_gold(-data.hire_cost)
	EventBus.staff_changed.emit()
	EventBus.toast_requested.emit(tr(&"TOAST_STAFF_HIRED") % tr(data.name_key))
	EventBus.autosave_requested.emit()
	return true


func dismiss_staff(data: StaffData) -> bool:
	if data == null or not staff.dismiss(data.id):
		return false
	EventBus.staff_changed.emit()
	EventBus.toast_requested.emit(tr(&"TOAST_STAFF_DISMISSED") % tr(data.name_key))
	EventBus.autosave_requested.emit()
	return true


## True when the member in `role` is hired and was paid this morning.
func is_staff_working(role: StaffData.Role) -> bool:
	var data: StaffData = STAFF_TABLE.get_role(role)
	return data != null and staff.is_working(data.id)


func _on_world_flag_changed(id: StringName, value: int) -> void:
	if id == DEMO_KEY_FLAG and value != 0:
		StaffWork.announce_board(self)
