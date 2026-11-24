extends GutTest
## S8U (designer 2026-11-18) seated underground buildings under the open parking / plaza lots PG6 left. COV3 (designer 2026-11-23, "drop all
## city parks ... and fill all with city ... Its a metropolis"; city_zones open_lot_share 0): no open lot stays, so there is nothing for
## `CityA2Builder.seat_open_undergrounds` to seat. The underground still sits under the built lots: the S5 basements of the buildings and the
## PG4s seat of a Site with no surface building. Checks over seeds 1..8: no open lot, an underground record only on a Site lot with 2..4
## levels and its entrance inside the lot, the seat is deterministic, and BCitySource reads basements under the built lots (and the seats').

const SEEDS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]

var _by_seed: Dictionary = {}


func before_all() -> void:
	for s in SEEDS:
		_by_seed[s] = _lots(s)


func _lots(s: int) -> Dictionary:
	return CityA2Builder.lots_for(CityPlan.for_seed(s), CityPlan.plan_config(), NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0 / CityView3D.CONFIG.height_px_bu)


## The seated records of a seed: lot -> record.
func _seated(lots: Dictionary) -> Dictionary:
	var out := {}
	for c: Dictionary in lots["cells"]:
		if c.has("underground"):
			out[(c["cell"] as Rect2i).position] = c
	return out


func test_no_open_lot_is_left_to_seat() -> void:
	for s in SEEDS:
		var open: Dictionary = _by_seed[s]["open_lots"]
		assert_eq(open.size(), 0, "seed %d: no open lot stays (open_lot_share 0): %s" % [s, open.keys().slice(0, 4)])


func test_seats_are_site_lots_with_two_to_four_levels_and_an_entrance_in_the_lot() -> void:
	var bcfg := load(CityBuildingsConfigData.CONFIG_PATH) as CityBuildingsConfigData
	for s in SEEDS:
		var plan := CityPlan.for_seed(s)
		var seated := _seated(_by_seed[s])
		assert_lte(seated.size(), plan.a2_sites.size(), "seed %d: no more seats than Sites" % s)
		for l: Vector2i in seated:
			assert_true(plan.a2_sites.has(l), "seed %d %s: an underground record sits only on a Site lot" % [s, l])
			assert_between(int(seated[l]["underground"]), 2, 4, "basement levels from the config")
			var base: PackedVector2Array = seated[l]["extrusions"][0]["base"]
			var lo := base[0]
			var hi := base[0]
			for p in base:
				lo = lo.min(p)
				hi = hi.max(p)
			assert_true(Rect2(Vector2(l), Vector2.ONE).grow(0.001).encloses(Rect2(lo, hi - lo)), "seed %d %s: the entrance lies inside its lot" % [s, l])
			assert_almost_eq((hi.x - lo.x) * _mpc(s), bcfg.underground_entrance_m.x, 0.01, "the entrance keeps its config size")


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


func test_the_source_reads_basements_under_built_lots_and_seats() -> void:
	var s := SEEDS[0]
	var seated := _seated(_by_seed[s])
	var src: Dictionary = BCitySource.city(s)
	var cells: Array = src["cells"]
	var basements: PackedInt32Array = src["cell_basements"]
	var under := 0
	for n in cells.size():
		if basements[n] > 0:
			under += 1
		var l: Vector2i = (cells[n] as Rect2i).position
		if seated.has(l):
			assert_eq(basements[n], int(seated[l]["underground"]), "seed %d %s: a seat's basement levels are the record's" % [s, l])
	assert_gt(under, 0, "the built lots carry basements")


func _mpc(s: int) -> float:
	var cs := CityA2Builder.pg_streets_if_built(CityPlan.for_seed(s))
	return cs.mpc if cs != null else 60.0
