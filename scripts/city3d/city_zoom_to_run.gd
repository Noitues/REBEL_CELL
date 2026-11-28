class_name CityZoomToRun
extends Node
## Campaign B: plays CityZoomTo on a CityView3D: the camera goes from the city view down to the street pose of one exact
## lot (the lot's own street, facing its frontage) over the jack-in's dive (`entry_dive`, ui_motion.tres), the zoom rules
## on so each band adds its detail as it is crossed. One press (MotionSkip) or no animation (headless, reduce effects or
## motion, the entry switched off) lands the street pose at once. View only: it moves the view's camera, nothing else.

## The zoom reached the street pose (played or skipped).
signal finished

const DIVE_MOTION := &"entry_dive"

var view: CityView3D = null
var lot: Vector2i = Vector2i.ZERO
## The final street camera (CityZoomTo.street_pose_for_lot); null when the lot has no street face.
var final_cam: CityIsoCamera = null
var start_cam: CityIsoCamera = null
var playing: bool = false
## PCN1: true when a press landed the zoom (the street's arrival then lands at once too: one press, one end state).
var skipped: bool = false
## PZ1: the map's camera the dive started from (null: the lot's city pose).
var map_cam: CityIsoCamera = null
var _t := 0.0
var _total := 0.0
var _held := 0


## Starts a zoom on `p_view` (in the tree, its model built) to `p_lot`; the node is added under the view and stays there
## (one per zoom; the caller frees it). Returns the run (already ended, `playing` false, when nothing animates or no street face).
static func lot_zoom(p_view: CityView3D, p_lot: Vector2i) -> CityZoomToRun:
	var r := CityZoomToRun.new()
	r.name = "CityZoomToRun"
	p_view.add_child(r)
	r.start(p_view, p_lot)
	return r


## Dresses `city` (in the tree) and its picture `tex` as A-141's plate match (art/street-plate-match 959b8b32e, the
## dress part only, none of its run picking): the zoom rules on and the round-1 per-zoom layers off; the city's own life
## and night look (CityViewMotion -> CityView3D.set_night_share: lit windows, corp tints, the r6 grade, ink and fog); the
## netrun band held (see-through LOD and the map grade); the network decal hidden; the G1 2D finish on the picture.
static func dress(city: CityView3D, tex: CanvasItem) -> void:
	city.add_child(CityViewMotion.make(city))
	city.band_lock = CityLod.Band.NETRUN
	var net: Node3D = city.layer(&"network")
	if net != null:
		net.visible = false
	city.set_zoom_rules(true)
	city.set_zoom_layers(false)
	var light := {}
	for k: Variant in city.cfg.zr_b_street_light:
		light[StringName(String(k))] = city.cfg.zr_b_street_light[k]
	city.zoom_light = light
	if city.zoom_street != null:
		city.zoom_street.light = light
	var finish: ShaderMaterial = city.finish_material()
	tex.material = finish
	city.set_finish_2d(finish != null)


func _init() -> void:
	MotionSkip.register(self)


## Plays the zoom to `p_lot` on `p_view`. `p_final` (optional) is the host's own street camera for that lot (e.g. the
## netrun street's camera on the current layer, on the same street and facing the same frontage); null: the lot's pose.
## `p_map` (PZ1, optional): the map's live camera, the dive's first pose (CityZoomTo.start_pose); the dive then holds on it
## until the city has built its chunks (at most zr_pz_hold_frames frames), so its first frames show the whole city.
func start(p_view: CityView3D, p_lot: Vector2i, p_final: CityIsoCamera = null, p_map: CityIsoCamera = null) -> void:
	view = p_view
	lot = p_lot
	map_cam = p_map
	_held = 0
	if view.model == null:
		_finish()
		return
	var vs := Vector2(view.size)
	final_cam = p_final if p_final != null else CityZoomTo.street_pose_for_lot(view.cfg, view.model, lot, vs)
	if final_cam == null:
		_finish()
		return
	start_cam = CityZoomTo.start_pose(view.cfg, final_cam, map_cam)
	if view.zoom_street != null:
		view.zoom_street.set_hosts(CityZoomTo.host_keys(view.cfg, view.model, lot))
	view.set_zoom_rules(true)
	_total = Motion.seconds_live(DIVE_MOTION) if Motion.camera_moves_allowed() else 0.0
	if map_cam != null and view.cfg.zr_pz_on:
		_total *= view.cfg.zr_pz_dive_k  # PZ1: from the whole city's framing down to one street
	_t = 0.0
	if _total <= 0.0:
		_finish()
		return
	playing = true
	if view.zoom_street != null:
		view.zoom_street.dive_hide = true  # PCN1: the buildings between the camera and the street are hidden for the whole dive
	_melt(0.0)
	if map_cam != null and view.cfg.zr_pz_on and view.cfg.zr_pz_lod_lock:
		view.building_lod_lock = CityLod.building_lod(view.cfg, final_cam.ortho)  # PZ1c: no LOD swap mid-dive
	if map_cam != null and view.cfg.zr_pz_on:
		view.prioritize_chunks(Vector2(final_cam.target.x, final_cam.target.z))  # PZ1c: the street's surroundings build first
		view.neon_hold = true  # PZ1c: the corridor cut drops the hidden signs; one neon plan once the dive lands
	view.set_iso(start_cam)


## PZ1: the corridor melt at share `w` (CityZoomTo.dive_melt; 1 when the dive starts on the city pose).
func _melt(w: float) -> void:
	if view.zoom_street != null:
		view.zoom_street.dive_amt = CityZoomTo.dive_melt(view.cfg, w, map_cam != null, view.cfg.zr_pz_in_fade)
		view.zoom_street.land_amt = CityZoomTo.land_blend(view.cfg, w)  # PZ1: the landing hands the corridor over


## The camera for share `w` of the zoom.
func cam_at(w: float) -> CityIsoCamera:
	return CityZoomTo.cam_at(view.cfg, start_cam, final_cam, w)


## The share of the dive played (0 = its first pose, 1 = the street pose); 1 once it has ended.
func progress() -> float:
	if not playing:
		return 1.0
	return clampf(_t / maxf(_total, 0.001), 0.0, 1.0)


## True while the dive holds on its first pose for the city's chunks (PZ1: from the map's camera only).
func holding() -> bool:
	return playing and _t <= 0.0 and map_cam != null and _held < view.cfg.zr_pz_hold_frames and not view.built()


func _process(delta: float) -> void:
	if not playing:
		return
	if holding():
		_held += 1
		view.set_iso(start_cam)
		return
	_t += delta
	if _t >= _total:
		_finish()
	else:
		_melt(_t / _total)
		view.set_iso(cam_at(_t / _total))


## MotionSkip: the helper contract.
func motion_running() -> bool:
	return playing


## MotionSkip: a press lands the street pose.
func complete_motion() -> void:
	if playing:
		skipped = true
		_finish()


func _finish() -> void:
	playing = false
	if view != null and view.zoom_street != null:
		view.zoom_street.dive_hide = false
		view.zoom_street.dive_amt = 1.0
		view.zoom_street.land_amt = 0.0
	if view != null:
		view.building_lod_lock = -1
	if view != null and final_cam != null:
		view.set_iso(final_cam)
	if view != null:
		view.neon_hold = false
	finished.emit()


func _exit_tree() -> void:
	if playing and view != null and is_instance_valid(view):
		view.building_lod_lock = -1  # PZ1c: a dive freed mid-way leaves no LOD held
		view.neon_hold = false
