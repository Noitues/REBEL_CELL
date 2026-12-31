extends GutTest
## S8R (procgen slice 7, PROCGEN_REDESIGN 5.3 "rooms are storeys of units"; designer 2026-11-18 PM "subway only under
## rail"): a netrun frontage room's box is a real storey of its S5 unit (storeys, ground_h, storey_h via BCitySource), a
## basement room sits in one basement level, an underground room in a PG8a slot; an under-road room is a subway only on a
## metro lot (BCityMap.metro_at > 0), else utility; the fixed two-tier gallery (CityStreetRooms.show_section) is only the
## fallback where the S8 section does not draw. The fallback without S5 data (golden mode) keeps the zr_room_* constants.
## Rules guard: test_b_street_run_side.test_rules_only_hash_is_the_pre_pg4_one (same nodes, places, kinds, tiers, lots).

const SEEDS: Array[int] = [1, 2, 3]
const TIERS := 3

var ccfg: BCityConfigData = null
var _states: Dictionary = {}
var _maps: Dictionary = {}


func before_all() -> void:
	ccfg = BCityConfigData.shipped()


func _state(seed: int) -> BCampaignState:
	if not _states.has(seed):
		_states[seed] = BCampaignSession.new_campaign(seed).c
	return _states[seed]


func _map(seed: int) -> BCityMap:
	if not _maps.has(seed):
		_maps[seed] = BCitySource.map_for(_state(seed), RngStreams.city_seed_for(seed), TIERS, ccfg, 0)  # RF1 (PZ2ON, pz2b..e): the old RC4b run placement (stretch 0); the final stretch has test_pz2b_final_stretch
	return _maps[seed]


func _street(c: BCampaignState, id: String) -> StreetState:
	var boss: bool = id == BCampaignState.HQ
	var st: StreetState = StreetGenerator.generate(int(c.site(id)["seed"]), 2, StreetGenerator.options(TakeoverContent.shared().lv("hqDepth") if boss else 0, boss), TakeoverContent.shared())
	st.site_id = id
	return st


func _ids(c: BCampaignState) -> Array[String]:
	var out: Array[String] = []
	for s in c.sites:
		out.append(String(s["id"]))
	out.append(BCampaignState.HQ)
	return out


## Every room box lies inside its building's storey or basement volume, or in an Underground slot: a frontage room's unit
## box is the real storey of its cell's S5 unit (under its roof, a storey the unit has), rooms of one building on distinct
## storeys while the unit has them; a basement room in one level of its basement volume; every other underground room in
## a slot inside its volume.
func test_every_room_box_lies_in_a_storey_a_basement_level_or_a_slot() -> void:
	var units: int = 0
	var levels: int = 0
	var ucfg: CityUndergroundConfigData = load(CityUndergroundConfigData.CONFIG_PATH)
	for seed in SEEDS:
		var m := _map(seed)
		assert_eq(m.cell_units.size(), m.cells.size(), "seed %d: an S5 unit slot per building cell" % seed)
		for id in _ids(_state(seed)):
			var st := _street(_state(seed), id)
			var u: Underground = m.underground_of(id, st)
			var recs: Dictionary = m.rooms(id, st)
			var by_k: Dictionary = {}
			for nid in recs:
				var r: Dictionary = recs[nid]
				var tag: String = "seed %d %s node %d" % [seed, id, nid]
				if r.has("unit"):
					var ub: Dictionary = r["unit"]
					var k: int = m.cell_index_at((r["cell"] as Rect2i).position)
					var cu: Dictionary = m.cell_units[k]
					units += 1
					assert_eq(String(r["place"]), BStreetRun.PLACE_FRONTAGE, tag + ": a unit box is a frontage room's")
					assert_between(int(ub["storey"]), 0, int(cu["storeys"]) - 1, tag + ": a storey the unit has")
					assert_lte(int(ub["storey"]), int(r["storey"]), tag + ": never above the rules' storey")
					assert_eq(ub, BStreetRun.unit_storey(cu, int(ub["storey"])), tag + ": the unit's own storey")
					assert_gte(float(ub["z0_m"]), 0.0)
					assert_lt(float(ub["z0_m"]), float(ub["z1_m"]))
					assert_lte(float(ub["z1_m"]), float(cu["h_m"]) + 0.001, tag + ": under the unit's roof")
					if not by_k.has(k):
						by_k[k] = []
					(by_k[k] as Array).append(int(ub["storey"]))
				elif bool(r["underground"]):
					assert_true(r.has("slot"), tag + ": an underground room has a slot")
					var s: Dictionary = r.get("slot", {})
					if s.is_empty():
						continue
					assert_true(u.slot_inside(s), tag + ": its slot lies inside its volume")
					if s["kind"] == Underground.K_BASEMENT:
						levels += 1
						var v: Dictionary = u.stratum(String(s["volume"]))
						assert_eq(int(s["level"]), 0, tag + ": the first basement level")
						assert_almost_eq(float(s["z0"]), float(v["z0"]), 0.001, tag + ": from the basement's top")
						assert_lte(float(s["z1"]) - float(s["z0"]), ucfg.level_m + 0.001, tag + ": one level tall")
						assert_almost_eq(float(r["depth_bu"]), Underground.bu_of(float(s["z1"]), m.m_per_bu), 0.001, tag + ": the depth is the level's floor")
			for k in by_k:
				var got: Array = by_k[k]
				var n: int = int((m.cell_units[int(k)] as Dictionary)["storeys"])
				var seen: Dictionary = {}
				for sto in got:
					seen[sto] = true
				if got.size() <= n:
					assert_eq(seen.size(), got.size(), "seed %d %s cell %d: rooms of one unit on distinct storeys" % [seed, id, k])
	gut.p("S8R: %d frontage rooms on real storeys, %d basement rooms in a level" % [units, levels])
	assert_gt(units, 100, "frontage rooms took real storeys")
	assert_gt(levels, 10, "basement rooms took a level")


## The fallback (golden mode, no S5 data): a city with no "cell_units" seats no unit box, and the view's storey box keeps
## the zr_room_* constants (zr_room_floors x zr_floor_bu tall at storey x zr_floor_bu); with a unit the box is the
## unit's storey scaled by the drawn building's height over h_m.
func test_fallback_without_s5_data_keeps_the_zr_room_constants() -> void:
	var city: Dictionary = BCitySource.city(RngStreams.city_seed_for(1)).duplicate()
	city.erase("cell_units")
	var m := BCityMap.make(city, BCityMap.graph_of(_state(1), TIERS), ccfg)
	assert_true(m.cell_units.is_empty())
	var id: String = _ids(_state(1))[0]
	var recs: Dictionary = m.rooms(id, _street(_state(1), id))
	for nid in recs:
		assert_false((recs[nid] as Dictionary).has("unit"), "no S5 data: no unit box")
	var cfg: CityConfig = CityView3D.CONFIG
	var pr: Array[Dictionary] = [{"y0": 2.0, "h": 46.54, "poly": BStreetRooms.cell_poly(cfg, Rect2i(Vector2i(3, 3), Vector2i.ONE))}]
	var rec: Dictionary = {"lot": Vector2i(3, 3), "street": Vector2i(3, 2), "cell": Rect2i(Vector2i(3, 3), Vector2i.ONE), "underground": false}
	var fb: Dictionary = BStreetRooms.storey_box(cfg, rec, 2.0, pr, 2)["box"]
	assert_almost_eq(float(fb["base"]), 2.0 + 2.0 * cfg.zr_floor_bu + cfg.zr_room_sill_bu, 0.001, "fallback: storey x zr_floor_bu over the sill")
	assert_almost_eq(float(fb["top"]) - float(fb["base"]), cfg.zr_room_floors * cfg.zr_floor_bu, 0.001, "fallback: zr_room_floors storeys")
	var unit: Dictionary = {"storeys": 6, "ground_h_m": 4.5, "storey_h_m": 3.0, "h_m": 20.0}
	rec["unit"] = BStreetRun.unit_storey(unit, 2)
	var ub: Dictionary = BStreetRooms.storey_box(cfg, rec, 2.0, pr, 2)["box"]
	var k: float = 46.54 / 20.0
	assert_almost_eq(float(ub["base"]), 2.0 + 7.5 * k, 0.001, "storey 2 starts at ground_h + storey_h")
	assert_almost_eq(float(ub["top"]), 2.0 + 10.5 * k, 0.001, "one storey tall")
	assert_lte(float(ub["top"]), 2.0 + 46.54, "inside the drawn unit")


## A subway room only on a metro lot (metro_at > 0), every other under-road room a utility room (real runs and a synthetic
## raster).
func test_subway_rooms_only_on_metro_lots() -> void:
	var subway: int = 0
	var utility: int = 0
	for seed in SEEDS:
		var m := _map(seed)
		for id in _ids(_state(seed)):
			var recs: Dictionary = m.rooms(id, _street(_state(seed), id))
			for nid in recs:
				var r: Dictionary = recs[nid]
				var uk: String = String(r["under_kind"])
				if uk == BStreetRun.UNDER_SUBWAY:
					subway += 1
					assert_gt(m.metro_at(r["lot"]), 0, "seed %d %s node %d: a subway room stands on a metro lot" % [seed, id, nid])
				elif uk == BStreetRun.UNDER_UTILITY:
					utility += 1
					assert_eq(m.metro_at(r["lot"]), 0, "seed %d %s node %d: a utility room off the rail" % [seed, id, nid])
	gut.p("S8R: %d subway, %d utility rooms" % [subway, utility])
	assert_gt(utility, 0)
	var m2 := BCityMap.new()
	m2.rect = Rect2i(0, 0, 2, 1)
	m2.street = PackedByteArray([1, 1])
	m2.metro_lots = PackedByteArray([0, 2])
	assert_eq(BStreetRun.under_road_kind(m2, Vector2i(0, 0)), BStreetRun.UNDER_UTILITY)
	assert_eq(BStreetRun.under_road_kind(m2, Vector2i(1, 0)), BStreetRun.UNDER_SUBWAY)
	m2.metro_lots = PackedByteArray()
	assert_eq(BStreetRun.under_road_kind(m2, Vector2i(1, 0)), BStreetRun.UNDER_UTILITY, "no raster (golden mode): utility")


## Preview = result and seeded replay: the hovered room's record (room_lot, what the view previews) carries the same unit
## and slot as the run contract's room and as a map built again from the same seed.
func test_preview_equals_result_and_replays() -> void:
	for seed in [1, 2]:
		var m := _map(seed)
		var again := BCitySource.map_for(_state(seed), RngStreams.city_seed_for(seed), TIERS, ccfg, 0)
		for id in _ids(_state(seed)):
			var st := _street(_state(seed), id)
			var sr: Dictionary = m.street_run(id, st)
			for room: Dictionary in sr["rooms"]:
				var nid: int = int(room["node"])
				var pv: Dictionary = m.room_lot(id, st, nid)
				assert_eq(room["unit"], pv.get("unit", {}), "seed %d %s node %d: preview unit = result" % [seed, id, nid])
				assert_eq(room["slot"], pv.get("slot", {}), "seed %d %s node %d: preview slot = result" % [seed, id, nid])
				assert_eq(var_to_str(pv), var_to_str(again.room_lot(id, st, nid)), "seed %d %s node %d: replays" % [seed, id, nid])


## The fixed two-tier gallery is retired wherever the S8 section draws (the kit or section stage, or a PG8a plan on the
## pose) and kept only as the fallback.
func test_gallery_only_as_the_fallback() -> void:
	var cfg := CityView3D.CONFIG.duplicate() as CityConfig
	var plan: Dictionary = {"under": {"strata": [{"id": "u000"}]}}
	assert_true(CityNetrunPlate.s8_section_draws(cfg, {}), "shipped (kit stage): the S8 section draws")
	cfg.zr_e_kit_on = false
	cfg.zr_e_stage_on = false
	assert_true(CityNetrunPlate.s8_section_draws(cfg, plan), "a PG8a plan on the pose: the S8 section")
	assert_false(CityNetrunPlate.s8_section_draws(cfg, {}), "no plan (golden mode): the gallery fallback")
	cfg.zr_e_ug_real = false
	assert_false(CityNetrunPlate.s8_section_draws(cfg, plan), "the planner view off: the gallery fallback")
	cfg.zr_e_on = false
	cfg.zr_e_kit_on = true
	assert_false(CityNetrunPlate.s8_section_draws(cfg, plan), "off the E street: the old path")
