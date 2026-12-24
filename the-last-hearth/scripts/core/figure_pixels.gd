class_name FigurePixels
extends RefCounted
## A10: which pixels a figure really covers (its art, not its frame), so PlayerGlow can tell when
## Maren is hidden. Reads sprites and what code-drawn props noted with ArtStyle.record.

## Everything of a figure drawn at this z or above is a warning or an effect, not its body.
const BODY_Z_MAX: int = 5
const SOLID_ALPHA: float = 0.5

## Sheet -> its image. One read per sheet, never per frame.
static var _images: Dictionary[Texture2D, Image] = {}
## Frame -> its opaque points (px in the frame), every STEP pixels.
static var _points: Dictionary[Texture2D, PackedVector2Array] = {}
const STEP: int = 2


## One drawn thing: `to_px` turns a global point into a pixel of `tex` (null = all of `rect`).
class Piece extends RefCounted:
	var tex: Texture2D = null
	var rect: Rect2 = Rect2()
	var inverse: Transform2D = Transform2D.IDENTITY
	var flip_h: bool = false

	func covers(point: Vector2) -> bool:
		var local: Vector2 = inverse * point - rect.position
		if local.x < 0.0 or local.y < 0.0 or local.x >= rect.size.x or local.y >= rect.size.y:
			return false
		if tex == null:
			return true
		if flip_h:
			local.x = rect.size.x - 0.01 - local.x
		return FigurePixels.is_solid(tex, Vector2i(local))


## Every piece `node` and its children show now. `z` = z of `node` itself.
static func pieces_of(node: Node2D, z: int = 0) -> Array[Piece]:
	var found: Array[Piece] = []
	_collect(node, z, 1.0, found)
	return found


static func _collect(node: Node, z: int, alpha: float, found: Array[Piece]) -> void:
	var item: Node2D = node as Node2D
	if item == null or not item.visible or z >= BODY_Z_MAX:
		return
	alpha *= item.modulate.a
	if alpha < SOLID_ALPHA:
		return
	if alpha * item.self_modulate.a >= SOLID_ALPHA:
		if item is Sprite2D:
			var sprite: Sprite2D = item as Sprite2D
			if sprite.texture != null and not sprite.region_enabled and sprite.hframes * sprite.vframes == 1:
				_add(item, sprite.texture, sprite.get_rect(), sprite.flip_h, found)
		elif item is AnimatedSprite2D:
			var anim: AnimatedSprite2D = item as AnimatedSprite2D
			var tex: Texture2D = frame_of(anim)
			if tex != null:
				_add(item, tex, Rect2(anim.offset - (tex.get_size() * 0.5 if anim.centered else Vector2.ZERO), tex.get_size()), anim.flip_h, found)
		elif item.has_meta(ArtStyle.META_DRAWN) and ArtStyle.use_new:
			for drawn: Array in (item.get_meta(ArtStyle.META_DRAWN) as Dictionary)["pieces"]:
				_add(item, drawn[0] as Texture2D, drawn[1] as Rect2, false, found)
	for child: Node in item.get_children():
		if child is Node2D:
			var own: Node2D = child as Node2D
			_collect(own, z + own.z_index if own.z_as_relative else own.z_index, alpha, found)


static func _add(item: Node2D, tex: Texture2D, rect: Rect2, flip_h: bool, found: Array[Piece]) -> void:
	var piece: Piece = Piece.new()
	piece.tex = tex
	piece.rect = rect
	piece.flip_h = flip_h
	piece.inverse = item.global_transform.affine_inverse()
	found.append(piece)


static func frame_of(anim: AnimatedSprite2D) -> Texture2D:
	if anim.sprite_frames == null or not anim.sprite_frames.has_animation(anim.animation):
		return null
	return anim.sprite_frames.get_frame_texture(anim.animation, anim.frame)


static func is_solid(tex: Texture2D, at: Vector2i) -> bool:
	var atlas: AtlasTexture = tex as AtlasTexture
	if atlas != null:
		at += Vector2i(atlas.region.position)
		tex = atlas.atlas
	var image: Image = _image(tex)
	if image == null or at.x < 0 or at.y < 0 or at.x >= image.get_width() or at.y >= image.get_height():
		return false
	return image.get_pixelv(at).a >= SOLID_ALPHA


## Opaque points of a frame, on a grid of STEP px.
static func points_of(tex: Texture2D) -> PackedVector2Array:
	if not _points.has(tex):
		var out: PackedVector2Array = PackedVector2Array()
		for y: int in range(0, tex.get_height(), STEP):
			for x: int in range(0, tex.get_width(), STEP):
				if is_solid(tex, Vector2i(x, y)):
					out.append(Vector2(x + 0.5, y + 0.5))
		_points[tex] = out
	return _points[tex]


static func _image(tex: Texture2D) -> Image:
	if tex == null:
		return null
	if not _images.has(tex):
		var image: Image = tex.get_image()
		if image != null and image.is_compressed():
			image.decompress()
		_images[tex] = image
	return _images[tex]
