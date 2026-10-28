extends Node
## G1 parity capture: the live raid city (HQ page, seeded Solace campaign, no net layer) at the golden plates' camera, saved as PNG frames.
## Windowed only: python tools/run_windowed.py --log <f> -- --resolution 1920x1080 res://tools/look_parity/parity_capture.tscn -- --out=<abs dir> [--still] [--name=<stem>] [--frames=N] [--perf]
## The plate camera is STYLE_CONTRACT 2: zoom 1.5 about plate px (722, 500), ortho 394.59 BU. --still is the reduce-effects mode the plate base was taken in.
## --perf measures wall-clock frame times over --frames frames instead of saving images.

const HQ := preload("res://scenes/hq/hq_scene.tscn")
const SIZE := Vector2i(1920, 1080)
const MODEL_WAIT_FRAMES := 2400
const SETTLE_FRAMES := 30
const START_HEAT := 80
const SEED := 7
const ZOOM := 1.5
const CEN := Vector2(722.0, 500.0)
const PERF_WARMUP := 60

var _out := ""
var _name := "godot"
var _still := false
var _perf := false
var _frames := 1
var _quality := ""
var _debug := 0
var _off := 0
var _hq: Control = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--name="):
			_name = a.trim_prefix("--name=")
		elif a.begins_with("--frames="):
			_frames = int(a.trim_prefix("--frames="))
		elif a.begins_with("--quality="):
			_quality = a.trim_prefix("--quality=")
		elif a.begins_with("--g1-debug="):
			_debug = int(a.trim_prefix("--g1-debug="))
		elif a.begins_with("--g1-off="):
			_off = int(a.trim_prefix("--g1-off="))
		elif a == "--still":
			_still = true
		elif a == "--perf":
			_perf = true
	DirAccess.make_dir_recursive_absolute(_out)
	Settings.path = "user://look_parity_settings.json"
	Settings.reduce_effects = _still
	Settings.reduce_motion = _still
	SaveService.save_dir = "user://saves/look_parity"
	RunManager.save_slot = "gut_look_parity"
	RunManager.scene_switching_enabled = false
	DisplayServer.window_set_size(SIZE)
	await get_tree().process_frame
	await _run()
	print("PARITY DONE")
	RunManager.delete_save()
	get_tree().quit(0)


func _setup() -> void:
	RunManager.new_campaign(SEED)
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


func _settle(n: int = SETTLE_FRAMES) -> void:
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
	_hq.new_campaign(SEED)
	_setup()
	_hq.show_raid()
	var city: NeonCity = _hq.wireframe.city
	for i in MODEL_WAIT_FRAMES:
		var view: CityView3D = city.view3d
		if view != null and view.model != null and view._pending.is_empty() and view.chunks_built() > 0:
			break
		await get_tree().process_frame
	await _settle(SETTLE_FRAMES * 2)
	var s: TideRaidScreen = _hq.tide_screen
	var hidden: Array[CanvasItem] = []
	for c in s.get_children():
		if c is CanvasItem and (c as CanvasItem).visible:
			hidden.append(c)
	for c in _hq.get_children():
		if c is CanvasItem and (c as CanvasItem).visible and c != s and not _holds_city(c):
			hidden.append(c)
	var tm := _hq.find_child("TerritoryMarks", true, false)
	if tm is CanvasItem and (tm as CanvasItem).visible:
		hidden.append(tm)
	if s.overlay != null and s.overlay.visible:
		hidden.append(s.overlay)
	for c in hidden:
		c.visible = false
	var v: CityView3D = city.view3d
	var net := v.layer(&"network")
	if net != null:
		net.visible = false
	await _settle(10)
	var iso: CityIsoCamera = v.iso.copy()
	var a: Vector3 = v.unproject(CEN, 0.0)
	var b: Vector3 = v.unproject(Vector2(960, 540), 0.0)
	iso.target += a - b
	iso.ortho = iso.ortho / ZOOM
	v.set_iso(iso)
	await _settle(60)
	if _off > 0:
		v.post_material().set_shader_parameter(&"g1_off", _off)
	if _debug > 0:
		v.post_material().set_shader_parameter(&"g1_debug", _debug)
		await _settle(10)
	print("PARITY facades=%s seed=%s" % [v.facades.get_child_count() if v.facades != null else -1, v.city_seed])
	print("PARITY camera ortho=%s still=%s view=%s map_look=%s band_lock=%s" % [v.camera.size, _still, v.size, v.map_look(), v.band_lock])
	if _perf:
		await _run_perf()
	else:
		for i in _frames:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_out.path_join("%s_%02d.png" % [_name, i]) if _frames > 1 else _out.path_join(_name + ".png"))
			await _settle(2)
	_hq.queue_free()


## Wall-clock frame times (ms) over `_frames` frames after a warm-up: mean / p50 / p95 / p99 / max.
func _run_perf() -> void:
	await _settle(PERF_WARMUP)
	var times: Array[float] = []
	var last := Time.get_ticks_usec()
	for i in _frames:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		times.append(float(now - last) / 1000.0)
		last = now
	times.sort()
	var n := times.size()
	var sum := 0.0
	for t in times:
		sum += t
	print("PERF name=%s still=%s frames=%d mean_ms=%.2f p50_ms=%.2f p95_ms=%.2f p99_ms=%.2f max_ms=%.2f" % [_name, _still, n, sum / float(maxi(n, 1)),
		times[n / 2], times[mini(n - 1, int(float(n) * 0.95))], times[mini(n - 1, int(float(n) * 0.99))], times[n - 1]])
