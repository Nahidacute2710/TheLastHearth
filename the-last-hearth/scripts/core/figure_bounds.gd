class_name FigureBounds
extends RefCounted
## A9: where a figure is really drawn, in global pixels, so text, the boss bar and the camera can
## keep clear of it. Uses the opaque part of every visible sprite under the node (placeholder or
## drawn art); a figure drawn only by code falls back to a box standing on its origin.

const FALLBACK_SIZE: Vector2 = Vector2(18.0, 26.0)

## Texture -> opaque part (px). Frames are few and shared, so this stays small.
static var _used: Dictionary[Texture2D, Rect2] = {}


static func of(node: Node2D, fallback: Vector2 = FALLBACK_SIZE) -> Rect2:
	var found: Array[Rect2] = []
	_collect(node, found)
	if found.is_empty():
		return Rect2(node.global_position + Vector2(-fallback.x * 0.5, -fallback.y), fallback)
	var bounds: Rect2 = found[0]
	for rect: Rect2 in found:
		bounds = bounds.merge(rect)
	return bounds


static func _collect(node: Node, found: Array[Rect2]) -> void:
	var item: CanvasItem = node as CanvasItem
	if item != null and not item.visible:
		return
	if node is Sprite2D and (node as Sprite2D).texture != null and (node as Sprite2D).self_modulate.a > 0.05:
		var sprite: Sprite2D = node as Sprite2D
		if sprite.region_enabled or sprite.hframes * sprite.vframes > 1:
			found.append(sprite.global_transform * sprite.get_rect())
		else:
			_add(sprite, sprite.texture, sprite.centered, sprite.offset, sprite.flip_h, found)
	elif node is AnimatedSprite2D and (node as AnimatedSprite2D).sprite_frames != null:
		var anim: AnimatedSprite2D = node as AnimatedSprite2D
		if anim.sprite_frames.has_animation(anim.animation):
			_add(anim, anim.sprite_frames.get_frame_texture(anim.animation, anim.frame), anim.centered, anim.offset, anim.flip_h, found)
	for child: Node in node.get_children():
		_collect(child, found)


static func _add(item: Node2D, texture: Texture2D, centered: bool, offset: Vector2, flipped: bool, found: Array[Rect2]) -> void:
	if texture == null:
		return
	var used: Rect2 = _opaque(texture)
	if used.size == Vector2.ZERO:
		return
	var size: Vector2 = texture.get_size()
	if flipped:
		used.position.x = size.x - used.end.x
	used.position += offset - (size * 0.5 if centered else Vector2.ZERO)
	found.append(item.global_transform * used)


static func _opaque(texture: Texture2D) -> Rect2:
	if not _used.has(texture):
		var image: Image = texture.get_image()
		_used[texture] = Rect2(image.get_used_rect()) if image != null else Rect2(Vector2.ZERO, texture.get_size())
	return _used[texture]
