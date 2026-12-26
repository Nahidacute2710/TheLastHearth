extends "res://tests/test_case.gd"
## A9: every prop of the world has v2 art, "Tạm" still shows the placeholder, and the switch redraws
## live. Pictures only: bodies and sizes are the old ones.

const FOLDERS: Array[String] = [
	"res://scenes/dungeon", "res://scenes/dungeon/obstacles", "res://scenes/dungeon/world", "res://scenes/interactions",
	"res://scenes/enemies/foreman", "res://scenes/enemies/antler", "res://scenes/enemies/minibosses"]
## Drawn by code on purpose: read-outs, warnings, light, weather and trails, not objects.
const NOT_PROPS: PackedStringArray = [
	"damage_number.gd", "ash_fog.gd", "new_marker.gd", "cooking_station.gd", "cellar_crack.gd", "guild_carving.gd",
	"antler_arena.gd", "fire_ring.gd", "burn_zone.gd", "falling_rock.gd", "pack_ring.gd", "root_line.gd",
	"shift_board.gd", "mother_wisp.gd", "ash_alpha.gd", "chain_overseer.gd", "brood_mother.gd", "chain_fx.gd", "furrow.gd", "wisp_spark.gd", "warm_spot.gd"]


func test_no_object_is_left_as_plain_shapes() -> void:
	var paths: RegEx = RegEx.create_from_string("res://assets/environments/[a-z_/%0-9]+\\.png")
	for folder: String in FOLDERS:
		for file: String in DirAccess.get_files_at(folder):
			if not file.ends_with(".gd") or file in NOT_PROPS:
				continue
			var code: String = FileAccess.get_file_as_string(folder.path_join(file))
			if code.contains("func _draw("):
				check(code.contains("ArtStyle.") or code.contains("RuinsArt"), "%s draws v2 art" % file)
			for found: RegExMatch in paths.search_all(code):
				var path: String = found.get_string()
				if not path.contains("%"):
					check(ResourceLoader.exists(path), "%s: %s exists" % [file, path])


func test_swapped_props_change_with_the_setting() -> void:
	var lantern: Lantern = (load("res://scenes/dungeon/lantern.tscn") as PackedScene).instantiate() as Lantern
	tree.root.add_child(lantern)
	await wait_physics(2)
	var sprite: Sprite2D = lantern.get_node("%Sprite") as Sprite2D
	check_eq(sprite.texture.resource_path, Lantern.UNLIT_ART, "drawn lantern, dark")
	lantern.light(true)
	check_eq(sprite.texture.resource_path, Lantern.LIT_ART, "drawn lantern, lit")
	ArtStyle.set_use_new(false)
	await wait_physics(2)
	check_eq(sprite.texture, lantern.lit_texture, "Tạm: the placeholder, still lit")
	ArtStyle.set_use_new(true)
	await wait_physics(2)
	check_eq(sprite.texture.resource_path, Lantern.LIT_ART, "and back")
	lantern.queue_free()
	await wait_physics(1)


func test_patches_cover_exactly_their_rect() -> void:
	for length: float in [8.0, 16.0, 32.0, 40.0, 96.0]:
		var at: float = 0.0
		while at < length:
			var step: float = ArtStyle._patch_step(at, length)
			var from: float = ArtStyle._patch_from(at, step, length)
			check(from >= 0.0 and from + step <= 48.0, "%d px: piece at %d inside the art" % [int(length), int(at)])
			at += step
		check_eq(at, length, "%d px covered" % int(length))
