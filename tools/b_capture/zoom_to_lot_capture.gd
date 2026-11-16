extends Node
## Captures CityZoomTo (Campaign B: zoom to an exact building) on the real city, Solace only: a strip of frames from the
## city view to the final street pose of a building next to the Solace HQ, a dense run of frames for the pop check, and
## the final street pose at more lots. Windowed only:
##   python tools/run_windowed.py --log <log> --timeout 1200 -- --resolution 1920x1080 \
##       res://tools/b_capture/zoom_to_lot_capture.tscn -- --out=<dir> [--seed=7] [--strip=6] [--dense=0] [--lots=2] [--lot=x,y]
## (--lot: the strip's lot instead of the first picker lot; the finals are the other picker lots.)
## The city is dressed as the netrun street is (CityZoomToRun.dress, as the netrun street). Prints ZOOMTO lines (lot, face, band per frame).

const VIEW := Vector2i(1920, 1080)

var _out := "user://zoom_to_lot"
var _seed := 7
var _strip := 6
var _dense := 0
var _lots := 2
var _settle_n := 40
var _nolock := false
var _topdown := 0.0
var _lot_arg := Vector2i.ZERO
var _has_lot_arg := false
var _pitch := 0.0
var _lift := 0.0
var _default_street := false
var _norules := false
var _city: CityView3D = null
var _tex: TextureRect = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--seed="):
			_seed = int(a.trim_prefix("--seed="))
		elif a.begins_with("--strip="):
			_strip = int(a.trim_prefix("--strip="))
		elif a.begins_with("--dense="):
			_dense = int(a.trim_prefix("--dense="))
		elif a.begins_with("--lots="):
			_lots = int(a.trim_prefix("--lots="))
		elif a == "--default-street":
			_default_street = true
		elif a.begins_with("--lift="):
			_lift = float(a.trim_prefix("--lift="))
		elif a.begins_with("--pitch="):
			_pitch = float(a.trim_prefix("--pitch="))
		elif a.begins_with("--lot="):
			var lp := a.trim_prefix("--lot=").split(",")
			_lot_arg = Vector2i(int(lp[0]), int(lp[1]))
			_has_lot_arg = true
		elif a.begins_with("--topdown="):
			_topdown = float(a.trim_prefix("--topdown="))
		elif a == "--nolock":
			_nolock = true
		elif a == "--norules":
			_norules = true
		elif a.begins_with("--settle="):
			_settle_n = int(a.trim_prefix("--settle="))
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _settle(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(file))


func _run() -> void:
	_city = CityView3D.new()
	_city.name = "StreetCity"
	_city.city_seed = _seed
	_city.size = VIEW
	add_child(_city)
	_tex = TextureRect.new()
	_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tex.size = Vector2(VIEW)
	_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_tex.texture = _city.get_texture()
	CityZoomToRun.dress(_city, _tex)
	add_child(_tex)
	if _nolock:
		_city.band_lock = -1
	if _norules:
		_city.set_zoom_rules(false)
	var left := 3000
	while (_city.model == null or not _city.built()) and left > 0:
		left -= 1
		await get_tree().process_frame
	var cfg := _city.cfg
	var lots := CityZoomTo.lots_by_hq(cfg, _city.model, cfg.zr_b_street_hq, maxi(_lots, 1))
	print("ZOOMTO seed=%d hq=%s rect=%s lots=%s" % [_seed, cfg.zr_b_street_hq, str(_city.model.hqs.get(cfg.zr_b_street_hq, _city.model.hqs.get(String(cfg.zr_b_street_hq)))), str(lots)])
	if lots.is_empty():
		get_tree().quit(2)
		return
	var lot: Vector2i = _lot_arg if _has_lot_arg else lots[0]
	var f := CityZoomTo.frontage(_city.model, lot)
	if not bool(f["ok"]):
		print("ZOOMTO no street face at %s" % str(lot))
		get_tree().quit(3)
		return
	print("ZOOMTO lot=%s face=%s front=%s street=%s fp=%s" % [str(lot), str(f["face"]), str(f["front"]), str(f["street_lot"]), str(f["footprint"])])
	var fin := CityZoomTo.street_pose_for_lot(cfg, _city.model, lot, Vector2(VIEW))
	fin.target.y += _lift
	fin.pitch_deg += _pitch
	fin.shift_y = 0.0 if _pitch != 0.0 else fin.shift_y
	var el := CityIsoCamera.world_to_lot(cfg, fin.eye())
	var fl: Vector2 = f["front"]
	for si in 9:
		var pl := el.lerp(fl + Vector2(f["look"]) * 1.5, float(si) / 8.0)
		var pi := CityZoomTo.prism_at(_city.model, Vector2i(floori(pl.x), floori(pl.y)))
		print("ZOOMTO line %d lot=%s g=%.2f prism=%d top=%.2f street=%s" % [si, str(pl), _city.model.ground_at(pl), pi, (float(_city.model.prisms[pi]["y0"]) + float(_city.model.prisms[pi]["h"])) if pi >= 0 else -1.0, str(CityZoomTo.street_lots(_city.model).has(Vector2i(floori(pl.x), floori(pl.y))))])
	if _default_street:
		fin = CityZoomTarget.make(cfg).street_cam_at(cfg, 0.0, _city.model.ground_at(CityZoomTarget.make(cfg).frontage_lot()))
	var pn := CityZoomTo.prism_at(_city.model, lot)
	var pr: Dictionary = _city.model.prisms[pn]
	print("ZOOMTO dbg3 centre=%s lot_world=%s poly0=%s" % [str(pr["centre"]), str(CityIsoCamera.lot_to_world(cfg, Vector2(lot) + Vector2(0.5, 0.5))), str((pr["poly"] as PackedVector2Array)[0])])
	print("ZOOMTO dbg2 is_cleared=%s view_cut=%s" % [str(_city.is_cleared(pr["centre"])), str(_city.in_view_cut(pr["centre"], float(pr["y0"]) + float(pr["h"])))])
	print("ZOOMTO dbg cleared=%s prism=%d y0=%.2f h=%.2f terr=%s g_front=%.2f eye=%s target=%s ge=%.2f lot_bu=%.2f" % [str(_city.cleared_lots().has(lot)), pn, float(pr["y0"]), float(pr["h"]), str(pr["terr"]), _city.model.ground_at(f["front"]), str(fin.eye()), str(fin.target), _city.model.ground_at(CityIsoCamera.world_to_lot(cfg, fin.eye())), cfg.lot_bu])
	var start := CityZoomTo.city_pose(cfg, fin)
	_city.zoom_street.set_hosts(CityZoomTo.host_keys(cfg, _city.model, lot))
	if _topdown > 0.0:
		fin = CityIsoCamera.make(cfg, CityIsoCamera.lot_to_world(cfg, Vector2(lot) + Vector2(0.5, 0.5), 6.0), _topdown, Vector2(VIEW))
		start = fin.copy()
	_city.set_iso(start)
	await _settle(_settle_n * 3)
	for k in _strip:
		var w := float(k) / float(maxi(_strip - 1, 1))
		_city.set_iso(CityZoomTo.cam_at(cfg, start, fin, w))
		await _settle(_settle_n)
		var ppb := CityZoomLayers.focus_ppb(_city.iso)
		print("ZOOMTO strip %d w=%.3f ppb=%.2f band=%d zoom_band=%d melt=%.2f classes=%d" % [k, w, ppb, CityZoomRules.band_of(cfg, ppb), _city.zoom_street.band if _city.zoom_street != null else -1, _city.zoom_street.melt if _city.zoom_street != null else -1.0, _city.zoom_street.classes.size() if _city.zoom_street != null else -1])
		if _city.zoom_street != null and _city.zoom_street.classes.has(pn):
			print("ZOOMTO   target class=%s" % str(_city.zoom_street.classes[pn]))
		var cw := Vector3(float(pr["centre"].x), float(pr["y0"]) + float(pr["h"]) * 0.5, float(pr["centre"].y))
		var sp := _city.iso.project(cw)
		var dn: CityZoomDress = _city.zoom_street.find_child("ZoomDress", false, false) as CityZoomDress if _city.zoom_street != null else null
		print("ZOOMTO mark %d px=%s dress=%d detail=%.2f" % [k, str(sp), dn.quad_count if dn != null else -1, CityZoomTo.detail_at(cfg, ppb)])
		await _shot("strip_%02d.png" % k)
	for k in _dense:
		var w := float(k) / float(maxi(_dense - 1, 1))
		_city.set_iso(CityZoomTo.cam_at(cfg, start, fin, w))
		await _settle(4)
		print("ZOOMTO dense %d w=%.3f ppb=%.2f detail=%.3f" % [k, w, CityZoomLayers.focus_ppb(_city.iso), CityZoomTo.detail_at(cfg, CityZoomLayers.focus_ppb(_city.iso))])
		await _shot("dense_%03d.png" % k)
	for i in range(1, lots.size()):
		if lots[i] == lot:
			continue
		var c := CityZoomTo.street_pose_for_lot(cfg, _city.model, lots[i], Vector2(VIEW))
		var pri: Dictionary = _city.model.prisms[CityZoomTo.prism_at(_city.model, lots[i])]
		print("ZOOMTO final lot=%s face=%s is_cleared=%s h=%.1f" % [str(lots[i]), str(CityZoomTo.frontage(_city.model, lots[i])["face"]), str(_city.is_cleared(pri["centre"])), float(pri["h"])])
		_city.zoom_street.set_hosts(CityZoomTo.host_keys(cfg, _city.model, lots[i]))
		_city.set_iso(c)
		await _settle(_settle_n * 2)
		await _shot("final_lot%d.png" % i)
	for ck: Vector2i in _city.model.chunks:
		if (_city.model.chunks[ck]["prisms"] as PackedInt32Array).has(pn):
			print("ZOOMTO chunk %s built=%s drawn=%s zr_hidden=%s wall_skip=%s" % [str(ck), str(_city._chunks.has(ck)), str(_city._chunk_prisms(ck).has(pn)), str(_city.zr_hidden.has(pn)), str(_city.wall_skip.has(pn))])
	print("ZOOMTO done")
	get_tree().quit(0)
