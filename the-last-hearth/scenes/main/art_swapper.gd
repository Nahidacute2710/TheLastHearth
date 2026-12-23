class_name ArtSwapper
extends Node
## Lô Art Thử Nghiệm: puts the new pixel art over the placeholders without touching any scene or
## gameplay node. Watches every node entering the tree:
## - a Sprite2D whose texture has new art gets a SpriteAnimator child (animated art, ArtStyle.
##   SPRITE_FRAMES) or its texture swapped (ArtStyle.TEXTURES). The Sprite2D itself stays: code
##   keeps tinting, moving and rotating it, the art child inherits all of that. Its own placeholder
##   is hidden with self_modulate, which children do not inherit.
## - a TileMapLayer with a placeholder tileset gets an ArtTiles child that paints the new tiles.
## Switching "Đồ họa: Mới / Tạm" re-applies everything already in the tree.

const GROUP: StringName = &"art_swappable"
const ART_CHILD: StringName = &"ArtSprite"
const META_PLACEHOLDER: StringName = &"art_placeholder"
const META_SELF_MODULATE: StringName = &"art_self_modulate"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_on_node_added)
	EventBus.art_style_changed.connect(func(_enabled: bool) -> void: refresh_all())


## Applies the current style to every swappable node in the tree.
func refresh_all() -> void:
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		apply(node)


## Applies the current style to one node (tests call it directly).
static func apply(node: Node) -> void:
	if not is_instance_valid(node) or node.is_queued_for_deletion():
		return
	if node is Sprite2D:
		_apply_sprite(node as Sprite2D)
	elif node is TileMapLayer:
		_apply_tiles(node as TileMapLayer)


## True when the node's placeholder is hidden behind new art right now.
static func is_showing_new(node: Node) -> bool:
	if node is Sprite2D:
		var sprite: Sprite2D = node as Sprite2D
		var placeholder: Texture2D = sprite.get_meta(META_PLACEHOLDER, null) as Texture2D
		return sprite.has_node(NodePath(ART_CHILD)) or (placeholder != null and sprite.texture != placeholder)
	if node is TileMapLayer:
		var art: ArtTiles = node.get_node_or_null(NodePath(ArtTiles.NODE_NAME)) as ArtTiles
		return art != null and art.visible
	return false


func _on_node_added(node: Node) -> void:
	if node is Sprite2D:
		var sprite: Sprite2D = node as Sprite2D
		if sprite.texture == null:
			return
		if ArtStyle.SPRITE_FRAMES.has(sprite.texture.resource_path) or ArtStyle.TEXTURES.has(sprite.texture.resource_path):
			# The training dummy borrows the miner placeholder but must not walk and swing like one.
			if sprite.owner != null and sprite.owner.scene_file_path in ArtStyle.KEEP_PLACEHOLDER_SCENES:
				return
			_register(sprite)
	elif node is TileMapLayer:
		var layer: TileMapLayer = node as TileMapLayer
		if layer.tile_set != null and ArtStyle.TILESETS.has(layer.tile_set.resource_path):
			_register(layer)


func _register(node: Node) -> void:
	if node.is_in_group(GROUP):
		return
	node.add_to_group(GROUP)
	# The node is still entering the tree: children can only be added afterwards. Passed by id:
	# a node freed before the deferred call (a minion killed at once) is skipped, not an error.
	_apply_by_id.call_deferred(node.get_instance_id())


static func _apply_by_id(id: int) -> void:
	var node: Node = instance_from_id(id) as Node
	if node != null:
		apply(node)


static func _apply_sprite(sprite: Sprite2D) -> void:
	if not sprite.has_meta(META_PLACEHOLDER):
		sprite.set_meta(META_PLACEHOLDER, sprite.texture)
		sprite.set_meta(META_SELF_MODULATE, sprite.self_modulate)
	var placeholder: Texture2D = sprite.get_meta(META_PLACEHOLDER) as Texture2D
	var original_modulate: Color = sprite.get_meta(META_SELF_MODULATE) as Color
	var frames: SpriteFrames = ArtStyle.frames_for(placeholder) if ArtStyle.use_new else null
	var swapped: Texture2D = ArtStyle.texture_for(placeholder) if ArtStyle.use_new else null
	var anim: SpriteAnimator = sprite.get_node_or_null(NodePath(ART_CHILD)) as SpriteAnimator
	if frames != null:
		if anim == null:
			anim = SpriteAnimator.new()
			anim.name = ART_CHILD
			anim.centered = sprite.centered
			# VFX batch: the art shares the placeholder's material (emissive eyes/flames).
			anim.use_parent_material = true
			sprite.add_child(anim)
		anim.sprite_frames = frames
		anim.offset = sprite.offset
		anim.refresh()
		sprite.self_modulate = Color(original_modulate, 0.0)
	else:
		if anim != null:
			sprite.remove_child(anim)
			anim.queue_free()
		sprite.self_modulate = original_modulate
	sprite.texture = swapped if swapped != null else placeholder


static func _apply_tiles(layer: TileMapLayer) -> void:
	var art: ArtTiles = layer.get_node_or_null(NodePath(ArtTiles.NODE_NAME)) as ArtTiles
	var tile_set: TileSet = ArtStyle.tileset_for(layer.tile_set) if ArtStyle.use_new else null
	if tile_set != null and art == null:
		art = ArtTiles.new()
		layer.add_child(art)
		art.setup(layer, tile_set)
	if art != null:
		art.visible = tile_set != null
		if art.visible:
			art.rebuild()
	layer.self_modulate.a = 0.0 if art != null and art.visible else 1.0
