extends GutTest
## PG4s: a Site with no surface building within the bid reach gets an underground building on its lot (CityUndergroundSeat,
## CityA2Builder.seat_site_undergrounds): every Site of seeds 1, 2, 3, 7, 11 and the four failing seeds has a building, the seat is
## deterministic, the street raster is untouched, and the model hands the Site a building through `NetrunArtExport.site_bid`.

const CITY_CONFIG := preload("res://content/config/city_config.tres")
const SEEDS: Array[int] = [1, 2, 3, 7, 11, 665498, 4959387, 6320864, 8520173]
## PG5b (plate grain, 2026-11-19): at the plate grain these four seeds build a surface building in reach of every Site, so none
## needs a seat; the tests check the rule both ways (a seat only where no surface building is in reach) and the seat itself on
## its hook (`CityUndergroundSeat.make`, deterministic, levels from the config).
const FAILING: Array[int] = [665498, 4959387, 6320864, 8520173]

var _cfg: CampaignConfigData


func before_all() -> void:
	_cfg = load(CityPlan.FIXED_CONFIG_PATH)


func _lots(s: int) -> Dictionary:
	return CityA2Builder.lots_for(CityPlan.for_seed(s), _cfg, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0)


func test_every_site_has_a_building() -> void:
	for s in SEEDS:
		var p := CityPlan.for_seed(s)
		var lots := _lots(s)
		for l: Vector2i in p.a2_sites:
			assert_true(CityGenFixture.site_has_building(lots, l, CITY_CONFIG.art_site_bid_reach_lots), "seed %d Site %s has a building" % [s, l])


func test_the_failing_seeds_seat_underground_buildings_and_the_bid_finds_them() -> void:
	var corps := CityGenFixture.corps()
	for s in FAILING:
		var lots := _lots(s)
		var p := CityPlan.for_seed(s)
		var seated_at := {}
		for c: Dictionary in lots["cells"]:
			if c.has("underground"):
				seated_at[(c["cell"] as Rect2i).position] = true
				assert_between(int(c["underground"]), 2, 4, "basement levels from the config")
		for l: Vector2i in p.a2_sites:
			assert_true(seated_at.has(l) or CityGenFixture.site_has_building(lots, l, CITY_CONFIG.art_site_bid_reach_lots),
				"seed %d Site %s: a surface building in reach, else a seat" % [s, l])
		for l: Vector2i in seated_at:
			# S8U: an open parking / plaza lot also holds a seat (test_city_open_underground).
			assert_true(l in p.a2_sites or (lots["open_lots"] as Dictionary).has(l), "seed %d: a seat only on a Site or an open lot (%s)" % [s, l])
		var m := CityModel.build(CITY_CONFIG, s)
		var problems := CityGenFixture.full_city_problems(m, corps)
		for e in problems:
			assert_false(String(e).ends_with("has no building"), "seed %d: %s" % [s, e])


func test_the_seat_is_deterministic_and_leaves_the_raster() -> void:
	var s := FAILING[0]
	var a := _lots(s)
	var kinds: PackedByteArray = a["kind"].duplicate()
	CityA2Builder.forget()
	var b := _lots(s)
	assert_eq(b["kind"], kinds, "the street raster is the same again")
	var ga := []
	var gb := []
	for c: Dictionary in a["cells"]:
		if c.has("underground"):
			ga.append([c["cell"], c["underground"], c["extrusions"][0]["base"], c["extrusions"][0]["h"]])
	for c: Dictionary in b["cells"]:
		if c.has("underground"):
			gb.append([c["cell"], c["underground"], c["extrusions"][0]["base"], c["extrusions"][0]["h"]])
	assert_eq(ga, gb, "the same underground buildings again")
	# The seat itself on its hook: one Site lot, the same building twice, levels in the config's band.
	var bcfg: CityBuildingsConfigData = load(CityBuildingsConfigData.CONFIG_PATH)
	var sites: Array = CityPlan.for_seed(s).a2_sites.keys()
	sites.sort()
	var lot: Vector2i = sites[0]
	var u1 := CityUndergroundSeat.make(s, lot, 50.0, bcfg)
	var u2 := CityUndergroundSeat.make(s, lot, 50.0, bcfg)
	assert_eq(u1, u2, "the seat is deterministic")
	assert_between(int(u1["levels"]), bcfg.underground_levels.x, bcfg.underground_levels.y, "basement levels from the config")


func test_the_record_comes_from_the_config() -> void:
	var cfg := load(CityBuildingsConfigData.CONFIG_PATH) as CityBuildingsConfigData
	var r := CityUndergroundSeat.make(1, Vector2i(3, 4), 60.0, cfg)
	assert_between(int(r["levels"]), cfg.underground_levels.x, cfg.underground_levels.y)
	var poly: PackedVector2Array = r["entrance"]
	assert_almost_eq(poly[1].x - poly[0].x, cfg.underground_entrance_m.x, 0.001)
	assert_almost_eq(poly[2].y - poly[1].y, cfg.underground_entrance_m.y, 0.001)
	assert_eq(r, CityUndergroundSeat.make(1, Vector2i(3, 4), 60.0, cfg), "deterministic")
	assert_eq(CityUndergroundSeat.make(1, Vector2i(3, 4), 60.0, cfg)["levels"], r["levels"])


func test_the_hook_seats_one_lot_once() -> void:
	var s := FAILING[0]
	var p := CityPlan.for_seed(s)
	var lots := _lots(s).duplicate(true)
	var free := Vector2i(-1, -1)
	var R: Rect2i = lots["rect"]
	for k in (lots["kind"] as PackedByteArray).size():
		if lots["kind"][k] == CityA2Builder.K_BARE and not (lots["front"] as Dictionary).has(k):
			free = Vector2i(R.position.x + k % R.size.x, R.position.y + k / R.size.x)
			break
	if free == Vector2i(-1, -1):
		pending("no bare lot on this seed")
		return
	var ci := CityA2Builder.seat_underground(lots, p, _cfg, free, 60.0, 1.0, NeonCity.FIST_TERRITORY)
	assert_gte(ci, 0, "seated")
	assert_eq(CityA2Builder.seat_underground(lots, p, _cfg, free, 60.0, 1.0, NeonCity.FIST_TERRITORY), -1, "a lot holds one record")
