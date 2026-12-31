extends "res://tests/test_case.gd"
## Lô Art Thử Nghiệm: the new pixel art keeps to the 32-colour palette and the canvas sizes of
## ART_BIBLE 10, and "Đồ họa: Mới / Tạm" swaps it in and out without touching gameplay nodes.

## ART_BIBLE 10.2, in order (#1..#32).
const PALETTE: PackedStringArray = [
	"ffe9a8", "f7b54a", "e07b2e", "a9432a", "c98e5a", "8a5a3b", "6e4a3a", "5a3626", "33201a",
	"e3e1da", "c9c6c0", "9aa3ad", "8e8c8a", "5f6670", "4a5a5e", "3e4452", "24303a", "2e2838",
	"16141c", "e8b796", "b07a5a", "7a2e35", "4e5b3a", "3b4e6b", "b9c2c9", "c23b3b", "6fa35a",
	"9fd67a", "8fb8d9", "cfe6f2", "ffd35c", "fff4d6",
	# Phong cách v2: cold Hollow body and glow (#33–#36).
	"7c8794", "4f5866", "8fe8ff", "3f9fd6",
]
## Foot shadow: #19 at 50 % (ART_BIBLE 10.5); every other pixel is opaque or empty.
const SHADOW_ALPHA: int = 128
## Phong cách v2: people and common enemies drawn on 48x48 frames ("_v2" in the file name).
const V2_FRAME: Vector2i = Vector2i(48, 48)
## Phong cách v2 S2: mini-bosses drawn on 64x64 frames.
const V2_MINIBOSS_FRAME: Vector2i = Vector2i(64, 64)
const V2_MINIBOSSES: PackedStringArray = ["enm_chain_overseer_v2", "enm_hollow_demolisher_v2"]
## C6: Ruins mini-bosses are 80 px, the final boss 96 px.
const V2_BIG_FRAMES: Dictionary[String, Vector2i] = {
	"chr_innkeeper_v2": Vector2i(64, 64),  # D7: room for her arms and what they swing
	"chr_innkeeper_sit_v2": Vector2i(64, 64),  # D7.1: the same body, sitting
	"enm_guard_captain_v2": Vector2i(80, 80),
	"enm_name_scribe_v2": Vector2i(80, 80),
	"enm_torchbearer_v2": Vector2i(80, 80),
	"enm_hollow_celebrant_v2": Vector2i(96, 96),
	"enm_the_breath_v2": Vector2i(128, 144),
	"enm_guard_captain_gate": Vector2i(28, 48),
	"enm_baker_dorrin_v2": Vector2i(64, 64),
	"enm_baker_maeve_v2": Vector2i(64, 64),
	"enm_blind_librarian_v2": Vector2i(80, 80),
	# A9: Mine floor 3 and the Ash Forest.
	"enm_brood_mother_v2": Vector2i(80, 80),
	"enm_hollow_foreman_v2": Vector2i(96, 96),
	"enm_ash_alpha_v2": Vector2i(80, 80),
	"enm_lamp_snuffer_v2": Vector2i(64, 64),
	"enm_elder_root_v2": Vector2i(80, 80),
	"enm_mother_wisp_v2": Vector2i(80, 80),
	"enm_ash_antler_v2": Vector2i(96, 96),
}
## File name prefix -> size every frame/cell must divide into (ART_BIBLE 10.3–10.4).
const FRAME_SIZES: Dictionary[String, Vector2i] = {
	"tls_": Vector2i(16, 16),
	"chr_": Vector2i(32, 32),
	"enm_": Vector2i(32, 32),
	"itm_": Vector2i(16, 16),
	"held_": Vector2i(48, 48),
	"ui_skill_": Vector2i(16, 16),
	"vfx_": Vector2i(8, 8),
	"env_": Vector2i(16, 16),
	"ui_": Vector2i(4, 4),
}


func after_each() -> void:
	tree.root.get_node("SaveManager").call("reset_settings")
	await super.after_each()


## Every non-placeholder PNG under res://assets (the new art).
func _art_files(dir: String = "res://assets") -> PackedStringArray:
	var out: PackedStringArray = []
	for sub: String in DirAccess.get_directories_at(dir):
		out.append_array(_art_files(dir.path_join(sub)))
	for file: String in DirAccess.get_files_at(dir):
		if file.ends_with(".png") and not file.ends_with("_placeholder.png"):
			out.append(dir.path_join(file))
	return out


func _image(path: String) -> Image:
	var image: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
	if image != null and image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
	return image


func test_every_pixel_is_in_the_palette() -> void:
	var files: PackedStringArray = _art_files()
	check(files.size() > 0, "there is new art to check")
	var allowed: Dictionary[String, bool] = {}
	for hex: String in PALETTE:
		allowed[hex] = true
	for path: String in files:
		var image: Image = _image(path)
		check(image != null, "%s loads" % path)
		if image == null:
			continue
		var bad: int = 0
		var first: String = ""
		for y: int in image.get_height():
			for x: int in image.get_width():
				var c: Color = image.get_pixel(x, y)
				var alpha: int = c.a8
				if alpha == 0:
					continue
				var hex: String = c.to_html(false)
				var ok: bool = (alpha == 255 and allowed.has(hex)) or (alpha == SHADOW_ALPHA and hex == PALETTE[18])
				if not ok:
					bad += 1
					if first == "":
						first = "%s a=%d at %d,%d" % [hex, alpha, x, y]
		check_eq(bad, 0, "%s: pixels outside the palette (first: %s)" % [path, first])


## "@size WxH" of the one-image grid file a prop was built from; ZERO for tiles and sheets.
func _grid_size(png: String) -> Vector2i:
	var source: String = ProjectSettings.globalize_path("res://").path_join("../source_art/pixel/props/%s.pxl" % png.get_basename())
	if not FileAccess.file_exists(source):
		return Vector2i.ZERO
	var text: String = FileAccess.get_file_as_string(source)
	if not text.contains("@kind image"):
		return Vector2i.ZERO
	var size: PackedStringArray = text.get_slice("@size ", 1).get_slice("\n", 0).strip_edges().split("x")
	return Vector2i(int(size[0]), int(size[1]))


func test_every_sprite_has_its_canvas_size() -> void:
	for path: String in _art_files():
		var file: String = path.get_file()
		var image: Image = _image(path)
		if image == null:
			continue
		var frame: Vector2i = V2_FRAME if file.contains("_v2") and (file.begins_with("chr_") or file.begins_with("enm_")) else Vector2i.ZERO
		for boss: String in V2_MINIBOSSES:
			if file.begins_with(boss):
				frame = V2_MINIBOSS_FRAME
		for big: String in V2_BIG_FRAMES:
			if file.begins_with(big):
				frame = V2_BIG_FRAMES[big]
		# S2 (A3): a prop drawn over a placeholder keeps the placeholder's size (collision spots).
		var twin: String = path.get_basename() + "_placeholder.png"
		if frame == Vector2i.ZERO and ResourceLoader.exists(twin):
			var ph: Image = _image(twin)
			frame = Vector2i(ph.get_width(), ph.get_height())
		if file == "env_powder_barrel.png":
			frame = Vector2i(12, 14)
		# S3 tavern decor, C6 Ruins props and the painted Mine rooms (D1) are single free-size images, one per file.
		if file.begins_with("env_decor_") or file.begins_with("env_ruins_") or file.begins_with("env_cellar_") or path.contains("/mine/rooms/") or path.contains("/mine/solids/") or path.contains("/forest/solids/") or file.begins_with("env_forest_dead_tree") or file.begins_with("env_root_shutter") \
				or file.get_basename() in ["ui_logo", "env_push_cart", "env_roof_prop", "env_door_shutter", "env_door_shutter_side"]:
			frame = Vector2i(image.get_width(), image.get_height())
		# A9 props are free-size too: the PNG must match the size its grid file declares.
		if frame == Vector2i.ZERO and file.begins_with("env_"):
			frame = _grid_size(file)
		for prefix: String in FRAME_SIZES:
			if frame != Vector2i.ZERO:
				break
			if file.begins_with(prefix):
				frame = FRAME_SIZES[prefix]
				break
		check(frame != Vector2i.ZERO, "%s has a known asset prefix" % file)
		if frame == Vector2i.ZERO:
			continue
		check(image.get_width() % frame.x == 0 and image.get_height() % frame.y == 0,
			"%s is %dx%d, a grid of %dx%d" % [file, image.get_width(), image.get_height(), frame.x, frame.y])
	var tiles: Image = _image("res://assets/tilesets/tls_mine.png")
	check_eq(Vector2i(tiles.get_width(), tiles.get_height()), Vector2i(ArtTiles.COLS * 16, 64), "mine atlas 8x4 tiles")


func test_switch_swaps_the_mine_tiles_and_keeps_collision() -> void:
	await start_main()
	router().call("go_to", &"dungeon")
	await wait(0.8)
	var floor_layer: TileMapLayer = level().get_node("Floor") as TileMapLayer
	var walls: TileMapLayer = level().get_node("Walls") as TileMapLayer
	check(ArtSwapper.is_showing_new(walls) and ArtSwapper.is_showing_new(floor_layer), "new tiles by default")
	var art: ArtTiles = walls.get_node(NodePath(ArtTiles.NODE_NAME)) as ArtTiles
	check_eq(art.get_used_cells().size(), walls.get_used_cells().size(), "one art tile per wall cell")
	check(not art.collision_enabled and not art.navigation_enabled, "the art layer has no physics")
	check(walls.collision_enabled, "the placeholder layer keeps its collision")
	check_eq(walls.self_modulate.a, 0.0, "placeholder walls hidden")
	# A wall cell right above the floor shows a face, an enclosed one a plain top.
	for cell: Vector2i in walls.get_used_cells():
		var index: int = ArtTiles.wall_tile(walls, cell)
		if walls.get_cell_source_id(cell + Vector2i.DOWN) == -1:
			check(index >= ArtTiles.WALL_FACE, "face above the floor at %s" % cell)
			break
	var menu: SettingsMenu = main.find_child("SettingsMenu", true, false) as SettingsMenu
	TranslationServer.set_locale("vi")
	menu.open()
	check_eq(menu.get_art_text(), "Mới", "settings shows Mới")
	menu.press_art()
	await tree.process_frame
	check(not ArtStyle.use_new, "switched to placeholders")
	check_eq(menu.get_art_text(), "Tạm", "settings shows Tạm")
	check(not ArtSwapper.is_showing_new(walls) and not art.visible, "art layer hidden")
	check_eq(walls.self_modulate.a, 1.0, "placeholder walls visible again")
	var config: ConfigFile = ConfigFile.new()
	var settings_dir: String = tree.root.get_node("SaveManager").get("settings_dir")
	config.load(settings_dir.path_join("settings.cfg"))
	check_eq(config.get_value("display", "new_art", true), false, "saved in settings.cfg")
	menu.press_art()
	await tree.process_frame
	check(ArtStyle.use_new and ArtSwapper.is_showing_new(walls), "back to the new art")
	menu.close()
	TranslationServer.set_locale("en")


func test_floor_variants_do_not_repeat_in_a_row() -> void:
	var walls: TileMapLayer = TileMapLayer.new()
	var counts: Dictionary[int, int] = {}
	var same_as_left: int = 0
	var last: int = -1
	for x: int in 200:
		var index: int = ArtTiles.floor_tile(walls, Vector2i(x, 7))
		counts[index] = counts.get(index, 0) + 1
		if index == last:
			same_as_left += 1
		last = index
	walls.free()
	check(counts.size() >= 6, "at least 6 floor looks in a row of 200 (%d)" % counts.size())
	check(same_as_left < 80, "neighbours often differ (%d of 200 repeat)" % same_as_left)


func test_props_draw_new_art_only_when_on() -> void:
	var names: PackedStringArray = [
		"env_chest_closed", "env_chest_open", "env_chest_locked_closed", "env_chest_locked_open",
		"env_mine_gate_door", "env_mine_gate_copper", "env_mine_gate_iron", "env_mine_gate_fence",
		"env_mine_gate_rubble", "env_mine_gate_open", "env_mine_stairs_down", "env_mine_stairs_up",
		"env_puzzle_lamp_off", "env_puzzle_lamp_on_0", "env_puzzle_lamp_on_1", "env_puzzle_lamp_on_2",
		"env_puzzle_lamp_on_3", "env_mine_cart", "env_foreman_furnace_normal", "env_foreman_furnace_hot",
		"env_foreman_furnace_broken", "env_coal_vein",
	]
	for file: String in names:
		check(ArtStyle.has_art("res://assets/environments/mine/%s.png" % file), "%s drawn" % file)
	check(ArtStyle.has_art("res://assets/environments/tavern/env_fire_altar.png"), "fire altar drawn")
	var item: Node2D = Node2D.new()
	tree.root.add_child(item)
	ArtStyle.use_new = true
	check(ArtStyle.texture("res://assets/environments/mine/env_chest_closed.png") != null, "Mới: chest art")
	ArtStyle.use_new = false
	check(ArtStyle.texture("res://assets/environments/mine/env_chest_closed.png") == null, "Tạm: placeholder")
	ArtStyle.use_new = true
	item.free()


func test_maren_art_follows_state_and_combo_steps() -> void:
	await start_main()
	router().call("go_to", &"dungeon")
	await wait(0.8)
	var sprite: Sprite2D = player().get_node("Sprite") as Sprite2D
	var anim: SpriteAnimator = sprite.get_node_or_null(NodePath(ArtSwapper.ART_CHILD)) as SpriteAnimator
	check(anim != null, "Maren gets the animated art")
	if anim == null:
		return
	check_eq(sprite.self_modulate.a, 0.0, "placeholder Maren hidden")
	check(str(anim.animation).begins_with("idle"), "stands idle: %s" % anim.animation)
	tree.root.get_node("GameState").call("equip_weapon", load("res://data/items/rusty_pickaxe.tres"))
	for frame_set: StringName in [&"idle", &"walk", &"pick_1", &"pick_2", &"pick_3", &"pick_f1", &"pick_f2", &"pick_f3", &"guard", &"hurt"]:
		for dir: String in ["down", "up", "side"]:
			check(anim.sprite_frames.has_animation(StringName("%s_%s" % [frame_set, dir])), "%s_%s" % [frame_set, dir])
	var steps: Array[String] = []
	for i: int in 3:
		var pivot: Node = player().get_node("%WeaponPivot")
		for _f: int in 60:
			if pivot.call("get_phase") == 0 or pivot.call("get_phase") == 3:
				break
			await wait_physics(1)
		player().call("press_attack", Vector2.DOWN)
		for _f: int in 60:
			if pivot.call("get_step_index") == i and pivot.call("get_phase") != 0:
				break
			await wait_physics(1)
		await wait_physics(2)
		steps.append(str(anim.animation).trim_suffix("_down"))
	check_eq(steps, ["pick_1", "pick_2", "pick_3"], "one pickaxe animation per combo step")
	await wait(0.8)
	ArtStyle.set_use_new(false)
	EventBus.art_style_changed.emit(false)
	await tree.process_frame
	check(sprite.get_node_or_null(NodePath(ArtSwapper.ART_CHILD)) == null, "Tạm: art child removed")
	check_eq(sprite.self_modulate.a, 1.0, "Tạm: placeholder Maren back")


func test_hollow_miner_art_reads_windup_and_crumbles() -> void:
	await start_main()
	router().call("go_to", &"dungeon")
	await wait(0.8)
	var miner: Enemy = (load("res://scenes/enemies/hollow_miner.tscn") as PackedScene).instantiate() as Enemy
	level().add_child(miner)
	miner.global_position = player().global_position + Vector2(120, 0)
	var dummy: Node2D = (load("res://scenes/enemies/training_dummy.tscn") as PackedScene).instantiate() as Node2D
	level().add_child(dummy)
	dummy.global_position = player().global_position + Vector2(-120, 0)
	await wait_physics(3)
	var anim: SpriteAnimator = miner.get_node("Sprite").get_node_or_null(NodePath(ArtSwapper.ART_CHILD)) as SpriteAnimator
	check(anim != null, "the miner gets the animated art")
	check(dummy.get_node("Sprite").get_node_or_null(NodePath(ArtSwapper.ART_CHILD)) == null, "the dummy keeps its placeholder")
	if anim == null:
		return
	for action: String in ["idle", "walk", "windup", "attack", "stunned", "hurt"]:
		for dir: String in ["down", "up", "side"]:
			check(anim.sprite_frames.has_animation(StringName("%s_%s" % [action, dir])), "%s_%s" % [action, dir])
	check(anim.sprite_frames.has_animation(&"death"), "death")
	miner.state = Enemy.State.WINDUP
	anim.refresh()
	check(str(anim.animation).begins_with("windup"), "wind-up pose: %s" % anim.animation)
	check(not anim.sprite_frames.get_animation_loop(anim.animation), "the wind-up holds its last frame")
	miner.state = Enemy.State.STUNNED
	anim.refresh()
	check(str(anim.animation).begins_with("stunned"), "stunned: %s" % anim.animation)
	miner.get_node("Health").call("take_damage", 999)
	await wait_physics(2)
	if is_instance_valid(anim):
		check_eq(anim.animation, &"death", "crumbles to ash")


func test_icons_and_hud_follow_the_switch() -> void:
	await start_main()
	var pickaxe: ItemData = load("res://data/items/rusty_pickaxe.tres") as ItemData
	var stew: ItemData = load("res://data/items/mushroom_stew.tres") as ItemData
	check_eq(pickaxe.icon.resource_path, "res://assets/items/itm_rusty_pickaxe.png", "Mới: drawn weapon icon")
	# S2 (A7): every item has its icon now, dishes included.
	check_eq(stew.icon.resource_path, "res://assets/items/itm_mushroom_stew.png", "Mới: drawn dish icon")
	for file: String in DirAccess.get_files_at("res://assets/items"):
		if file.ends_with("_placeholder.png"):
			check(ResourceLoader.exists("res://assets/items/" + file.replace("_placeholder", "")), "%s has its drawn icon" % file)
	for id: String in ["ash_step", "chain_hook", "coal_bridge", "fire_parry", "coal_blast", "ember_mark", "fire_ring", "fire_eye", "root_torch", "warm_spread"]:
		check(ArtStyle.has_art("res://assets/ui/skills/ui_skill_%s.png" % id), "skill icon %s" % id)
	for state: String in ["full", "empty", "buff", "buff_empty"]:
		check(ArtStyle.has_art("res://assets/ui/hud/ui_heart_%s.png" % state), "heart %s" % state)
	var hud: Node = main.find_child("HUD", true, false)
	var coal_icon: TextureRect = hud.get("_coal_icon") as TextureRect if hud != null else null
	if coal_icon != null:
		check_eq(coal_icon.texture.resource_path, "res://assets/items/itm_ember_coal.png", "HUD shows the drawn coal icon")
	var menu: SettingsMenu = main.find_child("SettingsMenu", true, false) as SettingsMenu
	menu.open()
	menu.press_art()
	await tree.process_frame
	check(pickaxe.icon.resource_path.ends_with("itm_rusty_pickaxe_placeholder.png"), "Tạm: placeholder weapon icon back")
	check(stew.icon.resource_path.ends_with("itm_mushroom_stew_placeholder.png"), "Tạm: placeholder dish icon back")
	if coal_icon != null:
		check(coal_icon.texture.resource_path.ends_with("_placeholder.png"), "Tạm: HUD coal icon back to the placeholder")
	menu.press_art()
	await tree.process_frame
	check_eq(pickaxe.icon.resource_path, "res://assets/items/itm_rusty_pickaxe.png", "Mới again")
	menu.close()


func test_effects_have_art_and_fall_back() -> void:
	for i: int in 4:
		check(ArtStyle.has_art(ArtStyle.FIRE_ART % i), "flame frame %d" % i)
		check(ArtStyle.has_art(AttackGlint.GLINT_ART % i), "glint frame %d" % i)
	check(ArtStyle.has_art(CombatFx.ASH_FLAKE_ART), "ash flake")
	var holder: Node2D = Node2D.new()
	tree.root.add_child(holder)
	var ash: CPUParticles2D = CombatFx.ash_burst(holder, Vector2.ZERO, 6.0)
	check(ash != null and ash.texture != null, "Mới: ash burst uses the drawn flake")
	ArtStyle.use_new = false
	var plain: CPUParticles2D = CombatFx.ash_burst(holder, Vector2.ZERO, 6.0)
	check(plain != null and plain.texture == null, "Tạm: square ash dots as before")
	ArtStyle.use_new = true
	holder.free()


## Phong cách v2 -------------------------------------------------------------------------------

func test_v2_art_replaces_v1_and_feet_stay_on_the_hitbox() -> void:
	await start_main()
	await router().call("go_to", &"dungeon", &"default")
	await wait(0.5)
	var player: Player = router().call("get_current_level").call("get_player")
	var sprite: Sprite2D = player.get_node("Sprite") as Sprite2D
	ArtStyle.set_version(2)
	await tree.process_frame
	var anim: SpriteAnimator = sprite.get_node_or_null("ArtSprite") as SpriteAnimator
	check(anim != null, "Maren has art")
	if anim == null:
		return
	check(anim.sprite_frames.resource_path.contains("_v2"), "v2: Maren drawn on 64x64 frames")
	var tex: Texture2D = anim.sprite_frames.get_frame_texture(anim.animation, 0)
	check_eq(tex.get_height(), 64, "64 px frame")
	# Centred 64 px frame lifted 16 px more than the 32 px placeholder: the bottom row sits on the origin.
	check_eq(anim.offset.y, sprite.offset.y - 16.0, "feet lifted onto the body origin")
	var shape_before: Vector2 = (player.get_node("CollisionShape2D") as CollisionShape2D).position if player.has_node("CollisionShape2D") else Vector2.ZERO
	ArtStyle.set_version(1)
	await tree.process_frame
	check(not anim.sprite_frames.resource_path.contains("_v2"), "v1 back")
	check_eq(anim.offset.y, sprite.offset.y, "v1 frames: no shift")
	var shape_after: Vector2 = (player.get_node("CollisionShape2D") as CollisionShape2D).position if player.has_node("CollisionShape2D") else Vector2.ZERO
	check_eq(shape_after, shape_before, "the hitbox does not move with the art")
	ArtStyle.set_version(2)


func test_demo_regulars_and_mini_bosses_have_their_own_v2_art() -> void:
	await start_main()
	await tree.process_frame
	await wait(0.3)
	var level: Node = router().call("get_current_level")
	# Tavern regulars set their sprite from data after entering the tree; the swapper looks again.
	var customers: Array[Node] = tree.get_nodes_in_group(&"tavern_customers")
	var drawn: int = 0
	for customer: Node in customers:
		var sprite: Sprite2D = customer.get_node("Sprite") as Sprite2D
		var anim: SpriteAnimator = sprite.get_node_or_null("ArtSprite") as SpriteAnimator
		if anim == null:
			continue
		drawn += 1
		check(anim.sprite_frames.resource_path.contains("_v2"), "%s: v2 art" % customer.name)
		check(anim.is_playing() and String(anim.animation) in ["idle", "idle_down", "sit", "chat"], "%s breathes in the chair (%s)" % [customer.name, anim.animation])
		check_eq(anim.offset.y, sprite.offset.y - 8.0, "%s: feet on the floor" % customer.name)
	check(drawn >= 3, "the demo regulars have art (%d drawn)" % drawn)
	await router().call("go_to", &"dungeon", &"default")
	await wait(0.3)
	level = router().call("get_current_level")
	var at: Vector2 = level.call("get_player").global_position + Vector2(90, 0)
	for path: String in ["res://scenes/enemies/minibosses/chain_overseer.tscn", "res://scenes/enemies/minibosses/hollow_demolisher.tscn"]:
		var boss: Node2D = (load(path) as PackedScene).instantiate() as Node2D
		level.call("add_enemy", boss, at)
		await wait(0.15)
		var sprite: Sprite2D = boss.get_node("Sprite") as Sprite2D
		var anim: SpriteAnimator = sprite.get_node_or_null("ArtSprite") as SpriteAnimator
		check(anim != null and anim.sprite_frames.resource_path.contains(path.get_file().get_basename()), "%s: its own art, not the common enemy's" % path.get_file())
		if anim != null:
			check_eq(anim.sprite_frames.get_frame_texture(anim.animation, 0).get_height(), 64, "%s: 64 px frame" % path.get_file())
			check_eq(anim.offset.y, sprite.offset.y - 16.0, "%s: feet on the hitbox" % path.get_file())
		boss.queue_free()
	var thrower: Node2D = (load("res://scenes/enemies/hollow_thrower.tscn") as PackedScene).instantiate() as Node2D
	level.call("add_enemy", thrower, at)
	await wait(0.15)
	var t_anim: SpriteAnimator = thrower.get_node("Sprite").get_node_or_null("ArtSprite") as SpriteAnimator
	check(t_anim != null and t_anim.sprite_frames.resource_path.contains("hollow_thrower_v2"), "the Hollow Thrower has its v2 art")
	ArtStyle.set_version(1)
	await tree.process_frame
	check(thrower.get_node("Sprite").get_node_or_null("ArtSprite") == null or thrower.get_node("Sprite").get_node("ArtSprite").is_queued_for_deletion(), "v1: no thrower art (placeholder)")
	ArtStyle.set_version(2)


func test_tavern_and_mine_floor_2_have_their_own_tiles_and_props() -> void:
	await start_main()
	await wait(0.3)
	var hall: Node = router().call("get_current_level")
	var walls: TileMapLayer = hall.get_node("Walls") as TileMapLayer
	var art: ArtTiles = walls.get_node_or_null(NodePath(ArtTiles.NODE_NAME)) as ArtTiles
	check(art != null and art.tile_set.resource_path.ends_with("tls_tavern.tres"), "tavern walls: tavern tiles")
	var stove: Sprite2D = null
	for node: Node in hall.find_child("CookingStation", true, false).find_children("*", "Sprite2D", true, false):
		if (node as Sprite2D).has_meta(ArtSwapper.META_PLACEHOLDER):
			stove = node as Sprite2D
	check(stove != null and stove.texture.resource_path.ends_with("env_stove.png"), "stove drawn")
	SaveManager.set_new_art(false)
	await tree.process_frame
	check(stove.texture.resource_path.ends_with("env_stove_placeholder.png"), "Tạm: stove placeholder")
	SaveManager.set_new_art(true)
	MineTravel.next_floor = 2
	await router().call("go_to", &"dungeon", &"entrance")
	await wait(0.5)
	no_room_lock()
	var mine: Node = router().call("get_current_level")
	check_eq(int(mine.get("floor_number")), 2, "on Mine floor 2")
	var mine_art: ArtTiles = (mine.get_node("Walls") as TileMapLayer).get_node(NodePath(ArtTiles.NODE_NAME)) as ArtTiles
	check(mine_art.tile_set.resource_path.ends_with("tls_mine_f2.tres"), "v2: floor 2 has its own tiles")
	ArtStyle.set_version(1)
	await tree.process_frame
	check(mine_art.tile_set.resource_path.ends_with("tls_mine.tres"), "v1: floor 2 uses the floor 1 tiles")
	ArtStyle.set_version(2)
	await tree.process_frame
	# Mini-boss with its own art: no red elite tint in v2 (cold Hollow), tinted in v1.
	for spawn: Node in mine.find_children("*", "MiniBossSpawn", true, false):
		var boss: Node2D = spawn.get("enemy") as Node2D
		if boss == null:
			continue
		check_eq(boss.modulate, Color.WHITE, "v2: mini-boss keeps its cold colours")
		ArtStyle.set_version(1)
		check_eq(boss.modulate, MiniBossSpawn.ELITE_TINT, "v1: red elite tint")
		ArtStyle.set_version(2)


## Regression (art S3): the S2 shot of the Chain Overseer was red in v2. Not the elite tint: the
## wind-up blink multiplied the whole drawn body by red. In v2 the body stays readable.
func test_mini_boss_is_not_painted_red_in_v2() -> void:
	await start_main()
	MineTravel.next_floor = 1
	await router().call("go_to", &"dungeon", &"entrance")
	await wait(0.5)
	no_room_lock()
	var mine: Node = router().call("get_current_level")
	var boss: Enemy = null
	for spawn: Node in mine.find_children("*", "MiniBossSpawn", true, false):
		if spawn.get("enemy") != null and String((spawn.get("enemy") as Node).scene_file_path).ends_with("chain_overseer.tscn"):
			boss = spawn.get("enemy") as Enemy
	check(boss != null, "the Chain Overseer is on floor 1")
	if boss == null:
		return
	boss.process_mode = Node.PROCESS_MODE_DISABLED
	var sprite: Sprite2D = boss.get_node("Sprite") as Sprite2D
	boss.set("state", Enemy.State.WINDUP)
	boss.set("_state_time", 0.0)
	boss.call("_update_tint")
	check_eq(boss.modulate, Color.WHITE, "v2: no elite tint")
	check(sprite.modulate != Enemy.WINDUP_COLOR, "v2: the wind-up blink does not paint the body red")
	check(sprite.modulate.g > 0.6 and sprite.modulate.b > 0.5, "v2: wind-up tint keeps the cold colours (%s)" % sprite.modulate)
	# No hue at all: under the warm lantern light any warm tint read red again.
	check(sprite.modulate.r <= sprite.modulate.g + 0.01 and sprite.modulate.r <= sprite.modulate.b + 0.01, "v2: wind-up blink adds no red (%s)" % sprite.modulate)
	ArtStyle.set_version(1)
	boss.call("_update_tint")
	check_eq(sprite.modulate, Enemy.WINDUP_COLOR, "v1: red wind-up blink as before")
	check_eq(boss.modulate, MiniBossSpawn.ELITE_TINT, "v1: elite tint as before")
	ArtStyle.set_version(2)


func test_hollow_shed_ash_only_in_v2() -> void:
	await start_main()
	await router().call("go_to", &"dungeon", &"default")
	await wait(0.3)
	var level: Node = router().call("get_current_level")
	var miner: Node2D = (load("res://scenes/enemies/hollow_miner.tscn") as PackedScene).instantiate() as Node2D
	level.call("add_enemy", miner, level.call("get_player").global_position + Vector2(60, 0))
	await wait(0.2)
	check(miner.find_child("BodyFlakes", true, false) != null, "v2: the Hollow Miner flakes ash")
	ArtStyle.set_version(1)
	await tree.process_frame
	check(miner.find_child("BodyFlakes", true, false) == null or miner.find_child("BodyFlakes", true, false).is_queued_for_deletion(), "v1: no flakes")
	ArtStyle.set_version(2)


func test_dungeon_is_dark_tavern_warm_and_warnings_stay_bright() -> void:
	await start_main()
	await router().call("go_to", &"dungeon", &"default")
	await wait(0.3)
	var light: SceneLight = SceneLight.current
	check(light != null and light.visible, "v2: the Mine has an ambient light")
	if light == null:
		return
	check(light.color.get_luminance() < 0.6, "the Mine is dark")
	check(light.color.b > light.color.r, "and cold")
	var player: Player = router().call("get_current_level").call("get_player")
	var lantern: PointLight2D = player.get_node_or_null("HipLantern") as PointLight2D
	check(lantern != null and lantern.visible, "Maren carries her lantern light")
	if lantern != null:
		check(lantern.texture_scale * 32.0 >= 96.0, "its light reaches at least 96 px")
	var dark: Color = light.color
	SaveManager.set_brighter(true)
	check(light.color.get_luminance() > dark.get_luminance(), "Sáng hơn lifts the ambient")
	SaveManager.set_brighter(false)
	var marker: GroundMarker = GroundMarker.new()
	router().call("get_current_level").add_child(marker)
	check(marker.material is CanvasItemMaterial and (marker.material as CanvasItemMaterial).light_mode == CanvasItemMaterial.LIGHT_MODE_UNSHADED, "warning zones ignore the darkness")
	marker.queue_free()
	check(Vfx.emissive_boost() > 1.0, "glowing pixels are pushed up in the dark")
	ArtStyle.set_version(1)
	await tree.process_frame
	check(not light.visible, "v1: fully lit as before")
	ArtStyle.set_version(2)
	await router().call("go_to", &"tavern", &"default")
	await wait(0.3)
	check(SceneLight.current != null and SceneLight.current.color.r < SceneLight.current.color.b, "the tavern of the first evening is cold (D7.1)")
	GameState.hearth_level = 4
	EventBus.hearth_level_changed.emit(4)
	await wait(TavernHallArt.CHANGES_IN + 0.1)
	check(SceneLight.current.color.r > SceneLight.current.color.b, "and warm once the fire is fed")


func test_settings_darkness_row_switches_and_saves() -> void:
	await start_main()
	var menu: SettingsMenu = main.find_child("SettingsMenu", true, false) as SettingsMenu
	TranslationServer.set_locale("vi")
	menu.open()
	check_eq(menu.get_brightness_text(), "Thường", "Độ tối: Thường by default")
	menu.press_brightness()
	await tree.process_frame
	check_eq(menu.get_brightness_text(), "Sáng hơn", "then Sáng hơn")
	check(GameSettings.brighter_scenes, "applied at once")
	var config: ConfigFile = ConfigFile.new()
	config.load(tree.root.get_node("SaveManager").call("get_settings_path"))
	check_eq(config.get_value("display", "brighter", false), true, "saved in settings.cfg")
	menu.press_brightness()
	await tree.process_frame
	check_eq(menu.get_brightness_text(), "Thường", "back to Thường")


## Art S3: the mini-bosses must read apart from the common Hollow. The Overseer stands to the top of
## its 64 px frame (the 48 px miners never reach it), and the Demolisher's hip fuses burn in every
## idle frame and change from frame to frame.
func test_mini_bosses_stand_out_from_common_hollow() -> void:
	var overseer: Image = _image("res://assets/enemies/chain_overseer/enm_chain_overseer_v2_idle.png")
	var top: int = 64
	for y: int in 64:
		for x: int in 64:
			if overseer.get_pixel(x, y).a > 0.9:
				top = mini(top, y)
	check(top <= 5, "Overseer reaches the top of its frame (top row %d)" % top)
	var demolisher: Image = _image("res://assets/enemies/hollow_demolisher/enm_hollow_demolisher_v2_idle.png")
	var fire: Array[Color] = [Color8(224, 123, 46), Color8(247, 181, 74), Color8(255, 233, 168)]
	var spark_sets: Array[String] = []
	for frame: int in 4:
		var hits: PackedStringArray = []
		for y: int in 64:
			for x: int in 64:
				var c: Color = demolisher.get_pixel(frame * 64 + x, y)
				for f: Color in fire:
					if c.a > 0.9 and c.is_equal_approx(f):
						hits.append("%d,%d" % [x, y])
		check(hits.size() >= 4, "Demolisher idle frame %d shows burning fuses (%d fire px)" % [frame, hits.size()])
		spark_sets.append(",".join(hits))
	check(spark_sets[0] != spark_sets[1] and spark_sets[1] != spark_sets[2], "fuse sparks flicker between idle frames")
