extends GutTest
## Art lane B (transitions v6, B-107): the netrun street camera's moves (CityZoomMotion, BStreetMotion, CityZoomWallCut). Every
## move starts on its start framing's static screen and ends on its end framing's (the street wide, the node framing, the combat
## pose, the street after a lost room); one press (MotionSkip) lands the end state; a lost room's wall ends closed (gone up from
## the bottom, its ring in the loss colour) while the others redissolve; every duration and curve comes from CityConfig zr_mo_*.

const VS := Vector2(1280, 680)
const ROOM := 4
const EPS := 0.0001

var _cfg: CityConfig = null
var _wide: CityIsoCamera = null
## id -> world centre of six rooms along a straight frontage, one underground
var _centres: Dictionary = {}
## the street's own state: options open, the room ahead closed
var _natural: Dictionary = {}
var _live0: bool = false


func before_all() -> void:
	_cfg = CityView3D.CONFIG
	_wide = BStreetStage.plate_cam(_cfg, Vector2(3.5, 0.5), Vector2(0, 1), VS)
	for i in 6:
		_centres[i + 1] = CityIsoCamera.lot_to_world(_cfg, Vector2(1.5 + i, 1.0), 6.0 if i != 2 else -8.0)
	_natural = {1: 1.0, 2: 1.0, 3: 1.0, 4: 1.0, 5: 0.0, 6: 1.0}


func before_each() -> void:
	_live0 = Motion.force_live
	Motion.force_live = true


func after_each() -> void:
	Motion.force_live = _live0


func _recs() -> Dictionary:
	var out: Dictionary = {}
	for id: int in _centres:
		out[id] = {"box": {"centre": _centres[id]}}
	return out


func _same_cam(a: CityIsoCamera, b: CityIsoCamera, what: String) -> void:
	assert_true(a.target.is_equal_approx(b.target), "%s: target %s vs %s" % [what, a.target, b.target])
	assert_almost_eq(a.ortho, b.ortho, EPS, "%s: frame width" % what)
	assert_almost_eq(a.pitch_deg, b.pitch_deg, EPS, "%s: pitch" % what)
	assert_almost_eq(a.yaw_deg, b.yaw_deg, EPS, "%s: yaw" % what)
	assert_almost_eq(a.fov_deg, b.fov_deg, EPS, "%s: lens" % what)
	assert_almost_eq(a.shift_y, b.shift_y, EPS, "%s: lens shift" % what)


func _same_walls(a: Dictionary, b: Dictionary, what: String) -> void:
	assert_eq(a.size(), b.size(), "%s: rooms" % what)
	for id: int in b:
		var wa: Dictionary = a.get(id, {})
		var wb: Dictionary = b[id]
		assert_false(wa.is_empty(), "%s: room %d" % [what, id])
		if wa.is_empty():
			continue
		for k in ["open", "drop", "rise"]:
			assert_almost_eq(float(wa[k]), float(wb[k]), EPS, "%s: room %d %s" % [what, id, k])
		assert_eq(bool(wa["lost"]), bool(wb["lost"]), "%s: room %d lost" % [what, id])


## Property: every move, from every framing it may start on, is its start framing's static screen at t = 0 and its end
## framing's at its duration (camera, roll, chrome, walls), and nothing outside 0..1 on the way.
func test_every_move_starts_and_ends_on_the_static_screens() -> void:
	var rank: Dictionary = CityZoomMotion.ranks(_centres, ROOM)
	for kind: StringName in CityZoomMotion.KINDS:
		var to: CityZoomMotion.Mode = CityZoomMotion.to_mode(kind)
		var dur: float = CityZoomMotion.duration(_cfg, kind)
		assert_gt(dur, 0.0, "%s has a length" % kind)
		for from: CityZoomMotion.Mode in CityZoomMotion.from_modes(kind):
			var tag := "%s from %d" % [kind, from]
			var a: CityIsoCamera = CityZoomMotion.static_cam(_cfg, from, _wide, _centres[ROOM])
			var b: CityIsoCamera = CityZoomMotion.static_cam(_cfg, to, _wide, _centres[ROOM])
			_same_cam(CityZoomMotion.cam_between(a, b, CityZoomMotion.cam_share(_cfg, kind, 0.0)), a, tag + " start")
			_same_cam(CityZoomMotion.cam_between(a, b, CityZoomMotion.cam_share(_cfg, kind, dur)), b, tag + " end")
			assert_almost_eq(CityZoomMotion.roll_at(_cfg, kind, 0.0, from), CityZoomMotion.static_roll(_cfg, from), EPS, tag + " roll start")
			assert_almost_eq(CityZoomMotion.roll_at(_cfg, kind, dur, from), CityZoomMotion.static_roll(_cfg, to), EPS, tag + " roll end")
			assert_almost_eq(CityZoomMotion.chrome_at(_cfg, kind, 0.0, from), CityZoomMotion.static_chrome(from), EPS, tag + " chrome start")
			assert_almost_eq(CityZoomMotion.chrome_at(_cfg, kind, dur, from), CityZoomMotion.static_chrome(to), EPS, tag + " chrome end")
			_same_walls(CityZoomMotion.walls_at(_cfg, kind, 0.0, from, ROOM, _natural, rank),
				CityZoomMotion.static_walls(from, ROOM, _natural), tag + " walls start")
			_same_walls(CityZoomMotion.walls_at(_cfg, kind, dur, from, ROOM, _natural, rank),
				CityZoomMotion.static_walls(to, ROOM, _natural), tag + " walls end")
			for step in 21:
				var t: float = dur * float(step) / 20.0
				var ch: float = CityZoomMotion.chrome_at(_cfg, kind, t, from)
				assert_true(ch >= -EPS and ch <= 1.0 + EPS, "%s chrome in 0..1 at %.2f" % [tag, t])
				for w: Dictionary in CityZoomMotion.walls_at(_cfg, kind, t, from, ROOM, _natural, rank).values():
					assert_true(float(w["open"]) >= 0.0 and float(w["open"]) <= 1.0, "%s open in 0..1 at %.2f" % [tag, t])


## The static framings are the screens they name: the street wide is the plate pose itself; the combat pose is on the chosen room,
## zr_mo_combat_zoom x narrower, tilted down and rolled, with only the chosen room open; the node framing keeps the walls.
func test_static_framings() -> void:
	_same_cam(CityZoomMotion.static_cam(_cfg, CityZoomMotion.Mode.WIDE, _wide, _centres[ROOM]), _wide, "wide is the plate pose")
	var cc: CityIsoCamera = CityZoomMotion.static_cam(_cfg, CityZoomMotion.Mode.COMBAT, _wide, _centres[ROOM])
	assert_true(cc.target.is_equal_approx(_centres[ROOM]), "the combat pose aims at the room")
	assert_almost_eq(_wide.ortho / cc.ortho, _cfg.zr_mo_combat_zoom, EPS, "combat zoom from config")
	assert_almost_eq(cc.pitch_deg - _wide.pitch_deg, _cfg.zr_mo_combat_tilt_deg, EPS, "combat tilt from config")
	assert_almost_eq(CityZoomMotion.static_roll(_cfg, CityZoomMotion.Mode.COMBAT), _cfg.zr_mo_combat_roll_deg, EPS, "combat roll")
	var px: Vector2 = cc.project(_centres[ROOM])
	assert_almost_eq(px.x, VS.x * 0.5, 0.5, "the room in the frame's middle (where T3 lands the wheel)")
	var cw: Dictionary = CityZoomMotion.static_walls(CityZoomMotion.Mode.COMBAT, ROOM, _natural)
	for id: int in cw:
		assert_almost_eq(float(cw[id]["open"]), 1.0 if id == ROOM else 0.0, EPS, "combat: only the chosen room open (%d)" % id)
	_same_walls(CityZoomMotion.static_walls(CityZoomMotion.Mode.NODE, ROOM, _natural),
		CityZoomMotion.static_walls(CityZoomMotion.Mode.WIDE, ROOM, _natural), "the node framing keeps the street's walls")
	var nc: CityIsoCamera = CityZoomMotion.node_cam(_cfg, _wide, _centres[ROOM])
	assert_almost_eq(_wide.ortho / nc.ortho, _cfg.zr_mo_node_zoom, EPS, "node zoom from config")


## T2 (v6): no wall moves before zr_mo_t2_walls_from_s, every other open wall is down by zr_mo_t2_walls_to_s, nearer rooms first,
## and a closing wall comes down from the top (drop), never up.
func test_t2_walls_come_down_in_the_v6_window_nearest_first() -> void:
	var rank: Dictionary = CityZoomMotion.ranks(_centres, ROOM)
	var at_from: Dictionary = CityZoomMotion.walls_at(_cfg, CityZoomMotion.K_T2, _cfg.zr_mo_t2_walls_from_s, CityZoomMotion.Mode.WIDE, ROOM, _natural, rank)
	var at_to: Dictionary = CityZoomMotion.walls_at(_cfg, CityZoomMotion.K_T2, _cfg.zr_mo_t2_walls_to_s, CityZoomMotion.Mode.WIDE, ROOM, _natural, rank)
	for id: int in _natural:
		if id == ROOM or float(_natural[id]) <= 0.0:
			continue
		assert_almost_eq(float(at_from[id]["drop"]), 0.0, EPS, "room %d not moving yet" % id)
		assert_almost_eq(float(at_to[id]["open"]), 0.0, EPS, "room %d shut by the window's end" % id)
		assert_almost_eq(float(at_to[id]["rise"]), 0.0, EPS, "room %d never rises in T2" % id)
	var mid: float = (_cfg.zr_mo_t2_walls_from_s + _cfg.zr_mo_t2_walls_to_s) * 0.5
	var near: int = -1
	var far: int = -1
	for id: int in rank:
		if id == ROOM or float(_natural[id]) <= 0.0:
			continue
		if near < 0 or int(rank[id]) < int(rank[near]):
			near = id
		if far < 0 or int(rank[id]) > int(rank[far]):
			far = id
	var wn: Dictionary = CityZoomMotion.walls_at(_cfg, CityZoomMotion.K_T2, mid, CityZoomMotion.Mode.WIDE, ROOM, _natural, rank)
	var dn: float = 1.0 if float(wn[near]["open"]) <= 0.0 else float(wn[near]["drop"])
	var df: float = 1.0 if float(wn[far]["open"]) <= 0.0 else float(wn[far]["drop"])
	assert_gt(dn, df, "the nearest wall is further down than the farthest (stagger outward)")
	assert_almost_eq(float(wn[ROOM]["open"]), 1.0, EPS, "ours stays open")


## One press lands a playing move on its end framing's static screen (MotionSkip.handle), and a move with no animation lands at once.
func test_motion_skip_lands_on_the_end_state() -> void:
	var mo := BStreetMotion.new()
	add_child_autofree(mo)
	mo.setup(_cfg, null, null, null)
	mo.natural = _natural.duplicate()
	mo.framed(_wide, _recs())
	mo.play(CityZoomMotion.K_T2, ROOM)
	if not BStreetMotion.animates():
		pass_test("no animation here (reduce effects / motion): covered by the landing test")
		return
	assert_true(mo.playing(), "T2 plays")
	mo.seek(CityZoomMotion.duration(_cfg, CityZoomMotion.K_T2) * 0.5)
	var press := InputEventKey.new()
	press.keycode = KEY_SPACE
	press.pressed = true
	assert_ne(MotionSkip.handle(press, mo), MotionSkip.Verdict.IGNORE, "a key press is taken")
	assert_false(mo.playing(), "the press ended the move")
	assert_eq(mo.mode, CityZoomMotion.Mode.COMBAT, "landed on the combat pose")
	_same_cam(mo.last["cam"], CityZoomMotion.static_cam(_cfg, CityZoomMotion.Mode.COMBAT, _wide, _centres[ROOM]), "skip: camera")
	assert_almost_eq(float(mo.last["roll"]), CityZoomMotion.static_roll(_cfg, CityZoomMotion.Mode.COMBAT), EPS, "skip: roll")
	assert_almost_eq(float(mo.last["chrome"]), 0.0, EPS, "skip: chrome out")
	_same_walls(mo.last["walls"], CityZoomMotion.static_walls(CityZoomMotion.Mode.COMBAT, ROOM, _natural), "skip: walls")
	# the way back, skipped by hand
	mo.play(CityZoomMotion.K_T4)
	assert_true(mo.playing(), "T4 plays")
	MotionSkip.complete_all(mo)
	assert_eq(mo.mode, CityZoomMotion.Mode.WIDE, "T4 landed on the street")
	_same_cam(mo.last["cam"], _wide, "T4 skip: the plate pose")
	_same_walls(mo.last["walls"], CityZoomMotion.static_walls(CityZoomMotion.Mode.WIDE, ROOM, _natural), "T4 skip: walls redissolved")


func test_no_animation_lands_at_once_and_still_finishes() -> void:
	Motion.force_live = false
	var mo := BStreetMotion.new()
	add_child_autofree(mo)
	mo.setup(_cfg, null, null, null)
	mo.natural = _natural.duplicate()
	mo.framed(_wide, _recs())
	watch_signals(mo)
	mo.play(CityZoomMotion.K_NODE_IN, ROOM)
	assert_false(mo.playing(), "headless: no move plays")
	assert_eq(mo.mode, CityZoomMotion.Mode.NODE, "landed on the node framing")
	assert_signal_emitted(mo, "finished", "finished still comes (the screen flow waits on it)")
	assert_signal_emitted(mo, "settled", "the street lays its rooms out on the new framing")
	mo.play(CityZoomMotion.K_T2, ROOM)
	assert_eq(mo.mode, CityZoomMotion.Mode.COMBAT, "T2 from the node framing")
	mo.play(CityZoomMotion.K_NODE_IN, ROOM)
	assert_eq(mo.mode, CityZoomMotion.Mode.COMBAT, "a move that cannot start from the framing shown is ignored")


## The designer's ruling: a lost room is not redissolved; its wall closes (goes up from the bottom) before the street is left,
## its ring in the loss colour, while every other room redissolves to its own state.
func test_a_lost_rooms_wall_ends_closed() -> void:
	var rank: Dictionary = CityZoomMotion.ranks(_centres, ROOM)
	var dur: float = CityZoomMotion.duration(_cfg, CityZoomMotion.K_T4_LOST)
	var end: Dictionary = CityZoomMotion.walls_at(_cfg, CityZoomMotion.K_T4_LOST, dur, CityZoomMotion.Mode.COMBAT, ROOM, _natural, rank)
	assert_almost_eq(float(end[ROOM]["open"]), 0.0, EPS, "the lost room's wall is closed")
	assert_true(bool(end[ROOM]["lost"]), "its ring in the loss colour")
	for id: int in _natural:
		if id != ROOM:
			assert_almost_eq(float(end[id]["open"]), float(_natural[id]), EPS, "room %d redissolved to its own state" % id)
	# during the move back the lost room stays open; then its wall rises (never drops)
	var back: Dictionary = CityZoomMotion.walls_at(_cfg, CityZoomMotion.K_T4_LOST, _cfg.zr_mo_t4_s * 0.5, CityZoomMotion.Mode.COMBAT, ROOM, _natural, rank)
	assert_almost_eq(float(back[ROOM]["open"]), 1.0, EPS, "open while the camera goes back")
	var up: Dictionary = CityZoomMotion.walls_at(_cfg, CityZoomMotion.K_T4_LOST, _cfg.zr_mo_t4_s + _cfg.zr_mo_lost_wall_s * 0.5,
		CityZoomMotion.Mode.COMBAT, ROOM, _natural, rank)
	assert_between(float(up[ROOM]["rise"]), 0.01, 0.99, "the wall is going up")
	assert_almost_eq(float(up[ROOM]["drop"]), 0.0, EPS, "from the bottom, not the top")
	# the won way back never closes it
	var won: Dictionary = CityZoomMotion.walls_at(_cfg, CityZoomMotion.K_T4, _cfg.zr_mo_t4_s, CityZoomMotion.Mode.COMBAT, ROOM, _natural, rank)
	assert_almost_eq(float(won[ROOM]["open"]), 1.0, EPS, "a won room stays open")
	# the runner ends there too
	var mo := BStreetMotion.new()
	add_child_autofree(mo)
	mo.setup(_cfg, null, null, null)
	mo.natural = _natural.duplicate()
	mo.framed(_wide, _recs())
	mo.play(CityZoomMotion.K_T2, ROOM)
	mo.complete_motion()
	mo.play(CityZoomMotion.K_T4_LOST)
	mo.complete_motion()
	assert_eq(mo.mode, CityZoomMotion.Mode.LOST, "the runner lands on the lost street")
	assert_almost_eq(float((mo.last["walls"] as Dictionary)[ROOM]["open"]), 0.0, EPS, "the runner's lost wall is closed")


## The cut: a wall going up keeps the top of the face open and shuts it from the bottom; a wall coming down the other way; fully
## up or down it is the closed wall; the loss ring replaces the room's ring.
func test_the_cut_moves_the_wall_from_the_right_edge() -> void:
	var box := {"centre": Vector3(0, 10, 0), "half": Vector3(4, 3, 2), "s": Vector2(1, 0), "t": Vector2(0, 1)}
	var orig := {"box": box, "open": 1.0, "ring": Palette.CELL_ACID}
	var up: Dictionary = CityZoomWallCut.patched(orig, CityZoomMotion.wall(1.0, 0.0, 0.5), Palette.PENCIL_THREAT)
	var ub: Dictionary = up["box"]
	assert_almost_eq((ub["centre"] as Vector3).y + (ub["half"] as Vector3).y, 13.0, EPS, "going up: the top stays")
	assert_almost_eq((ub["centre"] as Vector3).y - (ub["half"] as Vector3).y, 10.0, EPS, "going up: the bottom half is wall")
	var dn: Dictionary = CityZoomWallCut.patched(orig, CityZoomMotion.wall(1.0, 0.25), Palette.PENCIL_THREAT)
	var db: Dictionary = dn["box"]
	assert_almost_eq((db["centre"] as Vector3).y - (db["half"] as Vector3).y, 7.0, EPS, "coming down: the bottom stays")
	assert_almost_eq((db["centre"] as Vector3).y + (db["half"] as Vector3).y, 11.5, EPS, "coming down: the top quarter is wall")
	var shut: Dictionary = CityZoomWallCut.patched(orig, CityZoomMotion.wall(0.0, 0.0, 0.0, true), Palette.PENCIL_THREAT)
	assert_almost_eq(float(shut["open"]), 0.0, EPS, "closed")
	assert_eq(shut["ring"], Color(Palette.PENCIL_THREAT, 1.0), "the loss ring")
	assert_true(is_same(shut["box"], box), "a closed wall keeps the room's own box")
	var own: Dictionary = CityZoomWallCut.patched(orig, {}, Palette.PENCIL_THREAT)
	assert_true(is_same(own["box"], box) and float(own["open"]) == 1.0, "no wall state: the room's own")
	assert_almost_eq(float((box["centre"] as Vector3).y), 10.0, EPS, "the room's own box is never changed")


## Every duration comes from CityConfig zr_mo_*: changing the config changes the lengths and the timing windows.
func test_durations_come_from_config() -> void:
	var c: CityConfig = _cfg.duplicate()
	c.zr_mo_node_s = 0.9
	c.zr_mo_t2_s = 2.0
	c.zr_mo_t4_s = 1.5
	c.zr_mo_lost_wall_s = 0.7
	c.zr_mo_lost_hold_s = 0.1
	assert_almost_eq(CityZoomMotion.duration(c, CityZoomMotion.K_NODE_IN), 0.9, EPS, "node in")
	assert_almost_eq(CityZoomMotion.duration(c, CityZoomMotion.K_NODE_OUT), 0.9, EPS, "node out")
	assert_almost_eq(CityZoomMotion.duration(c, CityZoomMotion.K_T2), 2.0, EPS, "T2")
	assert_almost_eq(CityZoomMotion.duration(c, CityZoomMotion.K_T4), 1.5, EPS, "T4")
	assert_almost_eq(CityZoomMotion.duration(c, CityZoomMotion.K_T4_LOST), 1.5 + 0.7 + 0.1, EPS, "T4 lost")
	assert_almost_eq(CityZoomMotion.cam_share(c, CityZoomMotion.K_T2, 1.9), CityZoomMotion.eased((1.9 - c.zr_mo_t2_cam_from_s) /
		(2.0 - c.zr_mo_t2_cam_from_s), c.zr_mo_cam_trans, c.zr_mo_cam_ease), EPS, "T2 camera window from config")
	c.zr_mo_cam_trans = Tween.TRANS_LINEAR
	assert_almost_eq(CityZoomMotion.cam_share(c, CityZoomMotion.K_T4, 0.75), 0.5, EPS, "the named transition is the config's")
	# the shipped values are v6's
	assert_almost_eq(_cfg.zr_mo_t2_s, 1.2, EPS, "v6 T2 1.2 s")
	assert_almost_eq(_cfg.zr_mo_t4_s, 0.8, EPS, "v6 T4 0.8 s back")
	# no second in the motion scripts is a literal: they read the config
	for path in ["res://scripts/city3d/city_zoom_motion.gd", "res://scripts/ui/b/b_street_motion.gd"]:
		var src: String = FileAccess.get_file_as_string(path)
		var re := RegEx.create_from_string("(?m)^[^#\\n]*\\b(t|sec|seconds|dur)\\b\\s*[-+*/<>=]+\\s*[0-9]+\\.[0-9]*[1-9]")
		assert_null(re.search(src), "%s: no literal timing" % path)
