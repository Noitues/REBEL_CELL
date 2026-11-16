extends Node
## Per-element LOD lab (art/zoom-lod-sheets): renders one city element at each zoom band for the LOD review sheets (docs/concepts/netrun_cel/zoom_rules/lod_sheets).
## Windowed only: bash tools/look_parity/lod_lab.sh <out dir> <log> [--probe] [--only=tower,tree,...] [--mode=lab|ctx|both] [--seed=7]
## Two kinds of shot per element and band, saved as PNG at 1920x1080 plus a json with the crop boxes:
##   lab_<element>_b<band>.png  the element alone on the dark ground (builder or real instance, see lod_lab_plan.gd);
##   ctx_<element>_b<band>.png  the real city (zoom rules on) at the same band and scale, the camera on a real instance.
## Bands: 0 City, 1 District, 2 Near-street, 3 Street (4 Close is never rendered: nothing is built for it).
## The band is forced by the focus ppb of the camera (CityStreetPlan.band_ppb): ortho iso cameras for City and District, perspective for Near and Street.

const HQ := preload("res://scenes/hq/hq_scene.tscn")
const LabPlan := preload("res://tools/look_parity/lod_lab_plan.gd")
const SIZE := Vector2i(1920, 1080)
const MODEL_WAIT_FRAMES := 2400
const SETTLE := 30
const START_HEAT := 80
const BANDS: Array[int] = [0, 1, 2, 3]

var _seed := 7
var _out := ""
var _only: Array[String] = []
var _probe := false
var _mode := "both"
var _hq: Control = null
var _view: CityView3D = null
var _hidden_state: Dictionary = {}
var _lab: Node3D = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--seed="):
			_seed = int(a.trim_prefix("--seed="))
		elif a.begins_with("--only="):
			for s in a.trim_prefix("--only=").split(","):
				_only.append(s)
		elif a.begins_with("--mode="):
			_mode = a.trim_prefix("--mode=")
		elif a == "--probe":
			_probe = true
	DirAccess.make_dir_recursive_absolute(_out)
	Settings.path = "user://lod_lab_settings.json"
	Settings.reduce_effects = false
	Settings.reduce_motion = true
	SaveService.save_dir = "user://saves/lod_lab"
	RunManager.save_slot = "gut_lod_lab"
	RunManager.scene_switching_enabled = false
	DisplayServer.window_set_size(SIZE)
	await get_tree().process_frame
	await _run()
	print("LODLAB DONE")
	RunManager.delete_save()
	get_tree().quit(0)


func _setup() -> void:
	RunManager.new_campaign(_seed)
	var c := RunManager.campaign
	var corp := RunManager.corporation
	var cfg := RunManager.config()
	c.schematics = 300
	var ring: Array[StringName] = []
	for l in corp.city_grid.get_site(corp.city_grid.home_site_id).links:
		ring.append(l)
	ring.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for id in ring.slice(0, 4):
		var run := RunState.new()
		run.site_id = id
		CampaignRules.on_run_completed(c, corp, cfg, run)
		CampaignRules.claim(c, corp, cfg, RunManager.lookup(), id, &"relay")
	c.pending_raids.clear()
	c.heat = START_HEAT
	c.raids_won = 0
	c.raids_lost = 0
	c.grid.site(ring[0])["condition"] = GridState.Condition.DOWN
	c.grid.home_integrity -= 6
	c.grid.site(c.grid.home_site_id)["integrity"] = c.grid.home_integrity
	c.pending_raids.append({"raid_id": "raid_claim", "source": RC.RaidTriggerSource.TERRITORY_CLAIM, "site_id": "", "corporation": "solace", "model": "tide"})


func _settle(n: int = SETTLE) -> void:
	for i in n:
		await get_tree().process_frame


func _holds_city(n: Node) -> bool:
	var city: Node = _hq.wireframe.city
	return n == city or n.is_ancestor_of(city) or city.is_ancestor_of(n)


func _run() -> void:
	_hq = HQ.instantiate()
	get_tree().root.add_child(_hq)
	_hq.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	_hq.new_campaign(_seed)
	_setup()
	_hq.show_raid()
	var city: NeonCity = _hq.wireframe.city
	for i in MODEL_WAIT_FRAMES:
		var view: CityView3D = city.view3d
		if view != null and view.model != null and view._pending.is_empty() and view.chunks_built() > 0:
			break
		await get_tree().process_frame
	await _settle(SETTLE * 2)
	var s: TideRaidScreen = _hq.tide_screen
	var hide_ui: Array[CanvasItem] = []
	for c in s.get_children():
		if c is CanvasItem and (c as CanvasItem).visible:
			hide_ui.append(c)
	for c in _hq.get_children():
		if c is CanvasItem and (c as CanvasItem).visible and c != s and not _holds_city(c):
			hide_ui.append(c)
	var tm := _hq.find_child("TerritoryMarks", true, false)
	if tm is CanvasItem and (tm as CanvasItem).visible:
		hide_ui.append(tm)
	if s.overlay != null and s.overlay.visible:
		hide_ui.append(s.overlay)
	for c in hide_ui:
		c.visible = false
	_view = city.view3d
	_view.post_material().set_shader_parameter("time_scale", 0.0)
	var net := _view.layer(&"network")
	if net != null:
		net.visible = false
	_view.set_zoom_rules(true)
	await _settle(10)
	if _probe:
		LabPlan.probe_model(_view.cfg, _view.model)
	else:
		await _capture()
	_hq.queue_free()


# --- the captures ----------------------------------------------------------------------------------------------------------

var _targets: Dictionary = {}


## Per band the source of the isolated shot: "lab" (builder, element alone on the dark ground), "ctx" (the real instance), "none".
func _lab_src(el: Dictionary, b: int) -> String:
	var k := String(el["lab"])
	if k == "real":
		return "ctx"
	if k == "lamp" and b < CityZoomRules.Band.NEAR:
		return "ctx"
	return "lab"


func _capture() -> void:
	_targets = LabPlan.targets(_view.cfg, _view.model)
	var hw := LabPlan.highway_target(_view)
	if not hw.is_empty():
		_targets["highway"] = hw
	var cfg := _view.cfg
	for el: Dictionary in LabPlan.elements():
		var id: String = el["id"]
		if not _only.is_empty() and not _only.has(id):
			continue
		if not _targets.has(String(el["target"])):
			print("LODLAB no target for %s" % id)
			continue
		var info := {"id": id, "target": _targets[String(el["target"])].get("key", -1), "poses": {}}
		for b in BANDS:
			var ctx: Dictionary = LabPlan.pose(cfg, _targets, el, b, false)
			var src := _lab_src(el, b)
			var rec := {"ppb": ctx["ppb"], "src": src, "ctx_box": _arr(ctx["ctx_box"]), "tight_box": _arr(ctx["box"])}
			if _mode != "lab":
				await _shoot_ctx(b, ctx, id, bool(el.get("keep_trees", false)))
			if src == "lab" and _mode != "ctx":
				var lp: Dictionary = LabPlan.pose(cfg, _targets, el, b, true)
				rec["lab_box"] = _arr(lp["box"])
				await _shoot_lab(el, b, lp, id)
			info["poses"][str(b)] = rec
		var f := FileAccess.open(_out.path_join("meta_%s.json" % id), FileAccess.WRITE)
		f.store_string(JSON.stringify(info, "\t"))
		f.close()
		print("LODLAB element %s done" % id)


static func _arr(r: Rect2) -> Array:
	return [r.position.x, r.position.y, r.size.x, r.size.y]


func _grab(fname: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(fname))


func _shoot_ctx(b: int, pose: Dictionary, id: String, keep_trees: bool = false) -> void:
	_set_city(true)
	_view.cfg.zr_occ_on = true
	_view.set_iso(pose["cam"])
	if keep_trees:
		_view.ground_material().set_shader_parameter(&"zr_clear", Vector4())  # the forecourt rule would discard the tree under study
	await _settle(70)
	await _grab("ctx_%s_b%d.png" % [id, b])


func _shoot_lab(el: Dictionary, b: int, pose: Dictionary, id: String) -> void:
	_set_city(false)
	_view.cfg.zr_occ_on = false
	_clear_lab()
	_lab = LabPlan.build_lab(_view, _targets, el, b)
	_view.add_child(_lab)
	_view.set_iso(pose["cam"])
	await _settle(50)
	await _grab("lab_%s_b%d.png" % [id, b])


func _clear_lab() -> void:
	if _lab != null and is_instance_valid(_lab):
		_lab.queue_free()
	_lab = null


## Shows (on) or hides (off) the real city: off leaves the camera, the lights, the environment and the outer ground (the dark neutral ground of the lab).
func _set_city(on: bool) -> void:
	if on:
		_clear_lab()
		for n: Node3D in _hidden_state:
			if is_instance_valid(n):
				n.visible = _hidden_state[n]
		_hidden_state.clear()
		return
	if not _hidden_state.is_empty():
		return
	for c in _view.get_children():
		if not (c is Node3D) or c is Camera3D or c is DirectionalLight3D or c is WorldEnvironment or c == _lab:
			continue
		_hidden_state[c] = (c as Node3D).visible
		(c as Node3D).visible = false
	var g := _view.layer(&"ground")
	g.visible = true
	for c in g.get_children():
		if c is Node3D:
			_hidden_state[c] = (c as Node3D).visible
			(c as Node3D).visible = (c.name == &"OuterGround")
