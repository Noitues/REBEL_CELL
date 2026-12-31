class_name FwSenditPlayer
extends Control
## FWB8 (B3c): plays one SEND IT (FwSenditPlayback) over the fight's wheel. Each event acts in the core's order at the timeline's times
## (wind-up, travel along its forecast arch, contact flash + chromatic shake, splat / sticker, number change), the board switches to that
## event's core board at its number change, a take / loss stamps the wedge, then the wheel ratchets round (THREAT arrow, buff ticks) and
## the fresh drips grow; the last board is the core's end state. It never reads or changes the fight: every board is a model the
## controller made from the core's states. One press (click / Space / Enter) lands the whole playback (MotionSkip).

signal finished

const SPARKS := 12
const SPARK_V_PX := 120.0
const SPARK_GRAVITY_PX := 70.0
const SPARK_SPREAD := 0.55
const SPRAY_AT := 14.0        ## the wind-up spray puff sits this far outside the inner rim
const HIT_AT := 30.0          ## wv3.js hitXY: R0 + 30
const STICKER_AT := 70.0
const STICKER_PRE_S := 0.15     ## the sticker's fx is built this long before its slap (the snapshot takes a frame)
const STICKER_TILT_ROOM := 6.0  ## px added round the slab + paper for the hand tilt
const TRAVEL_W := 5.0
const HEAD_R := 7.0
const RING_W := 2.5
const SHAKE_HALF_DEG := 15.0
const STAMP_ENV := Vector2(0.1, 0.25)
const THREAT_RING_PX := Vector2(30, 60)
const CAM_FOCUS_R := 250.0    ## pkMotion: focus_radius
const NEEDLE_LABEL_R := 36.0  ## pkNeedleLabel: R1 + 36
const BUFF_R := 19.0          ## pkState buffs: R1 + 19
const ARROW_HEAD_PX := 14.0
const TICK_PX := 10.0
const SECTOR_STEPS := 12
const DEG_PER_SLOT := 30.0
const DIM_INK := "#05070b"    ## sendit_lighting dim ink (FwSenditFx.DIM_INK)
const DIM_HALF_DEG := 15.4
const DIM_TAIL_S := 0.3
const GLOW_REACH_K := 2.2
const GLOW_GAIN := 0.9
const OUTLINE_W := 2.0        ## OUTLINES.md: wedge outlines are 2 to 5 px, alpha .65 to 1
const OUTLINE_ALPHA := 0.8
const FLASH_RING_W := 3.0
const FLASH_RING_ALPHA := 0.83
const DRIP_W := 5.0
const DRIP_END_R := 4.4
const SPARK_W := 1.4

var playback: FwSenditPlayback = null
var wheel: FwWheelView = null
var t: float = 0.0
var _running: bool = false
var _board: int = -999
var _wv: Dictionary = {}
var _geo: Dictionary = {}
var _red: Color
var _cyan: Color
var _stickers: Dictionary = {}   ## STFX5: "wedge|t0|target" -> the StickerFx of one BLOCK / PATCH sticker (slam in, dissolve out)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)
	MotionSkip.register(self)
	_wv = FwWheelSvg.glyphs()["WV"]
	_red = Color(_first_hex(FwKit.v(["send_it", "chromatic_shake", "colours"], {}), "red", String(_wv["bad"])))
	_cyan = Color(_first_hex(FwKit.v(["send_it", "chromatic_shake", "colours"], {}), "cyan", String(_wv["corp"])))


static func _first_hex(d: Variant, key: String, fallback: String) -> String:
	if d is Dictionary and (d as Dictionary).has(key):
		return String(d[key]).split("/")[0].strip_edges()
	return fallback


## Starts the playback on `p_wheel` (the turn-start board first).
func start(pb: FwSenditPlayback, p_wheel: FwWheelView) -> void:
	playback = pb
	wheel = p_wheel
	t = 0.0
	_board = -999
	_running = true
	_geo = (pb.models[FwSenditPlayback.START] as Dictionary).get("geometry", {})
	_clear_stickers()
	set_process(true)
	FwWedgeStore.ahead(pb.models.values())  # START, the events in their order, END
	_apply()


func _process(delta: float) -> void:
	if not _running:
		return
	t += delta
	if t >= playback.timeline.total:
		complete_motion()
		return
	_apply()


func _input(event: InputEvent) -> void:
	if _running:
		MotionSkip.handle(event, self)


## MotionSkip: the helper contract.
func motion_running() -> bool:
	return _running


## MotionSkip: the end state at once (the core's end board, the wheel at rest).
func complete_motion() -> void:
	if not _running:
		return
	t = playback.timeline.total
	_apply()
	_running = false
	set_process(false)
	_clear_stickers()
	_rest()
	queue_redraw()
	finished.emit()


func is_running() -> bool:
	return _running


## The board, the camera and the wheel's turn at t.
func _apply() -> void:
	var tl: FwSenditTimeline = playback.timeline
	var key: int = tl.board_at(t)
	if key != _board:
		_board = key
		wheel.build_model(playback.models.get(key, playback.end_model()), "live")
	var cam: Dictionary = tl.camera_at(t)
	var s: float = float(cam["scale"])
	var f: Vector2 = Vector2.ZERO
	if int(cam["wedge"]) >= 0:
		f = _pt(CAM_FOCUS_R, _angle(FwSenditPlayback.START, int(cam["wedge"])))
	for n: Control in [wheel, self]:
		n.scale = Vector2(s, s)
		n.position = f * (1.0 - s)
	var sp: Dictionary = tl.spin
	if key != FwSenditPlayback.END:
		wheel.spin_deg = (tl.rot_at(t) - float(sp.get("rot0", 0))) * DEG_PER_SLOT
		wheel.drip_k = 1.0
	else:
		wheel.spin_deg = 0.0
		var spin_step: Dictionary = sp
		wheel.drip_k = float(tl.sample(spin_step, "fresh_drips_grow", t)["grow_k"]) if not sp.is_empty() else 1.0
	wheel.queue_redraw()
	_sync_stickers(tl)
	queue_redraw()


## STFX5: every BLOCK / PATCH sticker is one StickerFx scrubbed from the timeline: it slams on at the contact and dissolves along the
## timeline's own fade window (dissolve progress = 1 - the track's alpha). Same t = same frame; no RNG. Headless (no snapshot) the
## old flat draw stays (`_sticker_fx_live`).
func _sync_stickers(tl: FwSenditTimeline) -> void:
	var live: Dictionary = {}
	for st: Dictionary in tl.steps:
		if String(st["kind"]) != "act":
			continue
		for tr: Dictionary in tl.tracks_of(st):
			var nm: String = String(tr["name"])
			if nm != "block_sticker" and nm != "heal_sticker":
				continue
			var a: float = float(tr["a"])
			if t < a - STICKER_PRE_S or t > float(tr["b"]):
				continue
			var on: Array[int] = _targets(st)
			if on.is_empty():
				on.append(int(st["wedge"]))
			for j: int in on:
				var key: String = "%d|%d|%d" % [int(st["wedge"]), roundi(float(st["t0"]) * 1000.0), j]
				live[key] = true
				var fx: StickerFx = _stickers.get(key) as StickerFx
				if fx == null:
					fx = StickerFx.new()
					add_child(fx)
					fx.set_painter(_sticker_painter(st, j, nm), _sticker_face(j))
					_stickers[key] = fx
				var v: Dictionary = tl.sample(st, nm, t)
				fx.scrub(maxf(t - a, 0.0) * 1000.0, 1.0 - float(v["alpha"]))
				fx.visible = fx.visible and t >= a
	for key: String in _stickers.keys():
		if not live.has(key):
			(_stickers[key] as StickerFx).queue_free()
			_stickers.erase(key)


func _clear_stickers() -> void:
	for key: String in _stickers.keys():
		(_stickers[key] as StickerFx).queue_free()
	_stickers.clear()


## The sticker's own rect (slab + die-cut + room for the tilt) about its place on the wheel.
func _sticker_face(j: int) -> Rect2:
	var half: Vector2 = FwSenditStickerArt.SLAB * 0.5 + Vector2.ONE * (FwKit.DIE_CUT_PX + STICKER_TILT_ROOM)
	return Rect2(_pt(_r0() + STICKER_AT, _angle(FwSenditPlayback.START, j)) - half, half * 2.0)


func _sticker_painter(st: Dictionary, j: int, nm: String) -> Callable:
	var face: Rect2 = _sticker_face(j)
	var word: String = TextDb.mark("BLOCK") if nm == "block_sticker" else TextDb.mark("PATCH")
	var col: Color = FwKit.type_colour(str(st["type"]))
	var paper := Color(String(_wv["paper"]))
	var ink := Color(String(_wv["ink"]))
	var icon: String = String(FwSenditStickerArt.ICONS[nm])
	return func(ci: CanvasItem, origin: Vector2) -> void:
		FwSenditStickerArt.draw_sticker(ci, origin + face.get_center(), word, col, paper, ink, 1.0, 1.0, FwSenditStickerArt.rng_for(st, j, "sticker"), icon)


## True while a sticker's StickerFx draws it (the flat draw is the headless / first-frame fallback).
func _sticker_fx_live(st: Dictionary, j: int) -> bool:
	var fx: StickerFx = _stickers.get("%d|%d|%d" % [int(st["wedge"]), roundi(float(st["t0"]) * 1000.0), j]) as StickerFx
	return fx != null and DisplayServer.get_name() != "headless"


func _rest() -> void:
	if wheel == null:
		return
	wheel.spin_deg = 0.0
	wheel.drip_k = 1.0
	for n: Control in [wheel, self]:
		n.scale = Vector2.ONE
		n.position = Vector2.ZERO
	wheel.queue_redraw()


# ---------- geometry from the boards' models ----------

func _pt(r: float, deg: float) -> Vector2:
	var c := Vector2(float(_geo.get("cx", 960)), float(_geo.get("cy", 468)))
	return c + Vector2(cos(deg_to_rad(deg)), sin(deg_to_rad(deg))) * r


func _r0() -> float:
	return float(_geo.get("R0", 146))


func _r1() -> float:
	return float(_geo.get("R1", 372))


func _wedge(key: int, i: int) -> Dictionary:
	var m: Dictionary = playback.models.get(key, {})
	var ws: Array = m.get("wedges", [])
	return ws[i] if i >= 0 and i < ws.size() else {}


func _angle(key: int, i: int) -> float:
	return float(_wedge(key, i).get("angle_deg", 0.0))


func _side_col(side: Variant) -> Color:
	return Color(String(_wv["you"] if str(side) == FwResolver.P else _wv["corp"]))


## The reach item of an acting wedge (the turn-start forecast pen's targets); empty when the forecast has none for it.
func _reach(i: int, late: bool) -> Dictionary:
	for it: Dictionary in (playback.models[FwSenditPlayback.START] as Dictionary).get("reach", []):
		if int(it["i"]) == i and bool(it.get("late", false)) == late:
			return it
	return {}


func _targets(st: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var it: Dictionary = _reach(int(st["wedge"]), bool(st.get("late", false)))
	for j: Variant in it.get("tg", []):
		out.append(int(j))
	return out


## The wedges whose numbers changed with an event (its board against the board before it).
func _changed(ev: int) -> Array[int]:
	var out: Array[int] = []
	var before: int = ev - 1 if ev > 0 else FwSenditPlayback.START
	var a: Array = (playback.models.get(before, {}) as Dictionary).get("wedges", [])
	var b: Array = (playback.models.get(ev, {}) as Dictionary).get("wedges", [])
	for i in mini(a.size(), b.size()):
		for f: String in ["hp", "block", "side"]:
			if str(a[i][f]) != str(b[i][f]):
				out.append(i)
				break
	return out


# ---------- drawing ----------

func _draw() -> void:
	if not _running or playback == null:
		return
	var tl: FwSenditTimeline = playback.timeline
	_draw_dim(tl)
	for st: Dictionary in tl.steps:
		var kind: String = String(st["kind"])
		if kind == "spin":
			_draw_spin_end(st)
			continue
		var t1: float = float(st["t1"])
		if t < float(st["t0"]) - 0.001 or t > t1 + FwKit.f(["send_it", "persist_s"], 0.9):
			continue
		match kind:
			"act", "skip":
				for tr: Dictionary in tl.tracks_of(st):
					if t >= float(tr["a"]) and t <= float(tr["b"]):
						_draw_track(st, String(tr["name"]), tl.sample(st, String(tr["name"]), t))
				_draw_corp_flake(st)
			"take", "loss":
				if t <= t1:
					_draw_stamp(st)
			"threat":
				if t <= t1:
					_draw_ring(int(st["wedge"]), FwSenditTimeline.ramp(t, float(st["t0"]), t1), _side_col(FwResolver.C))
			"late":
				if t <= t1:
					_draw_ring(int(st["wedge"]), FwSenditTimeline.ramp(t, float(st["t0"]), t1), Color(String(_wv["paper"])))


func _draw_track(st: Dictionary, name_: String, v: Dictionary) -> void:
	var i: int = int(st["wedge"])
	var a: float = _angle(FwSenditPlayback.START, i)
	var col: Color = _side_col(st["side"])
	var ours: bool = str(st["side"]) == FwResolver.P
	match name_:
		"windup":
			if ours:
				draw_circle(_pt(_r0() + SPRAY_AT, a), float(v["radius"]), Color(col, float(v["alpha"])))
			else:
				draw_arc(_pt(_r0() + SPRAY_AT, a), float(v["radius"]), 0.0, TAU, 32, Color(col, float(v["alpha"])), RING_W, true)
		"travel":
			for j: int in _targets(st):
				var pts: Array[Vector2] = _arch(a, _angle(FwSenditPlayback.START, j), not ours)
				var cut: PackedVector2Array = _cut(pts, float(v["p"]))
				if cut.size() >= 2:
					draw_polyline(cut, col, TRAVEL_W, true)
					draw_circle(cut[cut.size() - 1], HEAD_R, col)
		"hit_flash":
			for j: int in _targets(st):
				_draw_hit_flash(st, j, ours, v)
		"chromatic_shake":
			for j: int in _targets(st):
				if String(_wedge(FwSenditPlayback.START, j).get("side", "")) != "ours":
					continue   # only when the target is our wedge
				var aj: float = _angle(FwSenditPlayback.START, j)
				var sec: PackedVector2Array = _sector(aj)
				draw_colored_polygon(sec, Color(_red, float(v["fill_alpha"])))
				_outline(sec, Vector2(float(v["red_dx"]), float(v["red_dy"])), Color(_red, float(v["stroke_alpha"])))
				_outline(sec, Vector2(float(v["cyan_dx"]), float(v["cyan_dy"])), Color(_cyan, float(v["stroke_alpha"])))
		"sparks":
			for j: int in _targets(st):
				var hp: Vector2 = _pt(_r0() + HIT_AT, _angle(FwSenditPlayback.START, j))
				var pr: float = float(v["progress"])
				for k in SPARKS:
					var d: Vector2 = Vector2.from_angle(TAU * k / SPARKS + j) * SPARK_V_PX * SPARK_SPREAD
					var tip: Vector2 = hp + d * pr + Vector2(0.0, SPARK_GRAVITY_PX * pr * pr)
					draw_line(hp + d * pr * 0.6, tip, Color(Color(String(_wv["paper"])), float(v["fade"])), RING_W, true)
		"splat":
			for j: int in _targets(st):
				_draw_splat(st, j, v)
		"block_sticker", "heal_sticker":
			var on: Array[int] = _targets(st)
			if on.is_empty():
				on.append(i)
			var word: String = TextDb.mark("BLOCK") if name_ == "block_sticker" else TextDb.mark("PATCH")
			for j: int in on:
				if _sticker_fx_live(st, j):
					continue
				FwSenditStickerArt.draw_sticker(self, _pt(_r0() + STICKER_AT, _angle(FwSenditPlayback.START, j)), word, FwKit.type_colour(str(st["type"])),
						Color(String(_wv["paper"])), Color(String(_wv["ink"])), float(v["scale"]), float(v["alpha"]), FwSenditStickerArt.rng_for(st, j, "sticker"), FwSenditStickerArt.ICONS[name_])
		"number_change":
			var ra: float = float(FwWheelSvg.glyphs()["RA"]["hp"])
			for j: int in _changed(int(st["ev"])):
				var p: Vector2 = _pt(ra, _angle(FwSenditPlayback.START, j) - 4.2)
				if ours:
					draw_circle(p, float(v["radius"]), Color(FwKit.WHITE, float(v["alpha"]) * 0.5))
				elif float(v["u"]) < 0.5:
					var w: float = float(v["radius"]) * 1.4
					draw_line(p - Vector2(w, 0.0), p - Vector2(w, 0.0) + Vector2(2.0 * w * float(v["u"]) * 2.0, 0.0),
							Color(FwKit.WHITE, 0.9), RING_W * 2.0, true)


## sendit_lighting dim: the wedges an attack beat does not involve darken while it plays (the strongest beat wins).
func _draw_dim(tl: FwSenditTimeline) -> void:
	var by_wedge: Dictionary = {}
	for st: Dictionary in tl.steps:
		if String(st["kind"]) != "act" or String(st.get("type", "")) != FwResolver.ATTACK:
			continue
		var k: float = FwSenditHitArt.dim_k(t, float(st["tw"]), float(st["contact"]) + DIM_TAIL_S)
		if k <= 0.0:
			continue
		var involved: Array[int] = [int(st["wedge"])]
		involved.append_array(_targets(st))
		for i in _wedge_count():
			if not involved.has(i):
				by_wedge[i] = maxf(float(by_wedge.get(i, 0.0)), k)
	var ink := Color(DIM_INK)
	for i: int in by_wedge:
		draw_colored_polygon(_sector_poly(_angle(FwSenditPlayback.START, i), DIM_HALF_DEG, _r0() - 3.0, _r1() + 6.0), Color(ink, float(by_wedge[i])))


func _wedge_count() -> int:
	return ((playback.models[FwSenditPlayback.START] as Dictionary).get("wedges", []) as Array).size()


func _sector_poly(a: float, half: float, r_in: float, r_out: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in SECTOR_STEPS + 1:
		out.append(_pt(r_out, a - half + 2.0 * half * q / SECTOR_STEPS))
	for q in SECTOR_STEPS + 1:
		out.append(_pt(r_in, a + half - 2.0 * half * q / SECTOR_STEPS))
	return out


func _glow(p: Vector2, reach: float, col: Color, gain: float) -> void:
	for d: Dictionary in FwSenditHitArt.glow_discs(reach, gain):
		draw_circle(p, float(d["r"]), Color(col, float(d["a"])))


## The hit flash on target wedge j. Ours: a coloured spray glow. Corp: the clean look, a thin white wedge outline, a flash ring and a glow.
func _draw_hit_flash(st: Dictionary, j: int, ours: bool, v: Dictionary) -> void:
	var a: float = maxf(0.0, float(v["alpha"]))
	var p: Vector2 = _pt(_r0() + HIT_AT, _angle(FwSenditPlayback.START, j))
	var r: float = float(v["radius"])
	if ours:
		_glow(p, r * GLOW_REACH_K, _side_col(st["side"]), a * GLOW_GAIN)
		return
	_glow(p, r * GLOW_REACH_K, Color(FwKit.WHITE), a * GLOW_GAIN)
	var poly: PackedVector2Array = _sector_poly(_angle(FwSenditPlayback.START, j), DEG_PER_SLOT * 0.5, _r0() - 3.0, _r1() + 6.0)
	poly.append(poly[0])
	draw_polyline(poly, Color(FwKit.WHITE, OUTLINE_ALPHA * a), OUTLINE_W, true)
	draw_arc(p, r, 0.0, TAU, 40, Color(FwKit.WHITE, FLASH_RING_ALPHA * a), FLASH_RING_W, true)


## Our ATTACK contact on target wedge j: a spray blob, a splat cluster and a drip in the type hues (recipe 3.4), popping in and fading.
func _draw_splat(st: Dictionary, j: int, v: Dictionary) -> void:
	var p: Vector2 = _pt(_r0() + HIT_AT, _angle(FwSenditPlayback.START, j))
	var hues: Array = FwSenditHitArt.hues(String(st["type"]))
	var al: float = float(v["alpha"])
	var sc: float = float(v["scale"])
	var rng: FwRng8 = FwSenditHitArt.rng_for(st, j, "splat")
	var hue0: Color = Color(str(hues[0]))
	var poly: PackedVector2Array = FwSenditHitArt.blob(rng)
	var pts := PackedVector2Array()
	for q: Vector2 in poly:
		pts.append(p + q * sc)
	draw_colored_polygon(pts, Color(hue0, al))
	for d: Dictionary in FwSenditHitArt.cluster(rng, hues):
		draw_circle(p + (d["pos"] as Vector2) * sc, float(d["r"]) * sc, Color(d["col"] as Color, float(d["a"]) * al))
	var dl: float = float(v["drip_len_px"])
	if dl > 0.0:
		var top: Vector2 = p + FwSenditHitArt.SPLAT_PAD_PX
		var col: Color = Color(hue0, al)
		draw_line(top, top + Vector2(0.0, dl), col, DRIP_W, true)
		draw_circle(top + Vector2(0.0, dl), DRIP_END_R, col)


## A corp ATTACK on our wedge: a paint flake flung off it and four white sparks (recipe 3.4).
func _draw_corp_flake(st: Dictionary) -> void:
	if String(st["kind"]) != "act" or String(st.get("type", "")) != FwResolver.ATTACK or String(st["side"]) == FwResolver.P:
		return
	var u: float = t - float(st["contact"])
	if u < 0.0 or u > FwSenditHitArt.FLAKE_S:
		return
	for j: int in _targets(st):
		var w: Dictionary = _wedge(FwSenditPlayback.START, j)
		if String(w.get("side", "")) != "ours":
			continue
		var p: Vector2 = _pt(_r0() + HIT_AT, _angle(FwSenditPlayback.START, j))
		var fl: Dictionary = FwSenditHitArt.flake(FwSenditHitArt.rng_for(st, j, "flake"), u)
		var hue0: Color = Color(str(FwSenditHitArt.hues(String(w.get("type", "ATTACK")))[0]), float(fl["alpha"]))
		var xf := Transform2D(float(fl["rot"]), p + (fl["pos"] as Vector2))
		var poly := PackedVector2Array()
		for q: Vector2 in FwSenditHitArt.FLAKE_POLY:
			poly.append(xf * q)
		draw_colored_polygon(poly, hue0)
		for sp: Dictionary in FwSenditHitArt.hit_sparks(FwSenditHitArt.rng_for(st, j, "spark"), u):
			draw_line(p + (sp["from"] as Vector2), p + (sp["to"] as Vector2), Color(FwKit.WHITE, 0.9), SPARK_W, true)


func _draw_stamp(st: Dictionary) -> void:
	var j: int = int(st["wedge"])
	var a: float = _angle(FwSenditPlayback.START, j)
	var k: float = FwSenditTimeline.env(t, float(st["t0"]), float(st["t1"]), STAMP_ENV.x, STAMP_ENV.y)
	var word: String = TextDb.mark("TAKEN") if String(st["kind"]) == "take" else TextDb.mark("LOST")
	FwSenditStickerArt.draw_stamp(self, _pt((_r0() + _r1()) * 0.5, a), word, _red, deg_to_rad(a + 90.0), 1.25 - 0.25 * k, k, j)


func _draw_ring(i: int, u: float, col: Color) -> void:
	var p: Vector2 = _pt((_r0() + _r1()) * 0.5, _angle(FwSenditPlayback.START, i))
	draw_arc(p, lerpf(THREAT_RING_PX.x, THREAT_RING_PX.y, u), 0.0, TAU * maxf(u, 0.05), 40, Color(col, 1.0 - 0.6 * u), RING_W * 1.5, true)


## The spin's end: from the buffs drop, a pen tick on each new corp buff and an arrow from each needle to its new THREAT.
func _draw_spin_end(sp: Dictionary) -> void:
	if t < float(sp["tc"]):
		return
	var k: float = FwSenditTimeline.ramp(t, float(sp["tc"]), float(sp["t1"]))
	var corp: Color = Color(_side_col(FwResolver.C), k)
	var end: Dictionary = playback.end_model()
	var start_ws: Array = (playback.models[FwSenditPlayback.START] as Dictionary).get("wedges", [])
	for w: Dictionary in end.get("wedges", []):
		var i: int = int(w["index"])
		if String(w["side"]) != "corp" or i >= start_ws.size():
			continue
		var nb: int = (w.get("buffs", []) as Array).size()
		var ob: int = (start_ws[i].get("buffs", []) as Array).size()
		if nb > ob:
			var p: Vector2 = _pt(_r1() + BUFF_R + TICK_PX, float(w["angle_deg"]))
			draw_polyline(PackedVector2Array([p + Vector2(-TICK_PX, 0), p + Vector2(-TICK_PX * 0.3, TICK_PX * 0.7), p + Vector2(TICK_PX, -TICK_PX)]),
					corp, RING_W * 1.4, true)
	for nd: Dictionary in end.get("needles", []):
		var wi: int = int(nd["wedge"])
		var w2: Dictionary = (end["wedges"] as Array)[wi]
		if not bool(w2.get("threat", false)):
			continue
		var a: float = float(nd["angle_deg"])
		var from: Vector2 = _pt(_r1() + NEEDLE_LABEL_R + ARROW_HEAD_PX * 2.0, a + 6.0)
		var to: Vector2 = _pt(_r1() - ARROW_HEAD_PX, a)
		var tip: Vector2 = from.lerp(to, k)
		draw_line(from, tip, corp, RING_W * 1.6, true)
		var dir: Vector2 = (to - from).normalized()
		draw_polyline(PackedVector2Array([tip - dir.rotated(0.5) * ARROW_HEAD_PX, tip, tip - dir.rotated(-0.5) * ARROW_HEAD_PX]), corp,
				RING_W * 1.6, true)


func _arch(a: float, bt: float, corp: bool) -> Array[Vector2]:
	var b: float = a + (fposmod(fposmod(bt - a, 360.0) + 540.0, 360.0) - 180.0)
	return FwWheelPen.arch_pts(_geo, a, b, corp)


static func _cut(pts: Array[Vector2], p: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if pts.size() < 2:
		return out
	var x: float = clampf(p, 0.0, 1.0) * (pts.size() - 1)
	var n: int = floori(x)
	for q in mini(n + 1, pts.size()):
		out.append(pts[q])
	if n + 1 < pts.size():
		out.append(pts[n].lerp(pts[n + 1], x - n))
	return out


func _sector(a: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in SECTOR_STEPS + 1:
		out.append(_pt(_r1(), a - SHAKE_HALF_DEG + 2.0 * SHAKE_HALF_DEG * q / SECTOR_STEPS))
	for q in SECTOR_STEPS + 1:
		out.append(_pt(_r0(), a + SHAKE_HALF_DEG - 2.0 * SHAKE_HALF_DEG * q / SECTOR_STEPS))
	return out


func _outline(poly: PackedVector2Array, off: Vector2, col: Color) -> void:
	var p2 := PackedVector2Array()
	for v in poly:
		p2.append(v + off)
	p2.append(p2[0])
	draw_polyline(p2, col, RING_W, true)
