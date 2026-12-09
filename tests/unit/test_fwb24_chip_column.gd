extends GutTest
## FWB24: crowded wedge status chips stand in one column on the wedge's center line, inside the wedge (layout at text 1.0).

const R0 := 146.0
const R1 := 372.0
const R_ST := 228.0
const WEDGE_HALF_DEG := 14.4     ## the plate's half-angle (a +- 14.4)
const CHIP_FACE := Vector2(78.0, 50.0)   ## the slap sticker face incl. border at scale 1 (kit box 106 x 78 is the tilt / shadow box)
const TILT_DEG := 6.0            ## the slap tilt's extent
const MAX_CHIPS := 6


func _half_angle_deg(c: Vector2, r_center: float) -> float:
	## Worst corner of the chip box (tilted by the max tilt) seen from the hub, relative to the center line (x = across, y = along).
	var worst := 0.0
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var q: Vector2 = Vector2(sx * c.x / 2.0, sy * c.y / 2.0).rotated(deg_to_rad(TILT_DEG))
			worst = maxf(worst, absf(rad_to_deg(atan2(q.x, r_center + q.y))))
	return worst


func test_single_chip_unchanged() -> void:
	var s: Dictionary = FwWheelSvg.chip_slot(1, 0, R_ST, R1, -90.0, "column")
	assert_eq(float(s["r"]), R_ST)
	assert_eq(float(s["sc"]), 1.0)


func test_column_order_and_scale() -> void:
	for n in range(2, MAX_CHIPS + 1):
		var sc: float = 1.0 if n <= 3 else 0.8
		var prev: float = INF
		for mi in n:
			var s: Dictionary = FwWheelSvg.chip_slot(n, mi, R_ST, R1, -90.0, "column")
			assert_almost_eq(float(s["sc"]), sc, 1e-6, "scale n=%d" % n)
			if mi > 0:
				assert_almost_eq(prev - float(s["r"]), FwWheelSvg.CHIP_STEP * sc, 1e-4, "one chip height apart n=%d" % n)
			else:
				assert_lt(float(s["r"]), R1, "first chip inside the rim")
			prev = float(s["r"])


func test_chips_stay_inside_their_wedge() -> void:
	for n in range(1, MAX_CHIPS + 1):
		for mi in n:
			var s: Dictionary = FwWheelSvg.chip_slot(n, mi, R_ST, R1, -90.0, "column")
			var sc: float = float(s["sc"])
			var r: float = float(s["r"])
			assert_lt(_half_angle_deg(CHIP_FACE * sc, r), WEDGE_HALF_DEG, "n=%d chip %d at r=%.0f leaves the wedge" % [n, mi, r])
			assert_lt(r + CHIP_FACE.y * sc / 2.0, R1 + 6.0, "n=%d chip %d past the rim" % [n, mi])
	var inner: Dictionary = FwWheelSvg.chip_slot(4, 3, R_ST, R1, -90.0, "column")
	assert_gt(float(inner["r"]) - CHIP_FACE.y * 0.8 / 2.0, R0, "4 chips stay clear of the hub")
