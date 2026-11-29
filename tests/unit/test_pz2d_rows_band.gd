extends GutTest
## PZ2D (designer 2026-11-28 on the PZ2C sheet, 1A: "a band of storeys near the street plus one underground level"): on the
## final stretch a column's rooms stand on storeys 0 .. final_band_storeys - 1 of its building (the end room too) and at most
## final_under_rooms rooms go under it (deeper slots only when nothing else is left: rare), in row order (PNB1: the
## PZ2B test's order check runs on the same placement). The focus framing then shows every room of its columns at least the
## plate's room size (>= MIN_ROOM_PX wide at 1920 x 1080) on a 30-seed sample: 10 streets on each of the sheet's three
## cities (7, 11, 5). Seeded (a second map lays the same rooms); the flag off keeps the RC4b placement (PZ2B test).

const CAMPAIGNS: Array[int] = [7, 11, 5]
const BAND_STREETS := 120
const FRAME_STREETS := 10
const VIEW := Vector2(1920, 1080)
const MIN_ROOM_PX := 180.0
## PZ2E: a focus step whose two layers stand on lots with a passed lot between them (a cross street or open lots too small
## for the layer: the real gap) frames rooms smaller; counted and reported apart, held over this.
const GAP_ROOM_PX := 80.0
## Deeper slots past the one underground level: at most this share of the columns (no band storey and no level left).
const DEEP_SHARE_MAX := 0.03

var _cfg: CityConfig = null
var _kit: NetrunKitDef = null
var _def: NetrunKit3dDef = null


func before_all() -> void:
	_cfg = CityView3D.CONFIG
	_kit = load(NetrunKitDef.CONTENT_PATH) as NetrunKitDef
	_def = CityNetrunLot.game_def()


func _street(c: BCampaignState, i: int) -> Array:
	var site: Dictionary = c.sites[i % c.sites.size()]
	var sd: int = int(site["seed"]) + (i / c.sites.size()) * 7919
	return [StreetGenerator.generate(sd, 2, StreetGenerator.options(0, false), TakeoverContent.shared()), String(site["id"])]


func test_rows_band_and_focus_room_size() -> void:
	var widths: Array[float] = []
	var small: Array[String] = []
	var gap_w: Array[float] = []
	var gap_steps: int = 0
	var steps: int = 0
	var bad_band: Array[String] = []
	var cols_n: int = 0
	var deep_cols: int = 0
	for camp: int in CAMPAIGNS:
		var cs: int = RngStreams.city_seed_for(camp)
		var c: BCampaignState = BCampaignSession.new_campaign(camp).c
		var bm: BCityMap = BCitySource.map_for(c, cs, BCampaignSession.TIERS, null, 1)
		var top: int = BStreetRun.band_top(bm)
		var again: BCityMap = BCitySource.map_for(c, cs, BCampaignSession.TIERS, null, 1) if camp == CAMPAIGNS[0] else null
		for i in BAND_STREETS:
			var sv: Array = _street(c, i)
			var s: StreetState = sv[0]
			var id: String = sv[1]
			if bm.street_run(id, s).is_empty():
				continue
			if again != null and i < 12:
				assert_eq(var_to_str(bm.rooms(id, s)), var_to_str(again.rooms(id, s)), "seeded: same street, same rooms (%d/%d)" % [camp, i])
			for l in s.layers.size():
				var under: int = 0
				cols_n += 1
				for nd: StreetNodeState in s.layers[l]:
					var rec: Dictionary = bm.room_lot(id, s, nd.id)
					if bool(rec["underground"]):
						under += 1
					elif String(rec["place"]) == BStreetRun.PLACE_FRONTAGE and not bool(rec.get("hq", false)) and int(rec["storey"]) > top:
						bad_band.append("%d/%d:%d storey %d" % [camp, i, nd.id, int(rec["storey"])])
				if under > bm.cfg.final_under_rooms:
					deep_cols += 1
		# the focus framings on the first FRAME_STREETS streets with a lot
		var m: CityModel = CityModel.shared(_cfg, cs)
		var done: int = 0
		for i in BAND_STREETS:
			if done >= FRAME_STREETS:
				break
			var sv: Array = _street(c, i)
			var s: StreetState = sv[0]
			var id: String = sv[1]
			var run: Dictionary = bm.street_run(id, s)
			if run.is_empty() or not run.has("columns"):
				continue
			var recs: Dictionary = {}
			for nd in s.nodes():
				recs[nd.id] = bm.room_lot(id, s, nd.id)
			var lot: Dictionary = NetrunLotSlice.from_run(_cfg, _kit, _def, run, s, recs, m, cs)
			if lot.is_empty():
				continue
			done += 1
			var f: NetrunLotFrame = lot["frame"]
			var sp: Array[Vector2] = lot["spans"]  # PZ2E: the game's framing inputs (the layers' room spans)
			var rooms: Array = (lot["slice"] as Dictionary).get("rooms", [])
			var ex: Dictionary = lot["expect"]
			for cur in range(-1, sp.size()):
				var cam: CityIsoCamera = CityNetrunLot.focus_cam(_cfg, f, rooms, sp, cur, VIEW)
				var fc: Vector2i = CityNetrunLot.focus_cols(_cfg, sp.size(), cur)
				var x_win: Vector2 = CityNetrunLot.hull(sp, fc.x, fc.y)
				var cols: Array = run["columns"]
				var gap: bool = int(cols[fc.y]) - int(cols[fc.x]) >= 2
				steps += 1
				gap_steps += 1 if gap else 0
				for nid: Variant in ex:
					var r: Rect2 = ex[nid]
					if r.end.x < x_win.x or r.position.x > x_win.y:
						continue
					var mid_y: float = r.get_center().y
					var a: Vector2 = cam.project(f.to_world(Vector3(r.position.x, mid_y, 0.0)))
					var b: Vector2 = cam.project(f.to_world(Vector3(r.end.x, mid_y, 0.0)))
					var w: float = absf(b.x - a.x)
					if gap:
						gap_w.append(w)
						if w < GAP_ROOM_PX:
							small.append("%d/%d cur %d room %d: %.0f px (gap)" % [camp, i, cur, int(nid), w])
						continue
					widths.append(w)
					if w < MIN_ROOM_PX:
						small.append("%d/%d cur %d room %d: %.0f px" % [camp, i, cur, int(nid), w])
		assert_eq(done, FRAME_STREETS, "campaign %d: %d streets with a lot" % [camp, FRAME_STREETS])
	widths.sort()
	gap_w.sort()
	gut.p("PZ2E focus: %d steps, %d across a passed lot (room px min %.0f median %.0f over %d rooms)" % [steps, gap_steps,
		gap_w[0] if not gap_w.is_empty() else 0.0, gap_w[gap_w.size() / 2] if not gap_w.is_empty() else 0.0, gap_w.size()])
	gut.p("PZ2D band: %d columns, %d over the one under level (%.1f %%); focus room px min %.0f median %.0f over %d rooms"
		% [cols_n, deep_cols, 100.0 * float(deep_cols) / maxf(float(cols_n), 1.0), widths[0] if not widths.is_empty() else 0.0,
		widths[widths.size() / 2] if not widths.is_empty() else 0.0, widths.size()])
	assert_eq(bad_band, [],"every frontage room within the rows band (the end room too)")
	assert_lt(float(deep_cols), float(cols_n) * DEEP_SHARE_MAX, "a deeper slot only when nothing else is left (rare)")
	assert_eq(small, [], "every room of the focus framing at least the plate's room size")
