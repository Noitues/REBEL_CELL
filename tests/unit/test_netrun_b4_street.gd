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
