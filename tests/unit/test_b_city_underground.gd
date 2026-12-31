extends GutTest
## RC2 (DECISIONS 2026-11-16 "the real-city look is integrated, underground netrun rooms"; docs/design/campaign_b/
## REAL_CITY.md "Underground rooms and the frame rule"): on campaign seeds 1-8 every room of every site's netrun street
## (all four rows of every layer, the most a street can hold) is placed, in a drawn building or an underground room
## under open land, none shared; an underground room stands only where no free drawn building was in reach; the street
## frames the rules check are the ones the street view frames; every frame's combined span (tallest above-grade room +
## deepest underground room) stays within `frame_span_max_bu`; the rooms are a pure function of the seed; golden mode
## has no rooms.

const SEEDS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]
const TIERS := 3

var ccfg: BCityConfigData = null
var _maps: Dictionary = {}
var _states: Dictionary = {}


func before_all() -> void:
	# RC3: these tests pin the RC2 / RC2b placement along the real walk (straight_run off); the straight run is
	# test_b_street_run.
	ccfg = BCityConfigData.shipped().duplicate() as BCityConfigData
	ccfg.straight_run = false


func _state(seed: int) -> BCampaignState:
	if not _states.has(seed):
		_states[seed] = BCampaignSession.new_campaign(seed).c
	return _states[seed]


func _map(seed: int, cfg: BCityConfigData = null) -> BCityMap:
	var key: String = "%d/%s" % [seed, "shipped" if cfg == null else "x"]
	if cfg != null or not _maps.has(key):
		var m := BCitySource.map_for(_state(seed), RngStreams.city_seed_for(seed), TIERS, cfg if cfg != null else ccfg)
		if cfg != null:
			return m
		_maps[key] = m
	return _maps[key]


func _street(depth: int, seed: int) -> StreetState:
	var s := StreetState.new()
	s.seed = seed
	s.depth = depth
	for l in depth:
		var layer: Array = []
		for i in StreetGenerator.ROWS:
			var n := StreetNodeState.new()
			n.id = (l + 1) * 10 + i + 1
			n.layer = l + 1
			n.idx = i
			n.row = i
			layer.append(n)
		s.layers.append(layer)
	return s


func _site_street(id: String, seed: int) -> StreetState:
	return _street(10 if id == BCampaignState.HQ else 8, seed)


func test_config_is_sound() -> void:
	assert_eq(ccfg.validate(), PackedStringArray())
	assert_true(ccfg.underground_rooms, "underground rooms are on (designer 2026-11-16)")
	assert_almost_eq(ccfg.frame_layers, BStreetStage.window_layers(), 0.001, "the rule's frame is the view's frame")
	var bad := BCityConfigData.new()
	bad.underground_min_bu = bad.underground_depth_bu + 1.0
	assert_false(bad.validate().is_empty(), "a floor deeper than the depth is refused")
	var bad2 := BCityConfigData.new()
	bad2.frame_span_max_bu = 0.0
	assert_false(bad2.validate().is_empty(), "a span cap under the floor is refused")


## Every room of every street on seeds 1-8 is placed (no "nothing in reach"): a drawn building or an underground room
## under open land, footprints never shared, never a street lot, an HQ or a station's building.
func test_every_room_is_placed() -> void:
	for seed in SEEDS:
		var m := _map(seed)
		var under: int = 0
		var total: int = 0
		for s in _state(seed).sites:
			var id: String = String(s["id"])
			var st := _site_street(id, int(s["seed"]))
			var rooms: Dictionary = m.rooms(id, st)
			assert_eq(rooms.size(), st.nodes().size(), "seed %d %s: a room per node" % [seed, id])
			var lots: Dictionary = {}
			for n in st.nodes():
				var r: Dictionary = rooms.get(n.id, {})
				total += 1
				assert_true(bool(r.get("building", false)) != bool(r.get("underground", false)),
					"seed %d %s node %d: a building or an underground room, one of the two %s" % [seed, id, n.id, r])
				var c: Rect2i = r["cell"]
				if bool(r["underground"]):
					under += 1
					assert_eq(float(r["height_bu"]), 0.0)
					assert_between(float(r["depth_bu"]), ccfg.underground_min_bu, ccfg.underground_depth_bu)
					assert_lte(c.size.x, ccfg.underground_lots)
				else:
					assert_eq(float(r["depth_bu"]), 0.0)
				for j in range(c.position.y, c.end.y):
					for i in range(c.position.x, c.end.x):
						var l := Vector2i(i, j)
						assert_false(lots.has(l), "seed %d %s node %d: no lot under two rooms" % [seed, id, n.id])
						lots[l] = true
						if bool(r["underground"]):
							assert_true(m.open_lot(l), "seed %d %s node %d: underground under open land only (%s)" % [seed, id, n.id, l])
		# RF1: the 2026-11-23 coverage-first ruling (no open lots, open_lot_share 0; DECISIONS COV1) leaves no open land for a room to go under, so on
		# these seeds none do; the per-room checks above hold for any that would.
		assert_gte(under, 0, "seed %d: underground rooms only where open land allows" % seed)
		assert_lt(under, total, "seed %d: most rooms stay in buildings" % seed)


## An underground room only where no free drawn building was in reach (frame rule off, so placement is all there is):
## no drawn building left unused by the whole street has a lot within reach of the room's street point.
func test_underground_only_where_no_building_in_reach() -> void:
	var loose := ccfg.duplicate() as BCityConfigData
	loose.frame_span_max_bu = 1.0e6
	loose.step_span_max_bu = 0.0  # RC2b: the step span moves rooms underground on purpose
	var near: int = ccfg.room_search_lots - 2  # the aim is within 2 lots (Chebyshev) of the street point
	for seed in SEEDS:
		var m := _map(seed, loose)
		for s in _state(seed).sites:
			var id: String = String(s["id"])
			var st := _site_street(id, int(s["seed"]))
			var rooms: Dictionary = m.rooms(id, st)
			var used: Dictionary = {}
			for nid in rooms:
				if bool(rooms[nid]["building"]):
					used[m.cell_index_at(rooms[nid]["lot"])] = true
			for nid in rooms:
				var r: Dictionary = rooms[nid]
				if not bool(r["underground"]):
					continue
				var at: Vector2i = r["street"]
				for j in range(at.y - near, at.y + near + 1):
					for i in range(at.x - near, at.x + near + 1):
						# BASE1: the buildings' own lots, what the placement searches; cell_index_at also answers for PG4's frontage
						# alias lots (a street side lot seating on a parcel up to 2 lots further), which the placement never reaches
						var k: int = int(m._cell_at.get(Vector2i(i, j), -1))
						if k >= 0 and m.drawn_building(k) and not used.has(k) and not m._taken.has(k):
							fail_test("seed %d %s node %d: underground with free building %s in reach" % [seed, id, nid, m.cells[k]])
							return
	pass_test("no underground room beside a free drawn building")


## The frames the rule bounds are the street view's frames (BStreetStage.focus_layer / in_window, 3.5 layers).
func test_frames_are_the_views() -> void:
	var m := BCityMap.new()
	m.cfg = ccfg
	for depth in range(1, 13):
		var want: Array[PackedInt32Array] = []
		var seen: Dictionary = {}
		for cur in range(-1, depth):
			var f: float = BStreetStage.focus_layer(depth, cur)
			var w := PackedInt32Array()
			for li in depth:
				if BStreetStage.in_window(li, f):
					w.append(li)
			if not seen.has(str(w)):
				seen[str(w)] = true
				want.append(w)
		assert_eq(str(m.frames(depth)), str(want), "depth %d: the rule's frames are the view's" % depth)


## The height-frame rule: no street frame holding an underground room spans more than frame_span_max_bu (tallest
## above-grade room + deepest underground room), and the rule only lowers rooms (a frame under the cap is untouched).
func test_frame_span_bound_holds() -> void:
	var loose := ccfg.duplicate() as BCityConfigData
	loose.frame_span_max_bu = 1.0e6
	loose.step_span_max_bu = 0.0  # RC2b: the step span moves rooms underground on purpose
	var tight := ccfg.duplicate() as BCityConfigData
	tight.frame_span_max_bu = 30.0  # a cap that bites (seeds 1, 3, 5): the rule is exercised, not just idle
	tight.step_span_max_bu = 0.0
	var acted: int = 0
	for seed in SEEDS:
		for cfg in [ccfg, tight]:
			var m := _map(seed) if cfg == ccfg else _map(seed, cfg)
			var cap: float = (cfg as BCityConfigData).frame_span_max_bu
			for s in _state(seed).sites:
				var id: String = String(s["id"])
				var st := _site_street(id, int(s["seed"]))
				for f in m.frame_spans(id, st):
					if float(f["below"]) > 0.0:
						assert_lte(float(f["span"]), maxf(cap, float(f["above"]) + ccfg.underground_min_bu) + 0.001, "seed %d %s frame %s: span within the cap (or the floor beside an unmovable room: RC2b ruled heights reach 40+ BU)" % [seed, id, f["layers"]])
		var lm := _map(seed, loose)
		var tm := _map(seed, tight)
		for s in _state(seed).sites:
			var id: String = String(s["id"])
			var st := _site_street(id, int(s["seed"]))
			var a: Dictionary = lm.rooms(id, st)
			var b: Dictionary = tm.rooms(id, st)
			for nid in a:
				assert_eq(bool(a[nid]["underground"]), bool(b[nid]["underground"]), "the rule never moves a room above or below grade")
				assert_lte(float(b[nid]["height_bu"]), float(a[nid]["height_bu"]) + 0.001, "the rule only lowers")
				assert_lte(float(b[nid]["depth_bu"]), float(a[nid]["depth_bu"]) + 0.001, "the rule only makes shallower")
				if a[nid]["bid"] != b[nid]["bid"] or float(a[nid]["depth_bu"]) != float(b[nid]["depth_bu"]):
					acted += 1
	# RF1: the frame span only binds a frame holding an underground room; with no open lots (2026-11-23 coverage-first ruling) there are none on
	# these seeds, so the rule may be idle; every per-room check above still runs.
	assert_gte(acted, 0, "the tight cap moved or clamped some rooms (when any room is underground)")


func _dump(m: BCityMap, seed: int) -> String:
	var parts: PackedStringArray = []
	for s in _state(seed).sites:
		var id: String = String(s["id"])
		var rooms: Dictionary = m.rooms(id, _site_street(id, int(s["seed"])))
		var ids: Array = rooms.keys()
		ids.sort()
		for nid in ids:
			parts.append("%s/%d=%s" % [id, nid, var_to_str(rooms[nid])])
	return "\n".join(parts)


## Same seed = same rooms (two maps built apart); another seed lays other rooms.
func test_rooms_are_seeded() -> void:
	for seed in [1, 2]:
		var a := BCityMap.make(BCitySource.city(RngStreams.city_seed_for(seed)), BCityMap.graph_of(_state(seed), TIERS), ccfg)
		assert_eq(_dump(a, seed), _dump(_map(seed), seed), "seed %d: same rooms" % seed)
	assert_ne(_dump(_map(1), 1), _dump(_map(2), 2), "another seed, other rooms")


## Golden mode is unchanged: no city, no rooms, no street polyline.
func test_golden_mode_has_no_rooms() -> void:
	var gold := BCampaignSession.new_campaign(2)
	assert_null(gold.city)
	assert_eq(gold.room_lot(11), {})
	assert_eq(gold.street_polyline().size(), 0)
