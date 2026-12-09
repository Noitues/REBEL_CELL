extends GutTest
## FWB25: crowded wedge chips in one row along the wedge's outer rim, slightly overlapping, on the arc tangent (layout at text 1.0);
## the FWB24 column stays selectable.

const R0 := 146.0
const R1 := 372.0
const R_ST := 228.0
const WEDGE_HALF_DEG := 14.4
const TILT_DEG := 6.0
const MAX_CHIPS := 6
const COUNT_W := 30.0                ## the count's width at scale 1, on the sticker's right side
const ICON_SZ := 118.0               ## the attack icon box (FwWheelSvg isz); the sword glyph fills ~0.3 of it each way, drawn 18 below ip
const ICON_HALF := 0.3 * ICON_SZ
const ICON_DROP := 18.0
const VALUE_HALF := Vector2(24.0, 34.0)   ## the 64 pt value glyph around its anchor vp (radius RA.icon - 24, a + 9.4)
const HP_HALF := Vector2(30.0, 26.0)      ## the HP number box at RA.hp
const ANGLES: Array[float] = [-90.0, 0.0, 90.0, 180.0]


func _p(r: float, deg: float) -> Vector2:
	return Vector2(r * cos(deg_to_rad(deg)), r * sin(deg_to_rad(deg)))


## The chip's corners around the hub (screen coordinates), tilt +- TILT_DEG.
func _corners(n: int, mi: int, a: float) -> Array[Vector2]:
	var s: Dictionary = FwWheelSvg.chip_slot(n, mi, R_ST, R1, a, "rim")
	var sc: float = float(s["sc"])
	var c: Vector2 = _p(float(s["r"]), a + float(s["dang"]))
	var out: Array[Vector2] = []
	for t in [-TILT_DEG, TILT_DEG]:
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				out.append(c + Vector2(sx * FwWheelSvg.CHIP_FACE_W * sc / 2.0, sy * FwWheelSvg.CHIP_FACE_H * sc / 2.0).rotated(deg_to_rad(float(s["rot"]) + t)))
	return out


func _hit(pts: Array[Vector2], center: Vector2, half: Vector2) -> bool:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in pts:
		lo = lo.min(q)
		hi = hi.max(q)
	return not (hi.x < center.x - half.x or lo.x > center.x + half.x or hi.y < center.y - half.y or lo.y > center.y + half.y)


func test_default_is_rim() -> void:
	assert_eq(FwWheelSvg.CHIP_LAYOUT, "rim")
	var d: Dictionary = FwWheelSvg.chip_slot(3, 1, R_ST, R1, -90.0)
	var r: Dictionary = FwWheelSvg.chip_slot(3, 1, R_ST, R1, -90.0, "rim")
	assert_eq(d, r)


func test_single_chip_unchanged_in_both_layouts() -> void:
	for lay in ["rim", "column"]:
		var s: Dictionary = FwWheelSvg.chip_slot(1, 0, R_ST, R1, 0.0, lay)
		assert_eq(float(s["r"]), R_ST)
		assert_eq(float(s["sc"]), 1.0)
		assert_eq(float(s["rot"]), 0.0)
		assert_eq(float(s["dang"]), 0.0)


func test_column_layout_kept() -> void:
	var s0: Dictionary = FwWheelSvg.chip_slot(4, 0, R_ST, R1, 0.0, "column")
	var s1: Dictionary = FwWheelSvg.chip_slot(4, 1, R_ST, R1, 0.0, "column")
	assert_eq(float(s0["dang"]), 0.0)
	assert_almost_eq(float(s0["r"]) - float(s1["r"]), FwWheelSvg.CHIP_STEP * 0.8, 1e-4)


func test_rim_chips_stay_in_wedge_and_off_the_icons() -> void:
	for a in ANGLES:
		for n in range(2, MAX_CHIPS + 1):
			var ic: Vector2 = _p(306.0, a - 3.4) + _p(-ICON_DROP, a)
			var vp: Vector2 = _p(282.0, a + 9.4)
			var hp: Vector2 = _p(180.0, a - 4.2)
			for mi in n:
				var pts: Array[Vector2] = _corners(n, mi, a)
				for q in pts:
					var rel: float = absf(wrapf(rad_to_deg(atan2(q.y, q.x)) - a, -180.0, 180.0))
					assert_lt(rel, WEDGE_HALF_DEG, "a=%d n=%d chip %d corner leaves the wedge" % [a, n, mi])
					assert_gt(q.length(), R0, "a=%d n=%d chip %d hub" % [a, n, mi])
					assert_lt(q.length(), R1 + 6.0, "a=%d n=%d chip %d past the rim paper" % [a, n, mi])
				assert_false(_hit(pts, ic, Vector2(ICON_HALF, ICON_HALF)), "a=%d n=%d chip %d covers the attack icon" % [a, n, mi])
				assert_false(_hit(pts, vp, VALUE_HALF), "a=%d n=%d chip %d covers the value" % [a, n, mi])
				assert_false(_hit(pts, hp, HP_HALF), "a=%d n=%d chip %d covers the HP" % [a, n, mi])


func test_rim_overlap_keeps_every_count_readable() -> void:
	for n in range(2, MAX_CHIPS + 1):
		var s: Dictionary = FwWheelSvg.chip_slot(n, 0, R_ST, R1, -90.0, "rim")
		var sc: float = float(s["sc"])
		var step: float = FwWheelSvg.CHIP_FACE_W * (1.0 - FwWheelSvg.CHIP_RIM_OVERLAP) * sc
		var w: float = FwWheelSvg.CHIP_FACE_W * sc
		assert_gt(step, 0.0)
		assert_lt(step, w, "n=%d chips overlap" % n)
		# the next chip's near edge (local x = -step + w / 2) stays left of this chip's count (local x >= w / 2 - COUNT_W * sc)
		assert_lt(-step + w / 2.0, w / 2.0 - COUNT_W * sc, "n=%d the next chip covers a count" % n)
		for mi in range(1, n):
			var a0: Dictionary = FwWheelSvg.chip_slot(n, mi - 1, R_ST, R1, -90.0, "rim")
			var a1: Dictionary = FwWheelSvg.chip_slot(n, mi, R_ST, R1, -90.0, "rim")
			assert_gt(float(a0["dang"]), float(a1["dang"]), "later chips sit toward the free side (drawn on top)")


func test_rim_row_follows_the_tangent_never_upside_down() -> void:
	for a in ANGLES:
		for n in range(2, MAX_CHIPS + 1):
			for mi in n:
				var s: Dictionary = FwWheelSvg.chip_slot(n, mi, R_ST, R1, a, "rim")
				assert_lte(absf(float(s["rot"]) - float(s["dang"])), 90.0 + 1e-6, "a=%d n=%d upside down" % [a, n])
