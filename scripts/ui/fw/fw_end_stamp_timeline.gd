class_name FwEndStampTimeline
extends RefCounted
## FWB19: the end stamp's timeline, read from the kit's end_stamp_motion.json (NF5; no timing is typed here). Pure: `state_at` turns a time
## into the numbers the stamp draws (paint sweeps, stencil drop / squash, overspray, the peel's fold line and curl). The formulas are the
## json's own notes (the art exporter's frame() composes the same way).

const MOTION := "end_stamp_motion.json"
const PARAMS := "end_stamp_params.json"
const WORDS: Array[String] = ["VICTORY", "DEFEAT"]


## The motion json (kit-relative), cached by FwKit.
static func motion() -> Dictionary:
	return FwKit.json(MOTION)


## The json phase called `name_` (empty when missing).
static func phase(m: Dictionary, name_: String) -> Dictionary:
	for p: Variant in m.get("phases", []):
		if p is Dictionary and String((p as Dictionary).get("name", "")) == name_:
			return p
	return {}


## Penner easing by the json's name; t is clamped 0..1.
static func ease_t(name_: String, t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	match name_:
		"in_quad":
			return t * t
		"in_cubic":
			return t * t * t
		"out_cubic":
			return 1.0 - pow(1.0 - t, 3.0)
		"in_out_quad":
			return 2.0 * t * t if t < 0.5 else 1.0 - pow(-2.0 * t + 2.0, 2.0) / 2.0
		"in_out_cubic":
			return 4.0 * t * t * t if t < 0.5 else 1.0 - pow(-2.0 * t + 2.0, 3.0) / 2.0
		"out_back":
			return 1.0 + 2.70158 * pow(t - 1.0, 3.0) + 1.70158 * pow(t - 1.0, 2.0)
	return t


## The eased progress of t through [t0, t1].
static func ramp(t: float, t0: float, t1: float, easing: String = "linear") -> float:
	return ease_t(easing, (t - t0) / (t1 - t0))


## The word's three paint colours (bottom to top). DEFEAT's alternative palette (the `defeat_palette` kit param, "blue" = the motion json's) is
## swapped in for the word DEFEAT only.
static func paints(m: Dictionary, word: String, palette: String = "") -> PackedStringArray:
	var out := PackedStringArray()
	var base: Array = (m["words"][word] as Dictionary)["paint_colours_bottom_to_top"]
	var alt: Dictionary = FwKit.json(PARAMS).get("alt", {})
	var src: Array = base
	if word == "DEFEAT" and palette != "" and alt.has(palette):
		src = alt[palette]
	for c: Variant in src:
		out.append(String(c))
	return out


## The configured DEFEAT palette name (kit param `defeat_palette`).
static func default_defeat_palette() -> String:
	return String(FwKit.json(PARAMS).get("defeat_palette", "blue"))


## Everything the stamp draws at time `t` (seconds since the fight ended) for `word`:
## paint [3 reveal progress 0..1], sheet_alpha, sheet_scale (Vector2), sheet_offset (Vector2), sheet_rot_deg, overspray_alpha,
## peeling (bool), fold_n (Vector2), fold_d, theta (rad), drift (Vector2), sheet_visible.
static func state_at(m: Dictionary, word: String, t: float) -> Dictionary:
	var paint: Array[float] = []
	for i in 3:
		var p: Dictionary = phase(m, "paint_layer_%d" % (i + 1))
		paint.append(ramp(t, float(p["t0"]), float(p["t1"]), String(p["easing"])))
	var dr: Dictionary = phase(m, "stencil_drop")
	var sq: Dictionary = phase(m, "stencil_squash")
	var ov: Dictionary = phase(m, "overspray")
	var pe: Dictionary = phase(m, "peel")
	var e: float = ramp(t, float(dr["t0"]), float(dr["t1"]), String(dr["easing"]))
	var sc: float = lerpf(float(dr["scale"][0]), float(dr["scale"][1]), e)
	var scale := Vector2(sc, sc)
	if t >= float(sq["t0"]):
		var k: float = ramp(t, float(sq["t0"]), float(sq["t1"]), String(sq["easing"]))
		var a: Array = sq["scale_xy"][0]
		var b: Array = sq["scale_xy"][1]
		scale = Vector2(lerpf(float(a[0]), float(b[0]), k), lerpf(float(a[1]), float(b[1]), k))
	var out: Dictionary = {
		"paint": paint,
		"sheet_alpha": ramp(t, float(dr["t0"]), float(dr["alpha_t1"])),
		"sheet_scale": scale,
		"sheet_offset": Vector2(0.0, lerpf(float(dr["offset_y"][0]), float(dr["offset_y"][1]), e)),
		"sheet_rot_deg": lerpf(float(dr["extra_rot_deg"][0]), float(dr["extra_rot_deg"][1]), e),
		"overspray_alpha": ramp(t, float(ov["t0"]), float(ov["t1"]), String(ov["easing"])),
		"peeling": false, "sheet_visible": t < float(pe["t1"]),
		"fold_n": Vector2.ZERO, "fold_d": 0.0, "theta": 0.0, "drift": Vector2.ZERO,
	}
	if t >= float(pe["t0"]):
		var n_deg: float = deg_to_rad(float(pe["fold_normal_deg"]))
		var n := Vector2(cos(n_deg), sin(n_deg))
		var dmax: float = -INF
		var dmin: float = INF
		for q: Variant in m["sheet_quads"][word]:
			var d: float = Vector2(float(q[0]), float(q[1])).dot(n)
			dmax = maxf(dmax, d)
			dmin = minf(dmin, d)
		var ep: float = ramp(t, float(pe["t0"]), float(pe["t1"]), String(pe["fold_position"]["easing"]))
		var cp: Dictionary = pe["curl_theta_deg"]
		var fd: Dictionary = pe["drift_and_fade"]
		var fe: float = ramp(t, float(fd["t0"]), float(fd["t1"]), String(fd["easing"]))
		out["peeling"] = true
		out["fold_n"] = n
		out["fold_d"] = dmax - ep * (dmax - dmin) * 1.05
		out["theta"] = deg_to_rad(float(cp["to"]) * ramp(t, float(pe["t0"]), float(pe["t1"]), String(cp["easing"])))
		out["drift"] = n * float(fd["offset_along_n"]) * fe
		out["sheet_alpha"] = lerpf(float(fd["alpha"][0]), float(fd["alpha"][1]), fe)
		out["sheet_scale"] = Vector2.ONE
		out["sheet_offset"] = Vector2.ZERO
		out["sheet_rot_deg"] = 0.0
	return out
