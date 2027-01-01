extends GutTest
## Art lane A (netrun street B4 "Down the wet street", designer pick A-169): the B4 street camera (a fixed slight high angle
## down the street that tracks the current layer), the scalable rain and haze, and the route marks' pure rules (room and link
## states, cut-off links omitted, the sticker sizes by state, no sticker overlap, the labels clear). Headless.

var C: TakeoverContent = null
var cfg: CityConfig = null


func before_all() -> void:
	C = TakeoverContent.shared()
	cfg = CityView3D.CONFIG


func _street(seed: int) -> StreetState:
	return StreetGenerator.generate(seed, 2, StreetGenerator.options(0, false), C)


## Walks `steps` rooms, always the first next room by id.
func _walk(s: StreetState, steps: int) -> void:
	for i in steps:
		var ids: Array = []
		for n in s.next_nodes():
			ids.append(n.id)
		IdSort.sort_ids(ids)
		s.pos = int(ids[0])
		s.path.append(s.pos)


## Every room a rect of its own (layers left to right, rows bottom to top).
func _rects(s: StreetState) -> Dictionary:
	var out: Dictionary = {}
	for li in s.layers.size():
		for n in s.layers[li]:
			var nd: StreetNodeState = n
			out[nd.id] = Rect2(Vector2(100 + li * 150, 600 - nd.row * 120), Vector2(60, 40))
	return out


func test_b4_camera_angle_is_fixed_and_tracks_the_layer() -> void:
	var mid := Vector2(10.5, 20.5)
	var look := Vector2(0, -1)
	var head := Vector2(1, 0)
	var vs := Vector2(1920, 1080)
	var c1: CityIsoCamera = BStreetStage.b4_cam(cfg, mid, look, head, mid, vs)
	var c2: CityIsoCamera = BStreetStage.b4_cam(cfg, mid, look, head, mid + head * 6.0, vs)
	assert_almost_eq(c1.pitch_deg, cfg.zr_b4_pitch_deg, 0.001, "the B4 pitch")
	assert_almost_eq(c1.yaw_deg, c2.yaw_deg, 0.001, "the angle never changes with the layer")
	assert_almost_eq(c1.fov_deg, cfg.zr_b4_fov_h_deg, 0.001, "the 30 mm lens")
	var d: Vector3 = c2.target - c1.target
	var hw: Vector3 = CityIsoCamera.lot_to_world(cfg, mid + head) - CityIsoCamera.lot_to_world(cfg, mid)
	assert_gt(d.dot(hw), 0.0, "the aim moves on along the street with the tracked layer")
	# the view looks partly along the heading (the later layers recede): its forward has a share along the run
	var f: Vector3 = c1.forward()
	assert_gt(Vector2(f.x, f.z).normalized().dot(Vector2(hw.x, hw.z).normalized()), 0.2, "the camera looks down the street")


func test_b4_rain_and_haze_scale() -> void:
	var p: Dictionary = CityNetrunPlate.b4_post(cfg)
	for k: String in ["aaa_rain0b", "aaa_rain1b", "aaa_rain2b"]:
		assert_almost_eq((p[k] as Vector3).x, (cfg.zr_b4_post[k] as Vector3).x * cfg.zr_b4_rain_k, 0.0001, "%s scales by rain_k" % k)
	assert_almost_eq((p["zr_fog"] as Vector4).z, (cfg.zr_b4_post["zr_fog"] as Vector4).z * cfg.zr_b4_haze_k, 0.0001, "the haze clamp scales by haze_k")
	var low := cfg.duplicate() as CityConfig
	low.zr_b4_rain_k = 0.0
	low.zr_b4_haze_k = 0.0
	var q: Dictionary = CityNetrunPlate.b4_post(low)
	assert_eq((q["aaa_rain1b"] as Vector3).x, 0.0, "rain off at 0")
	assert_eq((q["zr_fog"] as Vector4).z, 0.0, "haze off at 0")
	assert_eq((cfg.zr_b4_post["aaa_rain1b"] as Vector3).x, (low.zr_b4_post["aaa_rain1b"] as Vector3).x, "the config itself is never changed")


func test_street_rain_is_short_and_near_vertical() -> void:
	## PTB1 NR15: the street camera's rain: counts and lengths are not scaled by rain_k, streaks are short, the slant small.
	var low := cfg.duplicate() as CityConfig
	low.zr_b4_rain_k = 0.0
	var q: Dictionary = CityNetrunPlate.b4_post(low)
	assert_eq((q["aaa_rain2"] as Vector3), (cfg.zr_b4_post["aaa_rain2"] as Vector3), "the length row stays with rain off")
	assert_lt((q["aaa_rain2"] as Vector3).z, 40.0, "the big layer's streaks are short")
	assert_lt((q["aaa_rain1"] as Vector3).z, 20.0)
	assert_lt(absf((q["aaa_rain_fall"] as Vector2).y), 0.05, "near vertical")


func test_room_states_follow_the_route() -> void:
	var s: StreetState = _street(2)
	_walk(s, 3)
	var reach: Dictionary = BStreetStage.reach(s)
	var nx: Array[StreetNodeState] = s.next_nodes()
	var hover: int = nx[0].id
	for id in s.path:
		assert_eq(NetrunB4Marks.state_of(s, int(id), reach, hover), NetrunStreetInk.STATE_WALKED, "the path is walked")
	assert_eq(NetrunB4Marks.state_of(s, hover, reach, hover), NetrunStreetInk.STATE_HOVERED, "the hovered option")
	for n in nx:
		if n.id != hover:
			assert_eq(NetrunB4Marks.state_of(s, n.id, reach, hover), NetrunStreetInk.STATE_NEXT, "the other options are next")
	for n in s.nodes():
		var st: StringName = NetrunB4Marks.state_of(s, n.id, reach, hover)
		if not s.path.has(n.id) and not reach.has(n.id):
			assert_eq(st, NetrunStreetInk.STATE_CUT, "a room the run can no longer reach is cut off")


func test_links_cut_off_omitted_and_loudest_last() -> void:
	var s: StreetState = _street(2)
	_walk(s, 3)
	var reach: Dictionary = BStreetStage.reach(s)
	var hover: int = s.next_nodes()[0].id
	var m: Dictionary = NetrunB4Marks.marks_of(cfg, s, _rects(s), hover)
	var links: Array = m["links"]
	assert_gt(links.size(), 0, "links are drawn")
	var rank := {NetrunStreetInk.STATE_AHEAD: 0, NetrunStreetInk.STATE_NEXT: 1, NetrunStreetInk.STATE_WALKED: 2, NetrunStreetInk.STATE_HOVERED: 3}
	var last := -1
	for e: Dictionary in links:
		assert_ne(StringName(e["state"]), NetrunStreetInk.STATE_CUT, "no cut-off link is drawn")
		assert_true(rank.has(StringName(e["state"])), "a known link state")
		assert_true(int(rank[StringName(e["state"])]) >= last, "links in draw order (the loudest last)")
		last = int(rank[StringName(e["state"])])
	# a link out of a cut-off room is omitted
	for n in s.nodes():
		if not s.path.has(n.id) and not reach.has(n.id):
			for l in n.links:
				assert_eq(NetrunB4Marks.link_state(s, n.id, int(l), reach, hover), &"", "cut-off links are omitted")
	# the hovered room's onward links are pink
	var hn: StreetNodeState = s.node(hover)
	for l in hn.links:
		assert_eq(NetrunB4Marks.link_state(s, hover, int(l), reach, hover), NetrunStreetInk.STATE_HOVERED, "hovered onward is pink")
	assert_eq(NetrunB4Marks.link_state(s, s.pos, hover, reach, hover), NetrunStreetInk.STATE_NEXT, "you to the hovered room stays orange")
	assert_true(m.has("you"), "YOU is labelled")
	assert_true(m.has("jack_in"), "JACK IN is labelled")


func test_marks_are_deterministic() -> void:
	var s: StreetState = _street(3)
	_walk(s, 2)
	var a: Dictionary = NetrunB4Marks.marks_of(cfg, s, _rects(s), -1)
	var b: Dictionary = NetrunB4Marks.marks_of(cfg, s, _rects(s), -1)
	assert_eq(str(a), str(b), "same street, same marks")


func test_sticker_sizes_by_state_and_curve() -> void:
	assert_eq(NetrunB4Marks.sticker_px(cfg, Rect2(0, 0, 4, 4)), cfg.zr_b4_sticker_min_px, "a far room keeps the minimum sticker")
	assert_eq(NetrunB4Marks.sticker_px(cfg, Rect2(0, 0, 900, 900)), cfg.zr_b4_sticker_max_px, "a near room is capped")
	var r := Rect2(10, 20, 60, 40)
	var full: float = NetrunB4Marks.sticker_px(cfg, r, NetrunStreetInk.STATE_NEXT)
	for st: StringName in [NetrunStreetInk.STATE_WALKED, NetrunStreetInk.STATE_HOVERED]:
		assert_eq(NetrunB4Marks.sticker_px(cfg, r, st), full, "%s keeps the full size" % st)
	for st: StringName in [NetrunStreetInk.STATE_AHEAD, NetrunStreetInk.STATE_CUT]:
		assert_almost_eq(NetrunB4Marks.sticker_px(cfg, r, st), full * cfg.zr_b4_small_k, 0.001, "%s is smaller" % st)
	assert_lt(cfg.zr_b4_small_k, 0.75, "ahead and cut off clearly smaller")
	var pts: PackedVector2Array = NetrunB4Marks.curve(cfg, Vector2(0, 100), Vector2(200, 100))
	assert_eq(pts[0], Vector2(0, 100), "the curve starts at the room")
	assert_eq(pts[pts.size() - 1], Vector2(200, 100), "and ends at the next")
	assert_lt(pts[pts.size() / 2].y, 100.0, "bowed up")


func test_room_picture_is_the_kinds_still() -> void:
	const VIEW := preload("res://scripts/ui/b/b_street_view.gd")
	assert_eq(VIEW.picture_path(StreetNodeState.T_RACK, &"solace"), NodeBackdrop.path_for("rack", &"solace"), "a rack in Solace land")
	assert_eq(VIEW.picture_path(StreetNodeState.T_BOSS, &"meridian"), NodeBackdrop.path_for("rack", &"meridian"), "the final rack")
	assert_eq(VIEW.picture_path(StreetNodeState.T_FIGHT, &""), NodeBackdrop.path_for("fight", VIEW.PICTURE_CORP), "no territory: the fallback")
	assert_eq(VIEW.picture_path(StreetNodeState.T_EVENT, &"nowhere"), VIEW.picture_path(StreetNodeState.T_EVENT, &"nowhere"), "deterministic")
	for t: String in [StreetNodeState.T_FIGHT, StreetNodeState.T_ELITE, StreetNodeState.T_EVENT, StreetNodeState.T_SHOP, StreetNodeState.T_RACK]:
		assert_ne(VIEW.picture_path(t, &""), "", "%s has a still" % t)


func test_stickers_never_pile_up() -> void:
	# a cluster: six rooms on one spot (the far layers bunched by perspective)
	var rooms: Array = []
	var r := Rect2(Vector2(900, 300), Vector2(20, 12))
	for i in 6:
		rooms.append({"id": 80 + i, "rect": r, "state": NetrunStreetInk.STATE_AHEAD, "layer": 6})
	var at: Dictionary = NetrunB4Marks.place_stickers(cfg, rooms)
	var f: float = NetrunB4Marks.footprint(cfg, rooms[0])
	var ids: Array = at.keys()
	IdSort.sort_ids(ids)
	for a in ids:
		for b in ids:
			if int(a) < int(b):
				assert_false(NetrunB4Marks.foot_rect(at[a], f).intersects(NetrunB4Marks.foot_rect(at[b], f)),
					"stickers %d and %d do not overlap" % [a, b])
	assert_eq(at[80], NetrunB4Marks.sticker_at(cfg, r, NetrunStreetInk.STATE_AHEAD), "the lowest id keeps its own spot")
	assert_eq(str(at), str(NetrunB4Marks.place_stickers(cfg, rooms.duplicate())), "deterministic")


## The seed-7 mid-run street as captured (netrun_b4 r2/r3: path [11, 21, 31], room 41 hovered): every room's id,
## projected rect (view px), state, layer and vault flag, the view's safe rect and the road ticks' points.
const R2_SAFE := Rect2(16.0, 100.0, 901.0, 536.0)
const R2_ROOMS: Array = [
	{"id": 11, "rect": Rect2(256.7, 371.6, 60.3, 66.0), "state": &"walked", "layer": 0, "vault": false},
	{"id": 12, "rect": Rect2(198.1, 383.4, 58.1, 66.0), "state": &"cut", "layer": 0, "vault": false},
	{"id": 21, "rect": Rect2(372.6, 326.8, 54.5, 65.6), "state": &"walked", "layer": 1, "vault": false},
	{"id": 22, "rect": Rect2(473.9, 547.5, 47.9, 52.5), "state": &"cut", "layer": 1, "vault": false},
	{"id": 31, "rect": Rect2(428.4, 313.8, 49.1, 62.6), "state": &"walked", "layer": 2, "vault": false},
	{"id": 32, "rect": Rect2(375.4, 307.5, 51.4, 64.9), "state": &"cut", "layer": 2, "vault": false},
	{"id": 33, "rect": Rect2(510.4, 403.4, 41.3, 48.2), "state": &"cut", "layer": 2, "vault": false},
	{"id": 41, "rect": Rect2(662.0, 481.1, 40.0, 46.3), "state": &"hovered", "layer": 3, "vault": false, "kind": "elite"},
	{"id": 42, "rect": Rect2(596.9, 381.1, 40.0, 45.4), "state": &"cut", "layer": 3, "vault": false},
	{"id": 43, "rect": Rect2(555.4, 391.9, 40.0, 46.8), "state": &"cut", "layer": 3, "vault": false},
	{"id": 51, "rect": Rect2(676.9, 232.8, 41.3, 50.2), "state": &"ahead", "layer": 4, "vault": false},
	{"id": 52, "rect": Rect2(672.3, 361.4, 40.0, 42.9), "state": &"ahead", "layer": 4, "vault": false},
	{"id": 53, "rect": Rect2(700.6, 467.2, 40.0, 45.0), "state": &"cut", "layer": 4, "vault": false},
	{"id": 61, "rect": Rect2(743.1, 193.0, 40.0, 46.8), "state": &"ahead", "layer": 5, "vault": false},
	{"id": 62, "rect": Rect2(766.6, 187.7, 41.6, 45.6), "state": &"ahead", "layer": 5, "vault": false},
	{"id": 63, "rect": Rect2(677.2, 217.5, 41.2, 49.7), "state": &"ahead", "layer": 5, "vault": false},
	{"id": 64, "rect": Rect2(739.2, 344.0, 40.0, 40.6), "state": &"ahead", "layer": 5, "vault": false},
	{"id": 71, "rect": Rect2(781.3, 172.2, 53.1, 46.4), "state": &"ahead", "layer": 6, "vault": false},
	{"id": 72, "rect": Rect2(743.0, 178.6, 40.3, 46.3), "state": &"ahead", "layer": 6, "vault": false},
	{"id": 73, "rect": Rect2(860.9, 409.6, 40.0, 39.3), "state": &"ahead", "layer": 6, "vault": false},
	{"id": 81, "rect": Rect2(855.3, 151.1, 40.0, 41.4), "state": &"ahead", "layer": 7, "vault": true},
]
const R2_TICKS: Array = [
	{"p": Vector2(293.4, 445.3), "layer": 1},
	{"p": Vector2(430.2, 411.5), "layer": 2},
	{"p": Vector2(481.9, 398.8), "layer": 3},
	{"p": Vector2(603.0, 368.9), "layer": 4},
	{"p": Vector2(692.8, 346.8), "layer": 5},
	{"p": Vector2(775.9, 326.3), "layer": 6},
	{"p": Vector2(820.3, 315.3), "layer": 7},
	{"p": Vector2(899.1, 295.9), "layer": 8},
]


func test_r2_state_stickers_never_overlap() -> void:
	var at: Dictionary = NetrunB4Marks.place_stickers(cfg, R2_ROOMS, R2_SAFE)
	var feet: Dictionary = {}
	for rm: Dictionary in R2_ROOMS:
		feet[int(rm["id"])] = NetrunB4Marks.foot_rect(at[int(rm["id"])], NetrunB4Marks.footprint(cfg, rm))
		assert_true(R2_SAFE.encloses(feet[int(rm["id"])]), "room %d's sticker stays inside the safe rect" % int(rm["id"]))
	var ids: Array = feet.keys()
	IdSort.sort_ids(ids)
	for a in ids:
		for b in ids:
			if int(a) < int(b):
				assert_false((feet[a] as Rect2).intersects(feet[b]), "stickers %d and %d do not overlap" % [a, b])
	assert_eq(str(at), str(NetrunB4Marks.place_stickers(cfg, R2_ROOMS.duplicate(), R2_SAFE)), "deterministic")


func test_r2_state_vault_label_tags_and_ticks_clear() -> void:
	var reserved: Dictionary = {}
	var at: Dictionary = NetrunB4Marks.place_stickers(cfg, R2_ROOMS, R2_SAFE, reserved)
	var rooms: Array = []
	var feet: Array[Rect2] = []
	var vault: Dictionary = {}
	for src: Dictionary in R2_ROOMS:
		var rm: Dictionary = src.duplicate()
		rm["at"] = at[int(rm["id"])]
		rm["fp"] = NetrunB4Marks.footprint(cfg, rm)
		rooms.append(rm)
		feet.append(NetrunB4Marks.foot_rect(rm["at"], rm["fp"]))
		if bool(rm["vault"]):
			vault = rm
	var vl: Rect2 = reserved["vault_label"]
	assert_true(R2_SAFE.encloses(vl), "THE VAULT stays inside the safe rect")
	for fr: Rect2 in feet:
		assert_false(vl.intersects(fr), "THE VAULT clears every sticker")
	var vfoot: Rect2 = NetrunB4Marks.foot_rect(vault["at"], vault["fp"])
	assert_true(vl.grow(cfg.zr_b4_sticker_gap_px * 2.0 + 1.0).intersects(vfoot), "THE VAULT sits right beside the vault's ring")
	var tags: Array = reserved.get("tags", [])
	assert_eq(tags.size(), 1, "one type tag: the hovered option (the run has one way on)")
	assert_eq(String(tags[0]["word"]), BWords.node_word(StreetNodeState.T_ELITE), "the hovered room's type")
	for fr: Rect2 in feet:
		assert_false((tags[0]["rect"] as Rect2).intersects(fr), "the tag clears every sticker")
	assert_false((tags[0]["rect"] as Rect2).intersects(vl), "the tag clears THE VAULT")
	var ticks: Array[Dictionary] = NetrunB4Marks.clear_ticks(cfg, R2_TICKS, {"rooms": rooms, "vault_label": vl, "tags": tags})
	assert_eq(ticks.size(), R2_TICKS.size(), "every tick kept")
	var labels: Array[Rect2] = []
	for t: Dictionary in ticks:
		var lr: Rect2 = t["label"]
		for fr: Rect2 in feet:
			assert_false(lr.intersects(fr), "L%d clears every sticker" % int(t["layer"]))
		assert_false(lr.intersects(vl), "L%d clears THE VAULT" % int(t["layer"]))
		for o: Rect2 in labels:
			assert_false(lr.intersects(o), "L%d clears the other L labels" % int(t["layer"]))
		labels.append(lr)
