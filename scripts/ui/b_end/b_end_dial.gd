class_name BEndDial
extends Control
## SC8b (B7 field 6, "HEAT AT CLOSURE"): the frozen Heat dial of the Threat Assessment. A half circle from 0 (left) to the
## Heat maximum (right) in the Heat band colors (STYLE_GUIDE: Heat always shows the Heat bands, never the corp's stamp green): the bands between the raid marks (their names set along the arc),
## minor ticks every `minor` Heat, the needle at 180 degrees x heat / heat_max exactly, and the value big on the side away
## from the needle. Look only: the screen hands it the numbers.

const RADIUS := 150.0
const BAND_W := 34.0
const MINOR := 5
const NEEDLE_W := 4.0
const HUB_R := 9.0
const VALUE_PX := 68
const VALUE_PX_WIDE := 56
const WIDE_DIGITS := 3
const VALUE_SHIFT := 34.0
const BAND_PX := 15
const TICK_PX := 18
const TICK_LEN := 8.0
const ARC_POINTS := 24
## How far each Heat band color is lightened toward the paper so the band names stay legible (share).
const BAND_PAPER_MIX := 0.3

var heat: int = 0
var heat_max: int = 100
## The raid marks (band edges) in Heat, ascending; the last is the PURGE.
var marks: Array[int] = []
## The band names, one per band (the first runs from 0 to marks[0]).
var band_names: PackedStringArray = PackedStringArray()


## The needle's angle from the 0 end, in degrees: 180 x heat / heat_max (exact).
func needle_degrees() -> float:
	return 180.0 * float(heat) / float(maxi(1, heat_max))


func _pt(deg: float, r: float) -> Vector2:
	var a: float = deg_to_rad(180.0 - deg)
	return _centre() + Vector2(cos(a), -sin(a)) * r


func _centre() -> Vector2:
	return Vector2(size.x * 0.5, size.y - UiTheme.SP_L)


func _deg_of(h: float) -> float:
	return 180.0 * h / float(maxi(1, heat_max))


func _draw() -> void:
	var c := _centre()
	var edges: Array[int] = marks.duplicate()
	if edges.is_empty() or edges[edges.size() - 1] < heat_max:
		edges.append(heat_max)
	var lo: int = 0
	for i in edges.size():
		var hi: int = edges[i]
		var col: Color = Palette.HEAT_BAND_COLORS[mini(i, Palette.HEAT_BAND_COLORS.size() - 1)].lerp(Palette.END_REPORT, BAND_PAPER_MIX)  # CO2-b6: Heat always shows the Heat bands
		var pts := PackedVector2Array()
		for k in ARC_POINTS + 1:
			pts.append(_pt(_deg_of(lo + (hi - lo) * float(k) / ARC_POINTS), RADIUS - BAND_W * 0.5))
		draw_polyline(pts, col, BAND_W, true)
		draw_line(_pt(_deg_of(hi), RADIUS - BAND_W), _pt(_deg_of(hi), RADIUS), Palette.END_REPORT, 2.0)
		if i < band_names.size():
			var mid: Vector2 = _pt(_deg_of((lo + hi) * 0.5), RADIUS - BAND_W * 0.5)
			var f := Palette.body_medium()
			var w: float = f.get_string_size(band_names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, BAND_PX).x
			draw_string(f, mid + Vector2(-w * 0.5, BAND_PX * 0.35), band_names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, BAND_PX, Palette.END_TYPE_INK)
		lo = hi
	for h in range(0, heat_max + 1, MINOR):
		var major: bool = h % (MINOR * MINOR) == 0
		draw_line(_pt(_deg_of(h), RADIUS), _pt(_deg_of(h), RADIUS + (TICK_LEN if major else TICK_LEN * 0.5)), Palette.END_TYPE_SOFT, 2.0 if major else 1.0)
		if major and h % (MINOR * MINOR) == 0 and h > 0 and h < heat_max:
			var t: String = str(h)
			var tf := Palette.body()
			var tw: float = tf.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, TICK_PX).x
			var p: Vector2 = _pt(_deg_of(h), RADIUS + TICK_LEN + TICK_PX)
			draw_string(tf, p + Vector2(-tw * 0.5, 0.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, TICK_PX, Palette.END_TYPE_SOFT)
	var nd: float = needle_degrees()
	draw_line(c, _pt(nd, RADIUS - BAND_W * 0.5), Palette.END_TYPE_INK, NEEDLE_W, true)
	draw_circle(c, HUB_R, Palette.END_TYPE_INK)
	var vs: int = VALUE_PX_WIDE if str(heat).length() >= WIDE_DIGITS else VALUE_PX
	var vf := Palette.body_medium()
	var vw: float = vf.get_string_size(str(heat), HORIZONTAL_ALIGNMENT_LEFT, -1, vs).x
	var away: float = -signf(cos(deg_to_rad(180.0 - nd)))
	if away == 0.0:
		away = 1.0
	draw_string(vf, Vector2(c.x + VALUE_SHIFT * away - vw * 0.5, c.y - UiTheme.SP_S), str(heat), HORIZONTAL_ALIGNMENT_LEFT, -1, vs, Palette.END_TYPE_INK)
