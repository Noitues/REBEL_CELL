extends GutTest
## RC1b: the netrun street on the real city (BStreetStage; designer 2026-11-16 "No staged streets ... Nothing faked";
## A-127 zoom window, pick-B variant B). The frame holds 3.5 layers; the camera frames the campaign's real netrun street
## (BCityMap.street_polyline) with every room on its real building (BCityMap.room_lot); at every step the current room
## and its options are on screen inside the safe rect; the street's stretch in frame runs left to right; only the current
## room and its options count toward the 6-room limit. Golden mode draws the web as a flat diagram.

const SEEDS: Array[int] = [1, 2]
const VS := Vector2(1280, 680)
const SAFE := Rect2(16, 100, 1248, 514)

var C: TakeoverContent = null
var cfg: CityConfig = null
var _maps: Dictionary = {}


func before_all() -> void:
	C = TakeoverContent.shared()
	cfg = CityView3D.CONFIG


func _street(seed: int, boss: bool) -> StreetState:
	return StreetGenerator.generate(seed, 2, StreetGenerator.options(C.lv("hqDepth") if boss else 0, boss), C)


func _map(seed: int) -> Array:
	if not _maps.has(seed):
		var st: BCampaignState = BCampaignSession.new_campaign(seed).c
		_maps[seed] = [BCitySource.map_for(st, CampaignRules.city_seed_for(seed), BCampaignSession.TIERS), st]
	return _maps[seed]


func _rooms(m: BCityMap, id: String, s: StreetState) -> Dictionary:
	var out: Dictionary = {}
	for n in s.nodes():
		out[n.id] = m.room_lot(id, s, n.id)
	return out


func test_frame_holds_three_and_a_half_layers() -> void:
	assert_almost_eq(BStreetStage.window_layers(), 3.5, 0.01)
	assert_eq(_street(1, false).layers.size(), 8, "a site street is 8 layers")
	assert_eq(_street(1, true).layers.size(), 10, "the HQ street is 10 layers")


## The layers stand along the real street as BCityMap.rooms stands them: layer l at (l + 0.5) / D.
func test_layer_points_follow_the_real_street() -> void:
	var m: BCityMap = _map(1)[0]
	var poly: PackedVector2Array = m.street_polyline("A1", 8)
	assert_gt(poly.size(), 8)
	for li in 8:
		var i: int = roundi((li + 0.5) / 8.0 * (poly.size() - 1))
		assert_lte(BStreetStage.layer_point(poly, li, 8).distance_to(poly[i]), 1.0, "layer %d on the street" % li)
	assert_eq(BStreetStage.layer_point(poly, 99.0, 8), poly[poly.size() - 1], "clamped to the street's end")


## Walks an 8-layer site street and the 10-layer HQ street of each seed along their first options: the current layer
## and the options' layer are in the window, the counted rooms are the current room and its options (at most 6), and
## every option's marker is on screen inside the safe rect, on its real building.
func test_every_step_keeps_the_room_and_its_options_in_frame() -> void:
	for seed in SEEDS:
		var mm: Array = _map(seed)
		var m: BCityMap = mm[0]
		var st: BCampaignState = mm[1]
		for site in [st.sites[0], st.site(BCampaignState.HQ)]:
			var id: String = String(site["id"])
			var boss: bool = id == BCampaignState.HQ
			var s: StreetState = _street(int(site["seed"]), boss)
			var depth: int = s.layers.size()
			var poly: PackedVector2Array = m.street_polyline(id, depth)
			var rooms: Dictionary = _rooms(m, id, s)
			while true:
				var cur: int = BStreetStage.cur_layer(s)
				var focus: float = BStreetStage.focus_layer(depth, cur)
				if cur >= 0:
					assert_true(BStreetStage.in_window(cur, focus), "current layer %d in frame (seed %d %s)" % [cur, seed, id])
				var nx: Array[StreetNodeState] = s.next_nodes()
				if nx.is_empty():
					break
				var full: Array[int] = BStreetStage.counted(s)
				assert_true(full.size() <= BStreetStage.MAX_FULL_ROOMS, "at most 6 rooms count")
				assert_eq(full.size(), nx.size() + (1 if s.pos >= 0 else 0), "only the room and its options count")
				var cam: CityIsoCamera = BStreetStage.city_camera(cfg, poly, s, rooms, focus, VS, SAFE)
				assert_true(BStreetStage.in_window(cur + 1, focus), "options' layer in frame")
				for n in nx:
					var rec: Dictionary = rooms[n.id]
					var r: Rect2 = BStreetStage.city_room_rect(cfg, cam, rec)
					assert_true(r.has_area() and SAFE.grow(2.0).encloses(r), "seed %d %s option %d in the safe rect: %s" % [seed, id, n.id, r])
					var fp: PackedVector2Array = BStreetStage.footprint(cfg, cam, rec)
					assert_eq(fp.size(), 4, "its real building's footprint projects")
				var go: StreetNodeState = nx[0]
				s.pos = go.id
				s.path.append(go.id)


## The camera turns so the street's stretch in frame runs left to right on screen.
func test_street_runs_left_to_right() -> void:
	var mm: Array = _map(2)
	var m: BCityMap = mm[0]
	var id: String = String((mm[1] as BCampaignState).sites[0]["id"])
	var s: StreetState = _street(3, false)
	var poly: PackedVector2Array = m.street_polyline(id, 8)
	var rooms: Dictionary = _rooms(m, id, s)
	for focus in [1.25, 3.0, 5.75]:
		var cam: CityIsoCamera = BStreetStage.city_camera(cfg, poly, s, rooms, focus, VS, SAFE)
		var a: Vector2 = cam.project(CityIsoCamera.lot_to_world(cfg, BStreetStage.layer_point(poly, focus - 1.5, 8)))
		var b: Vector2 = cam.project(CityIsoCamera.lot_to_world(cfg, BStreetStage.layer_point(poly, focus + 1.5, 8)))
		assert_gt(b.x, a.x, "focus %.2f: the street ahead is to the right" % focus)


## Golden mode (no city): the web as a diagram, stories bottom to top, layers left to right.
func test_schematic_stacks_by_story_and_runs_left_to_right() -> void:
	var a0: Rect2 = BStreetStage.schematic_rect(SAFE, 1, 0, 1.5)
	var a1: Rect2 = BStreetStage.schematic_rect(SAFE, 1, 1, 1.5)
	var b0: Rect2 = BStreetStage.schematic_rect(SAFE, 2, 0, 1.5)
	assert_lt(a1.position.y, a0.position.y, "a higher story is higher on screen")
	assert_false(a1.intersects(a0), "stories do not overlap")
	assert_gt(b0.position.x, a0.end.x, "the next layer is to the right")


func test_ring_states() -> void:
	var s: StreetState = _street(3, false)
	var r0: Dictionary = BStreetStage.reach(s)
	assert_eq(r0.size(), s.nodes().size(), "before the first step every room is ahead")
	var go: StreetNodeState = s.next_nodes()[0]
	s.pos = go.id
	s.path.append(go.id)
	var r: Dictionary = BStreetStage.reach(s)
	assert_eq(BStreetStage.ring(s, go.id, r), BStreetStage.Ring.YOU)
	for n in s.next_nodes():
		assert_eq(BStreetStage.ring(s, n.id, r), BStreetStage.Ring.NEXT)
	for n in s.layers[0]:
		if (n as StreetNodeState).id != go.id:
			assert_eq(BStreetStage.ring(s, (n as StreetNodeState).id, r), BStreetStage.Ring.CUT, "a skipped first-layer room is cut off")
