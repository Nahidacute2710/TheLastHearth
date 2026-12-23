extends "res://tests/test_case.gd"
## C1.4: Warmth bar, skill slots, the Fire Altar and the first 4 skills (Ash Step, Fire Parry,
## Coal Blast, Fire Eye). docs/redesign/SKILLS.md. Every state change is also checked on the HUD.

const AbandonedMineScript: GDScript = preload("res://scenes/dungeon/abandoned_mine.gd")
const PICKAXE: String = "res://data/items/rusty_pickaxe.tres"
const CLEAVER: String = "res://data/items/kitchen_cleaver.tres"
const MINER_SCENE: String = "res://scenes/enemies/hollow_miner.tscn"
const ROCK_SCENE: String = "res://scenes/enemies/thrown_rock.tscn"
const THROWER_DATA: String = "res://data/enemies/hollow_thrower.tres"


class RevealProbe:
	extends Node2D
	var revealed: bool = false

	func set_revealed(value: bool) -> void:
		revealed = value


func _state() -> Node:
	return tree.root.get_node("GameState")


func _loadout() -> SkillLoadout:
	return _state().get("skills") as SkillLoadout


func _skill_hud() -> Control:
	return main.find_child("SkillHud", true, false) as Control


func _played() -> Array[StringName]:
	return main.find_child("Audio", true, false).get("played")


func _body() -> Player:
	return player() as Player


func _room(weapon_path: String) -> void:
	await start_main()
	_state().call("equip_weapon", load(weapon_path))
	AbandonedMineScript.set("next_seed", 5)
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	await wait_physics(2)
	player().global_position = Vector2(120, 140)
	player().reset_physics_interpolation()
	await wait_physics(2)


func _spawn(offset: Vector2) -> Enemy:
	var enemy: Enemy = (load(MINER_SCENE) as PackedScene).instantiate() as Enemy
	level().call("add_enemy", enemy, player().global_position + offset)
	return enemy


func _hp(enemy: Enemy) -> int:
	return enemy.get_health().current_health


## Points the player's aim at a world position (as a mouse event would).
func _aim_at(world: Vector2) -> void:
	_body().set("_pointer", _body().get_canvas_transform() * world)


func _warmth() -> int:
	return _state().call("get_warmth") as int


func test_loadout_unlocks_into_empty_slots_and_round_trips() -> void:
	var loadout: SkillLoadout = SkillLoadout.new()
	check(loadout.unlock(&"coal_blast"), "unlock")
	check_eq(loadout.get_equipped(SkillData.Slot.SPELL).id, &"coal_blast", "goes into the empty spell slot")
	check(loadout.unlock(&"fire_eye"), "second spell")
	check_eq(loadout.get_equipped(SkillData.Slot.SPELL).id, &"coal_blast", "a full slot keeps its skill")
	check(not loadout.unlock(&"fire_eye"), "already known")
	check(not loadout.equip(SkillData.Slot.MOVE, &"fire_eye"), "wrong slot refused")
	check(not loadout.equip(SkillData.Slot.MOVE, &"ash_step"), "locked skill refused")
	check(loadout.equip(SkillData.Slot.SPELL, &"fire_eye"), "swap within the slot")
	check_eq(loadout.add_warmth(500), 100, "clamped at 100")
	check(not loadout.spend(101), "cannot spend more than there is")
	check(loadout.spend(30), "spend")
	check_eq(loadout.warmth, 70, "70 left")
	var saved: Dictionary = loadout.to_save()
	saved["unlocked"].append("no_such_skill")
	var loaded: SkillLoadout = SkillLoadout.new()
	loaded.from_save(JSON.parse_string(JSON.stringify(saved)))
	check_eq(loaded.unlocked.size(), 2, "unknown ids dropped")
	check_eq(loaded.get_equipped(SkillData.Slot.SPELL).id, &"fire_eye", "slot choice kept")
	check_eq(loaded.warmth, 0, "Warmth is not saved")


func test_warmth_starts_each_run_and_resets_on_return_with_hud() -> void:
	await _room(PICKAXE)
	check_eq(_warmth(), 25, "a run starts at 25")
	check(_skill_hud().visible, "bar shown on an expedition")
	check_eq(_skill_hud().call("get_shown_warmth"), 25, "HUD shows 25")
	router().call("go_to", &"tavern", &"cellar_door")
	await wait(0.8)
	check_eq(_warmth(), 0, "back to 0 in the tavern")
	check(not _skill_hud().visible, "bar hidden in the tavern")
	check_eq(_skill_hud().call("get_shown_warmth"), 0, "HUD shows 0")
	_state().set("hearth_level", 4)
	router().call("go_to", &"dungeon", &"entrance")
	await wait(0.8)
	check_eq(_warmth(), 40, "40 from Hearth level 4")
	check_eq(_skill_hud().call("get_shown_warmth"), 40, "HUD shows 40")


func test_hits_specials_kills_near_misses_and_fires_give_warmth() -> void:
	await _room(PICKAXE)
	var miner: Enemy = _spawn(Vector2(22, -8))
	miner.set_physics_process(false)
	await wait_physics(2)
	_body().attack_towards(Vector2.RIGHT)
	await wait(0.2)
	check_eq(_warmth(), 29, "+4 for a pickaxe hit")
	check_eq(_skill_hud().call("get_shown_warmth"), 29, "HUD follows")
	await wait(0.4)
	_body().use_special(Vector2.RIGHT)
	await wait(0.5)
	check_eq(_warmth(), 35, "+6 for a special hit")
	miner.get_health().take_damage(99)
	await wait_physics(2)
	check_eq(_warmth(), 43, "+8 for a kill")
	EventBus.fire_lit.emit(Vector2.ZERO)
	check_eq(_warmth(), 58, "+15 for lighting a fire")
	await wait(0.8)
	var rock: ThrownRock = (load(ROCK_SCENE) as PackedScene).instantiate() as ThrownRock
	level().add_child(rock)
	rock.launch(_body().global_position + Vector2(0, -8) + Vector2(40, 0), Vector2.LEFT, load(THROWER_DATA), null)
	await wait_physics(2)
	check(_body().dodge(Vector2.RIGHT), "dodge into the rock")
	await wait(0.3)
	check_eq(_body().get_health().current_health, _body().get_health().max_health, "the rock missed")
	check_eq(_warmth(), 68, "+10 for the near miss")
	check(_played().has(&"perfect_dodge"), "near-miss chime")


func test_cleaver_hits_give_half_warmth() -> void:
	await _room(CLEAVER)
	var miner: Enemy = _spawn(Vector2(14, -8))
	miner.set_physics_process(false)
	miner.set("_facing", Vector2.LEFT)
	await wait_physics(2)
	_body().attack_towards(Vector2.RIGHT)
	await wait(0.12)
	check_eq(_warmth(), 27, "+2 for a cleaver hit")


func test_coal_blast_needs_warmth_then_bursts_and_cools_down() -> void:
	await _room(PICKAXE)
	_state().call("unlock_skill", &"coal_blast")
	await wait_physics(2)
	check_eq((_skill_hud().call("get_slot_state", SkillData.Slot.SPELL) as Dictionary)["skill"], &"coal_blast", "slot shown on the HUD")
	check(not (_skill_hud().call("get_slot_state", SkillData.Slot.SPELL) as Dictionary)["affordable"], "dimmed at 25 Warmth (costs 30)")
	var miner: Enemy = _spawn(Vector2(50, -8))
	miner.set_physics_process(false)
	_aim_at(miner.global_position)
	await wait_physics(2)
	check(not _body().use_skill(SkillData.Slot.SPELL), "not enough Warmth")
	check(_played().has(&"skill_fail"), "fizzle sound")
	check((_skill_hud().call("get_slot_state", SkillData.Slot.SPELL) as Dictionary)["flashing"], "slot flashes")
	_state().call("set_warmth", 50)
	check(_body().use_skill(SkillData.Slot.SPELL), "thrown")
	check_eq(_warmth(), 20, "30 spent")
	check_eq(_skill_hud().call("get_shown_warmth"), 20, "HUD shows 20")
	check((_skill_hud().call("get_slot_state", SkillData.Slot.SPELL) as Dictionary)["cooling"], "HUD cooldown sweep")
	await wait(0.5)
	check_eq(_hp(miner), 3, "3 blast damage")
	check(_played().has(&"coal_blast"), "blast sound")
	_state().call("set_warmth", 50)
	check(not _body().use_skill(SkillData.Slot.SPELL), "5 s cooldown")


func test_coal_bomb_survives_its_target_being_freed() -> void:
	await _room(PICKAXE)
	_state().call("unlock_skill", &"coal_blast")
	_state().call("set_warmth", 100)
	var miner: Enemy = _spawn(Vector2(60, -8))
	miner.set_physics_process(false)
	_aim_at(miner.global_position)
	await wait_physics(2)
	_body().use_skill(SkillData.Slot.SPELL)
	miner.queue_free()
	await wait(0.8)
	check(true, "no error when the target vanished mid-flight")


func test_ash_step_dashes_through_a_veil_and_cannot_be_hit() -> void:
	await _room(PICKAXE)
	_state().call("unlock_skill", &"ash_step")
	var veil: StaticBody2D = StaticBody2D.new()
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(6, 40)
	shape.shape = rect
	veil.add_child(shape)
	veil.add_to_group(&"ash_veil")
	level().add_child(veil)
	veil.global_position = _body().global_position + Vector2(20, 0)
	await wait_physics(3)
	var start: Vector2 = _body().global_position
	_aim_at(start + Vector2(100, -8))
	check(_body().use_skill(SkillData.Slot.MOVE), "Ash Step")
	check_eq(_warmth(), 5, "20 spent")
	check(_body().get_hurtbox().is_invulnerable(), "untouchable")
	await wait(0.3)
	check(_body().global_position.x - start.x > 40.0, "went through the veil (%.0f px)" % (_body().global_position.x - start.x))
	check(_played().has(&"ash_step"), "ash sound")
	check_eq(_skill_hud().call("get_shown_warmth"), 5, "HUD shows 5")


func test_fire_parry_stuns_counters_and_refunds() -> void:
	await _room(PICKAXE)
	_state().call("unlock_skill", &"fire_parry")
	var miner: Enemy = _spawn(Vector2(16, -8))
	miner.set_target(null)
	await wait_physics(2)
	var hurtbox: HurtboxComponent = _body().get_hurtbox()
	check(_body().use_skill(SkillData.Slot.COMBAT), "parry raised")
	check_eq(_warmth(), 15, "10 spent")
	var health: int = _body().get_health().current_health
	check(not hurtbox.receive_hit(1, Vector2(100, 0), miner), "the blow is parried")
	check_eq(_body().get_health().current_health, health, "no damage")
	check(miner.is_stunned(), "attacker stunned")
	check_eq(_hp(miner), 3, "3-damage counter")
	check_eq(_warmth(), 30, "+15 refund")
	check(_played().has(&"parry_success"), "parry clang")
	# VFX batch V6: a timed parry freezes everything 0.1 s (like a hit-stop), cooldown included.
	await wait(1.6 + 0.1)
	check(_body().use_skill(SkillData.Slot.COMBAT), "again after the cooldown")
	await wait(0.25)
	check(_body().get_skills().is_busy(), "a miss leaves Maren open")
	check(not _body().attack_towards(Vector2.RIGHT), "no attack while open")
	await wait(0.4)
	check(not _body().get_skills().is_busy(), "recovered")
	check(hurtbox.receive_hit(1, Vector2.ZERO, miner), "hits land again")


func test_fire_eye_reveals_hidden_things_for_a_while() -> void:
	await _room(PICKAXE)
	_state().call("unlock_skill", &"fire_eye")
	var probe: RevealProbe = RevealProbe.new()
	probe.add_to_group(&"fire_eye_reveal")
	level().add_child(probe)
	check(_body().use_skill(SkillData.Slot.SPELL), "Fire Eye")
	check(probe.revealed, "hidden thing shown")
	var action: SkillAction = _body().get_skills().get_action(SkillData.Slot.SPELL)
	action.set("time_left", 0.05)
	await wait(0.15)
	check(not probe.revealed, "hidden again when it ends")


func test_skills_do_nothing_in_the_tavern() -> void:
	await start_main()
	_state().call("unlock_skill", &"ash_step")
	_state().call("set_warmth", 100)
	check(not _body().use_skill(SkillData.Slot.MOVE), "no skills at home")


func test_fire_altar_appears_and_switches_the_slot_and_saves() -> void:
	await start_main()
	var altar: Node2D = level().find_child("FireAltar", true, false) as Node2D
	check(altar != null and not altar.visible, "hidden before any skill")
	_state().call("unlock_skill", &"coal_blast")
	_state().call("unlock_skill", &"fire_eye")
	await wait_physics(2)
	check(altar.visible, "shown after the first unlock")
	EventBus.skill_altar_requested.emit()
	var panel: SkillAltarPanel = main.find_child("SkillAltarPanel", true, false) as SkillAltarPanel
	check(panel.is_open(), "panel open")
	check(panel.is_chosen(&"coal_blast"), "coal blast chosen")
	panel.choose(&"fire_eye")
	check(panel.is_chosen(&"fire_eye") and not panel.is_chosen(&"coal_blast"), "switched")
	check(panel.get_description_text().contains(tr(&"SKILL_FIRE_EYE")), "describes the chosen skill")
	panel.close()
	check(not tree.paused, "unpaused")
	check_eq(_loadout().get_equipped(SkillData.Slot.SPELL).id, &"fire_eye", "equipped")
	var data: Dictionary = _state().call("to_dict")
	_state().call("from_dict", JSON.parse_string(JSON.stringify(data)))
	check_eq(_loadout().get_equipped(SkillData.Slot.SPELL).id, &"fire_eye", "kept by save/load")
	check(_loadout().is_unlocked(&"coal_blast"), "unlocks kept")
	check_eq((_skill_hud().call("get_slot_state", SkillData.Slot.SPELL) as Dictionary)["skill"], &"fire_eye", "HUD slot after load")


func test_death_empties_warmth() -> void:
	await _room(PICKAXE)
	_state().call("set_warmth", 80)
	_body().get_health().take_damage(99)
	await wait_physics(2)
	check_eq(_warmth(), 0, "death empties Warmth")
	check_eq(_skill_hud().call("get_shown_warmth"), 0, "HUD shows 0")
