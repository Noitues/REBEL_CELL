extends Node
## Captures the Campaign B netrun street's zoom to an exact building (CityZoomTo / CityZoomToRun) in the real game on the
## campaign's own city (RC1b: BStreetView on `gs.c.city_seed`, the rooms on the rules' room lots, drawn buildings; Solace
## only): plays a seeded campaign (the flow driver's moves) to the first netrun street, holds the zoom and saves `--strip`
## frames along it (city view to the in-street pose), then the landing with the rooms shown (final_1) and the in-street
## pose after the next `--finals - 1` steps (each on the current room's own building). Prints ZOOMTO lines: the zoom room
## and lot, the band per frame, and per counted room the rect centre by the live Camera3D (what room_rect uses) against
## CityIsoCamera.project (the RC1b maths), the px error. Windowed only:
##   python tools/run_windowed.py --log <log> --timeout 1500 -- --resolution 1920x1080 \
##       res://tools/b_capture/zoom_to_lot_capture.tscn -- --out=<dir> [--seed=7] [--strip=6] [--finals=3]

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const MAX_STEPS := 4000
const CITY_WAIT_CAP := 3000
const SETTLE := 40
const LAND_SETTLE := 90

var _out := "user://zoom_to_lot"
var _seed := 7
var _strip := 6
var _finals := 3
var game: BGame = null
## --probe-lot=x,y [--probe-seed=N]: instead of the game, how city N's 3D view draws the building on that lot (the rules'
## drawn-building predicate against the view's own skips: cleared landmark rects, pocket parks, the Solace park, kits),
## with a shot looking down on it.
var _probing := false
var _probe := Vector2i.ZERO
var _probe_seed := 7


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--seed="):
			_seed = int(a.trim_prefix("--seed="))
		elif a.begins_with("--strip="):
			_strip = int(a.trim_prefix("--strip="))
		elif a.begins_with("--finals="):
			_finals = int(a.trim_prefix("--finals="))
		elif a.begins_with("--probe-lot="):
			var lp := a.trim_prefix("--probe-lot=").split(",")
			_probe = Vector2i(int(lp[0]), int(lp[1]))
			_probing = true
		elif a.begins_with("--probe-seed="):
			_probe_seed = int(a.trim_prefix("--probe-seed="))
	DirAccess.make_dir_recursive_absolute(_out)
	if _probing:
		_probe_run.call_deferred()
		return
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(file))
	print("ZOOMTO shot ", file)


## Waits for the street view's city (built, chunks placed); null when the screen is not the netrun street.
func _street_view() -> Control:
	var v: Control = game.view if game.view != null and game.view.has_method("city_built") and game.view.has_method("room_rect") else null
	if v == null:
		return null
	for i in CITY_WAIT_CAP:
		if bool(v.call("city_built")) and v.get("_city") != null and (v.get("_city") as CityView3D).model != null:
			break
		await get_tree().process_frame
	return v


func _report(v: Control, tag: String) -> void:
	var s: StreetState = game.gs.c.street
	var city: CityView3D = v.get("_city")
	var cfg := CityView3D.CONFIG
	print("ZOOMTO %s in_street=%s zoom_room=%d lot=%s eye=%s yaw=%.1f pitch=%.1f" % [tag, str(v.get("in_street")), int(v.get("zoom_node")), str(v.get("zoom_lot")),
		str((v.get("cam") as CityIsoCamera).eye()), (v.get("cam") as CityIsoCamera).yaw_deg, (v.get("cam") as CityIsoCamera).pitch_deg])
	var k: float = v.size.x / float(city.size.x)
	for id in BStreetStage.counted(s):
		var rec: Dictionary = game.gs.room_lot(id)
		var w: Vector3 = BStreetStage._marker_world(cfg, rec, city.model.ground_at(rec["pos"]))
		var live: Vector2 = city.camera.unproject_position(w) * k
		var iso: Vector2 = (v.get("cam") as CityIsoCamera).project(w)
		var r: Rect2 = v.call("room_rect", id)
		print("ZOOMTO   room %d lot=%s rect=%s live=%s iso=%s err_iso=%.1f px err_rect=%.1f px" % [id, str(rec["lot"]), str(r), str(live), str(iso),
			iso.distance_to(live), r.get_center().distance_to(live) if r.has_area() else -1.0])


func _run() -> void:
	game.new_campaign(_seed)
	print("ZOOMTO seed=%d city_seed=%d" % [_seed, game.gs.c.city_seed])
	var finals := 0
	var last_k := -1
	for n in MAX_STEPS:
		var c: BCampaignState = game.gs.c
		if c.screen == BCampaignState.SCREEN_NETRUN and c.street != null and c.street.path.size() != last_k:
			var v: Control = await _street_view()
			if v != null:
				last_k = c.street.path.size()
				if finals == 0:
					await _strip_frames(v)
				else:
					await _frames(LAND_SETTLE)
				finals += 1
				_report(v, "final_%d" % finals)
				await _shot("final_%d.png" % finals)
				if finals >= _finals:
					break
		var m: String = Driver.next_move(game.gs)
		if m == "" or not bool(game.apply_intent(m)["ok"]):
			break
	print("ZOOMTO done finals=%d" % finals)
	await _frames(5)
	get_tree().quit(0)


func _probe_run() -> void:
	var city := CityView3D.new()
	city.city_seed = _probe_seed
	city.size = Vector2i(1920, 1080)
	add_child(city)
	var tex := TextureRect.new()
	tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	tex.size = Vector2(1920, 1080)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_SCALE
	tex.texture = city.get_texture()
	CityZoomToRun.dress(city, tex)
	add_child(tex)
	for i in CITY_WAIT_CAP:
		if city.model != null and city.built():
			break
		await get_tree().process_frame
	var cfg := city.cfg
	var m := city.model
	var st: BCampaignState = BCampaignSession.new_campaign(_seed).c
	var bm := BCitySource.map_for(st, _probe_seed, BCampaignSession.TIERS)
	var k := bm.cell_index_at(_probe)
	print("ZOOMTO probe seed=%d lot=%s cell=%s top=%.2f drawn_building=%s" % [_probe_seed, str(_probe), str(bm.cells[k]) if k >= 0 else "-",
		bm.tops[k] if k >= 0 else -1.0, str(bm.drawn_building(k))])
	var park: Dictionary = CitySolaceParkKit.data(_probe_seed)
	var park_lots := {}
	for l: Vector2i in park.get("lots", []):
		park_lots[l] = true
	for n in m.prisms.size():
		var pr: Dictionary = m.prisms[n]
		if not (pr["cell"] as Rect2i).has_point(_probe):
			continue
		var drawn := false
		for ck: Vector2i in m.chunks:
			if (m.chunks[ck]["prisms"] as PackedInt32Array).has(n):
				drawn = city._chunk_prisms(ck).has(n)
		print("ZOOMTO probe prism %d cell=%s terr='%s' hq=%s h=%.2f y0=%.2f cleared=%s view_cut=%s pocket=%s solace_park_lot=%s solace_kit=%s drawn_in_chunk=%s" % [n,
			str(pr["cell"]), str(pr["terr"]), str(pr.get("hq", false)), float(pr["h"]), float(pr["y0"]), str(city.is_cleared(pr["centre"])),
			str(city.in_view_cut(pr["centre"], float(pr["y0"]) + float(pr["h"]))), str(city.pocket_lots.has((pr["cell"] as Rect2i).position)),
			str(park_lots.has(_probe)), str(CitySolaceKit.kit_of(cfg, pr, _probe_seed)), str(drawn)])
	var look := CityIsoCamera.make(cfg, CityIsoCamera.lot_to_world(cfg, Vector2(_probe) + Vector2(0.5, 0.5), m.ground_at(Vector2(_probe))), 120.0, Vector2(1920, 1080))
	city.set_iso(look)
	await _frames(LAND_SETTLE)
	await _shot("probe_lot.png")
	var fin := CityZoomTo.street_pose_for_lot(cfg, m, _probe, Vector2(1920, 1080))
	if fin != null:
		city.zoom_street.set_hosts(CityZoomTo.host_keys(cfg, m, _probe))
		city.set_iso(fin)
		await _frames(LAND_SETTLE)
		await _shot("probe_street.png")
		# The lens-shift question (OPEN_ART_ITEMS #3): the building's corners by CityIsoCamera.project and by the live
		# FRUSTUM Camera3D; the sheet marks both on the shot so the render says which is right.
		var fp: Rect2i = CityZoomTo.footprint(m, _probe)
		var top := CityZoomTo.building_top(m, _probe)
		var g := m.ground_at(Vector2(_probe))
		for y in [g, top]:
			for corner in [Vector2(fp.position), Vector2(fp.end.x, fp.position.y), Vector2(fp.end), Vector2(fp.position.x, fp.end.y)]:
				var w := CityIsoCamera.lot_to_world(cfg, corner, y)
				print("ZOOMTO probe corner iso=%s live=%s" % [str(city.iso.project(w)), str(city.camera.unproject_position(w))])
	get_tree().quit(0)


## Holds the first street's zoom (its node stops advancing) and saves `_strip` frames along it, then lands it.
func _strip_frames(v: Control) -> void:
	for i in 20:
		if v.get("zoom") != null:
			break
		await get_tree().process_frame
	var city: CityView3D = v.get("_city")
	var z: CityZoomToRun = v.get("zoom")
	if z == null or not z.playing:
		print("ZOOMTO no zoom playing (in_street=%s)" % str(v.get("in_street")))
		return
	z.set_process(false)
	var cfg := CityView3D.CONFIG
	for k in _strip:
		var w := float(k) / float(maxi(_strip - 1, 1))
		city.set_iso(z.cam_at(w))
		await _frames(SETTLE)
		var ppb := CityZoomLayers.focus_ppb(city.iso)
		print("ZOOMTO strip %d w=%.3f ppb=%.2f band=%d detail=%.2f" % [k, w, ppb, CityZoomRules.band_of(cfg, ppb), CityZoomTo.detail_at(cfg, ppb)])
		await _shot("strip_%02d.png" % k)
	z.complete_motion()
	await _frames(LAND_SETTLE)
