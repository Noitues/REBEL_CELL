extends GutTest
## Art lane B (transitions v6, B-107): the netrun street's moves (CityZoomMotion, BStreetMotion, CityZoomWallCut) and the room bits
## (BRoomFx). Every move starts on its start framing's static screen and ends on its end framing's (the street wide, the node
## framing, the combat pose, the fight's end on the room, the lost room held in view, the jack's landing and its city pose); the
## pitch runs monotonically between the plate and the combat pose; one press (MotionSkip) lands the end state; a lost room's wall
## ends closed and shuttered in the loss colour; the combat room takes lane A's warm slot look; the lost flicker stays under the
## flash cap; every duration and curve comes from CityConfig zr_mo_* (the jack beats from ui_motion's entry_*).

const VS := Vector2(1280, 680)
const ROOM := 4
const EPS := 0.0001
const STEPS := 40
## The project's flash cap (T6: "alert: hard on, 3 Hz cap"): on-beats per second at most.
const FLASH_HZ := 3.0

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


func _ctx(from: int, lost: bool = false) -> Dictionary:
	return {"wide": _wide, "centre": _centres[ROOM], "room": ROOM, "natural": _natural, "lost": lost,
		"start": CityZoomMotion.static_cam(_cfg, from, _wide, _centres[ROOM]), "rank": CityZoomMotion.ranks(_centres, ROOM),
		"order": CityZoomMotion.order_lr(_wide, _centres)}


func _same_cam(a: CityIsoCamera, b: CityIsoCamera, what: String) -> void:
	assert_true(a.target.is_equal_approx(b.target), "%s: target %s vs %s" % [what, a.target, b.target])
	assert_almost_eq(a.ortho, b.ortho, EPS, "%s: frame width" % what)
	assert_almost_eq(a.pitch_deg, b.pitch_deg, EPS, "%s: pitch" % what)
	assert_almost_eq(a.yaw_deg, b.yaw_deg, EPS, "%s: yaw" % what)
	assert_almost_eq(a.fov_deg, b.fov_deg, EPS, "%s: lens" % what)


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


func _same_state(a: Dictionary, b: Dictionary, what: String) -> void:
	_same_cam(a["cam"], b["cam"], what + " camera")
	assert_almost_eq(float(a["roll"]), float(b["roll"]), EPS, what + " roll")
	assert_almost_eq(float(a["chrome"]), float(b["chrome"]), EPS, what + " chrome")
	_same_walls(a["walls"], b["walls"], what + " walls")
	assert_true((a["tint"] as Color).is_equal_approx(b["tint"]), what + " room tint")
	assert_almost_eq(float(a["energy_k"]), float(b["energy_k"]), EPS, what + " room light")
	assert_almost_eq(float(a["shutter"]), float(b["shutter"]), EPS, what + " loss shutter")


## Property: every move, from every framing it may start on, is its start framing's whole static state at t = 0 and its end
## framing's at its duration (camera, roll, chrome, walls, the room's look), with alphas and opens in 0..1 on the way.
func test_every_move_starts_and_ends_on_the_static_screens() -> void:
	for kind: StringName in CityZoomMotion.KINDS:
		var to: int = CityZoomMotion.to_mode(kind)
		var dur: float = CityZoomMotion.duration(_cfg, kind)
		assert_gt(dur, 0.0, "%s has a length" % kind)
		for from: int in CityZoomMotion.from_modes(kind):
			var lost: bool = from == CityZoomMotion.Mode.LOST or kind == CityZoomMotion.K_T4_LOST
			var tag := "%s from %d" % [kind, from]
			var cx: Dictionary = _ctx(from, from == CityZoomMotion.Mode.LOST)
			_same_state(CityZoomMotion.state_at(_cfg, kind, 0.0, from, cx), CityZoomMotion.static_state(_cfg, from, cx), tag + " start")
			var ce: Dictionary = cx.duplicate()
			ce["lost"] = lost
			_same_state(CityZoomMotion.state_at(_cfg, kind, dur, from, cx), CityZoomMotion.static_state(_cfg, to, ce), tag + " end")
			for step in STEPS + 1:
				var t: float = dur * float(step) / float(STEPS)
				var s: Dictionary = CityZoomMotion.state_at(_cfg, kind, t, from, cx)
				assert_true(float(s["chrome"]) >= -EPS and float(s["chrome"]) <= 1.0 + EPS, "%s chrome in 0..1 at %.2f" % [tag, t])
				for w: Dictionary in (s["walls"] as Dictionary).values():
					assert_true(float(w["open"]) >= 0.0 and float(w["open"]) <= 1.0, "%s open in 0..1 at %.2f" % [tag, t])


## Review fix b: between the plate and the combat pose (and the node framing) the pitch only ever moves one way: no steep pass.
func test_the_pitch_runs_monotonically_between_the_poses() -> void:
	for kind: StringName in [CityZoomMotion.K_T2, CityZoomMotion.K_T4, CityZoomMotion.K_T4_LOST, CityZoomMotion.K_NODE_IN,
			CityZoomMotion.K_NODE_OUT]:
		for from: int in CityZoomMotion.from_modes(kind):
			var cx: Dictionary = _ctx(from)
			var dur: float = CityZoomMotion.duration(_cfg, kind)
			var p0: float = (CityZoomMotion.state_at(_cfg, kind, 0.0, from, cx)["cam"] as CityIsoCamera).pitch_deg
			var p1: float = (CityZoomMotion.state_at(_cfg, kind, dur, from, cx)["cam"] as CityIsoCamera).pitch_deg
			var sgn: float = signf(p1 - p0)
			var prev: float = p0
			for step in range(1, STEPS + 1):
				var p: float = (CityZoomMotion.state_at(_cfg, kind, dur * float(step) / float(STEPS), from, cx)["cam"] as CityIsoCamera).pitch_deg
				assert_true((p - prev) * sgn >= -EPS, "%s from %d: pitch monotonic (%.2f after %.2f)" % [kind, from, p, prev])
				assert_true(p <= maxf(p0, p1) + EPS and p >= minf(p0, p1) - EPS, "%s: pitch inside the two poses'" % kind)
				prev = p


## The static framings are the screens they name: the street wide is the plate pose itself; the combat pose is on the chosen room,
## zoomed, tilted and rolled, with only the chosen room open; the lost framing holds the lost room in the middle of the frame.
func test_static_framings() -> void:
	_same_cam(CityZoomMotion.static_cam(_cfg, CityZoomMotion.Mode.WIDE, _wide, _centres[ROOM]), _wide, "wide is the plate pose")
	var cc: CityIsoCamera = CityZoomMotion.static_cam(_cfg, CityZoomMotion.Mode.COMBAT, _wide, _centres[ROOM])
	assert_true(cc.target.is_equal_approx(_centres[ROOM]), "the combat pose aims at the room")
	assert_almost_eq(_wide.ortho / cc.ortho, _cfg.zr_mo_combat_zoom, EPS, "combat zoom from config")
	assert_almost_eq(cc.pitch_deg - _wide.pitch_deg, _cfg.zr_mo_combat_tilt_deg, EPS, "combat tilt from config")
	assert_almost_eq(cc.project(_centres[ROOM]).x, VS.x * 0.5, 0.5, "the room in the frame's middle (where T3 lands the wheel)")
	var cw: Dictionary = CityZoomMotion.static_walls(CityZoomMotion.Mode.COMBAT, ROOM, _natural)
	for id: int in cw:
		assert_almost_eq(float(cw[id]["open"]), 1.0 if id == ROOM else 0.0, EPS, "combat: only the chosen room open (%d)" % id)
	var lc: CityIsoCamera = CityZoomMotion.static_cam(_cfg, CityZoomMotion.Mode.LOST, _wide, _centres[ROOM])
	assert_almost_eq(lc.project(_centres[ROOM]).x, VS.x * 0.5, 0.5, "review fix a: the lost room held in the middle")
	assert_almost_eq(_wide.ortho / lc.ortho, _cfg.zr_mo_node_zoom, EPS, "held at the node framing")
	var away: CityIsoCamera = CityZoomMotion.static_cam(_cfg, CityZoomMotion.Mode.AWAY, _wide, _centres[ROOM])
	_same_cam(away, CityZoomTo.cam_at(_cfg, CityZoomTo.city_pose(_cfg, _wide), _wide, 1.0 - _cfg.zr_mo_exit_rise_k), "the jack-out rises zr_mo_exit_rise_k of the way up the jack-in's path")
	for mode: int in [CityZoomMotion.Mode.LANDED, CityZoomMotion.Mode.AWAY]:
		for w: Dictionary in CityZoomMotion.static_walls(mode, ROOM, _natural).values():
			assert_almost_eq(float(w["open"]), 0.0, EPS, "landed / away: every wall shut")


## Review fix c: the combat room takes lane A's warm recessed slot look (zr_net_section_slot_warm, at zr_mo_room_warm_k) at zr_mo_room_energy_k of
## the street's light; won it turns our colour; the street's own rooms keep theirs.
func test_the_combat_room_takes_the_warm_slot_look() -> void:
	var warm: Color = Color.WHITE.lerp(_cfg.zr_net_section_slot_warm, _cfg.zr_mo_room_warm_k)
	var c: Dictionary = CityZoomMotion.static_look(_cfg, CityZoomMotion.Mode.COMBAT)
	assert_true((c["tint"] as Color).is_equal_approx(warm), "warm, from lane A's slot config")
	assert_almost_eq(float(c["energy_k"]), _cfg.zr_mo_room_energy_k, EPS, "dimmed from the street's lit cutaway")
	assert_lt((c["tint"] as Color).b, 0.9, "not pastel: the blue taken down")
	var w: Dictionary = CityZoomMotion.static_look(_cfg, CityZoomMotion.Mode.COMBAT_WON)
	assert_true((w["tint"] as Color).is_equal_approx(Color.WHITE.lerp(Palette.CELL_ACID, _cfg.zr_mo_won_tint_k)), "won: our colour")
	assert_true((CityZoomMotion.static_look(_cfg, CityZoomMotion.Mode.WIDE)["tint"] as Color).is_equal_approx(Color.WHITE), "the street's own look")


## The lost flicker (v6 L2-L3) ends on the room's own look and stays at or under the flash cap.
func test_the_lost_flicker_stays_under_the_flash_cap() -> void:
	var dur: float = CityZoomMotion.duration(_cfg, CityZoomMotion.K_LOSE)
	var ons: int = 0
	var was_on: bool = false
	var n: int = 600
	for i in n + 1:
		var t: float = dur * float(i) / float(n)
		var l: Dictionary = CityZoomMotion.look_at(_cfg, CityZoomMotion.K_LOSE, t, CityZoomMotion.Mode.COMBAT)
		var on: bool = (l["tint"] as Color).is_equal_approx(CityZoomMotion.won_tint(_cfg))
		if on and not was_on:
			ons += 1
		was_on = on
	assert_gt(ons, 0, "it flickers")
	assert_true(float(ons) / _cfg.zr_mo_flicker_s <= FLASH_HZ + EPS, "%d flashes in %.2f s: at most %.0f Hz" % [ons, _cfg.zr_mo_flicker_s, FLASH_HZ])
	var end: Dictionary = CityZoomMotion.look_at(_cfg, CityZoomMotion.K_LOSE, dur, CityZoomMotion.Mode.COMBAT)
	assert_true((end["tint"] as Color).is_equal_approx(CityZoomMotion.warm_tint(_cfg)), "it ends on the room's own look")


## T2 (v6): no wall moves before zr_mo_t2_walls_from_s, every other open wall is down by zr_mo_t2_walls_to_s, nearer rooms first.
func test_t2_walls_come_down_in_the_v6_window_nearest_first() -> void:
	var cx: Dictionary = _ctx(CityZoomMotion.Mode.WIDE)
	var rank: Dictionary = cx["rank"]
	var at_from: Dictionary = CityZoomMotion.walls_at(_cfg, CityZoomMotion.K_T2, _cfg.zr_mo_t2_walls_from_s, CityZoomMotion.Mode.WIDE, cx)
	var at_to: Dictionary = CityZoomMotion.walls_at(_cfg, CityZoomMotion.K_T2, _cfg.zr_mo_t2_walls_to_s, CityZoomMotion.Mode.WIDE, cx)
	var near: int = -1
	var far: int = -1
	for id: int in _natural:
		if id == ROOM or float(_natural[id]) <= 0.0:
			continue
		assert_almost_eq(float(at_from[id]["drop"]), 0.0, EPS, "room %d not moving yet" % id)
		assert_almost_eq(float(at_to[id]["open"]), 0.0, EPS, "room %d shut by the window's end" % id)
		if near < 0 or int(rank[id]) < int(rank[near]):
			near = id
		if far < 0 or int(rank[id]) > int(rank[far]):
			far = id
	var mid: float = (_cfg.zr_mo_t2_walls_from_s + _cfg.zr_mo_t2_walls_to_s) * 0.5
	var wn: Dictionary = CityZoomMotion.walls_at(_cfg, CityZoomMotion.K_T2, mid, CityZoomMotion.Mode.WIDE, cx)
	var dn: float = 1.0 if float(wn[near]["open"]) <= 0.0 else float(wn[near]["drop"])
	var df: float = 1.0 if float(wn[far]["open"]) <= 0.0 else float(wn[far]["drop"])
	assert_gt(dn, df, "the nearest wall is further down than the farthest (stagger outward)")


## The jack-in's REVEAL breaks the walls open left to right; the jack-out closes them right to left; the jack-out is 6.82 s.
func test_the_jack_reveal_runs_left_to_right_and_back() -> void:
	var cx: Dictionary = _ctx(CityZoomMotion.Mode.LANDED)
	var order: Dictionary = cx["order"]
	var left: int = -1
	var right: int = -1
	for id: int in order:
		if float(_natural[id]) <= 0.0:
			continue
		if left < 0 or float(order[id]) < float(order[left]):
			left = id
		if right < 0 or float(order[id]) > float(order[right]):
			right = id
	var mid: float = CityZoomMotion.entry_beats()[0] * 0.5
	var w: Dictionary = CityZoomMotion.walls_at(_cfg, CityZoomMotion.K_ENTRY, mid, CityZoomMotion.Mode.LANDED, cx)
	assert_gt(float(w[left]["open"]), float(w[right]["open"]), "the left room opens first")
	var x: PackedFloat32Array = CityZoomMotion.exit_beats(_cfg)
	var cw: Dictionary = _ctx(CityZoomMotion.Mode.WIDE)
	var w2: Dictionary = CityZoomMotion.walls_at(_cfg, CityZoomMotion.K_EXIT, x[0] + x[1] + x[2] * 0.5, CityZoomMotion.Mode.WIDE, cw)
	assert_lt(float(w2[right]["open"]), float(w2[left]["open"]), "the right room closes first on the way out")
	var total: float = CityZoomMotion.duration(_cfg, CityZoomMotion.K_EXIT) + CityZoomMotion.beat(&"entry_select_hold") \
		+ CityZoomMotion.beat(&"entry_collapse") + CityZoomMotion.beat(&"entry_rain") + CityZoomMotion.beat(&"entry_terminal")
	# PZ1: the dive back rises to the map's camera over zr_pz_dive_k times the dive
	var pz_extra: float = CityZoomMotion.beat(&"entry_dive") * ((_cfg.zr_pz_dive_k if _cfg.zr_pz_on else 1.0) - 1.0)
	assert_almost_eq(total - pz_extra, 6.82, 0.011, "the jack-out is v6's 6.82 s (art/jack-6s) plus PZ1's longer dive back")


## One press lands a playing move on its end framing's static state (MotionSkip.handle).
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
	_same_state(mo.last, CityZoomMotion.static_state(_cfg, CityZoomMotion.Mode.COMBAT, mo._ctx()), "skip T2")
	mo.play(CityZoomMotion.K_WON)
	MotionSkip.complete_all(mo)
	assert_eq(mo.mode, CityZoomMotion.Mode.COMBAT_WON, "the won colour landed")
	mo.play(CityZoomMotion.K_T4)
	assert_true(mo.playing(), "T4 plays")
	MotionSkip.complete_all(mo)
	assert_eq(mo.mode, CityZoomMotion.Mode.WIDE, "T4 landed on the street")
	_same_state(mo.last, CityZoomMotion.static_state(_cfg, CityZoomMotion.Mode.WIDE, mo._ctx()), "skip T4")
	mo.play(CityZoomMotion.K_EXIT)
	MotionSkip.complete_all(mo)
	assert_eq(mo.mode, CityZoomMotion.Mode.AWAY, "the jack-out's street side landed on the city pose")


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
	assert_false(mo.fading(), "no cross-fade without a display")
	mo.play(CityZoomMotion.K_T2, ROOM)
	assert_eq(mo.mode, CityZoomMotion.Mode.COMBAT, "T2 from the node framing")
	mo.play(CityZoomMotion.K_NODE_IN, ROOM)
	assert_eq(mo.mode, CityZoomMotion.Mode.COMBAT, "a move that cannot start from the framing shown is ignored")
	mo.land()
	assert_eq(mo.mode, CityZoomMotion.Mode.LANDED, "the jack-in's dive: landed")
	mo.play(CityZoomMotion.K_ENTRY)
	assert_eq(mo.mode, CityZoomMotion.Mode.WIDE, "the entry beats land on the street wide")


## The designer's ruling and review fix a: a lost room is not redissolved; held in view, its wall closes (goes up from the bottom),
## its loss shutter rises with it and its ring takes the loss colour, while every other room redissolves to its own state.
func test_a_lost_rooms_wall_ends_closed() -> void:
	var cx: Dictionary = _ctx(CityZoomMotion.Mode.COMBAT_LOST)
	var dur: float = CityZoomMotion.duration(_cfg, CityZoomMotion.K_T4_LOST)
	var s: Dictionary = CityZoomMotion.state_at(_cfg, CityZoomMotion.K_T4_LOST, dur, CityZoomMotion.Mode.COMBAT_LOST, cx)
	var end: Dictionary = s["walls"]
	assert_almost_eq(float(end[ROOM]["open"]), 0.0, EPS, "the lost room's wall is closed")
	assert_true(bool(end[ROOM]["lost"]), "its ring in the loss colour")
	assert_almost_eq(float(s["shutter"]), 1.0, EPS, "its loss shutter is up")
	assert_almost_eq((s["cam"] as CityIsoCamera).project(_centres[ROOM]).x, VS.x * 0.5, 0.5, "held on the lost room")
	for id: int in _natural:
		if id != ROOM:
			assert_almost_eq(float(end[id]["open"]), float(_natural[id]), EPS, "room %d redissolved to its own state" % id)
	var back: Dictionary = CityZoomMotion.walls_at(_cfg, CityZoomMotion.K_T4_LOST, _cfg.zr_mo_t4_s * 0.5, CityZoomMotion.Mode.COMBAT_LOST, cx)
	assert_almost_eq(float(back[ROOM]["open"]), 1.0, EPS, "open while the camera goes back")
	var mid_t: float = _cfg.zr_mo_t4_s + _cfg.zr_mo_lost_wall_s * 0.5
	var up: Dictionary = CityZoomMotion.state_at(_cfg, CityZoomMotion.K_T4_LOST, mid_t, CityZoomMotion.Mode.COMBAT_LOST, cx)
	assert_between(float((up["walls"] as Dictionary)[ROOM]["rise"]), 0.01, 0.99, "the wall is going up")
	assert_almost_eq(float(up["shutter"]), float((up["walls"] as Dictionary)[ROOM]["rise"]), EPS, "the shutter rises with it")
	var cl: Dictionary = _ctx(CityZoomMotion.Mode.LOST, true)
	var x: Dictionary = CityZoomMotion.walls_at(_cfg, CityZoomMotion.K_EXIT, 0.5, CityZoomMotion.Mode.LOST, cl)
	assert_almost_eq(float(x[ROOM]["open"]), 0.0, EPS, "never redissolved on the way out")
	var mo := BStreetMotion.new()
	add_child_autofree(mo)
	mo.setup(_cfg, null, null, null)
	mo.natural = _natural.duplicate()
	mo.framed(_wide, _recs())
	mo.play(CityZoomMotion.K_T2, ROOM)
	mo.complete_motion()
	mo.play(CityZoomMotion.K_LOSE)
	mo.complete_motion()
	mo.play(CityZoomMotion.K_T4_LOST)
	mo.complete_motion()
	assert_eq(mo.mode, CityZoomMotion.Mode.LOST, "the runner lands on the lost room")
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


## BRoomFx: every job lands its end state on one press (MotionSkip): the board up, the given-up board freed, the loss page typed on.
func test_room_bits_land_their_end_states() -> void:
	var fx := BRoomFx.new()
	add_child_autofree(fx)
	if not BStreetMotion.animates():
		pass_test("no animation here")
		return
	var board := Control.new()
	add_child_autofree(board)
	fx.t3(Vector2(100, 100), Vector2(640, 340), 268.0, board)
	assert_true(fx.playing(), "T3 plays")
	fx.seek(_cfg.zr_mo_t3_bits_from_s)
	assert_almost_eq(board.modulate.a, 0.0, EPS, "the board waits for the bits")
	var old := Control.new()
	add_child(old)
	fx.wheel_out(Vector2(640, 340), 96.0, 268.0, Vector2(100, 100), old)
	var page := Control.new()
	var l := Label.new()
	l.text = "TRACE"
	page.add_child(l)
	add_child_autofree(page)
	fx.loss_page(page)
	MotionSkip.complete_all(fx)
	assert_false(fx.playing(), "every job landed")
	assert_almost_eq(board.modulate.a, 1.0, EPS, "the board is up")
	assert_true(not is_instance_valid(old) or old.is_queued_for_deletion(), "the fight's board given up is freed")
	assert_almost_eq(l.visible_ratio, 1.0, EPS, "the loss page is typed on")
	assert_eq(page.position, Vector2.ZERO, "the loss page is in place")


## Every duration comes from CityConfig zr_mo_* (the jack beats from ui_motion's entry_*): changing the config changes the lengths.
func test_durations_come_from_config() -> void:
	var c: CityConfig = _cfg.duplicate()
	c.zr_mo_node_s = 0.9
	c.zr_mo_t2_s = 2.0
	c.zr_mo_t4_s = 1.5
	c.zr_mo_lost_wall_s = 0.7
	c.zr_mo_lost_hold_s = 0.1
	c.zr_mo_recolour_from_s = 0.1
	c.zr_mo_recolour_s = 0.3
	c.zr_mo_flicker_from_s = 0.2
	c.zr_mo_flicker_s = 2.0
	c.zr_mo_t3_s = 1.7
	assert_almost_eq(CityZoomMotion.duration(c, CityZoomMotion.K_NODE_IN), 0.9, EPS, "node in")
	assert_almost_eq(CityZoomMotion.duration(c, CityZoomMotion.K_T2), 2.0, EPS, "T2")
	assert_almost_eq(CityZoomMotion.duration(c, CityZoomMotion.K_T4), 1.5, EPS, "T4")
	assert_almost_eq(CityZoomMotion.duration(c, CityZoomMotion.K_T4_LOST), 1.5 + 0.7 + 0.1, EPS, "T4 lost")
	assert_almost_eq(CityZoomMotion.duration(c, CityZoomMotion.K_WON), 0.4, EPS, "won recolour")
	assert_almost_eq(CityZoomMotion.duration(c, CityZoomMotion.K_LOSE), 2.2, EPS, "lost flicker")
	assert_almost_eq(BRoomFx.duration(c, BRoomFx.K_T3), 1.7, EPS, "T3")
	var e: PackedFloat32Array = CityZoomMotion.entry_beats()
	assert_almost_eq(e[0], Motion.entry(&"entry_reveal").duration, EPS, "REVEAL from ui_motion")
	assert_almost_eq(CityZoomMotion.duration(c, CityZoomMotion.K_EXIT), e[0] + e[1] + e[2]
		+ Motion.entry(&"entry_dive").duration * (c.zr_pz_dive_k if c.zr_pz_on else 1.0), EPS,
		"the jack-out's street side: the entry beats and the dive backwards (PZ1: as long as the dive from the map)")
	c.zr_mo_cam_trans = Tween.TRANS_LINEAR
	assert_almost_eq(CityZoomMotion.cam_share(c, CityZoomMotion.K_T4, 0.75), 0.5, EPS, "the named transition is the config's")
	assert_almost_eq(_cfg.zr_mo_t2_s, 1.2, EPS, "v6 T2 1.2 s")
	assert_almost_eq(_cfg.zr_mo_t4_s, 0.8, EPS, "v6 T4 0.8 s back")
	assert_almost_eq(_cfg.zr_mo_t3_s, 1.2, EPS, "v6 T3 1.2 s")
	for path in ["res://scripts/city3d/city_zoom_motion.gd", "res://scripts/ui/b/b_street_motion.gd", "res://scripts/ui/b/b_room_fx.gd"]:
		var src: String = FileAccess.get_file_as_string(path)
		var re := RegEx.create_from_string("(?m)^[^#\\n]*\\b(t|sec|seconds|dur)\\b\\s*[-+*/<>=]+\\s*[0-9]+\\.[0-9]*[1-9]")
		assert_null(re.search(src), "%s: no literal timing" % path)


## The reward seam (build SC3): the page goes back into the room and is freed whether or not each stream has its own source.
func test_reward_bits_from_the_items_land() -> void:
	var fx := BRoomFx.new()
	add_child_autofree(fx)
	var page := Control.new()
	add_child(page)
	var done: Array[int] = [0]
	var count := func() -> void: done[0] += 1
	fx.close_page(page, Vector2(640, 340), [Vector2(10, 10), Vector2(640, 680)] as Array[Vector2], count, [Vector2(300, 300)] as Array[Vector2])
	MotionSkip.complete_all(fx)
	assert_false(fx.playing(), "landed")
	assert_eq(done[0], 1, "done once")
	assert_true(not is_instance_valid(page) or page.is_queued_for_deletion(), "the page is freed")


## Batch 3 (v6 T1 K9 / T5 K3): the jack's REVEAL turns each room's front to bits left to right (opening) and the jack-out's
## reverse right to left (closing), once per room; the jack-out tells the street when its dive back begins.
func test_the_jack_turns_the_fronts_in_order() -> void:
	var mo := BStreetMotion.new()
	add_child_autofree(mo)
	mo.setup(_cfg, null, null, null)
	mo.natural = _natural.duplicate()
	mo.framed(_wide, _recs())
	if not BStreetMotion.animates():
		pass_test("no animation here")
		return
	var seen: Array = []
	mo.front_turned.connect(func(id: int, closing: bool) -> void: seen.append([id, closing]))
	var dove: Array[int] = [0]
	mo.dive_back.connect(func() -> void: dove[0] += 1)
	mo.land()
	mo.play(CityZoomMotion.K_ENTRY)
	mo.hold = true
	var dur: float = CityZoomMotion.duration(_cfg, CityZoomMotion.K_ENTRY)
	for i in STEPS + 1:
		mo.seek(dur * float(i) / float(STEPS))
	var order: Dictionary = CityZoomMotion.order_lr(_wide, _centres)
	var opened: Array = []
	for e: Array in seen:
		assert_false(bool(e[1]), "the REVEAL opens")
		opened.append(int(e[0]))
	var want: int = 0
	for id: int in _natural:
		if float(_natural[id]) > 0.0:
			want += 1
	assert_eq(opened.size(), want, "each open room's front once")
	for i in range(1, opened.size()):
		assert_true(float(order[opened[i]]) >= float(order[opened[i - 1]]), "left to right")
	mo.hold = false
	mo.complete_motion()
	seen.clear()
	mo.play(CityZoomMotion.K_EXIT)
	mo.hold = true
	var dx: float = CityZoomMotion.duration(_cfg, CityZoomMotion.K_EXIT)
	for i in STEPS + 1:
		mo.seek(dx * float(i) / float(STEPS))
	assert_eq(seen.size(), want, "each front back to bits once")
	for i in range(1, seen.size()):
		assert_true(bool(seen[i][1]), "closing")
		assert_true(float(order[int(seen[i][0])]) <= float(order[int(seen[i - 1][0])]), "right to left")
	assert_eq(dove[0], 1, "the dive back is told once")


## RC4b: a stacked underground room (tier 1 under a tier 0 room on one lot): T2 onto either frames that room in the middle with
## only it open; the two rank and order deterministically (ties by id); T4 lost holds the lower room with its wall shut.
func test_stacked_rooms_frame_and_cut_apart() -> void:
	var centres: Dictionary = _centres.duplicate()
	var top: Vector3 = centres[ROOM]
	centres[7] = Vector3(top.x, -8.0, top.z)
	var nat: Dictionary = _natural.duplicate()
	nat[7] = 1.0
	for room: int in [ROOM, 7]:
		var rank: Dictionary = CityZoomMotion.ranks(centres, room)
		var other: int = 7 if room == ROOM else ROOM
		assert_eq(int(rank[other]), 1, "the room stacked on the same lot ranks first")
		var cx: Dictionary = {"wide": _wide, "centre": centres[room], "room": room, "natural": nat, "lost": false,
			"start": _wide, "rank": rank, "order": CityZoomMotion.order_lr(_wide, centres)}
		var s: Dictionary = CityZoomMotion.state_at(_cfg, CityZoomMotion.K_T2, CityZoomMotion.duration(_cfg, CityZoomMotion.K_T2),
			CityZoomMotion.Mode.WIDE, cx)
		assert_almost_eq((s["cam"] as CityIsoCamera).project(centres[room]).x, VS.x * 0.5, 0.5, "room %d in the middle" % room)
		assert_almost_eq(float((s["walls"] as Dictionary)[room]["open"]), 1.0, EPS, "room %d open" % room)
		assert_almost_eq(float((s["walls"] as Dictionary)[other]["open"]), 0.0, EPS, "the stacked room %d shut" % other)
		cx["lost"] = true
		var l: Dictionary = CityZoomMotion.state_at(_cfg, CityZoomMotion.K_T4_LOST, CityZoomMotion.duration(_cfg, CityZoomMotion.K_T4_LOST),
			CityZoomMotion.Mode.COMBAT_LOST, cx)
		assert_almost_eq(float((l["walls"] as Dictionary)[room]["open"]), 0.0, EPS, "lost room %d shut" % room)
		assert_almost_eq(float((l["walls"] as Dictionary)[other]["open"]), 1.0, EPS, "the stacked room %d back to its own" % other)
	var o: Dictionary = CityZoomMotion.order_lr(_wide, centres)
	assert_ne(float(o[ROOM]), float(o[7]), "stacked rooms still order apart (by id)")


func test_the_jack_lights_rooms_with_their_walls() -> void:
	assert_almost_eq(CityZoomMotion.jack_light(_cfg, 0.0, 1.0), _cfg.zr_mo_jack_dark_k, EPS, "shut: dark")
	assert_almost_eq(CityZoomMotion.jack_light(_cfg, 1.0, 1.0), 1.0, EPS, "open: its own light")
	assert_almost_eq(CityZoomMotion.jack_light(_cfg, 0.5, 1.0), lerpf(_cfg.zr_mo_jack_dark_k, 1.0, 0.5), EPS, "between")
	assert_almost_eq(CityZoomMotion.jack_light(_cfg, 0.0, 0.0), 1.0, EPS, "a room the street keeps shut is left as it is")


## SC3's seams (STATE_screens.md SC3): a reward screen's page under the frame blooms and rises (page_root), its alpha goes
## through set_page_alpha, and the loss printout types in by set_reveal; the screen itself (scrim, frame) is left alone.
func test_room_bits_use_sc3_page_seams() -> void:
	var fx := BRoomFx.new()
	add_child_autofree(fx)
	if not BStreetMotion.animates():
		pass_test("no animation here")
		return
	var won := SeamScreen.new()
	add_child_autofree(won)
	fx.bloom(Vector2(100, 100), won)
	assert_almost_eq(won.alpha, 0.0, EPS, "the page starts hidden through set_page_alpha")
	assert_almost_eq(won.modulate.a, 1.0, EPS, "the screen (scrim and frame) is not faded")
	fx.seek(_cfg.zr_mo_bloom_from_s + _cfg.zr_mo_bloom_s * 0.5)
	assert_true(won.page.scale.x < 1.0, "the page under the frame scales up from the room")
	var lost := SeamScreen.new()
	lost.paper = SeamPrintout.new()
	add_child_autofree(lost)
	add_child_autofree(lost.paper)
	fx.loss_page(lost)
	assert_almost_eq(lost.paper.k, 0.0, EPS, "the printout starts blank")
	MotionSkip.complete_all(fx)
	assert_almost_eq(won.alpha, 1.0, EPS, "the won page is in")
	assert_eq(won.page.scale, Vector2.ONE, "the won page at its size")
	assert_almost_eq(lost.paper.k, 1.0, EPS, "the printout typed in by set_reveal")
	assert_eq(lost.page.position, Vector2.ZERO, "the loss page risen into place")


## A reward screen as SC3 shows it to art (the page under its frame, the alpha seam, an optional printout).
class SeamScreen:
	extends Control
	var page := Control.new()
	var alpha: float = -1.0
	var paper: SeamPrintout = null

	func _init() -> void:
		add_child(page)

	func page_root() -> Control:
		return page

	func set_page_alpha(a: float) -> void:
		alpha = a
		page.modulate.a = a

	func printout() -> SeamPrintout:
		return paper


class SeamPrintout:
	extends Control
	var k: float = -1.0

	func set_reveal(p_k: float) -> void:
		k = p_k
