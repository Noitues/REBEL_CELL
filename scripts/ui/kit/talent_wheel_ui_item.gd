class_name TalentWheelUiItem
extends RefCounted
## FWB44 (art NF32): the layout and drawing of one tray item. MAJOR: the name sticker with the picto sticker taped on its left end
## (tilted, 21 png px of body over the name's, one tape strip across the join); MINOR: one sticker (picto and name). The layer geometry is
## ui.json's `tray.major` / `tray.minor`. Rotations: the kit's degrees are the compositor's (positive = counter-clockwise), Godot's rotate
## clockwise, so every angle is negated here. Units: png px (2x game px) times `k` = local px. View side only.

const SHADOW_BLUR_DIV := 3
static var _shadows: Dictionary = {}


## One layer {tile, off: Vector2 (png px from the item centre), rot: float (Godot radians)} of `id`'s item and the item's size (png px):
## {layers: Array[Dictionary], size: Vector2}. Empty when the kit lacks the talent. The item centre is the layers' bounding box centre.
static func layout(id: String) -> Dictionary:
	if not TalentWheelUi.has(id):
		return {}
	var tray: Dictionary = TalentWheelUi.data()["tray"]
	var layers: Array[Dictionary] = []
	if TalentWheelUi.is_major(id):
		var mj: Dictionary = tray["major"]
		var nt: Texture2D = TalentWheelUi.tile(id, "name_major")
		var pt: Texture2D = TalentWheelUi.tile(id, "picto")
		var tp: Texture2D = TalentWheelUi.texture(String((tray["tape"] as Dictionary)["png"]))
		if nt == null or pt == null or tp == null:
			return {}
		var sz: Array = TalentWheelUi.name_row(id)["major_sticker"]
		var w: float = float(sz[0])
		var h: float = float(sz[1])
		var join: float = float(mj["join_overlap"])
		var pb: float = float(mj["picto_sticker_body"])
		layers.append({"tile": nt, "off": Vector2.ZERO, "rot": 0.0})
		layers.append({"tile": pt, "off": Vector2(-w * 0.5 + join - pb * 0.5, float(mj["picto_dy"])), "rot": -deg_to_rad(float(mj["picto_tilt_deg"]))})
		layers.append({"tile": tp, "off": Vector2(-w * 0.5 + join * 0.5, -h * 0.5 + float(mj["tape_dy_from_name_top"])),
			"rot": -deg_to_rad(float(mj["tape_angle_deg"]))})
	else:
		var mt: Texture2D = TalentWheelUi.tile(id, "minor")
		if mt == null:
			return {}
		layers.append({"tile": mt, "off": Vector2.ZERO, "rot": 0.0})
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for l in layers:
		var tsz: Vector2 = (l["tile"] as Texture2D).get_size()
		var r: float = float(l["rot"])
		var half := Vector2(absf(tsz.x * cos(r)) + absf(tsz.y * sin(r)), absf(tsz.x * sin(r)) + absf(tsz.y * cos(r))) * 0.5
		lo = lo.min((l["off"] as Vector2) - half)
		hi = hi.max((l["off"] as Vector2) + half)
	var centre: Vector2 = (lo + hi) * 0.5
	for l in layers:
		l["off"] = (l["off"] as Vector2) - centre
	return {"layers": layers, "size": hi - lo}


## The size (png px) of `id`'s item, ZERO when the kit lacks it.
static func item_size(id: String) -> Vector2:
	var lay: Dictionary = layout(id)
	return lay["size"] if not lay.is_empty() else Vector2.ZERO


## Draws `id`'s item on `ci`: centre `at`, `k` local px per png px, `tilt` the item's whole tilt (Godot radians), an optional drop shadow
## {colour, offset (png px), blur_sigma, alpha} baked from the first layer's silhouette. Returns false when the kit lacks the talent.
static func draw(ci: CanvasItem, id: String, at: Vector2, k: float, tilt: float, shadow: Dictionary = {}) -> bool:
	var lay: Dictionary = layout(id)
	if lay.is_empty():
		return false
	var layers: Array = lay["layers"]
	if not shadow.is_empty():
		var first: Dictionary = layers[0]
		var st: Texture2D = shadow_tex(id, shadow)
		if st != null:
			var p: Vector2 = at + ((first["off"] as Vector2) + Vector2(float((shadow["offset"] as Array)[0]), float((shadow["offset"] as Array)[1]))).rotated(tilt) * k
			ci.draw_set_transform(p, tilt, Vector2(k, k))
			ci.draw_texture(st, -st.get_size() * 0.5)
	for l in layers:
		var t: Texture2D = l["tile"]
		var p2: Vector2 = at + (l["off"] as Vector2).rotated(tilt) * k
		ci.draw_set_transform(p2, tilt + float(l["rot"]), Vector2(k, k))
		ci.draw_texture(t, -t.get_size() * 0.5)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true


## The item's drop shadow: the silhouette of its first tile (the name sticker), tinted and blurred (shrunk and stretched back), padded.
static func shadow_tex(id: String, spec: Dictionary) -> Texture2D:
	var which: String = "name_major" if TalentWheelUi.is_major(id) else "minor"
	var key: String = "%s|%s|%s" % [TalentWheelUi.key_of(id), which, str(spec.get("blur_sigma", 0.0))]
	if _shadows.has(key):
		return _shadows[key]
	var t: Texture2D = TalentWheelUi.tile(id, which)
	if t == null:
		return null
	var src: Image = t.get_image()
	var pad: int = int(ceilf(float(spec["blur_sigma"]) * 3.0))
	var img: Image = Image.create(src.get_width() + 2 * pad, src.get_height() + 2 * pad, false, Image.FORMAT_RGBA8)
	var col: Array = spec["colour"]
	var d: PackedByteArray = src.get_data()
	var sil: Image = Image.create(src.get_width(), src.get_height(), false, Image.FORMAT_RGBA8)
	var od: PackedByteArray = PackedByteArray()
	od.resize(d.size())
	for i in range(0, d.size(), 4):
		od[i] = int(col[0])
		od[i + 1] = int(col[1])
		od[i + 2] = int(col[2])
		od[i + 3] = clampi(int(float(d[i + 3]) * float(spec["alpha"])), 0, 255)
	sil = Image.create_from_data(src.get_width(), src.get_height(), false, Image.FORMAT_RGBA8, od)
	img.blend_rect(sil, Rect2i(Vector2i.ZERO, sil.get_size()), Vector2i(pad, pad))
	var w: int = img.get_width()
	var h: int = img.get_height()
	img.resize(maxi(2, w / SHADOW_BLUR_DIV), maxi(2, h / SHADOW_BLUR_DIV), Image.INTERPOLATE_BILINEAR)
	img.resize(w, h, Image.INTERPOLATE_BILINEAR)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_shadows[key] = tex
	return tex
