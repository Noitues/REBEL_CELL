class_name TalentFillArt
extends RefCounted
## FWB35 (art NF14, designer 2026-12-10): a talent wheel segment filled with its perk art, zoomed in and cropped to the segment.
## Read-only data in `assets/fw/kit/talent_fill/` (talent_fill.json: per layout, per variant, per talent, per location a fit
## {scale, anchor_px, centre_uv}; field_<ID>.png, 4 px per sticker unit). The variant comes from the wheel config
## (`talent_fill_variant`: "fit_b" zoom and crop, "fit" whole picto inside, "" off). View only.

const DIR := "res://assets/fw/kit/talent_fill/"
const JSON_PATH := DIR + "talent_fill.json"
const VARIANTS: Array[String] = ["fit_b", "fit"]
## Texture px per sticker unit (the json's art spans +-192 units in a 1536 px png).
const PPU := 4.0
## The reference wheel's outer radius (px) the json's px are in.
const REF_OUTER := 250.0

static var _data: Dictionary = {}
static var _tex: Dictionary = {}


static func _load() -> Dictionary:
	if _data.is_empty():
		var f: FileAccess = FileAccess.open(JSON_PATH, FileAccess.READ)
		if f != null:
			var j: Variant = JSON.parse_string(f.get_as_text())
			if j is Dictionary:
				_data = j
	return _data


## The json key of a talent id (`b_talent_refit` -> `REFIT`).
static func key_of(id: String) -> String:
	return PerkArt.key_of(id)


## The talents that have fill data.
static func talents() -> Array[String]:
	var out: Array[String] = []
	for t in (_load().get("talents", []) as Array):
		out.append(String(t))
	return out


static func has(id: String) -> bool:
	return talents().has(key_of(id))


## The layout key of a wheel: "w2" or "classic".
static func layout_of(w2: bool) -> String:
	return "w2" if w2 else "classic"


## The location id of a wheel cell (core = "core", else "r<ring>_<idx>").
static func location_id(cell: int) -> String:
	var ri: Vector2i = TalentWheelGeom.ring_idx(cell)
	return "core" if ri.x < 0 else "r%d_%d" % [ri.x, ri.y]


## The art's polygon of a location at the reference size (px, wheel centre 0,0), empty when unknown.
static func poly_px(w2: bool, loc: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	for l in (_load().get("layouts", {}).get(layout_of(w2), {}).get("locations", []) as Array):
		if String(l["id"]) == loc:
			for p in (l["poly_px"] as Array):
				out.append(Vector2(float(p[0]), float(p[1])))
	return out


## The fit {scale, anchor_px, centre_uv} of talent `id` at `loc`, {} when absent (or `variant` is not a known one).
static func fit(id: String, w2: bool, loc: String, variant: String) -> Dictionary:
	if not VARIANTS.has(variant):
		return {}
	var d: Variant = _load().get("layouts", {}).get(layout_of(w2), {}).get(variant, {}).get(key_of(id), {}).get(loc, {})
	return d as Dictionary if d is Dictionary else {}


## The field texture of talent `id`, null without art.
static func texture(id: String) -> Texture2D:
	var k: String = key_of(id)
	if not _tex.has(k):
		var path: String = "%sfield_%s.png" % [DIR, k]
		_tex[k] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _tex[k]


## The normalized UV of wheel point `p` (wheel centre `c`, scale `k` = frame px per reference px) under `fit`, for a texture `tex_size` px.
static func uv_of(p: Vector2, c: Vector2, k: float, f: Dictionary, tex_size: Vector2) -> Vector2:
	var a: Array = f["anchor_px"]
	var u: Array = f["centre_uv"]
	var sc: float = float(f["scale"])
	var rel: Vector2 = (p - c - Vector2(float(a[0]), float(a[1])) * k) / (sc * k)
	return (tex_size * 0.5 + (Vector2(float(u[0]), float(u[1])) + rel) * PPU) / tex_size


## The UVs of every vertex of `poly`.
static func uvs(poly: PackedVector2Array, c: Vector2, k: float, f: Dictionary, tex_size: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in poly:
		out.append(uv_of(p, c, k, f, tex_size))
	return out


## Draws talent `id`'s field into `poly` (the sticker face; wheel centre `c`, scale `k`, cell location `loc`). False (nothing drawn) without
## fill data, art or a variant.
static func draw(ci: CanvasItem, id: String, poly: PackedVector2Array, c: Vector2, k: float, w2: bool, loc: String, variant: String) -> bool:
	var f: Dictionary = fit(id, w2, loc, variant)
	var t: Texture2D = texture(id)
	if f.is_empty() or t == null or poly.size() < 3 or Geometry2D.triangulate_polygon(poly).is_empty():
		return false
	ci.draw_colored_polygon(poly, Palette.NO_TINT, uvs(poly, c, k, f, t.get_size()), t)
	return true
