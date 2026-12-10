class_name CityZoomStreet
extends Node3D
## ART zoom rules (art/netrun-zoom round 1, docs ZOOM_RULES.md): the view node of the street-level rules. View only: it reads the model and the camera and writes shader uniforms,
## per-instance occlusion state and its own child nodes (sky/haze/beams, street dressing, wet road). Built by CityView3D.set_zoom_rules; absent (and every uniform 0) when the switch is off.
## The City band is the r43 pixels: every effect gates on the focus ppb through CityZoomRules, and nothing is built below the District band.

var _view: CityView3D = null
var _cfg: CityConfig = null
var _band_tracker: int = 0
var _band_t: float = -10.0
var _applied_w: Dictionary = {}  # prism index -> packed w last written
var _hosts: Dictionary = {}
var _flat: Dictionary = {}
var _flat_line: Vector4 = Vector4.ZERO
var _flat_cut: float = 0.0
var _last_key: String = ""
## PCN1: true while the jack's dive plays (CityZoomToRun): every building between the eye and the target street is hidden at once
## (full melt at any focus), whatever the staged run's fixed classes.
var dive_hide: bool = false
## PZ1: the melt of those buildings while `dive_hide` is on (1 = gone; the dive from the map's camera melts them in as it
## leaves the map's framing, CityZoomToRun).
var dive_amt: float = 1.0
## PZ1: while `dive_hide` is on, the hand-over from the dive's corridor set (0) to the set the landed street hides (1), each
## building melting in or out (CityZoomTo.land_blend): the landing switches no building at once.
var land_amt: float = 0.0
## PZ1: the flattened band the landed street will set (set_flatten at landing), given ahead to the landing hand-over (a host
## that lands on a netrun street sets it when the dive starts; {} once set_flatten has a band).
var land_flat: Dictionary = {}
var _land_key: String = ""
var _land_classes: Dictionary = {}
var _skip_hidden: Dictionary = {}
var _skip_flat: Dictionary = {}
var _pillar_node: Node3D = null
var _hl: CityZoomHighlight = null
var _black0: Vector2 = Vector2(0.0, 0.35)
var _black_saved: bool = false
var _children: Array = []
## The current band (hysteresis and dwell applied), the last classification and the last melt amount (tests, notes).
var band: int = 0
var classes: Dictionary = {}
var melt: float = 0.0
var rebuilds: int = 0
## Screens the hero rule dropped from the last neon build, and the screens it saw (tests, notes).
var neon_dropped: int = 0
var neon_screens: int = 0
## B-103: the staged run of the target set by `set_target` (CityZoomRun; null: no target, a target without layers, or zr_run_on off) and its infill node.
var run: CityZoomRun = null
var _infill: CityZoomInfill = null
## A host's street light (Campaign B final street, CityZoomToRun.dress): CityConfig zr_* key -> value read instead of the
## config's own by the post look (fog, sky, black point, far dim). Empty: the config's values (every other view).
var light: Dictionary = {}


## Binds the view and the config.
func setup(view: CityView3D) -> void:
	_view = view
	_cfg = view.cfg
	light = view.zoom_light
	name = "ZoomStreet"
	apply_building_uniforms(view.building_material(), _cfg, true)
	# load() at runtime, not `Class.new` Callables: CityZoomDress / CityZoomRoad name CityZoomStreet back, and an exported build
	# (tokenized scripts) fails the compile of that cycle (EXPORT1).
	for path in ["city_zoom_sky", "city_zoom_dress", "city_zoom_road"]:
		var n: Node = (load("res://scripts/city3d/%s.gd" % path) as GDScript).new()
		add_child(n)
		n.call(&"setup", view)
		_children.append(n)
	_infill = CityZoomInfill.new()
	add_child(_infill)
	_infill.setup(view, self)
	_children.append(_infill)


## The street-facade uniforms of a building material from `cfg` (the switch `on`).
static func apply_building_uniforms(mat: ShaderMaterial, cfg: CityConfig, on: bool) -> void:
	if mat == null:
		return
	mat.set_shader_parameter(&"zr_on", 1.0 if on else 0.0)
	mat.set_shader_parameter(&"zr_fac", 1.0 if cfg.zr_facade_on else 0.0)
	if not on:
		return
	mat.set_shader_parameter(&"zr_sub_ppb", cfg.zr_band_edges.y * 1.25)
	mat.set_shader_parameter(&"zr_fade_facade", cfg.zr_fade_facade)
	mat.set_shader_parameter(&"zr_tone_h", cfg.zr_tone_h_bu)
	mat.set_shader_parameter(&"zr_tone_k", cfg.zr_tone_k)
	mat.set_shader_parameter(&"zr_mech", cfg.zr_mech_every_bu)
	mat.set_shader_parameter(&"zr_lit_zone", cfg.zr_lit_zone)
	mat.set_shader_parameter(&"zr_kinds", cfg.zr_panel_kinds)
	mat.set_shader_parameter(&"zr_ribbon_every", float(cfg.zr_ribbon_every))
	mat.set_shader_parameter(&"zr_neon_share", cfg.zr_neon_share)
	mat.set_shader_parameter(&"zr_kit_k", cfg.zr_kit_k)
	mat.set_shader_parameter(&"zr_dim", cfg.zr_body_dim)
	mat.set_shader_parameter(&"zr_plum", Vector4(cfg.zr_plum_color.r, cfg.zr_plum_color.g, cfg.zr_plum_color.b, cfg.zr_plum_k))
	mat.set_shader_parameter(&"zr_dim_h", cfg.zr_body_dim_h)
	mat.set_shader_parameter(&"zr_base_dim", Vector2(cfg.zr_base_dim_a, cfg.zr_base_dim_e))
	mat.set_shader_parameter(&"zr_tf_h", cfg.zr_tfade_h_bu)
	mat.set_shader_parameter(&"zr_tf_d", cfg.zr_tfade_dist_bu)
	mat.set_shader_parameter(&"zr_tf", Vector4(cfg.zr_tfade_k, cfg.zr_tfade_lit, cfg.zr_tfade_crown_bu, 1.0 if cfg.zr_tfade_k > 0.0 else 0.0))
	mat.set_shader_parameter(&"zr_tf_col", Vector3(cfg.zr_tfade_color.r, cfg.zr_tfade_color.g, cfg.zr_tfade_color.b))


## The frontage the rules look at for camera `cam`: the point on the ground where the optical axis' horizontal line ends (world) and the unit look direction (X/Z).
static func frontage_of(cam: CityIsoCamera, ground_y: float) -> Dictionary:
	var f := cam.forward()
	var l := Vector2(f.x, f.z)
	l = l.normalized() if l.length() > 0.001 else Vector2(1.0, 0.0)
	var d := cam.eye_distance()
	var e := cam.eye()
	return {"focus": Vector3(e.x + l.x * d, ground_y, e.z + l.y * d), "look": l}


## Round 6: show the target street (CityZoomTarget) as a highlight in the city view. Off unless called (the City band stays the r43 pixels); the highlight node lives on this node, so it
## exists only while the zoom rules are on, and it fades out over zr_hl_fade (focus ppb). B-103: a target with layers (CityZoomTarget.for_layers) is also staged as one run
## (CityZoomRun.build, once per target; zr_run_on) for the street cameras that stand on it.
func set_target(t: CityZoomTarget) -> void:
	if _hl == null:
		_hl = CityZoomHighlight.new()
		add_child(_hl)
		_hl.setup(_view)
		_children.append(_hl)
	_hl.set_target(t)
	var same := run != null and t != null and run.target == t
	if not same:
		run = CityZoomRun.build(_cfg, t, _view.model.prisms, func(l: Vector2) -> float: return _view.model.ground_at(l), _hosts, _view.cleared_lots()) if (_cfg.zr_run_on and t != null and t.layers > 0 and _view.model != null) else null
		_infill.set_run(run)
		_last_key = ""
		_land_key = ""


## The buildings the occluder melt never touches (prism key -> true): a host's subject, e.g. the Campaign B street's
## frontage row (CityZoomTo.host_keys). The classification is redone on the next sync.
func set_hosts(keys: Dictionary) -> void:
	_hosts = keys.duplicate()
	_last_key = ""
	_land_key = ""
	_host_rect = _hosts_rect()
	_dive_seg = Vector4.ZERO


## Art (designer ruling: "flatten all foreground buildings and other models between the camera and the netrun buildings"): the
## prisms (index -> true; BStreetStage.foreground_keys) the melt hides whatever the classifier says (hosts excepted), on top of
## its own occluders; {} gives them back. The classification is redone on the next sync. `line` (world x, z of a point on
## the netrun frontage, then the unit world x, z toward it): the neon and props standing more than `cut` BU in front of it
## go too (filter_neon), and so do the masts' toy diamonds; Vector4.ZERO keeps them.
func set_flatten(idx: Dictionary, line: Vector4 = Vector4.ZERO, cut: float = 0.0) -> void:
	_flat = idx.duplicate()
	if not idx.is_empty():
		land_flat = {}
	_flat_line = line
	_flat_cut = cut
	_last_key = ""
	_land_key = ""
	# the movers go with the foreground (the netrun street: no traffic streaks over the cut ground, no sky cars in front of it)
	if _view != null:
		refresh_traffic()
		var st := find_child("Streaks", true, false) as Node3D
		if st != null:
			st.visible = idx.is_empty()


## LIFE4: the traffic layers' visibility and the street cut for the current flattened band (set_flatten; CityViewMotion calls it again when
## its layers arrive after the band was set). On the street the cars show, the street cars cut at the foreground; under a board the overlay draws them.
func refresh_traffic() -> void:
	if _view == null:
		return
	var traffic_on := _street_traffic_on()
	for ln: StringName in [&"traffic", &"sky"]:
		var tr: Node3D = _view.layer(ln)
		if tr != null:
			tr.visible = _flat.is_empty() or _view.life_overlay_on() or traffic_on  # LIFE2: under a board the overlay draws them; LIFE4: and on the street itself
	var ml := _motion_layers()
	if ml != null:
		ml.set_street_cut(_flat_line if not _flat.is_empty() and traffic_on else Vector4.ZERO, _flat_cut)


## LIFE4: the street shows its traffic (the motion config's `netrun_traffic`); the street cars then stop at the section's cut.
func _street_traffic_on() -> bool:
	var ml := _motion_layers()
	return ml != null and ml.netrun_sky_cars()


## The city's motion layers (TR1: the zoom road hangs its moving lanes on them), null before they exist.
func motion_layers() -> CityMotionLayers:
	return _motion_layers()


func _motion_layers() -> CityMotionLayers:
	var cm: Node = _view.find_child("CityMotion", false, false) if _view != null else null
	return cm.get("layers") as CityMotionLayers if cm != null else null


## True when world point `p` stands in front of the flattened band's line (set_flatten): on the camera's side, beyond the cut.
func flattened_at(p: Vector3) -> bool:
	if _flat.is_empty():
		return false
	return _flattened_at(_flat_line, _flat_cut, p)


## flattened_at for a flattened band's line and cut (a non-empty flat set).
static func _flattened_at(line: Vector4, cut: float, p: Vector3) -> bool:
	if line == Vector4.ZERO:
		return false
	return (Vector2(p.x, p.z) - Vector2(line.x, line.y)).dot(Vector2(line.z, line.w)) < -cut


## B-103: the staged run when camera `cam` stands on it (the staging active and CityZoomRun.covers its eye and look), else null.
func run_for(cam: CityIsoCamera) -> CityZoomRun:
	return CityZoomRun.on_cam(_cfg, run, cam)


## The staged road for `cam`: the whole run's rows when it stands on the run, else the round-3 per-camera rows (CityZoomStage.for_cam).
func stage_for(cam: CityIsoCamera) -> Dictionary:
	var r := run_for(cam)
	if r != null:
		return r.cells
	# a host street with no widened road (the Campaign B street stands in the real street: zr_stage_rows 0 in its light)
	return CityZoomStage.for_cam(_cfg, cam, true) if int(_lv(&"zr_stage_rows")) > 0 else {}


## The staged road of `view`'s zoom node for `cam` (CityZoomStage.for_cam without a zoom node).
static func stage_of(view: CityView3D, cam: CityIsoCamera) -> Dictionary:
	if view != null and view.zoom_street != null:
		return view.zoom_street.stage_for(cam)
	return CityZoomStage.for_cam(view.cfg, cam, true) if view != null else {}


## Called by the view on every camera change.
func sync(cam: CityIsoCamera) -> void:
	var ppb := CityZoomLayers.focus_ppb(cam)
	var now := Time.get_ticks_msec() / 1000.0
	var nb := CityZoomRules.band_next(_cfg, _band_tracker, ppb)
	if nb != _band_tracker and CityZoomRules.dwell_ok(_cfg, now - _band_t):
		_band_tracker = nb
		_band_t = now
	band = _band_tracker
	_post(cam, ppb)
	_occluders(cam, ppb)
	_pillars(cam)
	_cars(cam)
	for c: Node in _children:
		c.call(&"sync", cam, ppb)
	if not _flat.is_empty():
		# the netrun street: the road's light streaks run over the flattened band and the section cut; they stay off
		var st := find_child("Streaks", true, false) as Node3D
		if st != null:
			st.visible = false


func _post(cam: CityIsoCamera, ppb: float) -> void:
	var p := _view.post_material()
	if p == null:
		return
	var on := cam.perspective() and ppb >= _cfg.zr_band_edges.y * (1.0 - _cfg.zr_fade_zone)
	p.set_shader_parameter(&"zr_on", 1.0 if on else 0.0)
	# round 4: the grade black point at the street camera (dark glossy asphalt and near-black plum shafts instead of a lifted lilac floor); restored when the rules leave the street
	if not _black_saved:
		_black0 = p.get_shader_parameter(&"g1_black") if p.get_shader_parameter(&"g1_black") is Vector2 else Vector2(0.0, 0.35)
		_black_saved = true
	p.set_shader_parameter(&"g1_black", _lv(&"zr_black") if (on and CityZoomStage.active(_cfg, cam, true)) else _black0)
	# round 6: the far towers join the plum / dim rule (and the tower fade) in the staged street only; 0 everywhere else
	var bm := _view.building_material()
	if bm != null:
		var staged := on and CityZoomStage.active(_cfg, cam, true)
		bm.set_shader_parameter(&"zr_far", Vector2(float(_lv(&"zr_far_dim")), _cfg.zr_far_tf) if staged else Vector2.ZERO)
	var gm := _view.ground_material()
	if gm != null:
		var e := cam.eye()
		gm.set_shader_parameter(&"zr_clear", Vector4(e.x, e.z, cam.eye_distance() * _cfg.zr_clear_k, 1.0 if (on and CityZoomOcclude.amount(_cfg, ppb) > 0.5) else 0.0))
	if not on:
		p.set_shader_parameter(&"zr_k", Vector2.ZERO)
		return
	p.set_shader_parameter(&"zr_k", Vector2(CityZoomRules.sky_k(_cfg, ppb, cam.pitch_deg), CityZoomRules.fade(_cfg.zr_fade_sky, ppb)))
	p.set_shader_parameter(&"zr_sky_zenith", _rgb(_lv(&"zr_sky_zenith")))
	p.set_shader_parameter(&"zr_sky_mid", _rgb(_lv(&"zr_sky_mid")))
	p.set_shader_parameter(&"zr_sky_horizon", _rgb(_lv(&"zr_sky_horizon")))
	p.set_shader_parameter(&"zr_fog_col", _rgb(_lv(&"zr_fog_color")))
	p.set_shader_parameter(&"zr_fog", Vector4(float(_lv(&"zr_fog_d_bu")), _cfg.zr_fog_pow, float(_lv(&"zr_fog_max")), _cfg.zr_fog_sky_h_bu))


## Hide / flatten the occluders for `cam` (docs 5.2): the classification is recomputed when the pose changes by a half BU or a degree; the melt amount follows the focus ppb.
func _occluders(cam: CityIsoCamera, ppb: float) -> void:
	var m := _view.model
	if not dive_hide:
		_neon_cut(0.0)
	if m == null or not cam.perspective():
		_apply({}, 0.0)
		return
	var amt := CityZoomOcclude.amount(_cfg, ppb) if _cfg.zr_occ_on else 0.0
	if not _flat.is_empty() or dive_hide:
		amt = 1.0  # the netrun street (designer ruling): its foreground is gone at any focus, not melted by ppb; PCN1: and the whole dive
	if dive_hide:
		amt = clampf(dive_amt, 0.0, 1.0)  # PZ1: melted in along the dive from the map's camera
	if amt <= 0.0:
		_apply({}, 0.0)
		return
	# B-103: on the staged run the classes are the run's, fixed for the whole slide (no chunk rebuild from pose to pose)
	var on_run := run_for(cam) if not dive_hide else null
	if on_run != null:
		if _last_key != "run":
			_last_key = "run"
			classes = on_run.classes()
		_apply(classes, amt)
		return
	var key := _cam_key(cam, dive_hide)
	if key != _last_key:
		_last_key = key
		classes = _classify(cam, dive_hide)
	_neon_cut(amt * (1.0 - land_amt))  # PZ1c: the hidden buildings' signs go with them (handed back over the landing)
	if dive_hide and land_amt > 0.0:
		# PZ1: the landing hands the corridor's set over to the landed street's (what the branch above gives without dive_hide)
		var r := run_for(cam)
		var lkey := "run" if r != null else _cam_key(cam, false)
		if lkey != _land_key:
			_land_key = lkey
			_land_classes = r.classes() if r != null else _classify(cam, false, land_flat if _flat.is_empty() else _flat)
		var to_amt := 1.0 if not (_flat.is_empty() and land_flat.is_empty()) else (CityZoomOcclude.amount(_cfg, ppb) if _cfg.zr_occ_on else 0.0)
		_apply_blend(classes, amt, _land_classes, to_amt, land_amt)
		return
	_apply(classes, amt)


func _cam_key(cam: CityIsoCamera, dive: bool) -> String:
	var e := cam.eye()
	if dive_hide and _cfg.zr_pz_key_k > 0.0:
		# PZ1c: the dive's poses snap to a step of the eye's distance (the far-back eye's frames share one set)
		var q := maxf(0.5, cam.eye_distance() * _cfg.zr_pz_key_k)
		return ("D" if dive else "") + "q%d_%d_%d_%d" % [roundi(e.x / q), roundi(e.z / q), roundi(cam.yaw_deg),
			roundi(log(maxf(cam.eye_distance(), 1.0)) / log(1.0 + _cfg.zr_pz_key_k))]
	return ("D" if dive else "") + "%d_%d_%d_%d" % [roundi(e.x * 2.0), roundi(e.z * 2.0), roundi(cam.yaw_deg), roundi(cam.eye_distance())]


## The occluder classes for `cam` off the staged run (`dive`: PCN1's corridor hidden too; `flat`: the flattened band, _flat
## when not given).
func _classify(cam: CityIsoCamera, dive: bool, flat: Variant = null) -> Dictionary:
	var fd: Dictionary = flat if flat is Dictionary else _flat
	var m := _view.model
	var e := cam.eye()
	var fr := frontage_of(cam, 0.0)
	var fl := CityIsoCamera.world_to_lot(_cfg, fr["focus"])
	fr["focus"].y = m.ground_at(fl)
	var pgrid := CityPrismGrid.of(_cfg, m)  # PERF5f: the prisms near the eye, not every prism of the city
	var fr_r := _cfg.zr_pz_classify_lots * _cfg.lot_bu if dive else -1.0  # PZ1c: the dive reads the street's surroundings only
	var out := CityZoomOcclude.classify(_cfg, m.prisms, e, fr["look"], fr["focus"], _hosts, cam.fov_deg, pgrid, fr_r)
	for n: int in CityZoomStage.hidden_prisms(m.prisms, stage_for(cam), pgrid):
		if not out.has(n) or int(out[n]["cls"]) != CityZoomOcclude.Cls.HOST:
			out[n] = {"cls": CityZoomOcclude.Cls.OCCLUDER, "treat": CityZoomOcclude.Treat.HIDE, "dist": 0.0}
	for n: int in fd:
		if not out.has(n) or int(out[n]["cls"]) != CityZoomOcclude.Cls.HOST:
			out[n] = {"cls": CityZoomOcclude.Cls.OCCLUDER, "treat": CityZoomOcclude.Treat.HIDE, "dist": 0.0}
	if dive:
		_hide_corridor(out, e, fr["focus"], pgrid)
		_dive_seg = Vector4(e.x, e.z, fr["focus"].x, fr["focus"].z)
	return out


## PZ1c: the corridor's segment of the last dive classification (eye X/Z, focus X/Z) and the street's lots (world rect of the
## hosts' footprints) the neon cut keeps.
var _dive_seg := Vector4.ZERO
var _host_rect := Vector4.ZERO


## PZ1c: the dive's corridor drops the neon and kit signs of the buildings it hides (CityView3D.set_neon_cut) at melt `amt`;
## off (0) outside the dive.
func _neon_cut(amt: float) -> void:
	if not dive_hide or amt <= 0.0 or _dive_seg == Vector4.ZERO:
		_view.set_neon_cut(Vector4.ZERO, Vector4.ZERO, Vector4.ZERO)
		return
	var w: float = _cfg.zr_window_bu + _cfg.lot_bu * 1.5  # the corridor's window and a sign's reach off its building
	_view.set_neon_cut(_dive_seg, Vector4(w, _cfg.lot_bu * 0.5, roundf(amt * 16.0) / 16.0, 0.0), _host_rect)


func _hosts_rect() -> Vector4:
	if _view == null or _view.model == null or _hosts.is_empty():
		return Vector4.ZERO
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for pr: Dictionary in _view.model.prisms:
		if not _hosts.has(int(pr["key"])):
			continue
		for p: Vector2 in (pr["poly"] as PackedVector2Array):
			lo = lo.min(p)
			hi = hi.max(p)
	if lo.x > hi.x:
		return Vector4.ZERO
	var pad := _cfg.lot_bu * 0.25
	return Vector4(lo.x - pad, lo.y - pad, hi.x + pad, hi.y + pad)


## PZ1: lays set `a` (at melt `amt_a`) handing over to set `b` (at `amt_b`) at share `l`: each building's melt is the blend
## of the two (0 where a set keeps it); a building the two sets treat differently melts out of the one, then into the other.
func _apply_blend(a: Dictionary, amt_a: float, b: Dictionary, amt_b: float, l: float) -> void:
	var cl := {}
	var per := {}
	blend_melts(a, amt_a, b, amt_b, l, cl, per)
	_apply(cl, lerpf(amt_a, amt_b, l), per)


## PZ1 (pure, tests): fills `out_cl` (prism -> class) and `out_amt` (prism -> melt) for set `a` at `amt_a` handing over to
## set `b` at `amt_b` at share `l` (0: `a`, 1: `b`); returns the prisms laid.
static func blend_melts(a: Dictionary, amt_a: float, b: Dictionary, amt_b: float, l: float, out_cl: Dictionary,
		out_amt: Dictionary) -> Array:
	var keep: int = CityZoomOcclude.Treat.KEEP
	for n: int in a:
		var ta: int = a[n]["treat"]
		var tb: int = b[n]["treat"] if b.has(n) else keep
		var fa := amt_a if ta != keep else 0.0
		var fb := amt_b if tb != keep else 0.0
		if ta == tb or tb == keep:
			out_cl[n] = a[n]
			out_amt[n] = lerpf(fa, fb, l)
		elif ta == keep:
			out_cl[n] = b[n]
			out_amt[n] = lerpf(fa, fb, l)
		elif l < 0.5:
			out_cl[n] = a[n]
			out_amt[n] = fa * (1.0 - 2.0 * l)
		else:
			out_cl[n] = b[n]
			out_amt[n] = fb * (2.0 * l - 1.0)
	for n: int in b:
		if a.has(n):
			continue
		out_cl[n] = b[n]
		out_amt[n] = (amt_b if int(b[n]["treat"]) != keep else 0.0) * l
	return out_cl.keys()


## PCN1: every prism whose centre lies within a window of the line from the eye to the target (plan view) and that is not a host
## is hidden: the dive never flies through a tower between the camera and the street.
func _hide_corridor(cl: Dictionary, eye: Vector3, focus: Vector3, grid: CityPrismGrid) -> void:
	var e2 := Vector2(eye.x, eye.z)
	var f2 := Vector2(focus.x, focus.z)
	var win: float = _cfg.zr_window_bu + _cfg.lot_bu
	var prisms: Array[Dictionary] = _view.model.prisms
	var cand: PackedInt32Array = grid.near_segment(e2, f2, win) if grid != null else PackedInt32Array()  # PZ1: the strip, not the disk
	for i in cand.size():
		var n: int = cand[i]
		var pr: Dictionary = prisms[n]
		if _hosts.has(int(pr["key"])):
			continue
		var c: Vector2 = pr["centre"]
		var cp: Vector2 = Geometry2D.get_closest_point_to_segment(c, e2, f2)
		if c.distance_to(cp) <= win and (cp.distance_to(f2) > _cfg.lot_bu * 0.5):
			cl[n] = {"cls": CityZoomOcclude.Cls.OCCLUDER, "treat": CityZoomOcclude.Treat.HIDE, "dist": c.distance_to(e2)}


func _apply(cl: Dictionary, amt: float, per: Dictionary = {}) -> void:
	melt = amt
	var q0 := roundf(amt * 16.0) / 16.0
	var w_new := {}
	var hidden := {}
	var flat := {}
	for n: int in cl:
		var c: Dictionary = cl[n]
		var t: int = c["treat"]
		if t == CityZoomOcclude.Treat.KEEP:
			continue
		var q := roundf(float(per[n]) * 16.0) / 16.0 if per.has(n) else q0
		if q <= 0.0:
			continue
		w_new[n] = CityZoomOcclude.packed_w(_cfg, _view.model.prisms[n], t, q)
		if q >= 1.0:
			if t == CityZoomOcclude.Treat.HIDE:
				hidden[n] = true
			else:
				flat[n] = true
	for n: int in _applied_w.keys():
		if not w_new.has(n):
			_view.set_prism_w(n, 0.0)
			_applied_w.erase(n)
	for n: int in w_new:
		if not _applied_w.has(n) or float(_applied_w[n]) != float(w_new[n]):
			_view.set_prism_w(n, float(w_new[n]))
			_applied_w[n] = w_new[n]
	if hidden.size() != _skip_hidden.size() or flat.size() != _skip_flat.size() or not _same(hidden, _skip_hidden) or not _same(flat, _skip_flat):
		_skip_hidden = hidden
		_skip_flat = flat
		rebuilds += 1
		_view.zr_set_skip(hidden, flat)


static func _same(a: Dictionary, b: Dictionary) -> bool:
	for k in a:
		if not b.has(k):
			return false
	return true


## The staged street hides the highway pillars (the pylon that cut the right third of the round-2 frame); they come back when the staging ends.
func _pillars(cam: CityIsoCamera) -> void:
	var want := _cfg.zr_stage_hide_pillars and CityZoomStage.active(_cfg, cam, true)
	if _pillar_node == null:
		_pillar_node = _view.find_child("Pillars", true, false) as Node3D
	if _pillar_node != null and _pillar_node.visible == want:
		_pillar_node.visible = not want


## Round 6: the staged street hides the r43 street cars (the toy boxes that sat on the frontage kerb as the brightest blocks of the base line); the wet road's car streaks carry the traffic there.
func _cars(cam: CityIsoCamera) -> void:
	var tl := _view.layer(&"traffic")
	if tl == null:
		return
	# the netrun street (a flattened band, set_flatten): the cars go with the foreground for good (left on, their neon bodies
	# drive the camera side's roads as bright bars over the section's cut)
	var want := false
	if _flat.is_empty():
		want = _cfg.zr_stage_hide_cars and CityZoomStage.active(_cfg, cam, true)
	else:
		want = not _street_traffic_on()  # LIFE4: the street's cars stay, cut at the foreground (set_street_cut)
	want = want and not _view.life_overlay_on()
	if tl.visible == want:
		tl.visible = not want


## LIFE2: the street's traffic rule again after the motion overlay went on or off (the cars the overlay carries stay in frame under a board).
func resync_cars() -> void:
	if not _flat.is_empty():
		var sky: Node3D = _view.layer(&"sky")
		if sky != null:
			sky.visible = _view.life_overlay_on() or _street_traffic_on()
	if _view.iso != null:
		_cars(_view.iso)


## Restores every building this node touched (the switch went off).
func release() -> void:
	var tl0 := _view.layer(&"traffic")
	if tl0 != null:
		tl0.visible = true
	var bm0 := _view.building_material()
	if bm0 != null:
		bm0.set_shader_parameter(&"zr_far", Vector2.ZERO)
	if _pillar_node != null:
		_pillar_node.visible = true
	for n: int in _applied_w.keys():
		_view.set_prism_w(n, 0.0)
	_applied_w.clear()
	_view.zr_set_skip({}, {})
	var gm := _view.ground_material()
	if gm != null:
		gm.set_shader_parameter(&"zr_clear", Vector4())


## docs 2.1.5: at the street camera the existing ad screens obey the sign hierarchy: at most ONE hero screen per frame and its projected area at most zr_hero_cap of the frame; the others
## (and any screen over the cap) are dropped from the neon mesh. Pure function of the quads and the camera; the quads keep their order.
func filter_neon(quads: Array[Dictionary]) -> Array[Dictionary]:
	var f := filter_neon_with(filter_snapshot(), quads)
	neon_screens = int(f["screens"])
	neon_dropped = int(f["dropped"])
	return f["quads"]


## PERF4: filter_neon's inputs, copied (the camera too): a worker filters with them while the view moves on.
func filter_snapshot() -> Dictionary:
	return {"cfg": _cfg, "cam": _view.iso.copy() if _view.iso != null else null, "flat": not _flat.is_empty(), "line": _flat_line,
		"cut": _flat_cut}


## PERF4: filter_neon on snapshot `sn` (filter_snapshot): {"quads", "screens", "dropped"}. Pure.
static func filter_neon_with(sn: Dictionary, quads: Array[Dictionary]) -> Dictionary:
	var _cfg: CityConfig = sn["cfg"]
	var cam: CityIsoCamera = sn["cam"]
	var neon_screens := 0
	var neon_dropped := 0
	if bool(sn["flat"]):
		# the netrun street: the flattened band's neon goes with its buildings, the masts' diamonds everywhere
		var band: Array[Dictionary] = []
		for q: Dictionary in quads:
			var drop: PackedStringArray = _cfg.zr_b4_neon_drop if _cfg.zr_b4_on else _cfg.zr_net_neon_drop  # art lane A (B4): signage kept
			if bool(q.get("mast", false)) or drop.has(String(q.get("cat", ""))):
				continue
			var pts: Array = q["pts"]
			var c := Vector3.ZERO
			for p: Vector3 in pts:
				c += p
			if _flattened_at(sn["line"], float(sn["cut"]), c / maxf(float(pts.size()), 1.0)):
				continue
			band.append(q)
		quads = band
	if cam == null or not cam.perspective() or CityZoomOcclude.amount(_cfg, CityZoomLayers.focus_ppb(cam)) < 1.0:
		return {"quads": quads, "screens": neon_screens, "dropped": neon_dropped}
	if CityZoomStage.active(_cfg, cam, true):
		# round 4: the toy diamonds on tall poles (the antenna masts) give way to quiet ground markers in the staged street
		var kept: Array[Dictionary] = []
		for q: Dictionary in quads:
			if not bool(q.get("mast", false)):
				kept.append(q)
		quads = kept
	var screens: Array[Dictionary] = []
	for i in quads.size():
		var q: Dictionary = quads[i]
		var cat := String(q.get("cat", ""))
		if cat in ["roof_screen", "holo", "holo_beam", "roof_logo", "screen"]:
			# the hero is a T1 billboard: at most zr_hero_max_bu on a side (12-16 x 5-7 m), and its WHOLE projected area (not the part inside the frame) under the cap
			if CityZoomHero.size_ok(_cfg, quad_size(q)):
				screens.append({"area": screen_area(cam, q, false), "id": i})
	neon_screens = screens.size()
	var keep := {}
	for id: int in CityZoomHero.pick(_cfg, screens):
		keep[id] = true
	var out: Array[Dictionary] = []
	for i in quads.size():
		var cat := String(quads[i].get("cat", ""))
		if cat in ["roof_screen", "holo", "holo_beam", "roof_logo", "screen"] and not keep.has(i):
			continue
		out.append(quads[i])
	neon_dropped = quads.size() - out.size()
	return {"quads": out, "screens": neon_screens, "dropped": neon_dropped}


## The world extent (BU) of a quad: the longest edge (width) and the vertical or second edge (height), as a Vector2 sorted (long, short).
static func quad_size(q: Dictionary) -> Vector2:
	var p: Array = q["pts"]
	var a := ((p[1] as Vector3) - (p[0] as Vector3)).length()
	var b := ((p[3] as Vector3) - (p[0] as Vector3)).length()
	return Vector2(maxf(a, b), minf(a, b))


## The projected area of a quad as a share of the frame (bounding box of the four corners, 0 when any corner is behind the eye).
static func screen_area(cam: CityIsoCamera, q: Dictionary, clip: bool = true) -> float:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p: Vector3 in q["pts"]:
		var s := cam.project(p)
		if s == Vector2.INF:
			return 0.0
		lo = lo.min(s)
		hi = hi.max(s)
	var w := (clampf(hi.x, 0.0, cam.viewport.x) - clampf(lo.x, 0.0, cam.viewport.x)) if clip else (hi.x - lo.x)
	var h := (clampf(hi.y, 0.0, cam.viewport.y) - clampf(lo.y, 0.0, cam.viewport.y)) if clip else (hi.y - lo.y)
	return maxf(w, 0.0) * maxf(h, 0.0) / (cam.viewport.x * cam.viewport.y)


## Counters of the child layers (tests and notes).
func child_quads() -> int:
	return int(_children[1].quad_count) if _children.size() > 1 else 0


func child_lots() -> int:
	return int(_children[2].rebuilds) if _children.size() > 2 else 0


func child_streaks() -> int:
	return int(_children[2].streak_count) if _children.size() > 2 else 0


## The street look value `key`: the host's `light` override, else the config's.
func _lv(key: StringName) -> Variant:
	return light[key] if light.has(key) else _cfg.get(key)


static func _rgb(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)
