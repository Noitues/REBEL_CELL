class_name FwChipClearance
extends RefCounted
## FWB26: how far the rim chips reach into a wedge's own glyphs, per wedge type and state (the FWB25 boxes, one per glyph).
## Frame: u = radial (out from the hub), v = tangential; boxes and chip corners are compared in that frame. Report only: the layout is not changed here.

const R_ST := 228.0
const R1 := 372.0
const TILT_DEG := 6.0
const ICON_R := 306.0
const ICON_ANG := -3.4
const ICON_DROP := 18.0                   ## the FWB25 convention: the glyph box centre sits 18 toward the hub from the drawn anchor
const VALUE_R := 282.0
const VALUE_ANG := 9.4
const HP_R := 180.0
const HP_ANG := -4.2
const TIP_FRAC := 0.30                    ## a chip may cover this share of the icon's radial depth (the tip) and no more
## Icon half-extents in glyph units (x tangential-ish screen x, y), measured from wheel_glyphs.json; times box size / 100.
const GLYPH_HALF := {"ATTACK": Vector2(32.5, 32.5), "HEAL": Vector2(34.0, 34.0), "DEFEND": Vector2(30.0, 40.0), "STATUS": Vector2(34.7, 34.7)}
const VALUE_HALF_OURS := Vector2(24.0, 34.0)
const HP_HALF_OURS := Vector2(30.0, 26.0)
const VALUE_HALF_CORP := Vector2(20.0, 28.0)
const HP_HALF_CORP := Vector2(21.0, 18.0)


static func _p(r: float, deg: float) -> Vector2:
	return Vector2(r * cos(deg_to_rad(deg)), r * sin(deg_to_rad(deg)))


static func _chip_corners(n: int, mi: int, a: float) -> Array[Vector2]:
	var s: Dictionary = FwWheelSvg.chip_slot(n, mi, R_ST, R1, a, "rim")
	var sc: float = float(s["sc"])
	var c: Vector2 = _p(float(s["r"]), a + float(s["dang"]))
	var out: Array[Vector2] = []
	for t in [-TILT_DEG, TILT_DEG]:
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				out.append(c + Vector2(sx * FwWheelSvg.CHIP_FACE_W * sc / 2.0, sy * FwWheelSvg.CHIP_FACE_H * sc / 2.0).rotated(deg_to_rad(float(s["rot"]) + t)))
	return out


## Screen-axis box overlap of the chip's corner hull and a box (same test as FWB25).
static func _hit(pts: Array[Vector2], center: Vector2, half: Vector2) -> bool:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in pts:
		lo = lo.min(q)
		hi = hi.max(q)
	return not (hi.x < center.x - half.x or lo.x > center.x + half.x or hi.y < center.y - half.y or lo.y > center.y + half.y)


## Flags for `n` chips on the wedge at angle `a` of `type` ("ATTACK" ...). `ours`: slap style (big value / HP) vs corp print.
## `has_value`: the value glyph is drawn (not jammed, not an idle STATUS). Returns {icon_deep, value, hp: bool, worst: String}.
static func measure(type: String, ours: bool, has_value: bool, n: int, a: float) -> Dictionary:
	var isz: float = 118.0 if type == "ATTACK" else 104.0
	var gh: Vector2 = (GLYPH_HALF[type] as Vector2) * isz / 100.0
	var ic: Vector2 = _p(ICON_R, a + ICON_ANG) + _p(-ICON_DROP, a)
	var vp: Vector2 = _p(VALUE_R, a + VALUE_ANG)
	var hp: Vector2 = _p(HP_R, a + HP_ANG)
	var vh: Vector2 = VALUE_HALF_OURS if ours else VALUE_HALF_CORP
	var hh: Vector2 = HP_HALF_OURS if ours else HP_HALF_CORP
	# the icon's outermost radial reach (box corners), and the depth a chip may enter
	var ic_top: float = 0.0
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			ic_top = maxf(ic_top, (ic + Vector2(sx * gh.x, sy * gh.y)).length())
	var depth: float = 2.0 * minf(gh.x, gh.y)
	var allowed_to: float = ic_top - TIP_FRAC * depth   ## chips must stay at radius >= this (inside the icon tip band)
	var out := {"icon_deep": false, "icon_touch": false, "value": false, "hp": false, "reach": 0.0}
	for mi in n:
		var pts: Array[Vector2] = _chip_corners(n, mi, a)
		if _hit(pts, ic, gh):
			out["icon_touch"] = true
			var lo_r: float = INF
			for q in pts:
				if absf(q.x - ic.x) < gh.x and absf(q.y - ic.y) < gh.y:
					lo_r = minf(lo_r, q.length())
			if lo_r < allowed_to:
				out["icon_deep"] = true
				out["reach"] = maxf(float(out["reach"]), (ic_top - lo_r) / depth)
		if has_value and _hit(pts, vp, vh):
			out["value"] = true
		if _hit(pts, hp, hh):
			out["hp"] = true
	return out
