extends "res://tests/test_case.gd"
## A9: every creature of the old areas has its own v2 art; bosses show their phase in the body;
## nobody's outline can be taken for somebody else's. Pictures only: hitboxes are the old ones.

const FOLDERS: Array[String] = ["res://scenes/enemies", "res://scenes/enemies/minibosses", "res://scenes/enemies/ruins", "res://scenes/enemies/celebrant"]
## Scenes that are not one drawn creature: packs, thrown things and the practice dummy.
const NOT_CREATURES: PackedStringArray = ["ash_bat_flock.tscn", "ash_wolf_pack.tscn", "hollow_procession.tscn", "lamp_post.tscn", "thrown_rock.tscn", "training_dummy.tscn"]
const TILES: Dictionary[String, String] = {
	"res://scenes/dungeon/mine/floor_3/x.tscn": "tls_mine_f3.tres",
	"res://scenes/dungeon/forest/floor_1/x.tscn": "tls_forest_f1.tres",
	"res://scenes/dungeon/forest/floor_2/x.tscn": "tls_forest_f2.tres",
	"res://scenes/dungeon/forest/floor_3/x.tscn": "tls_forest_f3.tres",
}
## Two outlines may share at most this much of their area (mini-bosses and bosses).
const MAX_OVERLAP: float = 0.8


func after_each() -> void:
	ArtStyle.set_use_new(true)
	ArtStyle.set_version(2)
	await super.after_each()


func _frames(path: String) -> SpriteFrames:
	var node: Node = (load(path) as PackedScene).instantiate()
	var sprite: Sprite2D = node.get_node_or_null("Sprite") as Sprite2D
	var frames: SpriteFrames = ArtStyle.frames_for(sprite.texture, path) if sprite != null else null
	node.free()
	return frames


func test_no_creature_is_left_without_v2_art() -> void:
	for folder: String in FOLDERS:
		for file: String in DirAccess.get_files_at(folder):
			if not file.ends_with(".tscn") or file in NOT_CREATURES:
				continue
			var frames: SpriteFrames = _frames(folder.path_join(file))
			check(frames != null and frames.resource_path.contains("_v2"), "%s has v2 art" % file)
			if frames != null:
				for need: StringName in [&"idle_down", &"idle_up", &"idle_side", &"windup_side", &"attack_side", &"death"]:
					# A flame has no back: one view named after the action alone will do.
					check(frames.has_animation(need) or frames.has_animation(String(need).get_slice("_", 0)), "%s: %s" % [file, need])


func test_every_floor_has_its_own_tiles() -> void:
	var mine: TileSet = load("res://resources/tilesets/mine_placeholder_tileset.tres") as TileSet
	var forest: TileSet = load("res://resources/tilesets/forest_placeholder_tileset.tres") as TileSet
	for scene: String in TILES:
		var tiles: TileSet = ArtStyle.tileset_for(mine if scene.contains("/mine/") else forest, scene)
		check(tiles != null and tiles.resource_path.ends_with(TILES[scene]), "%s wears %s" % [scene, TILES[scene]])


## The body itself changes in phases 2 and 3; the placeholder's red tint stays off the drawn art.
func test_the_foreman_wears_his_phase() -> void:
	await _check_phases("res://scenes/enemies/hollow_foreman.tscn")


func test_the_antler_wears_its_phase() -> void:
	await _check_phases("res://scenes/enemies/ash_antler.tscn")


func _check_phases(path: String) -> void:
	await start_main()
	var boss: BossEnemy = (load(path) as PackedScene).instantiate() as BossEnemy
	level().add_child(boss)
	boss.global_position = player().global_position + Vector2(0, -60)
	await wait_physics(3)
	boss.process_mode = Node.PROCESS_MODE_DISABLED
	var sprite: Sprite2D = boss.get_node("Sprite") as Sprite2D
	var anim: SpriteAnimator = sprite.get_node("ArtSprite") as SpriteAnimator
	var looks: Array[Texture2D] = []
	for phase: int in [1, 2, 3]:
		boss.phase = phase
		anim.refresh()
		var suffix: String = "" if phase == 1 else "_p%d" % phase
		check(String(anim.animation).begins_with("idle%s_" % suffix) and (phase > 1 or not String(anim.animation).contains("_p")), "%s phase %d plays %s" % [boss.name, phase, anim.animation])
		looks.append(anim.sprite_frames.get_frame_texture(anim.animation, 0))
		boss.call("_update_tint")
		check_eq(sprite.modulate, Color.WHITE, "%s phase %d: no tint over the drawing" % [boss.name, phase])
	check(looks[0] != looks[1] and looks[1] != looks[2], "%s: three different bodies" % boss.name)
	ArtStyle.set_use_new(false)
	boss.call("_update_tint")
	check_eq(sprite.modulate, BossEnemy.PHASE2_COLOR, "%s, Tạm: the old phase tint" % boss.name)
	ArtStyle.set_use_new(true)
	boss.queue_free()


func test_special_moves_have_their_own_pictures() -> void:
	var wanted: Dictionary[String, Array] = {
		"res://scenes/enemies/hollow_foreman.tscn": [&"charge_side", &"sweep_side", &"charge_p3_down", &"stunned_p2_up"],
		"res://scenes/enemies/ash_antler.tscn": [&"charge_side", &"roar_side", &"roar_p2_down", &"stunned_p3_side"],
		"res://scenes/enemies/minibosses/brood_mother.tscn": [&"flipped"],
		"res://scenes/enemies/minibosses/ash_alpha.tscn": [&"howl_down", &"howl_side"],
	}
	for path: String in wanted:
		var frames: SpriteFrames = _frames(path)
		for name: StringName in wanted[path]:
			check(frames.has_animation(name), "%s: %s" % [path.get_file(), name])
	var mother: BroodMother = (load("res://scenes/enemies/minibosses/brood_mother.tscn") as PackedScene).instantiate() as BroodMother
	check_eq(mother.art_action(), &"", "on her feet: the usual pictures")
	mother.flipped_over = true
	check_eq(mother.art_action(), &"flipped", "on her back: belly up")
	mother.free()


## Black-paper test: every big creature, seen from the side, against every other.
func test_big_outlines_can_be_told_apart() -> void:
	var paths: Array[String] = ["res://scenes/enemies/hollow_foreman.tscn", "res://scenes/enemies/ash_antler.tscn", "res://scenes/enemies/celebrant/hollow_celebrant.tscn"]
	for name: String in ["brood_mother", "chain_overseer", "hollow_demolisher", "ash_alpha", "elder_root", "mother_wisp"]:
		paths.append("res://scenes/enemies/minibosses/%s.tscn" % name)
	var masks: Array[Dictionary] = []
	for path: String in paths:
		masks.append(_mask(_frames(path).get_frame_texture(&"idle_down", 0)))
	for i: int in masks.size():
		for j: int in range(i + 1, masks.size()):
			var shared: int = 0
			for cell: Vector2i in masks[i]:
				if masks[j].has(cell):
					shared += 1
			var overlap: float = float(shared) / float(masks[i].size() + masks[j].size() - shared)
			check(overlap < MAX_OVERLAP, "%s / %s share %d %%" % [paths[i].get_file(), paths[j].get_file(), roundi(overlap * 100)])


## Solid pixels, measured from the feet.
func _mask(texture: Texture2D) -> Dictionary:
	var image: Image = texture.get_image()
	if image.is_compressed():
		image.decompress()
	var mask: Dictionary[Vector2i, bool] = {}
	for y: int in image.get_height():
		for x: int in image.get_width():
			if image.get_pixel(x, y).a > 0.9:
				mask[Vector2i(x - image.get_width() / 2, y - image.get_height())] = true
	return mask


## A boss standing at the edge of Maren's light shows its head too, not only its feet.
func test_fog_does_not_cut_a_boss_in_half() -> void:
	await start_main()
	GameState.unlock_area(GameState.FOREST_AREA)
	MineTravel.next_forest_floor = 2
	router().call("go_to", &"forest", &"entrance")
	await wait(0.6)
	player().call("set_god_mode", true)
	var elder: Node2D = (load("res://scenes/enemies/minibosses/elder_root.tscn") as PackedScene).instantiate() as Node2D
	level().add_child(elder)
	elder.process_mode = Node.PROCESS_MODE_DISABLED
	var fog: AshFog = level().find_children("*", "AshFog", true, false)[0] as AshFog
	elder.global_position = player().global_position + Vector2(0, -(fog.get_vision_radius() - 8.0))
	await wait(0.1)
	check(elder.visible, "feet in the light: seen")
	check_eq(elder.z_index, 0, "a common enemy stays under the fog")
	elder.add_to_group(FightCamera.BOSS_GROUP)
	await wait(0.1)
	check_eq(elder.z_index, AshFog.ABOVE_FOG_Z, "a boss in a fight shows whole")
	elder.global_position = player().global_position + Vector2(0, 20)
	await wait(0.1)
	check_eq(elder.z_index, 0, "all of it in the light: drawn among the others")
	elder.global_position = player().global_position + Vector2(0, -(fog.get_vision_radius() + 30.0))
	await wait(0.1)
	check(elder.visible and EnemyRim.of(elder).look == EnemyRim.Look.DARK, "feet in the dark: its rim shows (D2.1)")


func test_staff_are_people_not_boxes() -> void:
	await start_main()
	for role: StaffData.Role in [StaffData.Role.COOK, StaffData.Role.SERVER, StaffData.Role.PORTER]:
		GameState.hire_staff(GameState.STAFF_TABLE.get_role(role), true)
	await wait_physics(3)
	var members: Array[Node] = level().find_children("*", "StaffMember", true, false)
	check_eq(members.size(), 3, "three at work")
	for node: Node in members:
		var member: StaffMember = node as StaffMember
		check(member.get_art_frame() != null and member.get_art_frame().get_height() == 48, "%s is drawn" % member.name)
		check(member.get_art_frame() == member.get_art_frame(), "%s: the picture stays loaded between draws" % member.name)
	ArtStyle.set_use_new(false)
	await wait_physics(2)
	for node: Node in members:
		check((node as StaffMember).get_art_frame() == null, "%s, Tạm: the plain figure" % node.name)
	ArtStyle.set_use_new(true)
	var server: StaffServer = level().find_child("StaffServer", true, false) as StaffServer
	var walker: HallWalker = server.get("_walker") as HallWalker
	walker.way = PackedVector2Array([server.global_position + Vector2(300, 0)])
	for way: Array in [[Vector2(-9, 1), &"side", true], [Vector2(9, 1), &"side", false], [Vector2(0, -5), &"up", false], [Vector2(0, 5), &"down", false]]:
		walker.heading = way[0]
		check_eq(server.call("_art_view"), way[1], "Pip walks %s" % way[1])
		check_eq(server.call("_art_flipped"), way[2], "Pip faces where he goes")
		check(server.get_art_frame() != null, "and is drawn")
