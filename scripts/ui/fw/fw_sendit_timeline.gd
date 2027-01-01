class_name FwSenditTimeline
extends RefCounted
## FWB8 (B3c): the SEND IT playback as data. A port of the wheel generator's turn timeline (D:/rc_art/wv1 wv3.js buildTurn3 /
## scheduleEvents3 / boardAt3, the tween tracks of port_export/pk_wheel.js pkMotion, wv4 F4, wv5 F5), driven by the core's resolve
## events: it decides WHEN each event plays and what each tween reads at a time t, never what the event does (the boards come from
## the core). Pure: no Node, no state. The kit's sendit_motion.json is its golden (test_fwb8_sendit_motion).
##
## Input events (`build`): [{k: "act" | "skip" | "tick", i: slot (-1 for the tick), o: "P" / "C", late: bool, type: the wedge's type at
## the turn start, enh: a corp THREAT (under a needle, acts), flips: [{j: slot, to: "P" / "C"}] (owners changed by this event)}].
## Output: steps (the JSON's step records, plus `ev` = the event index), boards ({t, ev}: event ev's board shows from t; ev -1 = the
## turn start, ev -2 = after the spin), cams, caps, spin, total.

const FPS := 60
const EPS := 1e-9
## Generator constants that the kit's port_params.json does not carry (wv3.js:14 T3.gap, scheduleEvents3, pkMotion formulas).
const GROUP_GAP_S := -0.05           ## T3.gap: the next type starts as this one's last action lands
const SECOND_START_K := 0.8          ## a second play starts at prev start + dur * prev scale * 0.8
const CONTACT_MIN_GAP_S := 0.05      ## two contacts are at least this far apart
const WINDUP_TAIL_S := 0.05          ## the windup track runs to contact + this
const WINDUP_RAMP_TAIL_S := 0.06     ## the windup puff ramps to tw + this
const TRAVEL_TAIL_S := 0.04
const TICK_CHANGE_S := 0.35          ## the virus tick's numbers change this long after its start
const TICK_BIG_LAG_S := 0.12         ## a take / loss from the tick starts this long after its number change
const CAM_LEAD_S := 0.05             ## a take / loss camera starts this long before the number change
const THREAT_CAM_TAIL_S := 0.15      ## a THREAT camera holds this long past the threat's last action
const SETTLE_OVERLAP_S := 0.2        ## the next group may start this long before a group's end
const SPIN_LEAD_S := 0.1             ## the ratchet starts this long after the spin caption
const SPIN_SETTLE_S := 0.04          ## the new board shows this long after the last slot
const RATCHET_EASE_SHARE := 0.8      ## backO((u - q) / 0.8)
const BACK_C1 := 1.9                 ## wv3.js backO
const CAM_TRACK_LEAD_S := 0.01
const CAM_TRACK_TAIL_S := 0.3
const SPLAT_GROW_S := 0.06
const SPLAT_SCALE0 := 0.4
const SPLAT_FADE_LAG_S := 0.2
const SPLAT_DRIP_LAG_S := 0.04
const SPLAT_DRIP_S := 0.5
const SPLAT_DRIP_PX := 46.0
const STICKER_SLAP_S := 0.1
const BLOCK_SCALE0 := 1.4
const BLOCK_FADE := Vector2(0.3, 0.55)
const HEAL_SCALE0 := 1.45
const HEAL_FADE := Vector2(0.1, 0.5)
const NUMBER_CHANGE_S := 0.22
const NUMBER_ALPHA := 0.85
const NUMBER_R := Vector2(18, 22)
const WINDUP_OURS_ALPHA := 0.7
const WINDUP_OURS_R := Vector2(14, 18)
const WINDUP_CORP_R := Vector2(6, 20)
const FLASH_R := Vector2(26, 70)
const SHAKE_VERTICAL := 0.3
const DRIP_TRACK_TAIL_S := 0.05
## Fields measured in px (the JSON's px_abs tolerance); every other field is a value (value_abs).
const PX_FIELDS: Array[String] = ["radius", "drip_len_px", "red_dx", "red_dy", "cyan_dx", "cyan_dy"]

var steps: Array[Dictionary] = []
var boards: Array[Dictionary] = []
var cams: Array[Dictionary] = []
var caps: Array[Dictionary] = []
var spin: Dictionary = {}
var total: float = 0.0

# timing table (port_params.json send_it / spin; wv3.js T3, wv4.js F4, wv5.js F5)
var _intro: float
var _wind: float
var _trav: float
var _frz: float
var _dur: float
var _rip: float
var _second: float
var _big: float
var _threat: float
var _late: float
var _tick: float
var _side: float
var _persist: float
var _push: float
var _env_in: float
var _env_out: float
var _flash: float
var _spark: float
var _shake: float
var _shake_px: float
var _shake_hz: float
var _shake_fill: float
var _shake_stroke: float
var _step: float
var _buffs: float
var _ring: float
var _draw: float
var _hold: float
var _fade: float
var _grow: float
var _grow_lag: float


func _init() -> void:
	_intro = FwKit.f(["send_it", "intro_s"], 0.34)
	_wind = FwKit.f(["send_it", "wind_up_s"], 0.1)
	_trav = FwKit.f(["send_it", "travel_s"], 0.2)
	_frz = FwKit.f(["send_it", "freeze_s"], 0.06)
	_dur = FwKit.f(["send_it", "action_total_s"], 0.5)
	_rip = FwKit.f(["send_it", "ripple_gap_s"], 0.15)
	_second = FwKit.f(["send_it", "second_play_scale"], 0.72)
	_big = FwKit.f(["send_it", "big_take_loss_s"], 0.9)
	_threat = FwKit.f(["send_it", "threat_preroll_s"], 0.28)
	_late = FwKit.f(["send_it", "late_ring_s"], 0.22)
	_tick = FwKit.f(["send_it", "virus_tick_s"], 0.7)
	_side = FwKit.f(["send_it", "side_gap_s"], 0.1)
	_persist = FwKit.f(["send_it", "persist_s"], 0.9)
	_push = FwKit.f(["send_it", "push_in"], 0.03)
	var env: Dictionary = FwKit.v(["send_it", "push_in_envelope_s"], {"in": 0.2, "out": 0.25})
	_env_in = float(env.get("in", 0.2))
	_env_out = float(env.get("out", 0.25))
	_flash = FwKit.f(["send_it", "hit_flash_s"], 0.12)
	_spark = FwKit.f(["send_it", "sparks_s"], 0.32)
	_shake = FwKit.f(["send_it", "chromatic_shake", "duration_s"], 0.2)
	_shake_px = FwKit.f(["send_it", "chromatic_shake", "amplitude_px"], 7.0)
	_shake_hz = FwKit.f(["send_it", "chromatic_shake", "angular_rate_rad_s"], 150.0)
	_shake_fill = FwKit.f(["send_it", "chromatic_shake", "fill_alpha"], 0.16)
	_shake_stroke = FwKit.f(["send_it", "chromatic_shake", "stroke_alpha"], 0.9)
	_step = FwKit.f(["spin", "per_wedge_step_s"], 0.2)
	_buffs = FwKit.f(["spin", "buffs_drop_s"], 0.22)
	_ring = FwKit.f(["spin", "ring_s"], 0.25)
	_draw = FwKit.f(["spin", "draw_s"], 0.45)
	_hold = FwKit.f(["spin", "hold_s"], 0.4)
	_fade = FwKit.f(["spin", "streak_fade_s"], 0.4)
	_grow = FwKit.f(["spin", "fresh_drip_grow_s"], 0.4)
	_grow_lag = FwKit.f(["spin", "grow_lag_s"], 0.05)


# ---------- the generator's easing (wv3.js:21-24) ----------

static func ramp(t: float, a: float, b: float) -> float:
	var d: float = b - a
	return clampf((t - a) / (d if d != 0.0 else 1e-6), 0.0, 1.0)


static func eo(x: float) -> float:
	return 1.0 - pow(1.0 - clampf(x, 0.0, 1.0), 3.0)


static func eio(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 4.0 * x * x * x if x < 0.5 else 1.0 - pow(-2.0 * x + 2.0, 3.0) / 2.0


static func back_o(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	var c3: float = BACK_C1 + 1.0
	return 1.0 + c3 * pow(x - 1.0, 3.0) + BACK_C1 * pow(x - 1.0, 2.0)


static func env(t: float, a: float, b: float, i: float, o: float) -> float:
	return minf(ramp(t, a, a + i), 1.0 - ramp(t, b - o, b))


## The first and last 1/60 s tick inside [a, b] (pkMotion ticks()).
static func ticks(a: float, b: float) -> Vector2i:
	return Vector2i(ceili(a * FPS - EPS), floori(b * FPS + EPS))


# ---------- the schedule (wv3.js buildTurn3 / scheduleEvents3) ----------

## Schedules a turn's events; `rot0` = the wheel's rot at the turn start, `k` = the signed slots the wheel turns (0 when it does not).
static func build(events: Array, rot0: int, k: int) -> FwSenditTimeline:
	var tl := FwSenditTimeline.new()
	tl._build(events, rot0, k)
	return tl


func _build(events: Array, rot0: int, k: int) -> void:
	boards = [{"t": -1.0, "ev": -1}]
	var t: float = _intro
	var side: String = ""
	var groups: Array = []
	for n in events.size():
		var e: Dictionary = events[n]
		if String(e["k"]) == FwPerks.EVENT_PERK:
			continue   # a perk's own event (TRACKER) has no wedge to play: the next event's board shows its result
		var tick: bool = String(e["k"]) == FwResolver.EVENT_TICK
		var sd: String = "VIRUS" if tick else ("LATE" if bool(e.get("late", false)) else ("YOURS" if String(e["o"]) == FwResolver.P else "CORP"))
		var ty: String = "tick" if tick else String(e.get("type", ""))
		if not groups.is_empty() and groups[-1]["sd"] == sd and groups[-1]["ty"] == ty:
			(groups[-1]["idx"] as Array).append(n)
		else:
			groups.append({"sd": sd, "ty": ty, "idx": [n]})
	var pause: float = 0.0
	for gp: Dictionary in groups:
		if String(gp["sd"]) != side:
			t = maxf(t, pause) + (_side if side != "" else 0.0)
			caps.append({"t0": t, "w": gp["sd"]})
			side = String(gp["sd"])
		if String(gp["ty"]) == "tick":
			var kk: int = int(gp["idx"][0])
			var e2: Dictionary = events[kk]
			var s: float = t
			var ch: float = s + TICK_CHANGE_S
			steps.append({"kind": "tick", "wedge": null, "type": null, "side": null, "second_play": false, "t0": s, "contact": null,
				"number_change": ch, "t1": s + _tick, "ev": kk})
			boards.append({"t": ch, "ev": kk})
			var end: float = s + _tick
			for f: Dictionary in e2.get("flips", []):
				var b0: float = ch + TICK_BIG_LAG_S
				_big_step(f, kk, b0)
				end = maxf(end, b0 + _big)
			t = end
			pause = end
			continue
		var r: Dictionary = _schedule(events, gp["idx"], t)
		t = maxf(float(r["last_c"]) + GROUP_GAP_S, float(r["pause"]))
		pause = maxf(pause, maxf(float(r["pause"]), float(r["end"]) - SETTLE_OVERLAP_S))
	t = maxf(t, pause) + _side
	caps.append({"t0": t, "w": "SPIN"})
	var sp: Dictionary = {"kind": "spin", "wedge": null, "type": null, "side": null, "second_play": false, "t0": t, "contact": null,
		"number_change": null, "k": k, "rot0": rot0}
	sp["tr"] = t + SPIN_LEAD_S + absi(k) * _step
	sp["tb"] = float(sp["tr"]) + SPIN_SETTLE_S
	sp["tc"] = float(sp["tb"]) + _buffs
	sp["tf"] = float(sp["tc"]) + _ring * 0.6
	sp["t1"] = float(sp["tf"]) + _draw
	sp["end"] = float(sp["t1"]) + _hold
	steps.append(sp)
	spin = sp
	boards.append({"t": sp["tb"], "ev": -2})
	total = float(sp["end"])
	boards.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["t"]) < float(b["t"]))


func _big_step(f: Dictionary, ev: int, t0: float) -> void:
	steps.append({"kind": "take" if String(f["to"]) == FwResolver.P else "loss", "wedge": int(f["j"]), "type": null, "side": null,
		"second_play": false, "t0": t0, "contact": null, "number_change": null, "t1": t0 + _big, "ev": ev})
	cams.append({"t0": t0 - CAM_LEAD_S, "t1": t0 + _big, "wedge": int(f["j"]), "threat_of": -1})


func _schedule(events: Array, idxs: Array, t: float) -> Dictionary:
	var prev_s: float = NAN
	var prev_i: int = -1
	var prev_sc: float = 1.0
	var prev_c: float = -1.0
	var first_s: float = 0.0
	var pause: float = 0.0
	var end: float = t
	var last_c: float = t
	for kv: Variant in idxs:
		var kk: int = int(kv)
		var e: Dictionary = events[kk]
		var i: int = int(e["i"])
		var late: bool = bool(e.get("late", false))
		var pe: Dictionary = events[kk - 1] if kk > 0 else {}
		var second: bool = prev_i == i and kk > 0 and String(e["k"]) == String(pe.get("k", "")) and late == bool(pe.get("late", false))
		var sc: float = _second if second else 1.0
		var s: float = t if is_nan(prev_s) else (prev_s + _dur * prev_sc * SECOND_START_K if second else first_s + _rip)
		s = maxf(s, pause)
		var enh: bool = String(e["o"]) == FwResolver.C and not late and bool(e.get("enh", false))
		if enh and not second:
			steps.append({"kind": "threat", "wedge": i, "type": null, "side": null, "second_play": false, "t0": s, "contact": null,
				"number_change": null, "t1": s + _threat, "until": null, "ev": kk})
			cams.append({"t0": s, "t1": null, "wedge": i, "threat_of": i})
			s += _threat
		if not second and late:
			steps.append({"kind": "late", "wedge": i, "type": null, "side": null, "second_play": false, "t0": s, "contact": null,
				"number_change": null, "t1": s + _late, "ev": kk})
			s += _late
		var c: float = s + (_wind + _trav) * sc
		if c < prev_c + CONTACT_MIN_GAP_S:
			s += prev_c + CONTACT_MIN_GAP_S - c
			c = prev_c + CONTACT_MIN_GAP_S
		var ch: float = c + _frz * sc
		var e1: float = s + _dur * sc
		steps.append({"kind": "skip" if String(e["k"]) == FwResolver.EVENT_SKIP else "act", "wedge": i, "type": e.get("type", null),
			"side": e["o"], "second_play": sc < 1.0, "sc": sc, "t0": s, "contact": c, "number_change": ch, "t1": e1, "tw": s + _wind * sc,
			"ev": kk, "late": late})
		boards.append({"t": ch, "ev": kk})
		for f: Dictionary in e.get("flips", []):
			_big_step(f, kk, ch)
			pause = ch + _big
			end = maxf(end, pause)
		for cm: Dictionary in cams:
			if int(cm["threat_of"]) == i:
				cm["t1"] = e1 + THREAT_CAM_TAIL_S
		for st: Dictionary in steps:
			if String(st["kind"]) == "threat" and int(st["wedge"]) == i:
				st["until"] = e1
		if not second:
			first_s = s
		prev_s = s
		prev_i = i
		prev_sc = sc
		prev_c = c
		last_c = c
		end = maxf(end, e1)
	return {"end": end, "last_c": last_c, "pause": pause}


# ---------- reading the timeline at a time ----------

## The board shown at time t: the index of the event whose board it is (-1 = the turn start, -2 = after the spin).
func board_at(t: float) -> int:
	var ev: int = -1
	for b: Dictionary in boards:
		if float(b["t"]) <= t:
			ev = int(b["ev"])
	return ev


## The wheel's rot at time t (fractional while the ratchet turns; wv3.js boardAt3).
func rot_at(t: float) -> float:
	var r0: float = float(spin.get("rot0", 0))
	var k: int = int(spin.get("k", 0))
	if spin.is_empty() or t < float(spin["t0"]):
		return r0
	if t >= float(spin["tb"]):
		return r0 + k
	var u: float = (t - float(spin["t0"]) - SPIN_LEAD_S) / _step
	var n: int = absi(k)
	var q: int = clampi(floori(u), 0, n)
	var f: float = 0.0 if (u < 0.0 or q >= n) else back_o((u - q) / RATCHET_EASE_SHARE)
	return r0 + signi(k) * minf(n, q + f)


## The camera at time t: {k, scale, wedge} (the largest push-in of the overlapping cameras).
func camera_at(t: float) -> Dictionary:
	var best: Dictionary = {"k": 0.0, "scale": 1.0, "wedge": -1}
	for cm: Dictionary in cams:
		var e: float = cam_k(cm, t)
		if e > float(best["k"]):
			best = {"k": e, "scale": 1.0 + _push * e, "wedge": int(cm["wedge"])}
	return best


func cam_k(cm: Dictionary, t: float) -> float:
	var t0: float = float(cm["t0"])
	var t1: float = float(cm["t1"]) if cm["t1"] != null else t0 + 1.0
	return eio(env(t, t0, t1, _env_in, _env_out))


## The tween tracks of a step: [{name, a, b}] (pkMotion's list, in its order).
func tracks_of(st: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var kind: String = String(st["kind"])
	if kind == "act" or kind == "skip":
		var ours: bool = String(st["side"]) == FwResolver.P
		var c: float = float(st["contact"])
		var e1: float = float(st["t1"])
		var ty: String = String(st["type"]) if st["type"] != null else ""
		out.append({"name": "windup", "a": float(st["t0"]), "b": c + WINDUP_TAIL_S})
		var act: bool = kind == "act"
		if act and (ty == FwResolver.ATTACK or ty == FwResolver.STATUS):
			out.append({"name": "travel", "a": float(st["tw"]), "b": c + TRAVEL_TAIL_S})
		if act and ty == FwResolver.ATTACK:
			out.append({"name": "hit_flash", "a": c, "b": c + _flash})
			if not ours:
				out.append({"name": "chromatic_shake", "a": c, "b": c + _shake})
			out.append({"name": "sparks", "a": c, "b": c + _spark})
			if ours:
				out.append({"name": "splat", "a": c, "b": e1 + _persist})
		if act and ty == FwResolver.DEFEND:
			out.append({"name": "block_sticker", "a": c, "b": c + BLOCK_FADE.y})
		if act and ty == FwResolver.HEAL:
			out.append({"name": "heal_sticker", "a": c, "b": e1 + HEAL_FADE.y})
		if act:
			out.append({"name": "number_change", "a": float(st["number_change"]), "b": float(st["number_change"]) + NUMBER_CHANGE_S})
	elif kind == "spin":
		out.append({"name": "wheel_rotation_slots", "a": float(st["t0"]), "b": float(st["tb"])})
		var g0: float = float(st["tr"]) + _grow_lag
		out.append({"name": "fresh_drips_grow", "a": g0, "b": g0 + _grow + DRIP_TRACK_TAIL_S})
		out.append({"name": "streak_fade", "a": float(st["tr"]), "b": float(st["tr"]) + _fade + DRIP_TRACK_TAIL_S})
	return out


## One track's values at time t (pkMotion's formulas). Empty for an unknown track.
func sample(st: Dictionary, track: String, t: float) -> Dictionary:
	var ours: bool = st.get("side") is String and String(st["side"]) == FwResolver.P
	var c: float = float(st["contact"]) if st.get("contact") != null else 0.0
	var e1: float = float(st["t1"])
	match track:
		"windup":
			var u: float = ramp(t, float(st["t0"]), float(st["tw"]) + WINDUP_RAMP_TAIL_S)
			if ours:
				return {"u": u, "alpha": WINDUP_OURS_ALPHA * sin(PI * u), "radius": WINDUP_OURS_R.x + WINDUP_OURS_R.y * u}
			return {"u": u, "alpha": 1.0 - u, "radius": WINDUP_CORP_R.x + WINDUP_CORP_R.y * u}
		"travel":
			return {"p": eio(ramp(t, float(st["tw"]), c))}
		"hit_flash":
			var uf: float = t - c
			return {"alpha": 1.0 - uf / _flash, "radius": FLASH_R.x + FLASH_R.y * uf / _flash}
		"chromatic_shake":
			var us: float = t - c
			var sh: float = 1.0 - us / _shake
			var j: float = sin(us * _shake_hz) * _shake_px * sh
			return {"red_dx": j, "red_dy": -j * SHAKE_VERTICAL, "cyan_dx": -j, "cyan_dy": j * SHAKE_VERTICAL,
				"fill_alpha": _shake_fill * sh, "stroke_alpha": _shake_stroke * sh}
		"sparks":
			return {"progress": eo(ramp(t, c, c + _spark)), "fade": 1.0 - ramp(t, c, c + _spark)}
		"splat":
			return {"scale": SPLAT_SCALE0 + (1.0 - SPLAT_SCALE0) * eo((t - c) / SPLAT_GROW_S),
				"alpha": 1.0 - ramp(t, e1 + SPLAT_FADE_LAG_S, e1 + _persist),
				"drip_len_px": SPLAT_DRIP_PX * eo(ramp(t, c + SPLAT_DRIP_LAG_S, c + SPLAT_DRIP_S))}
		"block_sticker":
			return {"scale": BLOCK_SCALE0 - (BLOCK_SCALE0 - 1.0) * back_o(ramp(t, c, c + STICKER_SLAP_S)),
				"alpha": 1.0 - ramp(t, c + BLOCK_FADE.x, c + BLOCK_FADE.y)}
		"heal_sticker":
			return {"scale": HEAL_SCALE0 - (HEAL_SCALE0 - 1.0) * back_o(ramp(t, c, c + STICKER_SLAP_S)),
				"alpha": 1.0 - ramp(t, e1 + HEAL_FADE.x, e1 + HEAL_FADE.y)}
		"number_change":
			var ch: float = float(st["number_change"])
			var un: float = ramp(t, ch, ch + NUMBER_CHANGE_S)
			return {"u": un, "alpha": NUMBER_ALPHA * (1.0 - un), "radius": NUMBER_R.x + NUMBER_R.y * un}
		"wheel_rotation_slots":
			return {"rot": rot_at(t)}
		"fresh_drips_grow":
			var g0: float = float(st["tr"]) + _grow_lag
			return {"grow_k": eo(ramp(t, g0, g0 + _grow))}
		"streak_fade":
			return {"alpha": 1.0 - ramp(t, float(st["tr"]), float(st["tr"]) + _fade)}
	return {}


## The camera track windows: [{a, b, cam}] (pkMotion's camera_push_in: t0 - .01 .. t1 + .3).
func camera_tracks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cm: Dictionary in cams:
		var t1: float = float(cm["t1"]) if cm["t1"] != null else float(cm["t0"]) + 1.0
		out.append({"a": float(cm["t0"]) - CAM_TRACK_LEAD_S, "b": t1 + CAM_TRACK_TAIL_S, "cam": cm})
	return out


## The camera's values for one camera track at t: {k, scale}.
func sample_camera(cm: Dictionary, t: float) -> Dictionary:
	var e: float = cam_k(cm, t)
	return {"k": e, "scale": 1.0 + _push * e}


## The steps active at t (t0 <= t <= t1 + persist), as pkState's active_steps.
func active_at(t: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for st: Dictionary in steps:
		var t1: float = float(st.get("end", st["t1"])) if String(st["kind"]) == "spin" else float(st["t1"])
		if t >= float(st["t0"]) and t <= t1 + _persist:
			out.append(st)
	return out
