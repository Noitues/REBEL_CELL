class_name CityZoomFlicker
extends Node
## ART zoom rules round 7 (motion pass): the neon signs' flicker, view only. Most signs are steady; a seeded share (`zr_flick_share`) dip briefly now and then and, rarely, one letter drops out.
## The maths is a pure function of (sign id, letter, time) with integer hashing, mirrored by shaders/lib/zr_flicker.gdshaderinc; this node only feeds the shaders' `fl_*` uniforms (clock, params).
## Photosensitivity: at most ONE dip event per sign per slot (`zr_flick_slot_s`, >= 0.5 s), so at most 2 starts in any second, never a strobe. Off (fl_on = 0, factor exactly 1) when the capture is
## frozen (CityView3D.zr_freeze), under reduce effects, or under reduce motion with `zr_flick_reduce_off`. The City band uses the slower `zr_flick_city_*` set (slot, dip length, depth).

var _view: CityView3D = null
var _cfg: CityConfig = null
var _mats: Array = []  # [{mat, street}]
var time: float = 0.0
var time_override: float = -1.0
var on: bool = false
## Capture hook (nr_zoom --flick-only): play the flicker even in a frozen capture, so a frozen frame sequence differs only by the signs.
var force: bool = false


func setup(view: CityView3D) -> void:
	_view = view
	_cfg = view.cfg
	name = "ZoomFlicker"


## Register a material on a shader that includes zr_flicker.gdshaderinc. `street` picks the street parameter set, else the City band's.
func register(mat: ShaderMaterial, street: bool) -> void:
	_mats = _mats.filter(func(m: Dictionary) -> bool: return is_instance_valid(m["mat"]))
	_mats.append({"mat": mat, "street": street})
	_apply()


func _process(delta: float) -> void:
	if _view != null and not _view.covered:
		time += delta
	_apply()


## Capture hook: sets the clock to `t` seconds (the GIFs); a negative value hands it back to the frame clock.
func set_time(t: float) -> void:
	time_override = t
	_apply()


func _apply() -> void:
	if _cfg == null:
		return
	on = (force and _cfg.zr_flick_on) or enabled(_cfg, _view.zr_freeze, Settings.reduce_effects, Settings.reduce_motion)
	var t := time_override if time_override >= 0.0 else time
	for m: Dictionary in _mats:
		var mat: ShaderMaterial = m["mat"]
		if not is_instance_valid(mat):
			continue
		var p := params(_cfg, bool(m["street"]))
		for k: StringName in p:
			mat.set_shader_parameter(k, p[k])
		mat.set_shader_parameter(&"fl_on", 1.0 if on else 0.0)
		mat.set_shader_parameter(&"fl_t", t)


## True when the flicker plays: the config switch, not a frozen capture, not reduce effects, and not reduce motion when `zr_flick_reduce_off` (default).
static func enabled(cfg: CityConfig, frozen: bool, reduce_effects: bool, reduce_motion: bool) -> bool:
	if not cfg.zr_flick_on or frozen or reduce_effects:
		return false
	return not (reduce_motion and cfg.zr_flick_reduce_off)


## The shader parameters (without fl_on, fl_t) of the street (`street`) or City band set.
static func params(cfg: CityConfig, street: bool) -> Dictionary:
	return {
		&"fl_share": cfg.zr_flick_share if street else cfg.zr_flick_city_share,
		&"fl_slot": maxf(cfg.zr_flick_slot_s if street else cfg.zr_flick_city_slot_s, 0.5),
		&"fl_dip_s": cfg.zr_flick_dip_s if street else cfg.zr_flick_city_dip_s,
		&"fl_depth": cfg.zr_flick_depth if street else cfg.zr_flick_city_depth,
		&"fl_p_dip": cfg.zr_flick_p_dip,
		&"fl_p_dead": cfg.zr_flick_p_dead if street else 0.0,
		&"fl_dead_depth": cfg.zr_flick_dead_depth,
		&"fl_dead_frac": cfg.zr_flick_dead_frac,
	}


# --- the pure maths (mirror of the shader include) --------------------------------------------------

static func _fh(x: int) -> int:
	x = (x ^ (x >> 16)) & 0xFFFFFFFF
	x = (x * 0x7feb352d) & 0xFFFFFFFF
	x = (x ^ (x >> 15)) & 0xFFFFFFFF
	x = (x * 0x846ca68b) & 0xFFFFFFFF
	return (x ^ (x >> 16)) & 0xFFFFFFFF


static func _h3(a: int, b: int, c: int) -> int:
	return _fh((a & 0xFFFFFFFF) ^ _fh((b & 0xFFFFFFFF) ^ _fh((c & 0xFFFFFFFF) ^ 0x9e3779b9)))


static func _u01(x: int) -> float:
	return float(x >> 8) / 16777216.0


## The sign id (0..1023) of sign `c` of wall `b` of building `a` (a prism key): a hash of the ids, never an RNG stream.
static func sign_id(a: int, b: int, c: int) -> int:
	return _h3(a, b, c + 7717) & 1023


## The light factor (1 = steady) of sign `sid`, letter `glyph` (-1: the frame or board) at time `t` with parameter set `p` (`params`).
static func gain(sid: int, glyph: int, t: float, p: Dictionary) -> float:
	if _u01(_h3(sid, 0, 11)) >= float(p[&"fl_share"]):
		return 1.0
	var slot := float(p[&"fl_slot"])
	var tt := t + _u01(_h3(sid, 0, 12)) * slot
	var nf := floorf(tt / slot)
	var local := tt - nf * slot
	var n := int(nf)
	var r := _u01(_h3(sid, n, 13))
	var u := _u01(_h3(sid, n, 14))
	var dip_s := float(p[&"fl_dip_s"])
	if r < float(p[&"fl_p_dip"]):
		var w := local - u * (slot - dip_s)
		if w >= 0.0 and w < dip_s:
			var s := sin(PI * w / dip_s)
			return 1.0 - float(p[&"fl_depth"]) * s * s
	elif r < float(p[&"fl_p_dip"]) + float(p[&"fl_p_dead"]) and glyph >= 0:
		var ln := dip_s * 0.8
		var w2 := local - u * (slot - ln)
		if w2 >= 0.0 and w2 < ln and _u01(_h3(sid, glyph + 1, n * 3 + 15)) < float(p[&"fl_dead_frac"]):
			var s2 := sin(PI * w2 / ln)
			return 1.0 - float(p[&"fl_dead_depth"]) * s2 * s2
	return 1.0


## The street layer's UV2.y code of a sign quad: 0 = not a sign; else 1 + sid + 1024 * (glyph + 1).
static func code(sid: int, glyph: int) -> float:
	return float(1 + sid + 1024 * (glyph + 1))


## Marks the quads of `out` from index `from` as parts of sign `sid` (the street layer; the frame or board when `glyph` < 0).
static func tag(out: Array[Dictionary], from: int, sid: int, glyph: int = -1) -> void:
	for i in range(from, out.size()):
		out[i]["fl"] = code(sid, glyph)
