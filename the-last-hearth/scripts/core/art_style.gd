class_name ArtStyle
extends RefCounted
## Lô Art Thử Nghiệm (2026-12-23): which graphics the game shows, "Mới" (the pixel art drawn from
## source_art/pixel/ by tools/pixel_art/build_art.py) or "Tạm" (the placeholders). Purely visual:
## no hitbox, number or gameplay rule depends on it. Anything without new art keeps its placeholder.
##
## The setting lives in GameSettings (settings.cfg, display/new_art); this class only holds the
## live value and the lookup tables. ArtSwapper (a node in Main) applies it to sprites and tile
## layers as they enter the tree; code-drawn props ask texture() in their own _draw().

## Placeholder texture -> SpriteFrames of the new art (a SpriteAnimator child plays it).
const SPRITE_FRAMES: Dictionary[String, String] = {
	"res://assets/characters/innkeeper/chr_innkeeper_placeholder.png": "res://assets/characters/innkeeper/chr_innkeeper_frames.tres",
	"res://assets/enemies/hollow_miner/enm_hollow_miner_placeholder.png": "res://assets/enemies/hollow_miner/enm_hollow_miner_frames.tres",
}
## Placeholder texture -> new texture of the same canvas (static sprites).
## Scenes whose sprites share a placeholder with drawn art but have no art of their own yet.
const KEEP_PLACEHOLDER_SCENES: PackedStringArray = ["res://scenes/enemies/training_dummy.tscn"]
const TEXTURES: Dictionary[String, String] = {
	"res://assets/environments/mine/env_coal_vein_placeholder.png": "res://assets/environments/mine/env_coal_vein.png",
}
## Placeholder tileset -> new tileset painted over it by ArtTiles (no collision of its own).
const TILESETS: Dictionary[String, String] = {
	"res://resources/tilesets/mine_placeholder_tileset.tres": "res://resources/tilesets/tls_mine.tres",
}

## Small fire (coal furnace, Fire Altar): 4 frames played at FIRE_FPS by the code-drawn props.
const FIRE_ART: String = "res://assets/effects/vfx_fire_small_%d.png"
const FIRE_FPS: float = 8.0
const ITEM_DIR: String = "res://data/items"
const META_PLACEHOLDER_ICON: StringName = &"art_placeholder_icon"

## Live value of the "Đồ họa: Mới / Tạm" setting.
static var use_new: bool = true

static var _cache: Dictionary[String, Resource] = {}
## Item resources whose icon was swapped: held so the resource cache keeps these very instances
## (an unreferenced resource would be freed and reloaded from disk with its placeholder icon).
static var _items: Array[Resource] = []


## Sets the style and tells every swapped node (EventBus.art_style_changed). `force` re-applies
## an unchanged style (settings loaded at boot, after the HUD already read the item icons).
static func set_use_new(enabled: bool, force: bool = false) -> void:
	if use_new == enabled and not force:
		return
	use_new = enabled
	apply_item_icons()
	EventBus.art_style_changed.emit(enabled)


## The new art at `path` when "Mới" is on and the file exists, else null (keep the placeholder).
static func texture(path: String) -> Texture2D:
	return _load(path) as Texture2D if use_new else null


## True when the file of new art exists (whatever the setting).
static func has_art(path: String) -> bool:
	return _load(path) != null


## Draws the new art at `path` with its top-left at `at` on `item` (call from _draw). Returns false
## when there is none to draw ("Tạm", or not drawn yet): the caller draws its placeholder then.
static func draw(item: CanvasItem, path: String, at: Vector2) -> bool:
	var tex: Texture2D = texture(path)
	if tex == null:
		return false
	item.draw_texture(tex, at)
	return true


## Redraws `item` whenever the style switches (code-drawn props). Freed items drop the link.
static func watch(item: CanvasItem) -> void:
	EventBus.art_style_changed.connect(item.queue_redraw.unbind(1))


## Points every ItemData in data/items at its drawn icon ("Mới") or back at its placeholder ("Tạm").
## The icon "itm_x.png" next to "itm_x_placeholder.png" is the drawn one. Item resources are shared
## through the resource cache, so every panel that reads item.icon afterwards follows.
static func apply_item_icons() -> void:
	for file: String in DirAccess.get_files_at(ITEM_DIR):
		file = file.trim_suffix(".remap")
		if not file.ends_with(".tres"):
			continue
		var item: Resource = load(ITEM_DIR.path_join(file))
		if item == null or not "icon" in item:
			continue
		var placeholder: Texture2D = item.get_meta(META_PLACEHOLDER_ICON, item.get(&"icon")) as Texture2D
		if placeholder == null:
			continue
		item.set_meta(META_PLACEHOLDER_ICON, placeholder)
		if not item in _items:
			_items.append(item)
		var drawn: Texture2D = texture(placeholder.resource_path.replace("_placeholder.png", ".png")) if placeholder.resource_path.ends_with("_placeholder.png") else null
		item.set(&"icon", drawn if drawn != null else placeholder)


static func frames_for(placeholder: Texture2D) -> SpriteFrames:
	if placeholder == null or not SPRITE_FRAMES.has(placeholder.resource_path):
		return null
	return _load(SPRITE_FRAMES[placeholder.resource_path]) as SpriteFrames


static func texture_for(placeholder: Texture2D) -> Texture2D:
	if placeholder == null or not TEXTURES.has(placeholder.resource_path):
		return null
	return _load(TEXTURES[placeholder.resource_path]) as Texture2D


static func tileset_for(tile_set: TileSet) -> TileSet:
	if tile_set == null or not TILESETS.has(tile_set.resource_path):
		return null
	return _load(TILESETS[tile_set.resource_path]) as TileSet


static func _load(path: String) -> Resource:
	if _cache.has(path):
		return _cache[path]
	var res: Resource = load(path) if ResourceLoader.exists(path) else null
	_cache[path] = res
	return res
