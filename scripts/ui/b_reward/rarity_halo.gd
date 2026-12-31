class_name RarityHalo
extends RefCounted
## RAR4 (art NF52, designer 2026-12-12: C3 spray halo, one size, the tier is the color only): a spray halo painted on the page behind a
## sticker. One shape for every tier: the kit's tier textures share an alpha; the variant (3, with an optional mirror) comes from the card
## id's crc32, never from the tier. Numbers come from the kit recipe (assets/ui/rarity_halo/nf52/nf52.json) and the motion numbers from
## content/config/rarity_halo.json. Starter and junk have no halo; common has the kit's shape in grey, shown only where every
## sticker gets its spray (the reward page).

const RECIPE_PATH := "res://assets/ui/rarity_halo/nf52/nf52.json"
const TEX_PATH := "res://assets/ui/rarity_halo/nf52/halo_%s_v%d_%dx.png"
const MOTION_PATH := "res://content/config/rarity_halo.json"
## The kit texture is the 2x file when the target is larger than this many times the reference box (export_nf52.place).
const TEX_2X_ABOVE := 1.5

static var _recipe: Dictionary = {}
static var _motion: Dictionary = {}
static var _images: Dictionary = {}
static var _textures: Dictionary = {}


static func _read(path: String) -> Dictionary:
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	return parsed as Dictionary if parsed is Dictionary else {}


## The kit recipe (nf52.json), read once.
static func recipe() -> Dictionary:
	if _recipe.is_empty():
		_recipe = _read(RECIPE_PATH)
	return _recipe


## The motion numbers (rarity_halo.json), read once.
static func motion() -> Dictionary:
	if _motion.is_empty():
		_motion = _read(MOTION_PATH)
	return _motion


## True for the tiers that carry a halo (starter and junk have none).
static func has_halo(tier: String) -> bool:
	return (recipe().get("tier_rgb", {}) as Dictionary).has(tier)


## The tier's color (P2).
static func tier_color(tier: String) -> Color:
	var rgb: Array = (recipe().get("tier_rgb", {}) as Dictionary).get(tier, [255, 255, 255])
	return Color(float(rgb[0]) / 255.0, float(rgb[1]) / 255.0, float(rgb[2]) / 255.0)


## The reference sticker box (148 x 108 base px) the textures are made for.
static func ref_box() -> Vector2:
	var b: Array = recipe().get("box", [148.0, 108.0])
	return Vector2(float(b[0]), float(b[1]))


## The texture canvas in base px (276 x 236): the halo plus its margin.
static func canvas_base() -> Vector2:
	var b: Array = recipe().get("canvas_base", [276, 236])
	return Vector2(float(b[0]), float(b[1]))


## The canvas size in page px for a sticker box (the halo's ellipse is size_k x half the box, the same for every tier).
static func canvas_px(box: Vector2) -> Vector2:
	var r: Vector2 = ref_box()
	return (canvas_base() * Vector2(box.x / r.x, box.y / r.y)).round()


## The variant of a card id: {"v": 0..2, "mirror": bool}, from crc32(id) alone (the recipe's variant_rule), never from the tier.
static func variant_of(card_id: String) -> Dictionary:
	var h: int = TalentWheelHighlight.crc32(card_id)
	return {"v": h % int(recipe().get("variants", 3)), "mirror": ((h >> 8) & 1) == 1}


## The alpha multiplier of a capped halo at `x` px from the sticker's centre (negative = left): 1 well inside the slot, 0 at the midline,
## over `ramp` px, on a side that has a neighbour (`left_edge` / `right_edge` = distance to that midline, or < 0 for a free side).
static func cap_factor(x: float, left_edge: float, right_edge: float, ramp: float) -> float:
	var f: float = 1.0
	if right_edge >= 0.0:
		f = minf(f, clampf((right_edge - x) / ramp, 0.0, 1.0))
	if left_edge >= 0.0:
		f = minf(f, clampf((x + left_edge) / ramp, 0.0, 1.0))
	return f


## The ramp of the slot cap in page px for a box (the recipe's ramp_base scales with the box).
static func ramp_px(box: Vector2) -> float:
	return float((recipe().get("overlap", {}) as Dictionary).get("ramp_base", 16.0)) * box.x / ref_box().x


## The tier texture of `card_id` for a sticker `box`: the kit file (1x, or 2x above TEX_2X_ABOVE), mirrored by the id, with the slot cap
## multiplied into its alpha (`left_edge` / `right_edge` as in cap_factor, page px). Cached.
static func image(tier: String, card_id: String, box: Vector2, left_edge: float = -1.0, right_edge: float = -1.0) -> Image:
	if not has_halo(tier):
		return null
	var vm: Dictionary = variant_of(card_id)
	var r: Vector2 = ref_box()
	var scale_k: int = 2 if maxf(box.x / r.x, box.y / r.y) > TEX_2X_ABOVE else 1
	var key: String = "%s|%d|%s|%d|%d|%d|%d" % [tier, int(vm["v"]), str(vm["mirror"]), scale_k, int(round(box.x * 10.0)), int(round(left_edge * 10.0)), int(round(right_edge * 10.0))]
	if _images.has(key):
		return _images[key] as Image
	var tex: Texture2D = load(TEX_PATH % [tier, int(vm["v"]), scale_k]) as Texture2D
	if tex == null:
		return null
	var img: Image = tex.get_image()
	img.convert(Image.FORMAT_RGBA8)
	if bool(vm["mirror"]):
		img.flip_x()
	if left_edge >= 0.0 or right_edge >= 0.0:
		var w: int = img.get_width()
		var page_w: float = canvas_px(box).x
		var ramp: float = ramp_px(box)
		for x in w:
			var f: float = cap_factor((float(x) + 0.5) / float(w) * page_w - page_w * 0.5, left_edge, right_edge, ramp)
			if f >= 1.0:
				continue
			for y in img.get_height():
				var c: Color = img.get_pixel(x, y)
				c.a *= f
				img.set_pixel(x, y, c)
	_images[key] = img
	return img


## The halo's texture (see image), or null for a tier without one.
static func texture(tier: String, card_id: String, box: Vector2, left_edge: float = -1.0, right_edge: float = -1.0) -> Texture2D:
	var img: Image = image(tier, card_id, box, left_edge, right_edge)
	if img == null:
		return null
	if not _textures.has(img):
		_textures[img] = ImageTexture.create_from_image(img)
	return _textures[img] as Texture2D


## The halo's motion pose from the sticker's StickerFxState: {"scale": float, "alpha": float}. The halo is page paint: a lift changes
## nothing; the slam puffs it (scale and alpha over `ramp_frames`, held until the sticker lands, then back to 1); the dissolve fades it with
## the sticker (mid_alpha at mid_q, 0 at the end); a dissolved sticker leaves none. reduce motion: no puff, the fade only.
static func pose(st: StickerFxState) -> Dictionary:
	var out: Dictionary = {"scale": 1.0, "alpha": 1.0}
	if st.phase != StickerFxState.Phase.SLAM and st.phase != StickerFxState.Phase.DONE:
		return out
	if st.phase == StickerFxState.Phase.DONE and not st.persistent:
		out["alpha"] = 0.0
		return out
	var m: Dictionary = motion()
	var q: float = st.q()
	if q > 0.0:
		var d: Dictionary = m.get("dissolve", {}) as Dictionary
		var mid_q: float = float(d.get("mid_q", 0.5))
		var mid_a: float = float(d.get("mid_alpha", 0.4))
		out["alpha"] = lerpf(1.0, mid_a, q / mid_q) if q <= mid_q else lerpf(mid_a, 0.0, (q - mid_q) / (1.0 - mid_q))
		return out
	if st.phase == StickerFxState.Phase.SLAM and not st.reduce_motion and st.slam_ms >= 0.0:
		var p: Dictionary = m.get("puff", {}) as Dictionary
		var ramp_ms: float = float(p.get("ramp_frames", 3)) * 1000.0 / float(p.get("fps", 60))
		var lands_ms: float = float(StickerFxCfg.section("slam").get("fall_ms", 90.0))
		if st.slam_ms < lands_ms:
			var k: float = clampf(st.slam_ms / ramp_ms, 0.0, 1.0)
			out["scale"] = lerpf(1.0, float(p.get("scale", 1.08)), k)
			out["alpha"] = lerpf(1.0, float(p.get("alpha", 0.7)), k)
	return out
