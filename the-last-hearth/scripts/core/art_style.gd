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
	# Phong cách v2 S2 (A8): the Hearth Flame burns (6 frames); its level scale and flicker stay.
	"res://assets/effects/vfx_hearth_flame_placeholder.png": "res://assets/effects/vfx_hearth_flame_frames.tres",
}
## Phong cách v2 (2026-12-24): placeholder texture -> SpriteFrames of the v2 art (48x48 frames for
## people and common enemies). Used instead of SPRITE_FRAMES while `version` is 2; anything not
## redrawn yet keeps its v1 art.
const SPRITE_FRAMES_V2: Dictionary[String, String] = {
	"res://assets/characters/innkeeper/chr_innkeeper_placeholder.png": "res://assets/characters/innkeeper/chr_innkeeper_v2_frames.tres",
	"res://assets/enemies/hollow_miner/enm_hollow_miner_placeholder.png": "res://assets/enemies/hollow_miner/enm_hollow_miner_v2_frames.tres",
	"res://assets/enemies/ash_bat/enm_ash_bat_placeholder.png": "res://assets/enemies/ash_bat/enm_ash_bat_v2_frames.tres",
	"res://assets/enemies/coal_beetle/enm_coal_beetle_placeholder.png": "res://assets/enemies/coal_beetle/enm_coal_beetle_v2_frames.tres",
	"res://assets/enemies/hollow_thrower/enm_hollow_thrower_placeholder.png": "res://assets/enemies/hollow_thrower/enm_hollow_thrower_v2_frames.tres",
	"res://assets/enemies/ash_wisp/enm_ash_wisp_placeholder.png": "res://assets/enemies/ash_wisp/enm_ash_wisp_v2_frames.tres",
	"res://assets/characters/customers/chr_weary_traveler_placeholder.png": "res://assets/characters/customers/chr_weary_traveler_v2_frames.tres",
	"res://assets/characters/customers/chr_old_miner_placeholder.png": "res://assets/characters/customers/chr_old_miner_v2_frames.tres",
	"res://assets/characters/customers/chr_ash_courier_placeholder.png": "res://assets/characters/customers/chr_ash_courier_v2_frames.tres",
	"res://assets/characters/customers/chr_hunter_placeholder.png": "res://assets/characters/customers/chr_ash_hunter_v2_frames.tres",
	# A9: Mine floor 3 and the Ash Forest (drawn in v2 only).
	"res://assets/enemies/hollow_foreman/enm_hollow_foreman_placeholder.png": "res://assets/enemies/hollow_foreman/enm_hollow_foreman_v2_frames.tres",
	"res://assets/enemies/ash_wolf/enm_ash_wolf_placeholder.png": "res://assets/enemies/ash_wolf/enm_ash_wolf_v2_frames.tres",
	"res://assets/enemies/hollow_root/enm_hollow_root_placeholder.png": "res://assets/enemies/hollow_root/enm_hollow_root_v2_frames.tres",
	"res://assets/enemies/ash_antler/enm_ash_antler_placeholder.png": "res://assets/enemies/ash_antler/enm_ash_antler_v2_frames.tres",
	# C6: the Vael Ruins (drawn in v2 only).
	"res://assets/enemies/hollow_townsfolk/enm_hollow_townsfolk_placeholder.png": "res://assets/enemies/hollow_townsfolk/enm_hollow_townsfolk_v2_frames.tres",
	"res://assets/enemies/shield_guard/enm_shield_guard_placeholder.png": "res://assets/enemies/shield_guard/enm_shield_guard_v2_frames.tres",
	"res://assets/enemies/drift_lantern/enm_drift_lantern_placeholder.png": "res://assets/enemies/drift_lantern/enm_drift_lantern_v2_frames.tres",
	"res://assets/enemies/lesser_scribe/enm_lesser_scribe_placeholder.png": "res://assets/enemies/lesser_scribe/enm_lesser_scribe_v2_frames.tres",
	"res://assets/enemies/watching_statue/enm_watching_statue_placeholder.png": "res://assets/enemies/watching_statue/enm_watching_statue_v2_frames.tres",
	"res://assets/enemies/guard_captain/enm_guard_captain_placeholder.png": "res://assets/enemies/guard_captain/enm_guard_captain_v2_frames.tres",
	"res://assets/enemies/name_scribe/enm_name_scribe_placeholder.png": "res://assets/enemies/name_scribe/enm_name_scribe_v2_frames.tres",
	"res://assets/enemies/hollow_burner/enm_hollow_burner_placeholder.png": "res://assets/enemies/hollow_burner/enm_hollow_burner_v2_frames.tres",
	"res://assets/enemies/lamp_snuffer/enm_lamp_snuffer_placeholder.png": "res://assets/enemies/lamp_snuffer/enm_lamp_snuffer_v2_frames.tres",
	"res://assets/enemies/torchbearer/enm_torchbearer_placeholder.png": "res://assets/enemies/torchbearer/enm_torchbearer_v2_frames.tres",
	"res://assets/enemies/hollow_keeper/enm_hollow_keeper_placeholder.png": "res://assets/enemies/hollow_keeper/enm_hollow_keeper_v2_frames.tres",
	"res://assets/enemies/hollow_watchman/enm_hollow_watchman_placeholder.png": "res://assets/enemies/hollow_watchman/enm_hollow_watchman_v2_frames.tres",
	"res://assets/enemies/living_pages/enm_living_pages_placeholder.png": "res://assets/enemies/living_pages/enm_living_pages_v2_frames.tres",
	"res://assets/enemies/baker_dorrin/enm_baker_dorrin_placeholder.png": "res://assets/enemies/baker_dorrin/enm_baker_dorrin_v2_frames.tres",
	"res://assets/enemies/baker_maeve/enm_baker_maeve_placeholder.png": "res://assets/enemies/baker_maeve/enm_baker_maeve_v2_frames.tres",
	"res://assets/enemies/blind_librarian/enm_blind_librarian_placeholder.png": "res://assets/enemies/blind_librarian/enm_blind_librarian_v2_frames.tres",
	# D4: the Cellar.
	"res://assets/enemies/grey_ember/enm_grey_ember_placeholder.png": "res://assets/enemies/grey_ember/enm_grey_ember_v2_frames.tres",
	"res://assets/enemies/the_breath/enm_the_breath_placeholder.png": "res://assets/enemies/the_breath/enm_the_breath_v2_frames.tres",
	"res://assets/enemies/hollow_celebrant/enm_hollow_celebrant_placeholder.png": "res://assets/enemies/hollow_celebrant/enm_hollow_celebrant_v2_frames.tres",
}
## Phong cách v2 S2: scenes that borrow a common enemy's placeholder but have their own, bigger art
## (mini-bosses 64-80 px). Scene path -> SpriteFrames; wins over SPRITE_FRAMES_V2 in v2.
const SCENE_FRAMES_V2: Dictionary[String, String] = {
	"res://scenes/enemies/minibosses/chain_overseer.tscn": "res://assets/enemies/chain_overseer/enm_chain_overseer_v2_frames.tres",
	"res://scenes/enemies/minibosses/hollow_demolisher.tscn": "res://assets/enemies/hollow_demolisher/enm_hollow_demolisher_v2_frames.tres",
	"res://scenes/enemies/minibosses/brood_mother.tscn": "res://assets/enemies/brood_mother/enm_brood_mother_v2_frames.tres",
	"res://scenes/enemies/minibosses/ash_alpha.tscn": "res://assets/enemies/ash_alpha/enm_ash_alpha_v2_frames.tres",
	"res://scenes/enemies/minibosses/elder_root.tscn": "res://assets/enemies/elder_root/enm_elder_root_v2_frames.tres",
	"res://scenes/enemies/minibosses/mother_wisp.tscn": "res://assets/enemies/mother_wisp/enm_mother_wisp_v2_frames.tres",
}
## Phong cách v2: what each redrawn creature sheds while its v2 art shows (BodyFlakes.Kind).
const BODY_FLAKES: Dictionary[String, int] = {
	"res://assets/enemies/hollow_miner/enm_hollow_miner_placeholder.png": 0,
	"res://assets/enemies/ash_bat/enm_ash_bat_placeholder.png": 0,
	"res://assets/enemies/coal_beetle/enm_coal_beetle_placeholder.png": 1,
	"res://assets/enemies/hollow_thrower/enm_hollow_thrower_placeholder.png": 0,
	"res://assets/enemies/hollow_townsfolk/enm_hollow_townsfolk_placeholder.png": 0,
	"res://assets/enemies/shield_guard/enm_shield_guard_placeholder.png": 0,
	"res://assets/enemies/drift_lantern/enm_drift_lantern_placeholder.png": 1,
	"res://assets/enemies/lesser_scribe/enm_lesser_scribe_placeholder.png": 0,
	"res://assets/enemies/guard_captain/enm_guard_captain_placeholder.png": 0,
	"res://assets/enemies/name_scribe/enm_name_scribe_placeholder.png": 0,
	"res://assets/enemies/torchbearer/enm_torchbearer_placeholder.png": 1,
	"res://assets/enemies/hollow_burner/enm_hollow_burner_placeholder.png": 1,
	"res://assets/enemies/lamp_snuffer/enm_lamp_snuffer_placeholder.png": 0,
	"res://assets/enemies/hollow_keeper/enm_hollow_keeper_placeholder.png": 0,
	"res://assets/enemies/hollow_watchman/enm_hollow_watchman_placeholder.png": 0,
	"res://assets/enemies/baker_dorrin/enm_baker_dorrin_placeholder.png": 0,
	"res://assets/enemies/baker_maeve/enm_baker_maeve_placeholder.png": 0,
	"res://assets/enemies/blind_librarian/enm_blind_librarian_placeholder.png": 0,
	"res://assets/enemies/hollow_celebrant/enm_hollow_celebrant_placeholder.png": 1,
	"res://assets/enemies/hollow_foreman/enm_hollow_foreman_placeholder.png": 0,
}
## Latest art style. "Mới" in Settings always means this one; v1 stays reachable from the debug
## key (Ctrl+F11 cycles Tạm → v1 → v2) and the capture tools, for side-by-side comparisons.
const LATEST_VERSION: int = 2
## Placeholder texture -> new texture of the same canvas (static sprites).
## Scenes whose sprites share a placeholder with drawn art but have no art of their own yet.
const KEEP_PLACEHOLDER_SCENES: PackedStringArray = ["res://scenes/enemies/training_dummy.tscn"]
const TEXTURES: Dictionary[String, String] = {
	# A9: boss door braziers and the Ash Forest props with one look.
	"res://assets/environments/mine/env_boss_brazier_placeholder.png": "res://assets/environments/mine/env_boss_brazier.png",
	"res://assets/environments/forest/env_ash_trunk_placeholder.png": "res://assets/environments/forest/env_ash_trunk.png",
	"res://assets/environments/forest/env_forest_exit_placeholder.png": "res://assets/environments/forest/env_forest_exit.png",
	"res://assets/environments/ruins/env_ruins_exit_placeholder.png": "res://assets/environments/ruins/env_ruins_exit.png",
	"res://assets/environments/mine/env_coal_vein_placeholder.png": "res://assets/environments/mine/env_coal_vein.png",
	# Phong cách v2 S2 (A8): the Hollow Thrower's rock and the ladder between Mine floors.
	"res://assets/effects/vfx_thrown_rock_placeholder.png": "res://assets/effects/vfx_thrown_rock.png",
	"res://assets/environments/mine/env_mine_ladder_placeholder.png": "res://assets/environments/mine/env_mine_ladder.png",
	# Phong cách v2 S2 (A3): the tavern props, same size as their placeholders.
	"res://assets/environments/tavern/env_fireplace_placeholder.png": "res://assets/environments/tavern/env_fireplace.png",
	"res://assets/environments/tavern/env_stove_placeholder.png": "res://assets/environments/tavern/env_stove.png",
	"res://assets/environments/tavern/env_forge_placeholder.png": "res://assets/environments/tavern/env_forge.png",
	"res://assets/environments/tavern/env_inn_ledger_placeholder.png": "res://assets/environments/tavern/env_inn_ledger.png",
	"res://assets/environments/tavern/env_map_board_placeholder.png": "res://assets/environments/tavern/env_map_board.png",
	"res://assets/environments/tavern/env_obstacle_placeholder.png": "res://assets/environments/tavern/env_obstacle.png",
	"res://assets/environments/tavern/env_weapon_rack_wide_placeholder.png": "res://assets/environments/tavern/env_weapon_rack_wide.png",
	"res://assets/environments/tavern/env_weapon_rack_placeholder.png": "res://assets/environments/tavern/env_weapon_rack.png",
	"res://assets/environments/tavern/env_cellar_hatch_placeholder.png": "res://assets/environments/tavern/env_cellar_hatch.png",
}
## Placeholder tileset -> new tileset painted over it by ArtTiles (no collision of its own).
const TILESETS: Dictionary[String, String] = {
	"res://resources/tilesets/mine_placeholder_tileset.tres": "res://resources/tilesets/tls_mine.tres",
	"res://resources/tilesets/tavern_placeholder_tileset.tres": "res://resources/tilesets/tls_tavern.tres",
	"res://resources/tilesets/forest_placeholder_tileset.tres": "res://resources/tilesets/tls_forest_f1.tres",
	"res://resources/tilesets/ruins_placeholder_tileset.tres": "res://resources/tilesets/tls_ruins.tres",
}
## Phong cách v2 S2 (A4): rooms whose scene path starts with a key paint a deeper tileset in v2
## (Mine floor 2: darker floor, coal seams in the walls). Same atlas layout as tls_mine.
const TILESETS_BY_SCENE_V2: Dictionary[String, String] = {
	"res://scenes/dungeon/mine/floor_2/": "res://resources/tilesets/tls_mine_f2.tres",
	"res://scenes/dungeon/mine/floor_3/": "res://resources/tilesets/tls_mine_f3.tres",
	"res://scenes/dungeon/forest/floor_2/": "res://resources/tilesets/tls_forest_f2.tres",
	"res://scenes/dungeon/forest/floor_3/": "res://resources/tilesets/tls_forest_f3.tres",
	"res://scenes/dungeon/ruins/floor_2/": "res://resources/tilesets/tls_ruins_f2.tres",
	"res://scenes/dungeon/ruins/floor_3/": "res://resources/tilesets/tls_ruins_f3.tres",
}

## Small fire (coal furnace, Fire Altar): 4 frames played at FIRE_FPS by the code-drawn props.
const FIRE_ART: String = "res://assets/effects/vfx_fire_small_%d.png"
const FIRE_FPS: float = 8.0
const ITEM_DIR: String = "res://data/items"
const META_PLACEHOLDER_ICON: StringName = &"art_placeholder_icon"

## Live value of the "Đồ họa: Mới / Tạm" setting.
## What a code-drawn figure last drew: {"frame": int, "pieces": [[Texture2D, Rect2], ...]}.
const META_DRAWN: StringName = &"art_drawn"

static var use_new: bool = true
## Which "Mới" style is shown (1 = Lô Art Thử Nghiệm, 2 = Phong cách v2). Not saved: Settings only
## knows Mới / Tạm, and Mới is LATEST_VERSION.
static var version: int = LATEST_VERSION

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


## Switches between v1 and v2 of the new art (debug key, capture tools) and re-applies it.
static func set_version(value: int) -> void:
	value = clampi(value, 1, LATEST_VERSION)
	if version == value:
		return
	version = value
	EventBus.art_style_changed.emit(use_new)


## True while the v2 style is on screen.
static func is_v2() -> bool:
	return use_new and version >= 2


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
	record(item, tex, Rect2(at, tex.get_size()))
	return true


## Notes what `item` drew in this frame, so FigurePixels can tell what a code-drawn figure hides
## (PlayerGlow). `tex` null = the whole rect.
static func record(item: CanvasItem, tex: Texture2D, rect: Rect2) -> void:
	var now: int = Engine.get_process_frames()
	var drawn: Dictionary = item.get_meta(META_DRAWN, {})
	if drawn.get("frame", -1) != now:
		drawn = {"frame": now, "pieces": []}
		item.set_meta(META_DRAWN, drawn)
	(drawn["pieces"] as Array).append([tex, rect])


## Nine-slice: fills `rect` with the 48x48 art at `path` (16 px corners and edges, the middle
## repeats), for props of any size (pits, breakable walls). Returns false when there is none.
static func draw_patch(item: CanvasItem, path: String, rect: Rect2, tint: Color = Color.WHITE) -> bool:
	var tex: Texture2D = texture(path)
	if tex == null:
		return false
	var y: float = 0.0
	while y < rect.size.y:
		var row: float = _patch_step(y, rect.size.y)
		var from_y: float = _patch_from(y, row, rect.size.y)
		var x: float = 0.0
		while x < rect.size.x:
			var column: float = _patch_step(x, rect.size.x)
			var piece: Vector2 = Vector2(column, row)
			item.draw_texture_rect_region(tex, Rect2(rect.position + Vector2(x, y), piece),
					Rect2(Vector2(_patch_from(x, column, rect.size.x), from_y), piece), tint)
			x += column
		y += row
	record(item, null, rect)
	return true


## Length of the next piece at `at` along a side `length` px long: 16 px pieces, the last one shorter.
static func _patch_step(at: float, length: float) -> float:
	return minf(16.0, length - at)


## Where that piece starts in the 48 px art: first, middle or last third (the last ends at the edge).
static func _patch_from(at: float, step: float, length: float) -> float:
	if at + step >= length - 0.01:
		return 48.0 - step
	return 0.0 if at < 0.01 else 16.0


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


static func frames_for(placeholder: Texture2D, scene_path: String = "") -> SpriteFrames:
	if placeholder == null:
		return null
	if version >= 2 and SCENE_FRAMES_V2.has(scene_path):
		var own: SpriteFrames = _load(SCENE_FRAMES_V2[scene_path]) as SpriteFrames
		if own != null:
			return own
	var path: String = placeholder.resource_path
	if version >= 2 and SPRITE_FRAMES_V2.has(path):
		var v2: SpriteFrames = _load(SPRITE_FRAMES_V2[path]) as SpriteFrames
		if v2 != null:
			return v2
	if not SPRITE_FRAMES.has(path):
		return null
	return _load(SPRITE_FRAMES[path]) as SpriteFrames


## True when `placeholder` has art of any version (ArtSwapper registers such sprites).
static func is_swappable(placeholder_path: String) -> bool:
	return SPRITE_FRAMES.has(placeholder_path) or SPRITE_FRAMES_V2.has(placeholder_path) or TEXTURES.has(placeholder_path)


static func texture_for(placeholder: Texture2D) -> Texture2D:
	if placeholder == null or not TEXTURES.has(placeholder.resource_path):
		return null
	return _load(TEXTURES[placeholder.resource_path]) as Texture2D


static func tileset_for(tile_set: TileSet, scene_path: String = "") -> TileSet:
	if tile_set == null or not TILESETS.has(tile_set.resource_path):
		return null
	if version >= 2:
		for prefix: String in TILESETS_BY_SCENE_V2:
			if scene_path.begins_with(prefix):
				return _load(TILESETS_BY_SCENE_V2[prefix]) as TileSet
	return _load(TILESETS[tile_set.resource_path]) as TileSet


## Frames for figures that draw themselves. Kept loaded: a texture dropped right after a draw call
## shows as a white square.
static func sprite_frames(path: String) -> SpriteFrames:
	return _load(path) as SpriteFrames


static func _load(path: String) -> Resource:
	if _cache.has(path):
		return _cache[path]
	var res: Resource = load(path) if ResourceLoader.exists(path) else null
	_cache[path] = res
	return res
