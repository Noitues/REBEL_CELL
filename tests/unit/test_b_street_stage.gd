extends GutTest
## S8a2: the netrun street on art's staged street (BStreetStage; A-127 zoom window, A-126 pick-B variant B). The
## segment grows with a pitch of at most 2 lots (16 lots for 8 layers, 20 for the HQ street's 10); the frame holds
## 3.5 layers; the current layer and its options are always in frame; only the current room and its options count
## toward the 6-room limit; rooms of one layer stack by story and layers run left to right on screen.

const SEEDS: Array[int] = [1, 2, 3, 7, 11]

var C: TakeoverContent = null
var cfg: CityConfig = null


func before_all() -> void:
	C = TakeoverContent.shared()
	cfg = CityView3D.CONFIG


func _street(seed: int, boss: bool) -> StreetState:
	return StreetGenerator.generate(seed, 2, StreetGenerator.options(C.lv("hqDepth") if boss else 0, boss), C)


func test_segment_grows_with_depth_at_two_lots_a_layer() -> void:
	assert_true(BStreetStage.PITCH_LOTS <= 2.0)
	assert_eq(BStreetStage.segment_lots(8), 16.0)
	assert_eq(BStreetStage.segment_lots(10), 20.0)
	assert_eq(BStreetStage.target_for(cfg, 10).half_len_lots, 10.0)
	assert_eq(_street(1, false).layers.size(), 8, "a site street is 8 layers")
	assert_eq(_street(1, true).layers.size(), 10, "the HQ street is 10 layers")


func test_frame_holds_three_and_a_half_layers() -> void:
	assert_almost_eq(BStreetStage.window_layers(cfg), 3.5, 0.1)


## Walks every street along its first option and checks each position: the current layer and the options' layer are
## in frame, the counted rooms are the current room and its options, at most 6, and every option is on screen.
func test_every_step_keeps_the_room_and_its_options_in_frame() -> void:
	var vs := Vector2(1280, 680)
	for boss in [false, true]:
		for seed in SEEDS:
			var s: StreetState = _street(seed, boss)
			var depth: int = s.layers.size()
			var t: CityZoomTarget = BStreetStage.target_for(cfg, depth)
			while true:
				var cur: int = BStreetStage.cur_layer(s)
				var focus: float = BStreetStage.focus_layer(cfg, depth, cur)
				if cur >= 0:
					assert_true(BStreetStage.in_window(cfg, cur, focus), "current layer %d in frame (seed %d)" % [cur, seed])
				var nx: Array[StreetNodeState] = s.next_nodes()
				if nx.is_empty():
					break
				var full: Array[int] = BStreetStage.counted(s)
				assert_true(full.size() <= BStreetStage.MAX_FULL_ROOMS, "at most 6 rooms count")
				assert_eq(full.size(), nx.size() + (1 if s.pos >= 0 else 0), "only the room and its options count")
				var cam: CityIsoCamera = BStreetStage.camera(cfg, t, depth, focus, vs)
				for n in nx:
					assert_true(BStreetStage.in_window(cfg, cur + 1, focus), "options' layer in frame")
					var r: Rect2 = BStreetStage.room_rect(cfg, cam, t, cur + 1, n.row, depth)
					assert_true(r.has_area() and Rect2(Vector2.ZERO, vs).encloses(r), "option %d on screen: %s" % [n.id, r])
				var go: StreetNodeState = nx[0]
				s.pos = go.id
				s.path.append(go.id)


func test_rooms_stack_by_story_and_layers_run_left_to_right() -> void:
	var s: StreetState = _street(2, false)
	var depth: int = s.layers.size()
	var t: CityZoomTarget = BStreetStage.target_for(cfg, depth)
	var cam: CityIsoCamera = BStreetStage.camera(cfg, t, depth, 1.5, Vector2(1280, 680))
	var a0: Rect2 = BStreetStage.room_rect(cfg, cam, t, 1, 0, depth)
	var a1: Rect2 = BStreetStage.room_rect(cfg, cam, t, 1, 1, depth)
	var b0: Rect2 = BStreetStage.room_rect(cfg, cam, t, 2, 0, depth)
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


func test_target_is_a_staged_run_of_its_layers() -> void:
	for depth in [8, 10]:
		var t: CityZoomTarget = BStreetStage.target_for(cfg, depth)
		assert_eq(t.layers, depth, "the target stages the whole street as one run (melts the occluders)")
		assert_eq(t.pitch_lots, BStreetStage.PITCH_LOTS)
