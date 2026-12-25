extends "res://tests/test_case.gd"
## A10: the Ash Forest reads as a forest. Trees are pictures standing on the wall cells: collision,
## the thick fog and everything it hides are the old ones.


func after_each() -> void:
	ArtStyle.set_use_new(true)
	ArtStyle.set_version(2)
	await super.after_each()


func _enter(number: int) -> AshForest:
	if main == null:
		await start_main()
	tree.root.get_node("GameState").call("unlock_area", &"ash_forest", false)
	MineTravel.next_forest_floor = number
	router().call("go_to", &"forest", &"entrance")
	await wait(0.8)
	return level() as AshForest


func _trees(forest: AshForest) -> ForestTrees:
	return forest.get_node("ForestTrees") as ForestTrees


func test_every_tree_stands_on_a_wall_and_under_the_entities() -> void:
	for number: int in [1, 2, 3]:
		var forest: AshForest = await _enter(number)
		var trees: ForestTrees = _trees(forest)
		var walls: TileMapLayer = forest.get_walls()
		check(trees.planted.size() > 100, "floor %d is wooded (%d)" % [number, trees.planted.size()])
		var off: int = 0
		var fronts: Dictionary[Vector2i, bool] = {}
		var kinds: Dictionary[int, bool] = {}
		for tree_data: Dictionary in trees.planted:
			var cell: Vector2i = Vector2i(((tree_data["at"] as Vector2) / 16.0).floor())
			if walls.get_cell_source_id(cell) == -1:
				off += 1
			fronts[cell] = true
			kinds[int(tree_data["kind"])] = true
		check_eq(off, 0, "floor %d: no tree on open ground" % number)
		check(kinds.size() >= 10, "floor %d: many shapes, not one repeated (%d)" % [number, kinds.size()])
		var bare: int = 0
		for cell: Vector2i in walls.get_used_cells():
			if walls.get_cell_source_id(cell + Vector2i.DOWN) == -1 and not fronts.has(cell):
				bare += 1
		check_eq(bare, 0, "floor %d: no bare front" % number)
		check(trees.get_index() < forest.find_child("Entities").get_index() and trees.z_index <= 0, "never drawn over a creature or an item")
		check(trees.find_children("*", "CollisionObject2D", true, false).is_empty(), "trees do not collide")


func test_trees_follow_the_walls_and_the_setting() -> void:
	var forest: AshForest = await _enter(1)
	var trees: ForestTrees = _trees(forest)
	var shapes: Node2D = forest.get_fog().get_node("TreeShapes") as Node2D
	var before: Array = trees.planted.duplicate(true)
	trees.plant()
	check_eq(trees.planted, before, "same walls, same trees")
	var walls: TileMapLayer = forest.get_walls()
	var cell: Vector2i = Vector2i(((before[0]["at"] as Vector2) / 16.0).floor())
	walls.erase_cell(cell)
	trees.rebuild()
	check(trees.planted.all(func(t: Dictionary) -> bool: return Vector2i(((t["at"] as Vector2) / 16.0).floor()) != cell), "an opened wall loses its trees")
	ArtStyle.set_use_new(false)
	await tree.process_frame
	check(not trees.visible and not shapes.visible, "Tạm: no drawn trees")
	check_eq(forest.get_fog().get_haze(), AshFog.HAZE_PLACEHOLDER, "Tạm: the old fog")
	ArtStyle.set_use_new(true)
	await tree.process_frame
	check(not trees.visible and not shapes.visible, "v2: every room is a painting with its own trees (D2)")
	ArtStyle.set_version(1)
	await tree.process_frame
	check(trees.visible and shapes.visible, "v1: trees again")
	ArtStyle.set_version(ArtStyle.LATEST_VERSION)


## D2.1: the haze is thin and hides nobody: whoever stands in the dark wears a rim.
func test_the_haze_is_thin_and_everybody_in_it_wears_a_rim() -> void:
	var seen: Array[Color] = []
	for number: int in [1, 2, 3, 4]:
		var forest: AshForest = await _enter(number)
		var fog: AshFog = forest.get_fog()
		var haze: Color = fog.get_haze()
		check(haze.a >= 0.15 and haze.a <= 0.35, "floor %d: a haze, not a wall" % number)
		check(haze.get_luminance() > AshFog.HAZE_PLACEHOLDER.get_luminance() * 1.5, "floor %d: lighter ground" % number)
		for other: Color in seen:
			check(Vector3(other.r - haze.r, other.g - haze.g, other.b - haze.b).length() > 0.1, "floor %d has its own colour" % number)
		seen.append(haze)
		check((AshFog.SHAPE[number] as Color).get_luminance() < haze.get_luminance() * 0.5, "floor %d: trees darker than the paths" % number)
		var shapes: Node2D = fog.get_node("TreeShapes") as Node2D
		check(shapes.get_child_count() > 0 and shapes.z_index == 0 and fog.z_index < AshFog.ABOVE_FOG_Z, "shapes lie on the fog, under what stands above it")
		var hidden: int = 0
		for node: Node in tree.get_nodes_in_group(&"enemies"):
			var enemy: Enemy = node as Enemy
			if enemy != null and not enemy.is_telegraphing() and not enemy.is_dead() and not fog.is_point_lit(enemy.global_position):
				hidden += 1
				var rim: EnemyRim = EnemyRim.of(enemy)
				check(enemy.visible and rim != null and rim.look == EnemyRim.Look.DARK, "%s wears its rim in the dark" % enemy.name)
		check(hidden > 0, "floor %d: creatures wait in the dark" % number)


## Known by shape alone: the black outlines of the tall trees of two floors do not overlap well.
func test_each_floor_has_its_own_tree_shapes() -> void:
	var masks: Array[Dictionary] = []
	for number: int in [1, 2, 3]:
		var image: Image = (load(ForestTrees.ART % number) as Texture2D).get_image()
		var mask: Dictionary = {}
		for y: int in 64:
			for x: int in 48:
				if image.get_pixel(x, y).a > 0.5:
					mask[Vector2i(x, y)] = true
		masks.append(mask)
	for pair: Array in [[0, 1], [0, 2], [1, 2]]:
		var both: int = 0
		for at: Vector2i in masks[pair[0]]:
			if masks[pair[1]].has(at):
				both += 1
		var share: float = float(both) / (masks[pair[0]].size() + masks[pair[1]].size() - both)
		check(share < 0.5, "floors %d and %d: %.2f of the outline in common" % [pair[0] + 1, pair[1] + 1, share])
