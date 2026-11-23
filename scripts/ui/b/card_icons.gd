class_name CardIcons
extends RefCounted
## Draws a card's pictogram (CardIconLook): the 256 px white-on-transparent PNG named by the look's card -> icon map,
## with the plate's soft dark drop and, when asked, a dark keyline. Static and stateless (a texture cache only); callers
## draw inside their own `draw` callback and fall back to the kind silhouette when `draw` returns false. The drawn
## texture is a mipmapped copy made once per icon at load (like BHqLook.glyph_mipmapped: the .import files are not in
## git, so the import settings cannot carry mipmaps); a caller drawing it small sets its CanvasItem's texture_filter to
## TEXTURE_FILTER_LINEAR_WITH_MIPMAPS (`MIP_FILTER`).

const MIP_FILTER := CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

static var _cache: Dictionary = {}
## PERF4: the pictograms `prefetch` still has to make, and whether it ran this run; WARM_PER_FRAME made a frame.
static var _warm_paths: Array[String] = []
static var _warm_started: bool = false
const WARM_PER_FRAME := 4


## The pictogram texture of card `proto` with mipmaps (null when the look has no icon for it or the file is missing).
static func texture(look: CardIconLook, proto: String) -> Texture2D:
	if look == null:
		return null
	var id: String = look.icon_of(proto)
	if id == "":
		return null
	var p: String = look.icon_dir.path_join(id + ".png")
	if _cache.has(p):
		return _cache[p]
	var t := _make(p)
	_cache[p] = t
	return t


static func _make(p: String) -> Texture2D:
	return _mipmapped(load(p) as Texture2D) if ResourceLoader.exists(p) else null


## PERF4: every pictogram of `look` made ahead, WARM_PER_FRAME a frame on the main thread (the image read back and its
## mipmaps: ~1.5 ms an icon; a first crew pick or reward page stalled ~0.25 s drawing them). Not on a worker: reading a
## texture's image back waits on the main thread, so a worker joined from the main thread never finished. Once per run.
static func prefetch(look: CardIconLook) -> void:
	if look == null or _warm_started:
		return
	_warm_started = true
	for fn: String in ResourceLoader.list_directory(look.icon_dir):
		if fn.get_extension() == "png":
			_warm_paths.append(look.icon_dir.path_join(fn))
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and not _warm_paths.is_empty():
		tree.process_frame.connect(_warm_frame)


## Makes up to `n` waiting pictograms; true while more wait.
static func warm_step(n: int) -> bool:
	while n > 0 and not _warm_paths.is_empty():
		var p: String = _warm_paths.pop_back()
		if not _cache.has(p):
			_cache[p] = _make(p)
			n -= 1
	return not _warm_paths.is_empty()


static func _warm_frame() -> void:
	if not warm_step(WARM_PER_FRAME):
		finish_prefetch()


## Stops the warm-up (done, or the game's exit).
static func finish_prefetch() -> void:
	_warm_paths.clear()
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.process_frame.is_connected(_warm_frame):
		tree.process_frame.disconnect(_warm_frame)


## A copy of `src` with mipmaps (`src` itself when its image cannot be read).
static func _mipmapped(src: Texture2D) -> Texture2D:
	var img: Image = src.get_image() if src != null else null
	if img == null or img.is_empty():
		return src
	img.decompress()
	if not img.has_mipmaps():
		img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## True when card `proto` has a pictogram.
static func has(look: CardIconLook, proto: String) -> bool:
	return texture(look, proto) != null


## Draws card `proto`'s pictogram in a square box of `box` px centred on `at` (current transform): the drop, the keyline
## (`keyline_share` of the box; 0 = none), then the fill. `tint` multiplies the fill (a greyed card passes its grey).
## False when the card has no pictogram (nothing drawn).
static func draw(ci: CanvasItem, look: CardIconLook, proto: String, at: Vector2, box: float, keyline_share: float = 0.0,
		tint: Color = Palette.NO_TINT) -> bool:
	var tex: Texture2D = texture(look, proto)
	if tex == null:
		return false
	var r := Rect2(at - Vector2(box, box) * 0.5, Vector2(box, box))
	var ink := Color(look.drop_ink, look.drop_ink.a * look.drop_alpha * tint.a)
	ci.draw_texture_rect(tex, Rect2(r.position + look.drop_offset * box, r.size), false, ink)
	if keyline_share > 0.0:
		var o: float = maxf(1.0, box * keyline_share)
		var key := Color(look.drop_ink, look.drop_ink.a * tint.a)
		for k in look.keyline_steps:
			ci.draw_texture_rect(tex, Rect2(r.position + Vector2.from_angle(TAU * k / look.keyline_steps) * o, r.size), false, key)
	ci.draw_texture_rect(tex, r, false, look.fill * tint)
	return true
