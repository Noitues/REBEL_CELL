class_name TalentWheelLook
extends RefCounted
## FWB39 (art NF19, designer "NF18 review 1B 2A"): the talent wheel as a ballpoint drawing with sprayed family fills, drips, stencil pictos
## and graffiti name tags. Read-only kit in `assets/fw/kit/talent_wheel/` (talent_wheel_look.json + png layers, read through
## FwKit.load_png so it works inside a .pck). Everything the kit says (family per talent, slots, placements) comes from the json.
## The paint layers of one assignment {slot id: talent id} are composed once into a 1216 px image (png px, wheel centre at 608);
## the view draws it, then the ink (multiply with alpha, less where paint lies under the stroke: see ink_shader). View only.

const DIR := "res://assets/fw/kit/talent_wheel/"
const JSON_PATH := DIR + "talent_wheel_look.json"
## Side of the composed canvas (png px); the wheel centre is at half of it.
const CANVAS := 1216
## Png px per game unit, and game units per reference unit of TalentWheelGeom (outer edge 250 ref = 280 game).
const PNG_PER_GAME := 2.0
const GAME_PER_REF := 1.12
## The most composed assignments kept.
const CACHE_MAX := 6

static var _look: Dictionary = {}
static var _imgs: Dictionary = {}
static var _composed: Dictionary = {}
static var _textures: Dictionary = {}


## The parsed json ({} when the kit is missing).
static func data() -> Dictionary:
	if _look.is_empty():
		var f: FileAccess = FileAccess.open(JSON_PATH, FileAccess.READ)
		if f != null:
			var j: Variant = JSON.parse_string(f.get_as_text())
			if j is Dictionary:
				_look = j
	return _look


## The json key of a talent id (`b_talent_refit` -> `REFIT`).
static func key_of(id: String) -> String:
	return PerkArt.key_of(id)


## The talents the kit draws (json keys, sorted).
static func talents() -> Array[String]:
	var out: Array[String] = []
	for k in (data().get("talents", {}) as Dictionary):
		out.append(String(k))
	IdSort.sort_ids(out)
	return out


static func has(id: String) -> bool:
	return (data().get("talents", {}) as Dictionary).has(key_of(id))


## The family of a talent ("ATTACK", "DEFEND", "HEAL", "STATUS"), "" for a talent the kit does not draw.
static func family_of(id: String) -> String:
	var t: Variant = (data().get("talents", {}) as Dictionary).get(key_of(id), null)
	return String((t as Dictionary).get("family", "")) if t is Dictionary else ""


## The slot ids in draw order (core, r0_0 .. r2_2).
static func slot_ids() -> Array[String]:
	var rows: Array = (data().get("slots", []) as Array).duplicate()
	rows.sort_custom(func(a: Variant, b: Variant) -> bool: return int((a as Dictionary)["order"]) < int((b as Dictionary)["order"]))
	var out: Array[String] = []
	for s in rows:
		out.append(String((s as Dictionary)["id"]))
	return out


## The slot row {id, kind, poly_ref, drips, picto, ...} of `slot`, {} when unknown.
static func slot(slot_id: String) -> Dictionary:
	for s in (data().get("slots", []) as Array):
		if String((s as Dictionary)["id"]) == slot_id:
			return s
	return {}


## The slot id of a wheel cell (core = "core", else "r<ring>_<idx>"), the same ids as the kit.
static func slot_of_cell(cell: int) -> String:
	var ri: Vector2i = TalentWheelGeom.ring_idx(cell)
	return "core" if ri.x < 0 else "r%d_%d" % [ri.x, ri.y]


## The slot polygon in reference units (the geometry of TalentWheelGeom) of `slot_id`.
static func poly_ref(slot_id: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in (slot(slot_id).get("poly_ref", []) as Array):
		out.append(Vector2(float(p[0]), float(p[1])))
	return out


## Does `id` have the art `slot_id` needs: its family fill, and a picto (core, lobes) or a name tag (thin rings)?
static func drawable(id: String, slot_id: String) -> bool:
	var k: String = key_of(id)
	var fam: String = family_of(k)
	if fam == "" or not ((data().get("fills", {}) as Dictionary).get(fam, {}) as Dictionary).has(slot_id):
		return false
	if String(slot(slot_id).get("kind", "")) == "thin":
		return ((data().get("names", {}) as Dictionary).get(k, {}) as Dictionary).has(slot_id)
	return ((data().get("pictos", {}) as Dictionary).get(k, {}) as Dictionary).has("png")


static func _img(rel: String) -> Image:
	if not _imgs.has(rel):
		var im: Image = FwKit.load_png(DIR + rel)
		if im != null and im.get_format() != Image.FORMAT_RGBA8:
			im.convert(Image.FORMAT_RGBA8)
		_imgs[rel] = im
	return _imgs[rel]


## A kit layer as a texture (mipmapped), null when missing.
static func texture(rel: String) -> Texture2D:
	if not _textures.has(rel):
		var im: Image = _img(rel)
		var t: ImageTexture = null
		if im != null:
			var c: Image = im.duplicate()
			c.generate_mipmaps()
			t = ImageTexture.create_from_image(c)
		_textures[rel] = t
	return _textures[rel]


## The ballpoint ink of the whole wheel (all ten outlines).
static func ink_texture() -> Texture2D:
	return texture(String((data().get("ink", {}) as Dictionary).get("png", "ink_wheel.png")))


## The notebook page behind the wheel (the screens that have their own backing skip it).
static func paper_texture() -> Texture2D:
	return texture("paper_page.png")


static func _put(canvas: Image, layer: Image, game_x: float, game_y: float) -> void:
	canvas.blend_rect(layer, Rect2i(Vector2i.ZERO, layer.get_size()),
		Vector2i(roundi(CANVAS * 0.5 + game_x * PNG_PER_GAME), roundi(CANVAS * 0.5 + game_y * PNG_PER_GAME)))


## One drip stamp (kit rule `drips_rule`): the atlas cell stretched in x, tinted by the fill above the spawn point.
static func _drip(canvas: Image, atlas: Image, fill: Image, fm: Dictionary, d: Dictionary) -> void:
	var rule: Dictionary = data()["drips_rule"]
	var cell: Dictionary = (rule["atlas_cells"] as Array)[int(d["variant"])]
	var anchor: Array = rule["anchor_px"]
	var x: float = CANVAS * 0.5 + float(d["x"]) * PNG_PER_GAME
	var y: float = CANVAS * 0.5 + float(d["y"]) * PNG_PER_GAME
	var ox: int = roundi(x - 5.0 - (CANVAS * 0.5 + float(fm["x"]) * PNG_PER_GAME))
	var oy: int = roundi(y - 18.0 - (CANVAS * 0.5 + float(fm["y"]) * PNG_PER_GAME))
	var acc := Vector3.ZERO
	var wsum: float = 0.0
	for yy in range(maxi(0, oy), mini(fill.get_height(), maxi(0, oy) + 10)):
		for xx in range(maxi(0, ox), mini(fill.get_width(), maxi(0, ox) + 10)):
			var p: Color = fill.get_pixel(xx, yy)
			acc += Vector3(p.r, p.g, p.b) * p.a
			wsum += p.a
	var tint := Vector3(0.5, 0.5, 0.5)
	if wsum > 0.0:
		tint = acc / wsum * 0.93
	var s: float = float(d["width"]) * PNG_PER_GAME / float(rule["nominal_width_px"])
	var cw: int = int(cell["w"])
	var ch: int = int(cell["h"])
	var stamp: Image = Image.create(cw, ch, false, Image.FORMAT_RGBA8)
	for yy in ch:
		for xx in cw:
			var a: Color = atlas.get_pixel(int(cell["x"]) + xx, int(cell["y"]) + yy)
			if a.a <= 0.0:
				continue
			var hl: float = a.r
			stamp.set_pixel(xx, yy, Color(tint.x * (1.0 - hl) + hl, tint.y * (1.0 - hl) + hl, tint.z * (1.0 - hl) + hl, a.a))
	stamp.resize(maxi(1, roundi(float(cw) * s)), ch, Image.INTERPOLATE_LANCZOS)
	canvas.blend_rect(stamp, Rect2i(Vector2i.ZERO, stamp.get_size()),
		Vector2i(roundi(x - float(anchor[0]) * s), roundi(y - 2.0 - float(anchor[1]))))


## The paint of `assign` ({slot id: talent id}; an empty slot is simply absent) composed in the kit's layer order (slot order: fill, drips,
## picto or name), straight alpha, CANVAS px square, wheel centre at half. A slot whose talent has no kit art is skipped.
static func compose(assign: Dictionary) -> Image:
	var key: String = _key(assign)
	if _composed.has(key):
		return _composed[key]
	var look: Dictionary = data()
	var canvas: Image = Image.create(CANVAS, CANVAS, false, Image.FORMAT_RGBA8)
	var atlas: Image = _img(String(look["drips_rule"]["atlas"]["png"]))
	for sid in slot_ids():
		if not assign.has(sid) or not drawable(String(assign[sid]), sid):
			continue
		var tid: String = key_of(String(assign[sid]))
		var row: Dictionary = slot(sid)
		var fm: Dictionary = look["fills"][family_of(tid)][sid]
		var fill: Image = _img(String(fm["png"]))
		_put(canvas, fill, float(fm["x"]), float(fm["y"]))
		for d in (row["drips"] as Array):
			_drip(canvas, atlas, fill, fm, d)
		if String(row["kind"]) == "thin":
			var nm: Dictionary = look["names"][tid][sid]
			_put(canvas, _img(String(nm["png"])), float(nm["x"]), float(nm["y"]))
		else:
			var pm: Dictionary = look["pictos"][tid]
			var f: float = float(pm["scale"][sid])
			var cen: Array = row["picto"]["centre"]
			var pic: Image = _img(String(pm["png"])).duplicate()
			if f != 1.0:
				pic.resize(maxi(1, roundi(float(pic.get_width()) * f)), maxi(1, roundi(float(pic.get_height()) * f)), Image.INTERPOLATE_LANCZOS)
			_put(canvas, pic, float(cen[0]) + f * float(pm["x"]), float(cen[1]) + f * float(pm["y"]))
	if _composed.size() >= CACHE_MAX:
		_composed.clear()
	_composed[key] = canvas
	return canvas


## The composed paint as a texture (mipmapped), cached with the image.
static func paint_texture(assign: Dictionary) -> Texture2D:
	var key: String = "paint:" + _key(assign)
	if not _textures.has(key):
		if _textures.size() > 64:
			for k in _textures.keys():
				if String(k).begins_with("paint:"):
					_textures.erase(k)
		var c: Image = compose(assign).duplicate()
		c.generate_mipmaps()
		_textures[key] = ImageTexture.create_from_image(c)
	return _textures[key]


static func _key(assign: Dictionary) -> String:
	var ks: Array = assign.keys()
	ks.sort()
	var parts: PackedStringArray = []
	for k in ks:
		parts.append("%s=%s" % [k, key_of(String(assign[k]))])
	return ",".join(parts)
