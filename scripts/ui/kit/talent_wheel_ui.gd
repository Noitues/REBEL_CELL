class_name TalentWheelUi
extends RefCounted
## FWB44 (art NF32, designer "1 default": tray 4A, drag 5, highlight 6B): the talent wheel's tray, drag and highlight kit
## (`assets/fw/kit/talent_wheel/ui/`, read through FwKit.load_png). Every number comes from `ui.json`. This file holds the data, the
## name rule, the drag kind of a talent and the tile images (rim / tinted fill / name / ink composed once per talent); the items
## are placed by TalentWheelUiItem, the highlight strokes by TalentWheelHighlight. View side only: no state, no rules.

const DIR := "res://assets/fw/kit/talent_wheel/ui/"
const JSON_PATH := DIR + "ui.json"
## The two drag looks (README "Drag"): a MAJOR drags the cut stencil card, a MINOR its tray sticker.
const DRAG_STENCIL := "stencil"
const DRAG_STICKER := "sticker"
## The preview fill under the stencil's holes (ui.json drag.major.hole_shader: "the target slot's family fill at 0.80").
const PREVIEW_ALPHA := 0.8

static var _ui: Dictionary = {}
static var _imgs: Dictionary = {}
static var _tiles: Dictionary = {}
static var _tints: Dictionary = {}


## The parsed ui.json ({} when the kit is missing).
static func data() -> Dictionary:
	if _ui.is_empty():
		var f: FileAccess = FileAccess.open(JSON_PATH, FileAccess.READ)
		if f != null:
			var j: Variant = JSON.parse_string(f.get_as_text())
			if j is Dictionary:
				_ui = j
	return _ui


static func on() -> bool:
	return not data().is_empty()


## The kit key of a talent id (`b_talent_refit` -> `REFIT`).
static func key_of(id: String) -> String:
	return TalentWheelLook.key_of(id)


## The tray row of talent `id` (png, anchor, lines, cap_px, major_sticker, minor_sticker, family), {} when the kit has none.
static func name_row(id: String) -> Dictionary:
	return (data().get("tray", {}) as Dictionary).get("names", {}).get(key_of(id), {})


## Does the kit draw `id` in the tray and drag (a row and its picto)?
static func has(id: String) -> bool:
	return on() and not name_row(id).is_empty() and TalentWheelLook.has(id)


## Is the talent a MAJOR (its tray item carries the taped picto sticker, its drag is the stencil card)?
static func is_major(id: String) -> bool:
	return TalentWheel2.kind_of(id) == TalentWheel2.KIND_MAJOR


## The drag look of a talent: the stencil card (MAJOR) or the tray sticker (MINOR, and anything else).
static func drag_kind(id: String) -> String:
	return DRAG_STENCIL if is_major(id) else DRAG_STICKER


## The name's text as the row spells it (its lines joined by a space).
static func name_text(id: String) -> String:
	return " ".join(PackedStringArray(name_row(id).get("lines", [])))


## The name rule (ui.json `tray.name_rule`) against talent `id`'s row: "" when it holds, else what breaks. Cap height is never below the
## minimum; one line when the text fits the one-line width (cap at the target), a name with a space goes on two lines (cap at most the
## two-line cap), a one-word name stays one line and may be wider but never past the one-word width; stickers never narrower than the minimum.
static func rule_error(id: String) -> String:
	var r: Dictionary = (data().get("tray", {}) as Dictionary).get("name_rule", {})
	var row: Dictionary = name_row(id)
	if row.is_empty():
		return "no row"
	var lines: Array = row["lines"]
	var cap: int = int(row["cap_px"])
	var tw: float = float((row["text_wh"] as Array)[0])
	var spaced: bool = name_text(id).contains(" ")
	if cap < int(r["cap_min"]):
		return "cap %d under the minimum" % cap
	if lines.size() < 1 or lines.size() > 2:
		return "%d lines" % lines.size()
	if lines.size() == 2:
		if not spaced and lines[0] == lines[1]:
			return "two lines without a space"
		if cap > int(r["cap_two_lines"]):
			return "two lines above cap %d" % int(r["cap_two_lines"])
	else:
		if tw > float(r["one_word_max_text_w"]):
			return "one line wider than %d" % int(r["one_word_max_text_w"])
		if tw > float(r["one_line_max_text_w"]) and spaced:
			return "a spaced name over %d on one line" % int(r["one_line_max_text_w"])
		if cap > int(r["cap_t"]):
			return "cap above the target"
	var mj: Array = row["major_sticker"]
	var mn: Array = row["minor_sticker"]
	var mjm: Array = r["major_min"]
	var mnm: Array = r["minor_min"]
	if int(mj[0]) < int(mjm[0]) or int(mj[1]) < int(mjm[1]):
		return "MAJOR sticker under its minimum"
	if int(mn[0]) < int(mnm[0]) or int(mn[1]) < int(mnm[1]):
		return "MINOR sticker under its minimum"
	return ""


# ------------------------------------------------------------------ images

## A kit png as an RGBA8 image (`rel` under the ui folder, or a res:// path), cached; null when missing.
static func img(rel: String) -> Image:
	var path: String = rel if rel.begins_with("res://") else DIR + rel
	if not _imgs.has(path):
		var im: Image = FwKit.load_png(path)
		if im != null and im.get_format() != Image.FORMAT_RGBA8:
			im.convert(Image.FORMAT_RGBA8)
		_imgs[path] = im
	return _imgs[path]


## The texture of a kit png (linear, no mipmaps), cached with the image; null when missing.
static func texture(rel: String) -> Texture2D:
	var key: String = "tex:" + rel
	if not _tiles.has(key):
		var im: Image = img(rel)
		_tiles[key] = ImageTexture.create_from_image(im) if im != null else null
	return _tiles[key]


## The family fill source (R = t on the family's three stops, G = mottle) as colour: lerp3(palette, t) * (0.86 + 0.28 * mottle), alpha kept.
static func tinted(rel: String, family: String) -> Image:
	var key: String = "%s|%s" % [rel, family]
	if _tints.has(key):
		return _tints[key]
	var src: Image = img(rel)
	var pal: Array = (((data().get("recipes", {}) as Dictionary).get("tint", {}) as Dictionary).get("palette", {}) as Dictionary).get(family, [])
	if src == null or pal.size() < 2:
		return null
	var d: PackedByteArray = src.get_data()
	var out: PackedByteArray = PackedByteArray()
	out.resize(d.size())
	var n: int = pal.size()
	for i in range(0, d.size(), 4):
		var t: float = float(d[i]) / 255.0
		var m: float = float(d[i + 1]) / 255.0
		var f: float = t * float(n - 1)
		var k: int = clampi(int(floorf(f)), 0, n - 2)
		var fr: float = f - float(k)
		var mot: float = 0.86 + 0.28 * m
		for ch in 3:
			var c: float = (float((pal[k] as Array)[ch]) * (1.0 - fr) + float((pal[k + 1] as Array)[ch]) * fr) * mot
			out[i + ch] = clampi(int(c + 0.5), 0, 255)
		out[i + 3] = d[i + 3]
	var res: Image = Image.create_from_data(src.get_width(), src.get_height(), false, Image.FORMAT_RGBA8, out)
	_tints[key] = res
	return res


## A 9-patch: `src` cut by margins [l, t, r, b] and stretched to `dw` x `dh`.
static func nine_patch(src: Image, m: Array, dw: int, dh: int) -> Image:
	var l: int = int(m[0])
	var t: int = int(m[1])
	var r: int = int(m[2])
	var b: int = int(m[3])
	var sw: int = src.get_width()
	var sh: int = src.get_height()
	var xs: Array[int] = [0, l, sw - r, sw]
	var xd: Array[int] = [0, l, dw - r, dw]
	var ys: Array[int] = [0, t, sh - b, sh]
	var yd: Array[int] = [0, t, dh - b, dh]
	var out: Image = Image.create(dw, dh, false, Image.FORMAT_RGBA8)
	for j in 3:
		for i in 3:
			var pw: int = xd[i + 1] - xd[i]
			var ph: int = yd[j + 1] - yd[j]
			if pw <= 0 or ph <= 0:
				continue
			var p: Image = src.get_region(Rect2i(xs[i], ys[j], xs[i + 1] - xs[i], ys[j + 1] - ys[j]))
			if p.get_size() != Vector2i(pw, ph):
				p.resize(pw, ph, Image.INTERPOLATE_CUBIC)
			out.blend_rect(p, Rect2i(Vector2i.ZERO, p.get_size()), Vector2i(xd[i], yd[j]))
	return out


## A die-cut sticker tile of body `w` x `h`: rim, tinted fill, what `middle` adds (called with the tile image and the body's top-left),
## ink. `spec` is a ui.json sticker entry (a nine-patch when it has margins). The body sits at the tile's centre.
static func sticker_tile(spec: Dictionary, w: int, h: int, family: String, middle: Callable) -> Image:
	var ext: Array = spec["ext"]
	var dw: int = w + int(ext[0]) + int(ext[2])
	var dh: int = h + int(ext[1]) + int(ext[3])
	var mx: int = maxi(int(ext[0]), int(ext[2]))
	var my: int = maxi(int(ext[1]), int(ext[3]))
	var out: Image = Image.create(w + 2 * mx, h + 2 * my, false, Image.FORMAT_RGBA8)
	var ox: int = mx - int(ext[0])
	var oy: int = my - int(ext[1])
	var layers: Dictionary = {}
	for nm in ["rim", "fill", "ink"]:
		var im: Image = tinted(String(spec[nm]), family) if nm == "fill" else img(String(spec[nm]))
		if im == null:
			return out
		if spec.has("margins"):
			im = nine_patch(im, spec["margins"], dw, dh)
		layers[nm] = im
	for nm in ["rim", "fill"]:
		var im: Image = layers[nm]
		out.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(ox, oy))
	if middle.is_valid():
		middle.call(out, Vector2i(mx, my))
	var ink: Image = layers["ink"]
	out.blend_rect(ink, Rect2i(Vector2i.ZERO, ink.get_size()), Vector2i(ox, oy))
	return out


## The stencil picto of `id` (its kit png) at `rel` of the lobe cap, centred at (cx, cy) of `canvas`: top-left = centre + 2 * rel * (x, y).
static func place_picto(canvas: Image, id: String, cx: float, cy: float, rel: float) -> void:
	var e: Dictionary = (TalentWheelLook.data().get("pictos", {}) as Dictionary).get(key_of(id), {})
	var im: Image = img(TalentWheelLook.DIR + String(e.get("png", "")))
	if e.is_empty() or im == null:
		return
	var p: Image = im.duplicate()
	p.resize(maxi(2, roundi(rel * float(e["w"]))), maxi(2, roundi(rel * float(e["h"]))), Image.INTERPOLATE_LANCZOS)
	canvas.blend_rect(p, Rect2i(Vector2i.ZERO, p.get_size()),
		Vector2i(roundi(cx + 2.0 * rel * float(e["x"])), roundi(cy + 2.0 * rel * float(e["y"]))))


## The baked name png of `id` centred (anchor) at (cx, cy) of `canvas`.
static func place_name(canvas: Image, id: String, cx: float, cy: float) -> void:
	var e: Dictionary = name_row(id)
	var im: Image = img(String(e.get("png", "")))
	if im == null:
		return
	canvas.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()),
		Vector2i(roundi(cx - float((e["anchor"] as Array)[0])), roundi(cy - float((e["anchor"] as Array)[1]))))


## A cached tile texture: "name_major" (the MAJOR name sticker with its text), "picto" (the MAJOR's picto sticker) or "minor" (the MINOR
## sticker: picto and name on one tile). Null when the kit lacks the talent.
static func tile(id: String, which: String) -> Texture2D:
	var key: String = "%s|%s" % [key_of(id), which]
	if _tiles.has(key):
		return _tiles[key]
	var t: Texture2D = null
	if has(id):
		var im: Image = _build_tile(id, which)
		if im != null:
			t = ImageTexture.create_from_image(im)
	_tiles[key] = t
	return t


## The cached tile image's size in png px (the texture's), Vector2.ZERO when missing.
static func tile_size(id: String, which: String) -> Vector2:
	var t: Texture2D = tile(id, which)
	return Vector2(t.get_size()) if t != null else Vector2.ZERO


static func _build_tile(id: String, which: String) -> Image:
	var tray: Dictionary = data()["tray"]
	var row: Dictionary = name_row(id)
	var fam: String = String(row.get("family", TalentWheelLook.family_of(id)))
	if which == "picto":
		var rel: float = float((tray["major"] as Dictionary)["picto_scale_rel_lobe"])
		var body: int = int((tray["major"] as Dictionary)["picto_sticker_body"])
		return sticker_tile(tray["picto_sticker"], body, body, fam, func(cv: Image, at: Vector2i) -> void:
			place_picto(cv, id, float(at.x) + float(body) * 0.5, float(at.y) + float(body) * 0.5, rel))
	if which == "name_major":
		var sz: Array = row["major_sticker"]
		var zone: Array = (tray["major"] as Dictionary)["text_zone_x"]
		return sticker_tile(tray["name_nine_patch"], int(sz[0]), int(sz[1]), fam, func(cv: Image, at: Vector2i) -> void:
			place_name(cv, id, float(at.x) + (float(zone[0]) + float(sz[0]) + float(zone[1])) * 0.5, float(at.y) + float(sz[1]) * 0.5))
	var msz: Array = row["minor_sticker"]
	var mn: Dictionary = tray["minor"]
	var mz: Array = mn["text_zone_x"]
	return sticker_tile(tray["name_nine_patch"], int(msz[0]), int(msz[1]), fam, func(cv: Image, at: Vector2i) -> void:
		place_picto(cv, id, float(at.x) + float(mn["picto_centre_x"]), float(at.y) + float(msz[1]) * 0.5, float(mn["picto_scale_rel_lobe"]))
		place_name(cv, id, float(at.x) + (float(mz[0]) + float(msz[0]) + float(mz[1])) * 0.5, float(at.y) + float(msz[1]) * 0.5))


## Clears the caches (tests).
static func reset() -> void:
	_ui = {}
	_imgs = {}
	_tiles = {}
	_tints = {}
