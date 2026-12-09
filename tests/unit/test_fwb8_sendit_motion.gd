extends GutTest
## FWB8 (B3c): the SEND IT playback timeline against the kit's sendit_motion.json (the generator's sample turn: 24 steps, 5 camera
## tracks, tween values at every 1/60 s tick). The turn is the kit's loaded turn on the rules port (test_fwb7_pen.kit_fight), resolved
## by the core with the trace on; FwSenditPlayback turns its events into the timeline. Times within tolerances.time_s, values within
## value_abs (px fields within px_abs). A test on the timeline data, not pixels.

const Pen := preload("res://tests/unit/test_fwb7_pen.gd")
const MOTION := "res://tools/fw_lab/kit/sendit_motion.json"

var _spec: Dictionary = {}
var _pb: FwSenditPlayback = null


func before_all() -> void:
	_spec = JSON.parse_string(FileAccess.get_file_as_string(MOTION))
	_pb = kit_playback()


## The kit turn's playback (the motion test and the capture use it).
static func kit_playback() -> FwSenditPlayback:
	var c: FwContent = FwContent.shared()
	var s: FwState = Pen.kit_fight(c)
	var s0: FwState = s.copy()
	s.tracing = true
	var turn: Dictionary = FwResolver.end_turn(s, c)
	s.tracing = false
	return FwSenditPlayback.of_turn(s0, turn["events"], s.trace, s, c)


func _tol(field: String) -> float:
	var t: Dictionary = _spec["tolerances"]
	return float(t["px_abs"]) if FwSenditTimeline.PX_FIELDS.has(field) else float(t["value_abs"])


func _same_time(a: Variant, b: Variant) -> bool:
	if a == null or b == null:
		return a == null and b == null
	return absf(float(a) - float(b)) <= float(_spec["tolerances"]["time_s"])


func test_trace_ends_on_the_core_board() -> void:
	var c: FwContent = FwContent.shared()
	var s: FwState = Pen.kit_fight(c)
	var plain: FwState = s.copy()
	s.tracing = true
	var ev: Array = FwResolver.resolve(s, c)
	assert_eq(ev, FwResolver.resolve(plain, c), "the trace changes no event")
	assert_eq(s.trace.size(), ev.size(), "one board per event")
	assert_eq(FwFight.board_of(s.trace[-1])[1], FwFight.board_of(s)[1], "the last board is the core's end board")
	assert_eq(FwFight.digest(s), FwFight.digest(plain), "the trace changes no state")


func test_steps_match_the_spec() -> void:
	var want: Array = _spec["steps"]
	var got: Array[Dictionary] = _pb.timeline.steps
	assert_eq(got.size(), want.size(), "step count")
	for n in mini(got.size(), want.size()):
		var g: Dictionary = got[n]
		var w: Dictionary = want[n]
		var tag: String = "step %d (%s %s)" % [n, w["kind"], str(w["wedge"])]
		assert_eq(String(g["kind"]), String(w["kind"]), tag + " kind")
		assert_eq(str(g["wedge"]), str(w["wedge"]).trim_suffix(".0"), tag + " wedge")
		assert_eq(bool(g["second_play"]), bool(w["second_play"]), tag + " second play")
		if w.has("type") and w["type"] != null:
			assert_eq(str(g["type"]), str(w["type"]), tag + " type")
		for f: String in ["t0", "contact", "number_change", "t1", "tw"]:
			if w.has(f):
				var gv: Variant = g.get(f)
				if String(g["kind"]) == "tick" and f == "contact":
					gv = null
				assert_true(_same_time(gv, w[f]), "%s %s: %s vs %s" % [tag, f, str(gv), str(w[f])])


func test_tracks_match_the_spec_at_every_tick() -> void:
	var want: Array = _spec["steps"]
	var got: Array[Dictionary] = _pb.timeline.steps
	var bad: int = 0
	var checked: int = 0
	var first: String = ""
	for n in mini(got.size(), want.size()):
		var tracks: Array[Dictionary] = _pb.timeline.tracks_of(got[n])
		var wt: Array = want[n].get("tracks", [])
		assert_eq(tracks.size(), wt.size(), "step %d track count" % n)
		for m in mini(tracks.size(), wt.size()):
			var tr: Dictionary = tracks[m]
			var w: Dictionary = wt[m]
			assert_eq(String(tr["name"]), String(w["name"]), "step %d track %d" % [n, m])
			var tk: Vector2i = FwSenditTimeline.ticks(float(tr["a"]), float(tr["b"]))
			assert_eq([tk.x, tk.y], [int(w["tick_start"]), int(w["tick_end"])], "step %d %s ticks" % [n, w["name"]])
			var fields: Array = w["fields"]
			var rows: Array = w["values"]
			for r in rows.size():
				var t: float = float(int(w["tick_start"]) + r) / FwSenditTimeline.FPS
				var v: Dictionary = _pb.timeline.sample(got[n], String(w["name"]), t)
				for q in fields.size():
					checked += 1
					var d: float = absf(float(v.get(fields[q], INF)) - float(rows[r][q]))
					if d > _tol(String(fields[q])):
						bad += 1
						if first == "":
							first = "step %d %s tick %d %s: %s vs %s" % [n, w["name"], int(w["tick_start"]) + r, fields[q], str(v.get(fields[q])), str(rows[r][q])]
	assert_gt(checked, 1000, "samples checked")
	assert_eq(bad, 0, "samples out of tolerance (%d checked); first: %s" % [checked, first])


func test_camera_tracks_match_the_spec() -> void:
	var want: Array = _spec["camera"]
	var got: Array[Dictionary] = _pb.timeline.camera_tracks()
	assert_eq(got.size(), want.size(), "camera track count")
	for n in mini(got.size(), want.size()):
		var w: Dictionary = want[n]
		var tk: Vector2i = FwSenditTimeline.ticks(float(got[n]["a"]), float(got[n]["b"]))
		assert_eq([tk.x, tk.y], [int(w["tick_start"]), int(w["tick_end"])], "camera %d ticks" % n)
		assert_eq(int(got[n]["cam"]["wedge"]), int(w["wedge"]), "camera %d wedge" % n)
		var rows: Array = w["values"]
		for r in rows.size():
			var t: float = float(int(w["tick_start"]) + r) / FwSenditTimeline.FPS
			var v: Dictionary = _pb.timeline.sample_camera(got[n]["cam"], t)
			assert_almost_eq(float(v["k"]), float(rows[r][0]), _tol("k"), "camera %d tick %d k" % [n, r])
			assert_almost_eq(float(v["scale"]), float(rows[r][1]), _tol("scale"), "camera %d tick %d scale" % [n, r])


func test_captions_and_total() -> void:
	var want: Array = _spec["caps"]
	var got: Array[Dictionary] = _pb.timeline.caps
	assert_eq(got.size(), want.size(), "caption count")
	for n in mini(got.size(), want.size()):
		assert_eq(String(got[n]["w"]), String(want[n]["w"]), "caption %d" % n)
		assert_true(_same_time(got[n]["t0"], want[n]["t0"]), "caption %d t0" % n)
	assert_true(_same_time(_pb.timeline.total, _spec["total_s"]), "total %f vs %f" % [_pb.timeline.total, float(_spec["total_s"])])


func test_playback_ends_on_the_core_end_state() -> void:
	var c: FwContent = FwContent.shared()
	var s: FwState = Pen.kit_fight(c)
	FwResolver.end_turn(s, c)
	var end: Dictionary = FwWheelModel.from_fight(s, c)
	assert_eq(JSON.stringify(_pb.model_at(_pb.timeline.total + 1.0)), JSON.stringify(end), "the last board is the core's state after the turn")
	assert_eq(_pb.timeline.rot_at(_pb.timeline.total), float(s.rot), "the wheel stops on the core's rot")
