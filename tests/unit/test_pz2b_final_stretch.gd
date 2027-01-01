extends GutTest
## PZ2B (designer 2026-11-28, "the netrun is the final stretch of real street before the target"): BStreetRun.place_final on
## a map in final-stretch mode (BCityMap.final_stretch). 240 streets on campaign 7's city: each layer on a run lot up to the
## end lot (PZ2E: several layers may share one), in layer order, the end room on the last column; every room of a layer on its column's lot, cut into that
## lot's real frontage building or under it; a layer's rooms in row order from the top storey down to the deepest room;
## seeded (a second map lays the same rooms); the flag off keeps the RC4b placement (the goldens').

const CAMPAIGN := 7
const STREETS := 240

var _c: BCampaignState = null
var _cs: int = 0
var _bm: BCityMap = null


func before_all() -> void:
	_cs = RngStreams.city_seed_for(CAMPAIGN)
	_c = BCampaignSession.new_campaign(CAMPAIGN).c
	_bm = BCitySource.map_for(_c, _cs, BCampaignSession.TIERS, null, 1)


func _street(i: int) -> Array:
	var site: Dictionary = _c.sites[i % _c.sites.size()]
	var sd: int = int(site["seed"]) + (i / _c.sites.size()) * 7919
	return [StreetGenerator.generate(sd, 2, StreetGenerator.options(0, false), TakeoverContent.shared()), String(site["id"])]


## How high a room stands for the row order: a storey up (frontage), else minus its depth (its seated box's middle).
func _height(rec: Dictionary) -> float:
	if String(rec["place"]) == BStreetRun.PLACE_FRONTAGE:
		return float(int(rec["storey"]))
	var sl: Dictionary = rec.get("slot", {})
	if not sl.is_empty():
		return -(float(sl["z0"]) + float(sl["z1"])) * 0.5 / _bm.m_per_bu
	return -float(rec["depth_bu"])


func test_every_layer_on_its_column_in_row_order() -> void:
	var streets: int = 0
	var bad_col: Array = []
	var bad_order: Array = []
	var bad_bld: Array = []
	var fallback: int = 0
	var under: int = 0
	var rooms: int = 0
	for i in STREETS:
		var sv: Array = _street(i)
		var s: StreetState = sv[0]
		var id: String = sv[1]
		var run: Dictionary = _bm.street_run(id, s)
		if run.is_empty():
			continue
		streets += 1
		var raw: Dictionary = _bm.run_of(id, s.layers.size(), BCityMap.web_of(s))
		var cols: Array = run["columns"]
		assert_eq(cols.size(), s.layers.size(), "one column a layer (street %d)" % i)
		var fc: Dictionary = BStreetRun.final_columns(raw, s.layers.size())
		for l in range(1, cols.size()):
			# PZ2E: several layers may share a lot (sub-columns); a later layer never stands before an earlier one
			if int(cols[l]) < int(cols[l - 1]):
				bad_col.append("%d: columns %s" % [i, str(cols)])
				break
		assert_eq(int(cols[cols.size() - 1]), int(fc["end_i"]), "the last column is the end lot (street %d)" % i)
		for l in s.layers.size():
			var layer: Array = (s.layers[l] as Array).duplicate()
			layer.sort_custom(func(a: StreetNodeState, b: StreetNodeState) -> bool: return a.row < b.row or (a.row == b.row and a.id < b.id))
			var prev: float = INF
			for nd: StreetNodeState in layer:
				var rec: Dictionary = _bm.room_lot(id, s, nd.id)
				rooms += 1
				if int(rec["run_i"]) != int(cols[l]):
					bad_col.append("%d:%d run_i %d col %d" % [i, nd.id, int(rec["run_i"]), int(cols[l])])
				if String(rec["place"]) == BStreetRun.PLACE_STREET:
					fallback += 1
				if bool(rec["underground"]):
					under += 1
				if String(rec["place"]) == BStreetRun.PLACE_FRONTAGE and not bool(rec.get("hq", false)) and not rec.has("end"):
					var k: int = int(raw["front_k"][int(rec["run_i"])])
					if k < 0 or _bm.cells[k] != rec["cell"]:
						bad_bld.append("%d:%d" % [i, nd.id])
				var h: float = _height(rec)
				if h >= prev - 0.0001:
					bad_order.append("%d:%d" % [i, nd.id])
				prev = h
	gut.p("PZ2B stretch: %d streets, %d rooms, %d under (%.0f %%), %d street fallbacks, %d short runs"
		% [streets, rooms, under, 100.0 * float(under) / maxf(float(rooms), 1.0), fallback, _bm.final_short])
	assert_gt(streets, STREETS * 3 / 4, "most streets have a run")
	assert_eq(bad_col, [], "every layer on its column lot, the columns in layer order up to the end lot")
	assert_eq(bad_order, [], "a layer's rooms top storey down to the deepest in row order")
	assert_eq(bad_bld, [], "a frontage room is cut into its column's real building")
	assert_eq(fallback, 0, "no room on the street lot")
	assert_eq(_bm.final_short, 0, "no run too short for its rooms")


func test_seeded_the_default_is_the_final_stretch_and_stretch_off_keeps_the_old_placement() -> void:
	var again: BCityMap = BCitySource.map_for(_c, _cs, BCampaignSession.TIERS, null, 1)
	var off: BCityMap = BCitySource.map_for(_c, _cs, BCampaignSession.TIERS, null, 0)
	var dflt: BCityMap = BCitySource.map_for(_c, _cs, BCampaignSession.TIERS)
	assert_true(dflt.final_stretch, "the shipped flag (zr_pz2_on, on since PZ2ON) is on: the final-stretch placement")
	var moved: int = 0
	for i in 24:
		var sv: Array = _street(i)
		var s: StreetState = sv[0]
		var id: String = sv[1]
		assert_eq(var_to_str(_bm.rooms(id, s)), var_to_str(again.rooms(id, s)), "same street, same rooms (street %d)" % i)
		assert_eq(var_to_str(dflt.rooms(id, s)), var_to_str(_bm.rooms(id, s)), "the default = stretch 1 (street %d)" % i)
		for nid: Variant in off.rooms(id, s):
			assert_false((off.rooms(id, s)[nid] as Dictionary).has("column"), "no column record off")
		if var_to_str(off.rooms(id, s)) != var_to_str(_bm.rooms(id, s)):
			moved += 1
	assert_gt(moved, 12, "the final stretch moves the rooms")
