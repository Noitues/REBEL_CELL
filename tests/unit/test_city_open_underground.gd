extends GutTest
## S8U (designer 2026-11-18, "we can supplement empty lots by utilizing underground buildings"): the open parking / plaza lots hold an
## underground building on `open_underground_share` of them (CityA2Builder.seat_open_undergrounds, the PG4s hook). Checks over seeds
## 1..8: never a park or monument lot, every record has 2..4 levels, the entrance stands clear of the lot's props and inside its lot,
## the share is the config's within 0.15, the seat is deterministic, and BCitySource reads the record as a basement.

const SEEDS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]

var _by_seed: Dictionary = {}
var _zcfg: CityZonesConfigData


func before_all() -> void:
	_zcfg = load(CityZonesConfigData.CONFIG_PATH)
	for s in SEEDS:
		_by_seed[s] = _lots(s)


func _lots(s: int) -> Dictionary:
	return CityA2Builder.lots_for(CityPlan.for_seed(s), CityPlan.plan_config(), NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0 / CityView3D.CONFIG.height_px_bu)


## The seated records on open lots of a seed: lot -> record.
func _seated(lots: Dictionary) -> Dictionary:
	var out := {}
	var open: Dictionary = lots["open_lots"]
	for c: Dictionary in lots["cells"]:
		if c.has("underground") and open.has((c["cell"] as Rect2i).position):
			out[(c["cell"] as Rect2i).position] = c
	return out


func test_seats_are_on_listed_kinds_only_with_two_to_four_levels() -> void:
	var total := 0
	for s in SEEDS:
		var lots: Dictionary = _by_seed[s]
		var open: Dictionary = lots["open_lots"]
		for l: Vector2i in _seated(lots):
			total += 1
			assert_true(_zcfg.open_underground_kinds.has(open[l]), "seed %d %s: a %s lot is not a listed kind" % [s, l, open[l]])
			assert_ne(open[l], &"park", "no park seat")
			assert_ne(open[l], &"monument", "no monument seat")
			assert_between(int(_seated(lots)[l]["underground"]), 2, 4, "basement levels from the config")
	assert_gt(total, 0, "some open lot is seated over seeds 1..8")


func test_the_entrance_clears_the_props_and_stays_in_its_lot() -> void:
	var bcfg := load(CityBuildingsConfigData.CONFIG_PATH) as CityBuildingsConfigData
	var checked := 0
	for s in SEEDS:
		var lots: Dictionary = _by_seed[s]
		var open: Dictionary = lots["open_lots"]
		var mpc := _mpc(s)
		var seated := _seated(lots)
		for l: Vector2i in seated:
			var base: PackedVector2Array = seated[l]["extrusions"][0]["base"]
			var lo := base[0]
			var hi := base[0]
			for p in base:
				lo = lo.min(p)
				hi = hi.max(p)
			# base is in lots (the seat divides the metres by mpc): relative to the lot centre.
			var box := Rect2(lo - Vector2(l) - Vector2(0.5, 0.5), hi - lo)
			assert_true(Rect2(-0.5, -0.5, 1.0, 1.0).encloses(box), "seed %d %s: the entrance lies inside its lot" % [s, l])
			for pr: Rect2 in CityOpenLotKit.prop_rects(open[l]):
				assert_false(pr.intersects(box), "seed %d %s: the entrance overlaps a %s prop" % [s, l, open[l]])
			assert_almost_eq(box.size.x * mpc, bcfg.underground_entrance_m.x, 0.01, "the entrance keeps its config size")
			checked += 1
	assert_gt(checked, 0, "an entrance was checked")


func test_the_share_is_the_configs_within_the_tolerance() -> void:
	var eligible := 0
	var seated := 0
	for s in SEEDS:
		var lots: Dictionary = _by_seed[s]
		for l: Vector2i in lots["open_lots"]:
			if _zcfg.open_underground_kinds.has(lots["open_lots"][l]):
				eligible += 1
		seated += _seated(lots).size()
		gut.p("S8U seed %d: open %d, seated %d" % [s, (lots["open_lots"] as Dictionary).size(), _seated(lots).size()])
	assert_gt(eligible, 0, "open parking / plaza lots exist")
	assert_almost_eq(float(seated) / float(eligible), _zcfg.open_underground_share, 0.15, "%d of %d lots seated" % [seated, eligible])


func test_the_seat_is_deterministic() -> void:
	var s := SEEDS[0]
	CityA2Builder.forget()
	var again := _lots(s)
	var a := _seated(_by_seed[s])
	var b := _seated(again)
	assert_eq(a.keys(), b.keys(), "the same lots again")
	for l: Vector2i in a:
		assert_eq(a[l]["extrusions"][0]["base"], b[l]["extrusions"][0]["base"], "the same entrance again")
		assert_eq(a[l]["underground"], b[l]["underground"], "the same levels again")


func test_the_source_reads_open_lot_seats_as_basements() -> void:
	var checked := 0
	for s in SEEDS:
		var lots: Dictionary = _by_seed[s]
		var seated := _seated(lots)
		if seated.is_empty():
			continue
		var src: Dictionary = BCitySource.city(s)
		var cells: Array = src["cells"]
		var basements: PackedInt32Array = src["cell_basements"]
		for l: Vector2i in seated:
			var found := false
			for n in cells.size():
				if (cells[n] as Rect2i).position == l:
					found = true
					assert_eq(basements[n], int(seated[l]["underground"]), "seed %d %s: the basement levels are the record's" % [s, l])
			assert_true(found, "seed %d %s: the lot is a source cell" % [s, l])
			checked += 1
		break
	assert_gt(checked, 0, "a seated seed was read")


func _mpc(s: int) -> float:
	var cs := CityA2Builder.pg_streets_if_built(CityPlan.for_seed(s))
	return cs.mpc if cs != null else 60.0
