extends GutTest
## PZ2L (art-pass look match against today's plate, brief PZ2L.1 / .2): the lot's framings measured on the sheet's three
## cities (7, 11, 5), 10 final-stretch streets each, at 1920 x 1080.
## Focus (PZ2L.1, "rooms lead"): the current + next columns' rooms band (top of the top room to the foot of the deepest)
## takes the frame's height as far as the real spacing lets both columns in across; the band sits under the HUD with a
## sliver of tower over it and the street / section under it (the plate's stack), every room in frame, rooms at least the
## plate's size. Overview (PZ2L.2): every column's rooms in frame, the rows band at the frame's foot (the towers over it
## recede: the dim and haze, test_kit_dim_reaches_the_facades and the sheet).
## PZ2L2 (on PZ2E's shorter stretch, the layers' own spans): the overview's band mid-frame over the street (the run's
## street, readable markers), the focus band in the same place at every step of a street (the whole rows band places it),
## a step across a cross street (a passed lot) at least GAP_ROOM_PX (PZ2E's open designer question).

const CAMPAIGNS: Array[int] = [7, 11, 5]
const SCAN_STREETS := 120
const FRAME_STREETS := 10
const VIEW := Vector2(1920, 1080)
## The HUD's foot (px at 1080): the top room stays under it.
const HUD_PX := 84.0
## Focus: the median rooms band share of the frame height at least this (PZ2D: 0.30).
const FOCUS_BAND_MIN := 0.36
## Focus: the tower / sky over the top room (under the HUD) at most this share of the height (PZ2D: ~0.55).
const FOCUS_ABOVE_MAX := 0.22
## Focus: rooms at least the plate's size (px wide); across a cross street (a passed lot) at least GAP_ROOM_PX.
const MIN_ROOM_PX := 180.0
const GAP_ROOM_PX := 120.0
## Overview: the rows band's top at least this far down the frame, its foot at least OVER_FOOT_MIN (share of the height).
const OVER_TOP_MIN := 0.3
const OVER_FOOT_MIN := 0.55
## Focus: the band's top moves at most this (px) between the steps of a street.
const STEADY_PX := 2.0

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


## The px rect of rooms `ex` (id -> stage m Rect2) inside window `x_win` under camera `cam`.
func _band(cam: CityIsoCamera, f: NetrunLotFrame, ex: Dictionary, x_win: Vector2) -> Dictionary:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var wmin: float = INF
	for nid: Variant in ex:
		var r: Rect2 = ex[nid]
		if r.end.x < x_win.x or r.position.x > x_win.y:
			continue
		for p: Vector3 in [Vector3(r.position.x, r.position.y, 0.0), Vector3(r.end.x, r.end.y, 0.0)]:
			var q: Vector2 = cam.project(f.to_world(p))
			lo = lo.min(q)
			hi = hi.max(q)
		var a: Vector2 = cam.project(f.to_world(Vector3(r.position.x, r.get_center().y, 0.0)))
		var b: Vector2 = cam.project(f.to_world(Vector3(r.end.x, r.get_center().y, 0.0)))
		wmin = minf(wmin, absf(b.x - a.x))
	return {"rect": Rect2(lo, hi - lo), "wmin": wmin}


func _median(a: Array[float]) -> float:
	if a.is_empty():
		return 0.0
	var b: Array[float] = a.duplicate()
	b.sort()
	return b[b.size() / 2]


func test_framings_rooms_lead() -> void:
	var band: Array[float] = []
	var above: Array[float] = []
	var below: Array[float] = []
	var across: Array[float] = []
	var o_band: Array[float] = []
	var o_above: Array[float] = []
	var o_out: Array[String] = []
	var out_frame: Array[String] = []
	var small: Array[String] = []
	var unsteady: Array[String] = []
	var gap_w: Array[float] = []
	for camp: int in CAMPAIGNS:
		var cs: int = RngStreams.city_seed_for(camp)
		var c: BCampaignState = BCampaignSession.new_campaign(camp).c
		var bm: BCityMap = BCitySource.map_for(c, cs, BCampaignSession.TIERS, null, 1)
		var m: CityModel = CityModel.shared(_cfg, cs)
		var done: int = 0
		for i in SCAN_STREETS:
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
			var cols: Array = run["columns"]
			var tops: Array[float] = []
			var rooms: Array = (lot["slice"] as Dictionary).get("rooms", [])
			var ex: Dictionary = lot["expect"]
			var ocam: CityIsoCamera = CityNetrunLot.overview_cam(_cfg, f, rooms, sp, VIEW)
			var ob: Rect2 = _band(ocam, f, ex, CityNetrunLot.hull(sp, 0, sp.size() - 1))["rect"]
			o_band.append(ob.size.y / VIEW.y)
			o_above.append((ob.position.y - HUD_PX) / VIEW.y)
			if ob.position.x < -1.0 or ob.end.x > VIEW.x + 1.0 or ob.end.y > VIEW.y + 1.0 or ob.end.y < VIEW.y * OVER_FOOT_MIN \
					or ob.position.y < VIEW.y * OVER_TOP_MIN:
				o_out.append("%d/%d: %s" % [camp, i, str(ob)])
			for cur in range(-1, sp.size()):
				var cam: CityIsoCamera = CityNetrunLot.focus_cam(_cfg, f, rooms, sp, cur, VIEW)
				var fc: Vector2i = CityNetrunLot.focus_cols(_cfg, sp.size(), cur)
				var bd: Dictionary = _band(cam, f, ex, CityNetrunLot.hull(sp, fc.x, fc.y))
				var r: Rect2 = bd["rect"]
				# PZ2L2: the band up and down is the street's (every row of the neighbouring layers in frame too)
				var rb: Rect2 = _band(cam, f, ex, Vector2(-INF, INF))["rect"]
				band.append(rb.size.y / VIEW.y)
				above.append((rb.position.y - HUD_PX) / VIEW.y)
				below.append((VIEW.y - rb.end.y) / VIEW.y)
				across.append(r.size.x / VIEW.x)
				if r.position.y < HUD_PX - 1.0 or r.end.y > VIEW.y + 1.0 or r.position.x < -1.0 or r.end.x > VIEW.x + 1.0:
					out_frame.append("%d/%d cur %d: %s" % [camp, i, cur, str(r)])
				var gap: bool = int(cols[fc.y]) - int(cols[fc.x]) >= 2
				if not gap:  # a step across a cross street frames wider (its band may sit lower: the section's foot)
					tops.append((_band(cam, f, ex, Vector2(-INF, INF))["rect"] as Rect2).position.y)
				if float(bd["wmin"]) < (GAP_ROOM_PX if gap else MIN_ROOM_PX):
					small.append("%d/%d cur %d: %.0f px%s" % [camp, i, cur, float(bd["wmin"]), " (gap)" if gap else ""])
				if gap:
					gap_w.append(float(bd["wmin"]))
			if not tops.is_empty() and tops.max() - tops.min() > STEADY_PX:
				unsteady.append("%d/%d: band top %.0f .. %.0f px" % [camp, i, tops.min(), tops.max()])
		assert_eq(done, FRAME_STREETS, "campaign %d: %d streets with a lot" % [camp, FRAME_STREETS])
	gut.p("PZ2L focus (median share of 1080): rooms band %.2f (min %.2f), tower over it %.2f, street / section under it %.2f, rooms across %.2f of 1920; %d framings"
		% [_median(band), band.min(), _median(above), _median(below), _median(across), band.size()])
	gut.p("PZ2L overview (median share of 1080): rooms band %.2f, tower over it %.2f" % [_median(o_band), _median(o_above)])
	assert_eq(out_frame, [], "every focus room in frame, under the HUD")
	gut.p("PZ2L2 focus across a cross street: %d steps, room px min %.0f" % [gap_w.size(), gap_w.min() if not gap_w.is_empty() else 0.0])
	assert_eq(small, [], "every focus room at least the plate's size (across a cross street GAP_ROOM_PX)")
	assert_eq(unsteady, [], "focus: the rooms band holds still along the steps")
	assert_gt(_median(band), FOCUS_BAND_MIN, "focus: the rooms band leads the frame's height")
	assert_lt(_median(above), FOCUS_ABOVE_MAX, "focus: a sliver of tower over the rooms")
	assert_eq(o_out, [], "overview: every column's rooms in frame, the rows band at the frame's foot")


## PZ2L.4: the kit's facades over the rows band take the tower dim (the merged panes and the walls); the rooms keep theirs.
func test_kit_dim_reaches_the_facades() -> void:
	var def3d: NetrunKit3dDef = CityNetrunLot.game_def()
	var kit := NetrunModuleKit.new(def3d, 7)
	var dio := Node3D.new()
	dio.add_child(kit.facade({"id": "t1", "x0": 0.0, "x1": 24.0, "storeys": 6, "type": "walkup"}))
	CityNetrunLot.merge_static(dio)
	var d := Vector4(12.0, 2.0, 0.4, 0.4)
	var n: int = CityNetrunLot._set_kit_dim(dio, d)
	assert_gt(n, 1, "the walls' and the panes' materials take the dim")
	var panes: int = 0
	for c: Node in dio.get_children():
		if c is MultiMeshInstance3D and c.name.begins_with("MergedPanes"):
			panes += 1
			assert_eq((c as MultiMeshInstance3D).material_override.get_shader_parameter(&"lot_dim"), d, "the panes dim")
	assert_gt(panes, 0, "a merged panes mesh")
	dio.free()
	var f := NetrunLotFrame.new()
	var k: Vector4 = CityNetrunLot.kit_dim(_cfg, null, [{"y1": 5.0}])
	assert_eq(k.z, 0.0, "no frame: off")
	assert_eq(CityNetrunLot.kit_dim(_cfg, f, []).z, 0.0, "no rooms: off")
	assert_between(_cfg.zr_pz2_dim.x, 0.15, 0.6, "light: the towers darken but never go black")


## PZ2L3: a gap between the towers (a cross street's canyon: seed 7's overview) never shows a black block: the lot hides the sea
## (its night plane drew black there) and eases the background colour to the night air, a visible violet (not under the tone
## mapper's black).
func test_gaps_between_towers_show_the_night_air() -> void:
	assert_gt(_cfg.zr_pz2_air.a, 0.0, "the air is on")
	assert_gt(_cfg.zr_pz2_air.r + _cfg.zr_pz2_air.g + _cfg.zr_pz2_air.b, 0.5, "lit enough to read as air, not black")
	var src: String = FileAccess.get_file_as_string("res://scripts/city3d/city_netrun_lot.gd")
	assert_true(src.contains("n is CityWater"), "the sea is hidden under the lot")
	assert_true(src.contains("cfg.zr_pz2_air"), "the lot hands the air to the city")
	var v := CityView3D.new()
	v.set_lot_band(0.0, 0.0, Vector3.ZERO, Color(0, 0, 0, 0), _cfg.zr_pz2_air)  # no environment before the scene is built: a no-op
	v.free()


## Designer 2026-11-29 ("C"): the vault's big blue searchlight is removed; the vault keeps its ring and label.
func test_vault_beam_is_off() -> void:
	assert_false(_cfg.zr_b4_vault_beam_on, "no vault beam by default")
	var src: String = FileAccess.get_file_as_string("res://scripts/ui/b/netrun_b4_marks.gd")
	assert_true(src.contains("cfg.zr_b4_vault_beam_on and"), "the beam draw is gated by the switch")
