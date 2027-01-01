class_name FistPictogram
extends RefCounted
## A-202 title option A (round 33 ui_chrome, menu33.fist_mask): the raised rebel fist that takes OVERTHROW's last O,
## front view: four fingers (the middle two a touch higher), the palm block, the thumb across the front, the wrist and
## forearm with a cuff line. The gaps between the parts are left open (`gaps`), so the sticker's ink keyline shows
## through them as drawing lines. Shapes in a w x h box (px); pure geometry, view only.

## The proportions of menu33.fist_mask (shares of the box): the ink gap, the fist's width, the finger row, the middle
## fingers' lift, the palm, the thumb and the forearm.
const GAP_K := 0.045
const GAP_MIN := 2.0
const FIST_W := 0.96
const TOP := 0.04
const FINGER_H := 0.30
const FINGER_R := 0.45
const MID_LIFT := 0.035
const PALM_TOP := 0.6
const PALM_BOTTOM := 0.60
const PALM_R := 0.10
const THUMB_X0 := 0.06
const THUMB_X1 := 0.80
const THUMB_GAP_X1 := 0.94
const THUMB_BOTTOM := 0.56
const THUMB_R := 0.45
const ARM_W := 0.66
const ARM_TOP := 0.58
const ARM_FOOT := 0.03


## The fist in a `w` x `h` box: {fill: Array of {rrect: Rect2, r: float} or {poly: PackedVector2Array}, gaps:
## Array[Rect2] (ink lines drawn over the fill)}.
static func shapes(w: float, h: float) -> Dictionary:
	var g: float = maxf(GAP_MIN, w * GAP_K)
	var fw: float = w * FIST_W
	var x0: float = (w - fw) * 0.5
	var fh: float = h * FINGER_H
	var kw: float = (fw - 3.0 * g) / 4.0
	var fill: Array = []
	for k in 4:
		var lift: float = h * MID_LIFT if k in [1, 2] else 0.0
		var fx: float = x0 + k * (kw + g)
		fill.append({"rrect": Rect2(fx, h * TOP - lift, kw, fh + lift), "r": kw * FINGER_R})
	fill.append({"rrect": Rect2(x0, h * TOP + fh * PALM_TOP, fw, h * PALM_BOTTOM - (h * TOP + fh * PALM_TOP)), "r": fw * PALM_R})
	var ty0: float = h * TOP + fh + g * 0.5
	var thumb := Rect2(x0 + fw * THUMB_X0, ty0 + g, fw * (THUMB_X1 - THUMB_X0), h * THUMB_BOTTOM - ty0 - g)
	fill.append({"rrect": thumb, "r": (h * THUMB_BOTTOM - ty0) * THUMB_R})
	var aw: float = fw * ARM_W
	var ax0: float = (w - aw) * 0.5
	fill.append({"poly": PackedVector2Array([Vector2(ax0, h * ARM_TOP), Vector2(ax0 + aw, h * ARM_TOP),
		Vector2(ax0 + aw * (1.0 - ARM_FOOT), h), Vector2(ax0 + aw * ARM_FOOT, h)])})
	var gaps: Array[Rect2] = [
		Rect2(x0 + fw * THUMB_X0, ty0, fw * (THUMB_GAP_X1 - THUMB_X0), g),  # over the thumb
		Rect2(x0 + fw * THUMB_X1 + g * 0.5, ty0 + g, g, h * THUMB_BOTTOM - ty0 - g),  # the thumb's tip
		Rect2(x0, h * PALM_BOTTOM, fw, g),  # the cuff
	]
	return {"fill": fill, "gaps": gaps}


## Draws the fist's fill shapes on `ci` (its transform already set), each grown by `grow` px, in `col`.
static func draw_fill(ci: CanvasItem, sh: Dictionary, at: Vector2, grow: float, col: Color) -> void:
	for s: Dictionary in sh["fill"]:
		if s.has("rrect"):
			var sb := StyleBoxFlat.new()
			sb.bg_color = col
			sb.set_corner_radius_all(int((s["r"] as float) + grow))
			sb.anti_aliasing = true
			var rr: Rect2 = s["rrect"]
			ci.draw_style_box(sb, Rect2(rr.position + at, rr.size).grow(grow))
		else:
			var poly := PackedVector2Array()
			for p in (s["poly"] as PackedVector2Array):
				poly.append(p + at)
			if grow > 0.0:
				var off: Array = Geometry2D.offset_polygon(poly, grow, Geometry2D.JOIN_ROUND)
				if not off.is_empty():
					poly = off[0]
			ci.draw_colored_polygon(poly, col)


## Draws the ink gaps over the fill on `ci`.
static func draw_gaps(ci: CanvasItem, sh: Dictionary, at: Vector2, col: Color) -> void:
	for r: Rect2 in sh["gaps"]:
		ci.draw_rect(Rect2(r.position + at, r.size), col)
