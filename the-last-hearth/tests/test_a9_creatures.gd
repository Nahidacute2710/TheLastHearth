extends "res://tests/test_case.gd"
## A9: every creature of the old areas has its own v2 art; bosses show their phase in the body;
## nobody's outline can be taken for somebody else's. Pictures only: hitboxes are the old ones.

const TILES: Dictionary[String, String] = {
	"res://scenes/dungeon/mine/floor_3/x.tscn": "tls_mine_f3.tres",
}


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


func test_every_floor_has_its_own_tiles() -> void:
	var mine: TileSet = load("res://resources/tilesets/mine_placeholder_tileset.tres") as TileSet
	for scene: String in TILES:
		var tiles: TileSet = ArtStyle.tileset_for(mine, scene)
		check(tiles != null and tiles.resource_path.ends_with(TILES[scene]), "%s wears %s" % [scene, TILES[scene]])


## The body itself changes in phases 2 and 3; the placeholder's red tint stays off the drawn art.
func test_the_foreman_wears_his_phase() -> void:
	await _check_phases("res://scenes/enemies/hollow_foreman.tscn")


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
		"res://scenes/enemies/minibosses/brood_mother.tscn": [&"flipped"],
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