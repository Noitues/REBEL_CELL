extends GutTest
## Critic r1 / build: the work order's unit rows show every kind as its icon and "xN": the visible counts always sum to
## the list's total and no "+n" overflow chip exists, however narrow the row (it shrinks, then wraps).


func _units(n_kinds: int, each: int) -> Array:
	var out: Array = []
	for i in n_kinds:
		out.append({"k": "u%d" % i, "n": each + i})
	return out


func _total(units: Array) -> int:
	var t: int = 0
	for u in units:
		t += int(u["n"])
	return t


func test_every_kind_is_shown_and_the_counts_sum_to_the_total() -> void:
	var look: RaidLook = RaidLook.shared()
	for kinds in [1, 3, 6, 9]:
		for width in [60.0, 160.0, 400.0]:
			var units: Array = _units(kinds, 1 + kinds)
			var lay: Dictionary = RaidWorkOrderLook.unit_rows(look, units, width)
			var shown: int = 0
			for it in lay["items"]:
				shown += int(it["n"])
				assert_false(String(it["k"]).begins_with("+"), "no overflow chip")
			assert_eq((lay["items"] as Array).size(), kinds, "every kind drawn (%d kinds, %d px)" % [kinds, int(width)])
			assert_eq(shown, _total(units), "visible counts sum to the total (%d kinds, %d px)" % [kinds, int(width)])
			assert_true(float(lay["scale"]) >= look.order_units_min_scale, "never under the minimum scale")


func test_a_row_that_fits_stays_full_size_on_one_row() -> void:
	var lay: Dictionary = RaidWorkOrderLook.unit_rows(RaidLook.shared(), _units(2, 3), 1000.0)
	assert_eq(float(lay["scale"]), 1.0)
	assert_eq(int(lay["rows"]), 1)


func test_a_narrow_row_shrinks_then_wraps_deterministically() -> void:
	var look: RaidLook = RaidLook.shared()
	var units: Array = _units(8, 10)
	var a: Dictionary = RaidWorkOrderLook.unit_rows(look, units, 120.0)
	assert_eq(float(a["scale"]), look.order_units_min_scale, "shrunk to the minimum first")
	assert_gt(int(a["rows"]), 1, "then wrapped")
	assert_eq(RaidWorkOrderLook.unit_rows(look, units, 120.0), a, "the same list lays the same rows")
