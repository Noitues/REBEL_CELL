class_name FwEndStampSheet
extends Node2D
## FWB19: the stencil sheet of the end stamp (NF5): shadow, sheet and overspray drawn from one state of FwEndStampTimeline.state_at. While
## it peels, the sheet is drawn twice, polygon-clipped either side of the fold line dot(p, n) = fold_d; the flap goes through the json's
## affine q = (I - (1-cos th) n n^T) p + (1-cos th) fold_d n, darkened and without overspray once th > 90 degrees. Pure drawing.

const FAR := 6000.0
const BACK_DARKEN := 0.78
const BACK_ALPHA := 0.9
const SHADOW_OFFSET := Vector2(3, 6)
const SHADOW_ALPHA := 0.55
const SHADOW_SHRINK := 6   ## the blurred shadow is the sheet's alpha at 1/6 size, drawn back up with a linear filter (sigma ~ 5 px)

var sheet: Texture2D = null
var overspray: Texture2D = null
var shadow: Texture2D = null
var canvas: Vector2 = Vector2(1048, 352)
var st: Dictionary = {}


## The shadow texture of a sheet: ink, the sheet's alpha x SHADOW_ALPHA, shrunk (a blur once drawn back at full size).
static func make_shadow(sheet_tex: Texture2D, ink: Color) -> Texture2D:
	if sheet_tex == null:
		return null
	var img: Image = sheet_tex.get_image()
	img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	img.resize(maxi(1, img.get_width() / SHADOW_SHRINK), maxi(1, img.get_height() / SHADOW_SHRINK), Image.INTERPOLATE_LANCZOS)
	for y in img.get_height():
		for x in img.get_width():
			img.set_pixel(x, y, Color(ink.r, ink.g, ink.b, img.get_pixel(x, y).a * SHADOW_ALPHA))
	return ImageTexture.create_from_image(img)


func _draw() -> void:
	if st.is_empty() or not bool(st.get("sheet_visible", false)) or sheet == null:
		return
	var a: float = float(st["sheet_alpha"])
	if a <= 0.0:
		return
	var xf := Transform2D(deg_to_rad(float(st["sheet_rot_deg"])), st["sheet_scale"], 0.0, Vector2(st["sheet_offset"]) + Vector2(st["drift"]))
	if shadow != null:
		draw_set_transform_matrix(xf.translated_local(SHADOW_OFFSET))
		_layer(shadow, Color(FwKit.WHITE, a), false)
	draw_set_transform_matrix(xf)
	_layer(sheet, Color(FwKit.WHITE, a), true)
	var oa: float = float(st["overspray_alpha"])
	if overspray != null and oa > 0.0:
		_layer(overspray, Color(FwKit.WHITE, a * oa), false, true)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## One texture layer, whole or (peeling) as flat part + flap. `dark_back`: the flap's back face darkens; `skip_back`: nothing on the back face.
func _layer(tex: Texture2D, col: Color, dark_back: bool, skip_back: bool = false) -> void:
	var rect: PackedVector2Array = PackedVector2Array([-canvas * 0.5, Vector2(canvas.x, -canvas.y) * 0.5, canvas * 0.5, Vector2(-canvas.x, canvas.y) * 0.5])
	if not bool(st["peeling"]):
		_poly(rect, tex, col, Transform2D.IDENTITY)
		return
	var n: Vector2 = st["fold_n"]
	var fd: float = float(st["fold_d"])
	var th: float = float(st["theta"])
	var c: float = cos(th)
	var tv := Vector2(-n.y, n.x)
	var o: Vector2 = n * fd
	var flat_half := PackedVector2Array([o + tv * FAR, o - tv * FAR, o - tv * FAR - n * FAR, o + tv * FAR - n * FAR])
	var flap_half := PackedVector2Array([o + tv * FAR, o - tv * FAR, o - tv * FAR + n * FAR, o + tv * FAR + n * FAR])
	for piece in Geometry2D.intersect_polygons(rect, flat_half):
		_poly(piece, tex, col, Transform2D.IDENTITY)
	if skip_back and c < 0.0:
		return
	var m := Transform2D()   # q = M p + t
	m.x = Vector2(1.0, 0.0) - (1.0 - c) * n * n.x
	m.y = Vector2(0.0, 1.0) - (1.0 - c) * n * n.y
	m.origin = (1.0 - c) * fd * n
	var fcol: Color = col
	if dark_back and c < 0.0:
		fcol = Color(col.r * BACK_DARKEN, col.g * BACK_DARKEN, col.b * BACK_DARKEN, col.a * BACK_ALPHA)
	for piece in Geometry2D.intersect_polygons(rect, flap_half):
		_poly(piece, tex, fcol, m)


func _poly(pts: PackedVector2Array, tex: Texture2D, col: Color, m: Transform2D) -> void:
	if pts.size() < 3:
		return
	var uvs := PackedVector2Array()
	var out := PackedVector2Array()
	for p in pts:
		uvs.append((p + canvas * 0.5) / canvas)
		out.append(m * p)
	draw_colored_polygon(out, col, uvs, tex)
