extends "res://tests/test_case.gd"
## A10: Maren can always be seen: PlayerGlow shows her through whatever stands in front of her.


func after_each() -> void:
	ArtStyle.set_use_new(true)
	ArtStyle.set_version(2)
	await super.after_each()


func _glow() -> PlayerGlow:
	return level().get_node("PlayerGlow") as PlayerGlow


## Puts a creature at `offset` from Maren, frozen, and lets the glow look.
func _stand(path: String, offset: Vector2) -> Node2D:
	var body: Node2D = (load(path) as PackedScene).instantiate() as Node2D
	level().get_node("%Entities").add_child(body)
	body.global_position = player().global_position + offset
	await wait_physics(3)
	body.process_mode = Node.PROCESS_MODE_DISABLED
	body.global_position = player().global_position + offset
	await _settle()
	return body


func _settle() -> void:
	await wait(0.3)
	await tree.process_frame
	await tree.process_frame


## Maren alone in the tavern, away from the furniture.
func _open_floor() -> void:
	await start_main()
	player().global_position = Vector2(300, 220)
	await _settle()
	check(not _glow().visible, "in the open: no glow (%.2f hidden)" % _glow().get_hidden_part())


func test_maren_shows_through_creatures_in_front_of_her() -> void:
	await _open_floor()
	for path: String in ["res://scenes/enemies/hollow_foreman.tscn", "res://scenes/enemies/ash_antler.tscn", "res://scenes/enemies/celebrant/hollow_celebrant.tscn", "res://scenes/enemies/ash_wolf.tscn", "res://scenes/enemies/hollow_miner.tscn"]:
		var body: Node2D = await _stand(path, Vector2(0, 8))
		var glow: PlayerGlow = _glow()
		check(glow.visible and glow.modulate.a > 0.9, "%s in front: she shows through (%.2f hidden)" % [body.name, glow.get_hidden_part()])
		check(glow.texture != null and glow.global_position.distance_to((player().get_node("%Sprite") as Node2D).global_position) < 1.0, "%s: her own picture, in her place" % body.name)
		body.global_position = player().global_position + Vector2(90, 8)
		await _settle()
		check(not glow.visible, "%s beside her: no glow" % body.name)
		if body.z_index == 0:
			body.global_position = player().global_position + Vector2(0, -8)
			await _settle()
			check(not glow.visible, "%s behind her: no glow" % body.name)
		body.queue_free()
		await wait_physics(2)


## BUG-002 rule: the thing in front of her may be freed at any moment.
func test_the_glow_goes_when_the_creature_is_freed_or_she_dies() -> void:
	await _open_floor()
	var body: Node2D = await _stand("res://scenes/enemies/hollow_foreman.tscn", Vector2(0, 8))
	check(_glow().visible, "shown")
	body.free()
	await _settle()
	check(not _glow().visible, "freed: gone")
	await _stand("res://scenes/enemies/hollow_foreman.tscn", Vector2(0, 8))
	player().set("state", Player.State.DEAD)
	_glow().look()
	check(not _glow().is_showing(), "dead: no glow")


func test_the_glow_stays_under_warnings_and_works_with_the_placeholders() -> void:
	await _open_floor()
	check(PlayerGlow.GLOW_Z < Vfx.Z_WARNING, "warning zones are drawn over it")
	check((_glow().material as ShaderMaterial).shader.code.contains("unshaded"), "seen in the dark too")
	ArtStyle.set_use_new(false)
	await _stand("res://scenes/enemies/hollow_foreman.tscn", Vector2(0, 8))
	check(_glow().visible, "Tạm: she shows through the placeholder too")
	check_eq(_glow().texture, (player().get_node("%Sprite") as Sprite2D).texture, "Tạm: her placeholder picture")


func test_tall_props_and_people_count_too() -> void:
	await _open_floor()
	var statue: Node2D = Node2D.new()
	statue.draw.connect(func() -> void: ArtStyle.draw(statue, "res://assets/enemies/hollow_foreman/enm_hollow_foreman_v2_idle.png", Vector2(-48, -90)))
	level().get_node("%Entities").add_child(statue)
	statue.global_position = player().global_position + Vector2(0, 6)
	# Headless draws nothing: note the picture the way ArtStyle.draw does.
	var tex: Texture2D = ArtStyle.texture("res://assets/enemies/hollow_foreman/enm_hollow_foreman_v2_idle.png")
	ArtStyle.record(statue, tex, Rect2(Vector2(-48, -90), tex.get_size()))
	await _settle()
	check(_glow().visible, "a prop drawn by code hides her: glow (%.2f)" % _glow().get_hidden_part())
	statue.queue_free()


func test_every_level_has_the_glow() -> void:
	await start_main()
	var state: Node = tree.root.get_node("GameState")
	state.call("unlock_area", &"ash_forest", false)
	state.call("unlock_area", &"ruins", false)
	check(level().has_node("PlayerGlow"), "tavern")
	for id: StringName in [&"dungeon", &"forest", &"ruins"]:
		router().call("go_to", id, &"entrance")
		await wait(0.8)
		check(level().has_node("PlayerGlow"), "%s" % id)
