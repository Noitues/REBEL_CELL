class_name CityZoomDress
extends Node3D
## ART zoom rules (docs 2.1.4, 2.1.5, section 3): the view node that dresses the street frontage at real scale (CityStreetPlan quads: the continuous storefront band, fascia signs with text,
## pavement and kerb, lamps, lanterns) and fades each class in by the screen scale of the fragment (city_zoom_layer.gdshader, the same fade maths as the prototype layers).
## View only. Rebuilt when the camera moved an eighth of the dressed rect, the focus ppb changed by 12%, or the hidden set changed; nothing is built below the District band.

const SOLID := preload("res://shaders/city/city_zoom_layer.gdshader")
const HAZE := preload("res://shaders/city/city_zoom_haze.gdshader")

var _view: CityView3D = null
var _cfg: CityConfig = null
var _street_at: Dictionary = {}
var _solid: MeshInstance3D = null
var _glow: Dictionary = {}
var _built_at: Vector2 = Vector2.INF
var _built_ppb: float = 0.0
var _built_hidden: int = -1
var quad_count: int = 0
var rebuilds: int = 0
## PERF3 (designer 2026-11-23: "a seamless looking and feeling game"): with the view's zoom_async on (the netrun street), the
## plan and its mesh arrays are made on a worker and land a few frames later (the last frontage stays meanwhile), one job at a
## time, the newest pose asked while one runs going next: the street's slides and the jack-in zoom were rebuilding the plan on the
## main thread every eighth of the dressed rect (~0.3-1 s a frame). Off: built in the call, as before.
var _job: int = -1
var _job_out: Dictionary = {}
var _want: Dictionary = {}


func setup(view: CityView3D) -> void:
	_view = view
	_cfg = view.cfg
	name = "ZoomDress"
	_street_at = CityZoomPlan.street_set(view.model.streets, view.model.plazas)
	var mat := ShaderMaterial.new()
	mat.shader = SOLID
	mat.set_shader_parameter(&"fades", CityStreetPlan.fades(_cfg))
	view.flicker_clock().register(mat, true)
	_solid = MeshInstance3D.new()
	_solid.name = "Solid"
	_solid.material_override = mat
	_solid.layers = 1 << (CityZoomLayers.WORLD_LAYER - 1)
	_solid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_solid.extra_cull_margin = 4096.0
	add_child(_solid)
	for cls in [CityZoomPlan.Cls.WET, CityZoomPlan.Cls.PROPS]:
		var mi := MeshInstance3D.new()
		mi.name = "Glow_%d" % cls
		var m := ShaderMaterial.new()
		m.shader = HAZE
		mi.material_override = m
		mi.layers = 1 << (CityZoomLayers.WORLD_LAYER - 1)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 4096.0
		add_child(mi)
		_glow[cls] = mi


## The world X/Z rect dressed round the eye of `cam` (perspective) or the view footprint (ortho).
static func rect_for(cfg: CityConfig, cam: CityIsoCamera) -> Rect2:
	if cam.perspective():
		var f := cam.forward()
		var fl := Vector2(f.x, f.z)
		fl = fl.normalized() if fl.length() > 0.001 else Vector2.ZERO
		var e := cam.eye()
		var r := maxf(cam.eye_distance() * 1.1, cfg.zl_near_bu)
		var ctr := Vector2(e.x, e.z) + fl * cam.eye_distance() * 0.6
		return Rect2(ctr - Vector2.ONE * r, Vector2.ONE * r * 2.0)
	return cam.ground_bounds().grow(cfg.zl_ortho_margin_bu)


func sync(cam: CityIsoCamera, ppb: float) -> void:
	if ppb < _cfg.zr_band_edges.y or not _cfg.zr_store_on:
		_want = {}
		_job_out["drop"] = true  # a job still running lands nothing
		if quad_count > 0:
			_solid.mesh = null
			for cls: int in _glow:
				(_glow[cls] as MeshInstance3D).mesh = null
			quad_count = 0
			_built_at = Vector2.INF
		return
	var rect := rect_for(_cfg, cam)
	var ctr := rect.get_center()
	var step := rect.size.x * 0.125
	var hid := _view.zr_hidden.size() * 7 + _view.zr_flat.size()
	var stg := CityZoomStreet.stage_of(_view, cam)
	var on_run: CityZoomRun = _view.zoom_street.run_for(cam) if _view.zoom_street != null else null
	hid += stg.size() * 13
	if _built_at != Vector2.INF and ctr.distance_to(_built_at) <= step and absf(log(ppb / maxf(_built_ppb, 0.01))) < 0.12 and hid == _built_hidden:
		_fade(ppb)
		return
	_built_at = ctr
	_built_ppb = ppb
	_built_hidden = hid
	rebuilds += 1
	var m := _view.model
	var street_now := _street_at.duplicate()
	for sc: Vector2i in stg:
		street_now[sc] = true
	# B-103: on the staged run the infill buildings join the frontage (their storefronts in the same grammar) and their lots stop being street
	var prisms: Array[Dictionary] = m.prisms
	if on_run != null:
		for nl: Vector2i in on_run.near:
			street_now.erase(nl)
		for fl: Vector2i in on_run.fill:
			street_now.erase(fl)
		prisms = m.prisms.duplicate()
		prisms.append_array(on_run.infill)
	var args := {"cfg": _cfg, "prisms": prisms, "street": street_now, "model": m, "rect": rect, "ppb": ppb, "cam": cam.copy(),
		"skip": _view.zr_hidden.duplicate(), "stage": not stg.is_empty(), "glow": _glow.keys()}
	if _view.zoom_async:
		_want = args
		if _job < 0:
			_start_job()
		_fade(ppb)
		return
	_land(_plan_arrays(args))
	_fade(ppb)


## PERF3: the frontage quads of `args` (sync's snapshot) as mesh arrays: {"n": quads, "solid": Array, "glow": {cls: Array}}. Pure.
static func _plan_arrays(args: Dictionary) -> Dictionary:
	var m: CityModel = args["model"]
	var ground := func(l: Vector2) -> float: return m.ground_at(l)
	var cfg: CityConfig = args["cfg"]
	var cam: CityIsoCamera = args["cam"]
	var quads := CityStreetPlan.plan(cfg, args["prisms"], args["street"], ground, args["rect"], float(args["ppb"]), cam, args["skip"])
	if bool(args["stage"]):
		quads.append_array(CityZoomStage.lamps(cfg, cam, float(args["ppb"]), ground))
		quads.append_array(CityZoomStage.markers(cfg, cam, ground, m.city_seed))
	var glow := {}
	for cls: int in args["glow"]:
		glow[cls] = CityZoomPlan.arrays(quads, true, cls)
	return {"n": quads.size(), "solid": CityZoomPlan.arrays(quads, false), "glow": glow}


func _land(res: Dictionary) -> void:
	quad_count = int(res["n"])
	_solid.mesh = CityMeshKit.mesh_of_arrays(res["solid"])
	for cls: int in _glow:
		(_glow[cls] as MeshInstance3D).mesh = CityMeshKit.mesh_of_arrays((res["glow"] as Dictionary).get(cls, []))


func _start_job() -> void:
	reap()
	var args := _want
	_want = {}
	var out := {}
	_job_out = out
	_job = WorkerThreadPool.add_task(func() -> void: out.merge(_plan_arrays(args)), false, "CityZoomDress")
	set_process(true)


func _process(_d: float) -> void:
	if _job < 0:
		set_process(false)
		return
	if not WorkerThreadPool.is_task_completed(_job):
		return
	WorkerThreadPool.wait_for_task_completion(_job)
	_job = -1
	if not _job_out.has("drop"):
		_land(_job_out)
		_fade(_built_ppb)
	if not _want.is_empty():
		_start_job()
	else:
		set_process(false)


## PERF3: jobs of a closed street still running (released once done: reap, or at exit finish_orphans); the close waited ~1 s.
static var _orphans: Array[int] = []


func _exit_tree() -> void:
	if _job >= 0:
		_job_out["drop"] = true
		_orphans.append(_job)
		_job = -1
	reap()


## Releases the closed streets' jobs that are done.
static func reap() -> void:
	for t: int in _orphans.duplicate():
		if WorkerThreadPool.is_task_completed(t):
			WorkerThreadPool.wait_for_task_completion(t)
			_orphans.erase(t)


## Waits for every closed street's job (the game's exit).
static func finish_orphans() -> void:
	for t: int in _orphans:
		WorkerThreadPool.wait_for_task_completion(t)
	_orphans.clear()


func _fade(ppb: float) -> void:
	var f := CityStreetPlan.fades(_cfg)
	for cls: int in _glow:
		((_glow[cls] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter(&"fade", CityZoomPlan.fade_at(f[cls], ppb))
