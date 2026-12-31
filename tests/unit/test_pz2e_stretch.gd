extends GutTest
## PZ2E (designer 2026-11-28, "netrun spacing (shorter stretch, no shared columns)"): BStreetRun.place_final's sub-columns.
## 240 streets on campaign 7's city in final-stretch mode: the stretch is the fewest lots ending at the end lot whose real
## buildings hold every room in the rows band (PZ2D: 8 lots, 485 m on every street); each layer one sub-column (one vertical
## line: PNB1, the links cross nowhere on the real lot, test_pz2a_lot), the layers in order along the street (x strictly
## rising), each room on its own seat (a storey of the lot's real building or the one underground level at its
## sub-column's x), the rows band kept; seeded; the placement pinned by a golden digest (the first GOLDEN_STREETS streets).

const CAMPAIGN := 7
const STREETS := 240
const GOLDEN_STREETS := 24
const GOLDEN := "res://tests/fixtures/pz2e/final_stretch_golden.json"
## PZ2D's stretch: one lot per layer, 8 lots on every street.
const PZ2D_LOTS := 8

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


## A room's seat on its sub-column: "a<storey>" above grade, else "u<slot bid>" under it.
func _seat(rec: Dictionary) -> String:
	if String(rec["place"]) == BStreetRun.PLACE_FRONTAGE:
		return "a%d" % int(rec["storey"])
	return "u%s" % String(rec["bid"])


func test_shorter_stretch_one_sub_column_a_layer() -> void:
	var lots: Array[int] = []
	var lens: Array[float] = []
	var bad_sub: Array[String] = []
	var bad_x: Array[String] = []
	var bad_seat: Array[String] = []
	var bad_band: Array[String] = []
	var bad_end: Array[String] = []
	var deep: int = 0
	var subs: int = 0
	var gaps: Array[float] = []
	var wide: Array[String] = []
	var top: int = BStreetRun.band_top(_bm)
	var lot_m: float = _bm.lot_bu * _bm.m_per_bu
	for i in STREETS:
		var sv: Array = _street(i)
		var s: StreetState = sv[0]
		var id: String = sv[1]
		var run: Dictionary = _bm.street_run(id, s)
		if run.is_empty():
			continue
		var raw: Dictionary = _bm.run_of(id, s.layers.size(), BCityMap.web_of(s))
		var e: int = int(BStreetRun.final_columns(raw, 1)["end_i"])
		var lo: int = 1 << 30
		var hi: int = -1
		var prev_x: float = -INF
		var seats: Dictionary = {}
		for l in s.layers.size():
			var key: String = ""
			var x_l: float = NAN
			var under: int = 0
			for nd: StreetNodeState in s.layers[l]:
				var rec: Dictionary = _bm.room_lot(id, s, nd.id)
				lo = mini(lo, int(rec["column"]))
				hi = maxi(hi, int(rec["column"]))
				var k: String = "%d/%d" % [int(rec["column"]), int(rec["sub"])]
				if key == "":
					key = k
					x_l = float(rec["x_along_bu"])
				elif k != key or not is_equal_approx(float(rec["x_along_bu"]), x_l):
					bad_sub.append("%d:%d %s vs %s" % [i, nd.id, k, key])
				if rec.has("end"):
					if int(rec["column"]) != e:
						bad_end.append("%d:%d column %d end %d" % [i, nd.id, int(rec["column"]), e])
					continue
				var seat: String = k + "/" + _seat(rec)
				if seats.has(seat):
					bad_seat.append("%d:%d %s" % [i, nd.id, seat])
				seats[seat] = true
				if bool(rec["underground"]):
					under += 1
				elif String(rec["place"]) == BStreetRun.PLACE_FRONTAGE and int(rec["storey"]) > top:
					bad_band.append("%d:%d storey %d" % [i, nd.id, int(rec["storey"])])
			subs += 1
			if under > _bm.cfg.final_under_rooms:
				deep += 1
			if x_l <= prev_x:
				bad_x.append("%d: layer %d at %.1f after %.1f" % [i, l, x_l, prev_x])
			if l > 0:
				var g: float = (x_l - prev_x) / _bm.lot_bu
				gaps.append(g)
				if g > 1.01:
					wide.append("%d: layer %d %.2f lots (cols %s)" % [i, l, g, str(run["columns"])])
			prev_x = x_l
		lots.append(hi - lo + 1)
		lens.append(float(hi - lo + 1) * lot_m)
	lots.sort()
	lens.sort()
	gaps.sort()
	gut.p("PZ2E layer gaps (lots): median %.2f, p95 %.2f, max %.2f; %d over one lot: %s" % [gaps[gaps.size() / 2], gaps[gaps.size() * 95 / 100],
		gaps[-1], wide.size(), str(wide.slice(0, 12))])
	gut.p("PZ2E stretch: %d streets; lots min %d median %d max %d (PZ2D %d); run m min %.0f median %.0f max %.0f (PZ2D %.0f); %d layers past the one under level"
		% [lots.size(), lots[0], lots[lots.size() / 2], lots[-1], PZ2D_LOTS, lens[0], lens[lens.size() / 2], lens[-1], float(PZ2D_LOTS) * lot_m, deep])
	assert_gt(lots.size(), STREETS * 3 / 4, "most streets have a run")
	assert_lt(lots[-1], PZ2D_LOTS, "every stretch shorter than PZ2D's one lot a layer")
	assert_lte(lots[lots.size() / 2], PZ2D_LOTS / 2, "the median stretch at most half PZ2D's")
	assert_eq(bad_sub, [], "a layer's rooms on one sub-column (one vertical line)")
	assert_eq(bad_x, [], "the layers in order along the street (a later layer never before an earlier one)")
	assert_eq(bad_seat, [], "one room a seat")
	assert_eq(bad_band, [], "every frontage room within the rows band")
	assert_eq(bad_end, [], "the end room on the end lot")
	assert_eq(deep, 0, "every layer inside the rows band (a lot too small for a layer is passed)")
	assert_eq(_bm.final_short, 0, "no run too short for its rooms")


func test_seeded_and_pinned_by_the_golden() -> void:
	var again: BCityMap = BCitySource.map_for(_c, _cs, BCampaignSession.TIERS, null, 1)
	var parts: PackedStringArray = []
	for i in GOLDEN_STREETS:
		var sv: Array = _street(i)
		var s: StreetState = sv[0]
		var id: String = sv[1]
		var got: String = var_to_str(_bm.rooms(id, s))
		assert_eq(got, var_to_str(again.rooms(id, s)), "seeded: same street, same rooms (street %d)" % i)
		parts.append(got)
		parts.append(var_to_str(_bm.street_run(id, s).get("columns", [])))
	var digest: String = "\n".join(parts).md5_text()
	var f := FileAccess.open(GOLDEN, FileAccess.READ)
	assert_not_null(f, "the golden exists")
	if f == null:
		return
	var want: Dictionary = JSON.parse_string(f.get_as_text())
	gut.p("PZ2E golden digest %s" % digest)
	assert_eq(digest, String(want.get("digest", "")), "the final-stretch placement matches its golden (re-pin only with a logged rule change)")
