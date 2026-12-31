class_name FwFightLegend
extends Control
## FWB42 (art NF28): the SEND IT legend, wordless and always on. Four rows of tail picto, grease-pen arrow, head picto (your slice gains, the corp's
## slice gains, a corp tower hits, your slice helps with block / heal). Pictos are the kit's pngs; the arrows are drawn here with the wheel's forecast
## arrow geometry (a shaft and two barbs, FwWheelPen's arrowD) under a dark stroke, the kit's arrow pngs being the reference only. No Label, no text.
## Laid out in the 1280x720 reference frame of fight_header.json, scaled to `frame_w`.

const KIT_REL := "fight_header/"
## Points of the sampled quadratic shaft.
const SHAFT_STEPS: int = 24
## The barbs lie this many radians from the shaft's direction (the kit's arrow png: 2.6, about 31 degrees off the shaft's back).
const BARB_RAD: float = 2.6
const UNDER_ALPHA_MAX: float = 255.0

var _p: Dictionary = {}
var _rows: Array[Dictionary] = []


## Lays the legend out at `frame_w` px wide frame.
func setup(frame_w: float) -> void:
	_p = FwFightHeader.params()
	var cv: Array = _p["canvas"]
	var u: float = frame_w / float(cv[0])
	size = Vector2(float(cv[0]), float(cv[1]))
	scale = Vector2(u, u)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lg: Dictionary = _p["legend"]
	var pics: Dictionary = lg["pictos"]
	for row: Dictionary in lg["rows"]:
		var y: float = float(row["y"])
		for end: String in ["tail", "head"]:
			var e: Dictionary = row[end]
			var tr := TextureRect.new()
			tr.name = "Row%d%s" % [int(row["i"]), end.capitalize()]
			tr.texture = FwKit.texture(KIT_REL + String(pics[String(e["picto"])]["png2x"]))
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_SCALE
			if tr.texture != null:
				tr.size = tr.texture.get_size() * 0.5
			tr.position = Vector2(float(e["cx"]), y) - tr.size * 0.5
			add_child(tr)
		_rows.append(row)
	queue_redraw()


## The rows as the kit has them, in its own 1280x720 frame.
func rows() -> Array[Dictionary]:
	return _rows


## One arrow's drawn points: the shaft polyline and the barbs [barb, tip, barb] in reference px.
func arrow_points(row: Dictionary) -> Dictionary:
	var a: Dictionary = row["arrow"]
	var o := Vector2(a["png_topleft"][0], a["png_topleft"][1])
	var bz: Array = a["bezier_from_png_topleft"]
	var p0 := o + Vector2(bz[0][0], bz[0][1])
	var p1 := o + Vector2(bz[1][0], bz[1][1])
	var p2 := o + Vector2(bz[2][0], bz[2][1])
	var shaft := PackedVector2Array()
	for i in SHAFT_STEPS + 1:
		var t: float = float(i) / float(SHAFT_STEPS)
		shaft.append(p0.lerp(p1, t).lerp(p1.lerp(p2, t), t))
	var ang: float = (p2 - p1).angle()
	var ah: float = float(a["head_len_px"])
	var barbs: Array[Vector2] = [p2 + Vector2.from_angle(ang + BARB_RAD) * ah, p2, p2 + Vector2.from_angle(ang - BARB_RAD) * ah]
	return {"shaft": shaft, "barbs": barbs}


func _draw() -> void:
	for row: Dictionary in _rows:
		var a: Dictionary = row["arrow"]
		var rgb: Array = a["rgb"]
		var col := Color(float(rgb[0]) / 255.0, float(rgb[1]) / 255.0, float(rgb[2]) / 255.0)
		var w: float = float(a["width_px"])
		var us: Array = String(a["under_stroke"]).split(" ")
		var under := Color(FwKit.BLACK, float(String(us[1]).split("/")[0]) / UNDER_ALPHA_MAX)
		var extra: float = float(String(us[2]).trim_prefix("+").trim_suffix("px"))
		var pts: Dictionary = arrow_points(row)
		var shaft: PackedVector2Array = pts["shaft"]
		var barbs: Array[Vector2] = pts["barbs"]
		var barb_a := PackedVector2Array([barbs[0], barbs[1]])
		var barb_b := PackedVector2Array([barbs[1], barbs[2]])
		for pass_i in 2:
			var c: Color = under if pass_i == 0 else col
			var wd: float = w + extra if pass_i == 0 else w
			draw_polyline(shaft, c, wd, true)
			draw_polyline(barb_a, c, wd, true)
			draw_polyline(barb_b, c, wd, true)
			for pt: Vector2 in [shaft[0], barbs[0], barbs[1], barbs[2]]:
				draw_circle(pt, wd * 0.5, c)
