extends Node
## Art lane A (netrun street B4, designer pick A-169): captures the real game's netrun street mid-run with a room hovered, at
## 1920x1080, for the side-by-side against the B4 concept (D:/rc_tmp/critic/alts/netrun_street/alt_B4.png). Plays a seeded
## Campaign B with the flow driver (as critic_world_capture's netrun group) until the first street's path reaches `--mid`
## rooms, saves that campaign (`<out>/mid_run_save.txt`, reloaded with `--load=` to skip the play), then shoots the street
## unhovered and with the most central option hovered (the mouse's own path: a motion over the room). Windowed only:
##   python tools/run_windowed.py --log <log> --timeout 1800 -- --resolution 1920x1080 --fixed-fps 30 \
##       res://tools/b_capture/netrun_b4_capture.tscn -- --out=<dir> [--seed=7] [--mid=3] [--load=<save>] [--tag=<prefix>]
## Saves <out>/<tag>_NN_<state>.png and <out>/shots_<tag>.json; prints B4CAP lines.
## A-220 contact sheet v2: --clean hides the HUD, the overlay and the hover (and saves the stage's own picture with its
## rooms' rects); --gallery skips the campaign and renders every room kind's every interior set alone (see _gallery).

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const MAX_STEPS := 6000
const CITY_WAIT_CAP := 3000
const SETTLE := 60
const SIZE_SETTLE := 10
const SIZE_TRIES := 8
const SIZE_TOL := 2
const IDLE_FRAMES := 20
const IDLE_CAP := 900
const SAVE_FILE := "mid_run_save.txt"

var _out := "user://netrun_b4_capture"
var _seed := 7
var _mid := 3
var _load := ""
var _tag := "netrun_b4"
## N3D spike 3: --timing=N measures the 3D stage's viewports (each layer and the stage, CPU / GPU summed) over N frames
## after each shot (<out>/timing_<tag>.json); --dump saves the stage's slice (<out>/slice_<tag>.txt).
var _timing := 0
var _dump := false
var _times: Dictionary = {}
## --probe=x,y (debug): prints the visible 3D meshes whose bounds' centre projects within PROBE_PX of that screen point.
var _probe := Vector2.INF
## --boxes (debug): prints each placed room's box (centre, half, s, t, level) and the run's look / head under the close camera.
var _boxes := false
const PROBE_PX := 220.0
var _size := Vector2i(1920, 1080)
var game: BGame = null
var _n := 0
var _shots: Array = []
var _clean := false
var _gallery_on := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--seed="):
			_seed = int(a.trim_prefix("--seed="))
		elif a.begins_with("--mid="):
			_mid = int(a.trim_prefix("--mid="))
		elif a.begins_with("--load="):
			_load = a.trim_prefix("--load=")
		elif a.begins_with("--tag="):
			_tag = a.trim_prefix("--tag=")
		elif a.begins_with("--probe="):
			var xy: PackedStringArray = a.trim_prefix("--probe=").split(",")
			_probe = Vector2(float(xy[0]), float(xy[1]))
		elif a == "--boxes":
			_boxes = true
		elif a.begins_with("--n3d="):
			NetrunN3dStage.override_on = 1 if a.trim_prefix("--n3d=") == "on" else 0  # zr_n3d_on ships off
		elif a.begins_with("--timing="):
			_timing = int(a.trim_prefix("--timing="))
		elif a == "--dump":
			_dump = true
		elif a == "--clean":
			_clean = true
		elif a == "--gallery":
			_gallery_on = true
	DirAccess.make_dir_recursive_absolute(_out)
	Settings.resolution = _size
	Settings.apply_display()
	if _gallery_on:
		NetrunN3dStage.override_on = 1
		_gallery.call_deferred()
		return
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	game.set_dev_strip(false)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Re-asks the window until the root frame is `_size` (as critic_world_capture).
func _settle_size() -> void:
	var last := Vector2i.ZERO
	for i in SIZE_TRIES:
		await _frames(SIZE_SETTLE)
		var got: Vector2i = get_viewport().get_texture().get_size()
		if got.x <= 0 or (absi(got.x - _size.x) <= SIZE_TOL and absi(got.y - _size.y) <= SIZE_TOL):
			return
		if got == last:
			var k: Vector2 = Vector2(_size) / Vector2(got)
			Settings.resolution = Vector2i((Vector2(Settings.resolution) * Vector2(sqrt(k.x), sqrt(k.y))).round())
			Settings.apply_display()
			last = Vector2i.ZERO
		else:
			last = got


func _shot(state: String, settle: int = SETTLE) -> void:
	await _frames(settle)
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img.get_size() != _size:
		img.resize(_size.x, _size.y, Image.INTERPOLATE_LANCZOS)
	_n += 1
	var file: String = "%s_%02d_%s.png" % [_tag, _n, state]
	img.save_png(_out.path_join(file))
	_shots.append({"file": file, "state": state})
	print("B4CAP shot %s" % file)
	_dump_room_px(state, img.get_size(), get_viewport().get_texture().get_size())
	await _time_n3d(state)


## Spike 5 (the 25 % thumbnail check): with --dump, each slice room's rect in the shot's px (<out>/rooms_<tag>_<state>.json:
## [{id, up, x, y, w, h}]), for tools/netrun3d/n3d5_thumb.py.
func _dump_room_px(state: String, img_px: Vector2i, tex_px: Vector2i) -> void:
	if not _dump or game == null or game.view == null or not (game.view.get("stage") is NetrunN3dStage):
		return
	var n3: NetrunN3dStage = game.view.get("stage") as NetrunN3dStage
	# the stage is a SubViewport shown by the view's _stage_tex: stage px -> that rect (visible coords) -> the shot's px
	var stx: Variant = game.view.get("_stage_tex")
	if not (stx is Control):
		return
	var gr: Rect2 = (stx as Control).get_global_rect()
	var sk: Vector2 = gr.size / Vector2(maxi(n3.size.x, 1), maxi(n3.size.y, 1))
	var k := Vector2(img_px) / get_viewport().get_visible_rect().size
	var _tex: Vector2i = tex_px
	var out: Array = []
	for r: Dictionary in (n3.last_run().get("slice", {}) as Dictionary).get("rooms", []):
		var a: Vector2 = (gr.position + n3.project(Vector3(float(r["x0"]), float(r["y1"]), 0.0)) * sk) * k
		var b: Vector2 = (gr.position + n3.project(Vector3(float(r["x1"]), float(r["y0"]), 0.0)) * sk) * k
		var rr := Rect2(a, Vector2.ZERO).expand(b)
		out.append({"id": int(r["id"]), "up": bool(r.get("up", false)), "x": rr.position.x, "y": rr.position.y, "w": rr.size.x, "h": rr.size.y})
	var f := FileAccess.open(_out.path_join("rooms_%s_%s.json" % [_tag, state]), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(out, "  "))


## N3D spike 3: the 3D stage's render time (each layer's SubViewport and the stage's own, CPU and GPU summed) over
## `_timing` frames, under `state` in _times.
func _time_n3d(state: String) -> void:
	if _timing <= 0 or game == null or game.view == null:
		return
	var st: Variant = game.view.get("stage")
	if not (st is NetrunN3dStage):
		return
	var n3: NetrunN3dStage = st as NetrunN3dStage
	var rids: Array[RID] = [n3.get_viewport_rid(), get_viewport().get_viewport_rid()]
	for layer: String in n3.stack.vps:
		rids.append((n3.stack.vps[layer] as SubViewport).get_viewport_rid())
	for rid in rids:
		RenderingServer.viewport_set_measure_render_time(rid, true)
	await _frames(10)
	var cpu: float = 0.0
	var gpu: float = 0.0
	var per: Dictionary = {}
	for i in _timing:
		await RenderingServer.frame_post_draw
		for rid in rids:
			var g: float = RenderingServer.viewport_get_measured_render_time_gpu(rid)
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
			gpu += g
			per[str(rid.get_id())] = float(per.get(str(rid.get_id()), 0.0)) + g
	var sizes: Dictionary = {}
	for layer: String in n3.stack.vps:
		sizes[layer] = [(n3.stack.vps[layer] as SubViewport).size.x, (n3.stack.vps[layer] as SubViewport).size.y]
	_times[state] = {"cpu_ms": cpu / float(_timing), "gpu_ms": gpu / float(_timing), "layer_px": sizes,
		"stage_px": [n3.size.x, n3.size.y], "view_m": n3.stack.view_m}
	print("B4CAP n3d timing %s cpu %.2f gpu %.2f view_m %.1f rooms_px %s" % [state, cpu / float(_timing), gpu / float(_timing),
		n3.stack.view_m, str(sizes.get("rooms", []))])


func _run() -> void:
	await _frames(3)
	await _settle_size()
	print("B4CAP seed=%d frame=%s" % [_seed, str(get_viewport().get_texture().get_size())])
	if _load != "":
		game.save_path = _load
		if not game.load_game():
			print("B4CAP load refused %s" % _load)
			get_tree().quit(1)
			return
	else:
		await _play_to_mid()
	var c: BCampaignState = game.gs.c
	if c.screen == BCampaignState.SCREEN_NETRUN and c.street != null:
		var v: Control = await _street_view()
		if v != null:
			print("B4CAP street=%s path=%s pos=%d" % [c.street.name, str(c.street.path), c.street.pos])
			var stx: Variant = v.get("_stage_tex")
			print("B4CAP view size=%s gscale=%s grect=%s visible=%s window=%s final=%s stage=%s tex=%s" % [str(v.size), str(v.get_global_transform().get_scale()),
				str(v.get_global_rect()), str(get_viewport().get_visible_rect().size), str(get_window().size), str(get_viewport().get_final_transform()),
				str(v.get("stage").size) if v.get("stage") != null else "none", str((stx as Control).get_global_rect()) if stx != null else "none"])
			var n3v: Variant = v.get("stage")
			if n3v is NetrunN3dStage:
				print("B4CAP leg_violations=%d" % NetrunDioramaBridge.leg_violations((n3v as NetrunN3dStage).def3d.slice).size())
			var sr: Dictionary = game.gs.street_run()
			print("B4CAP run side=%s ltr=%s" % [str(sr.get("frontage_side", "none")), str(BStreetStage.route_ltr(CityView3D.CONFIG, sr))])
			var mk: Variant = v.get("marks")
			print("B4CAP beam=%s ticks=%d cam_eye=%s" % [str((mk as NetrunB4Marks).data.get("beam", "none")) if mk != null else "no marks",
				((mk as NetrunB4Marks).data.get("ticks", []) as Array).size() if mk != null else 0,
				str((v.get("cam") as CityIsoCamera).eye()) if v.get("cam") != null else "none"])
			if _clean:
				_clean_view(v)
			await _shot("mid_run")
			if _clean:
				await _stage_shot(v, "mid_run")
			var h: int = -1 if _clean else _hover_pick(v)
			if _clean and v.has_method("e_on") and bool(v.call("e_on")):
				# the clean close view: the current room's close camera, nothing hovered
				v.call("set_close", true)
				await _frames(IDLE_FRAMES)
				_clean_view(v)
				await _shot("close")
				await _stage_shot(v, "close")
				v.call("set_close", false)
			if h >= 0:
				var mv := InputEventMouseMotion.new()
				mv.position = (v.call("room_rect", h) as Rect2).get_center()
				v.call("_web_input", mv)
				if int(v.get("hover_room")) != h:
					v.call("set_hover", h)
				await _frames(IDLE_FRAMES)
				print("B4CAP hover want=%d hover_room=%d" % [h, int(v.get("hover_room"))])
				await _shot("mid_run_hover")
				_dump_marks(v)
				if v.has_method("e_on") and bool(v.call("e_on")):
					# art lane A (netrun E): the close camera ([Z]) on the same moment, the hover kept
					v.call("set_close", true)
					await _frames(IDLE_FRAMES)
					print("B4CAP close hover_room=%d" % int(v.get("hover_room")))
					var cc: CityIsoCamera = v.get("cam")
					if cc != null:
						print("B4CAP close anchor=%s cam yaw=%.1f pitch=%.1f fov=%.1f ortho=%.1f eye=%s target=%s" % [
							str((v.get("frontage") as Dictionary).get("anchor", -1)), cc.yaw_deg, cc.pitch_deg, cc.fov_deg,
							cc.ortho, str(cc.eye()), str(cc.target)])
					await _shot("close_hover")
					var opens: Variant = v.get("_open")
					var vr: Rect2 = (v as Control).get_global_rect()
					print("B4CAP close view rect=%.1f,%.1f,%.1f,%.1f tex=%s vis=%s" % [vr.position.x, vr.position.y, vr.size.x, vr.size.y,
						str(get_viewport().get_texture().get_size()), str(get_viewport().get_visible_rect().size)])
					if opens is Dictionary:
						# E9: the close view's room openings (px), for the room-height check
						for oid in (opens as Dictionary).keys():
							var orc: Rect2 = (opens as Dictionary)[oid]
							print("B4CAP close open id=%d rect=%d,%d,%d,%d" % [int(oid), roundi(orc.position.x), roundi(orc.position.y),
								roundi(orc.size.x), roundi(orc.size.y)])
					if _boxes:
						_dump_boxes(v)
					v.call("set_close", false)
				if _probe != Vector2.INF:
					_probe_at(v, _probe)
	else:
		print("B4CAP missing mid_run (screen %s)" % c.screen)
	if _timing > 0:
		var tf := FileAccess.open(_out.path_join("timing_%s.json" % _tag), FileAccess.WRITE)
		_times["adapter"] = RenderingServer.get_video_adapter_name()
		tf.store_string(JSON.stringify(_times, "  "))
		tf.close()
	if _dump and game.view != null and game.view.get("stage") is NetrunN3dStage:
		var df := FileAccess.open(_out.path_join("slice_%s.txt" % _tag), FileAccess.WRITE)
		df.store_string(var_to_str((game.view.get("stage") as NetrunN3dStage).last_run()))
		df.close()
		var stk: NetrunLayerStack = (game.view.get("stage") as NetrunN3dStage).stack
		for layer: String in stk.vps:
			stk.layer_texture(layer).get_image().save_png(_out.path_join("layer_%s_%s.png" % [_tag, layer]))
	var mf := FileAccess.open(_out.path_join("shots_%s.json" % _tag), FileAccess.WRITE)
	mf.store_string(JSON.stringify(_shots, "  "))
	mf.close()
	print("B4CAP done %d shots" % _shots.size())
	await _frames(5)
	get_tree().quit(0)


## Plays the flow driver's moves until the first street's path holds `_mid` rooms on the street screen; saves the campaign.
func _play_to_mid() -> void:
	game.new_campaign(_seed)
	var first_street := ""
	for step in MAX_STEPS:
		var c: BCampaignState = game.gs.c
		if c.screen == BCampaignState.SCREEN_NETRUN and c.street != null and not _busy():
			if first_street == "":
				first_street = c.street.name
			if c.street.name == first_street and c.street.path.size() >= _mid:
				var f := FileAccess.open(_out.path_join(SAVE_FILE), FileAccess.WRITE)
				f.store_string(BCampaignSave.to_text(BCampaignSave.save(game.gs)))
				f.close()
				print("B4CAP saved %s" % _out.path_join(SAVE_FILE))
				return
		var m: String = Driver.next_move(game.gs)
		if m == "":
			return
		if not bool(game.apply_intent(m)["ok"]):
			print("B4CAP refused %s" % m)
			return
		MotionSkip.complete_all(game)
		await _frames(2)


func _busy() -> bool:
	if game.jacking or (game.jack != null and game.jack.playing()) or (game.fx != null and game.fx.playing()):
		return true
	return false


func _street_view() -> Control:
	for i in CITY_WAIT_CAP:
		if not _busy():
			break
		await get_tree().process_frame
	var v: Control = game.view if game.view != null and game.view.has_method("can_dock") else null
	if v == null:
		return null
	for i in CITY_WAIT_CAP:
		if bool(v.call("city_built")) and v.get("_city") != null and (v.get("_city") as CityView3D).model != null:
			break
		await get_tree().process_frame
	await _frames(IDLE_FRAMES)
	var z: CityZoomToRun = v.get("zoom")
	if z != null and is_instance_valid(z) and z.playing:
		z.complete_motion()
	var mo: BStreetMotion = v.get("motion")
	if mo != null and is_instance_valid(mo) and mo.playing():
		mo.complete_motion()
	await _frames(SETTLE)
	return v


## The option to hover: the next room furthest along the street's layers' middle (ties by id): the central one on screen.
func _hover_pick(v: Control) -> int:
	var best := -1
	var best_d := INF
	var ids: Array = (v.call("next_ids") as Array).duplicate()
	IdSort.sort_ids(ids)
	var mid: Vector2 = v.size * 0.5
	for id in ids:
		var r: Rect2 = v.call("room_rect", int(id))
		if r.has_area() and r.get_center().distance_to(mid) < best_d:
			best_d = r.get_center().distance_to(mid)
			best = int(id)
	return best


## Saves `<out>/marks_<tag>.json`: the hovered shot's marks input (each room's id, rect, state, layer, vault flag; the safe
## rect; the road ticks) and where the stickers, the vault label and the tick labels went (the fixture of the B4 tests).
func _dump_marks(v: Control) -> void:
	var mk: NetrunB4Marks = v.get("marks")
	if mk == null:
		return
	var rooms: Array = []
	for rm: Dictionary in mk.data.get("rooms", []):
		var r: Rect2 = rm["rect"]
		var at: Vector2 = rm["at"]
		rooms.append({"id": int(rm["id"]), "rect": [r.position.x, r.position.y, r.size.x, r.size.y], "state": String(rm["state"]),
			"layer": int(rm["layer"]), "vault": bool(rm["vault"]), "kind": String(rm["kind"]), "at": [at.x, at.y], "fp": float(rm["fp"])})
	var ticks: Array = []
	for t: Dictionary in mk.data.get("ticks", []):
		var lr: Rect2 = t["label"]
		ticks.append({"p": [(t["p"] as Vector2).x, (t["p"] as Vector2).y], "layer": int(t["layer"]),
			"label": [lr.position.x, lr.position.y, lr.size.x, lr.size.y]})
	var sr: Rect2 = v.call("safe_rect")
	var vl: Rect2 = mk.data.get("vault_label", Rect2())
	var f := FileAccess.open(_out.path_join("marks_%s.json" % _tag), FileAccess.WRITE)
	f.store_string(JSON.stringify({"safe_rect": [sr.position.x, sr.position.y, sr.size.x, sr.size.y], "rooms": rooms,
		"ticks": ticks, "vault_label": [vl.position.x, vl.position.y, vl.size.x, vl.size.y]}, "  "))
	f.close()
	print("B4CAP marks %d rooms %d ticks" % [rooms.size(), ticks.size()])


## Debug: the visible meshes of the street's city near screen point `p` (view px): path, AABB size, material shader.
func _probe_at(v: Control, p: Vector2) -> void:
	var city: CityView3D = v.get("_city")
	if city == null or city.camera == null:
		print("B4CAP probe: no city camera")
		return
	var k: float = v.size.x / maxf(float(city.size.x), 1.0)
	var todo: Array[Node] = [city]
	var seen := 0
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		todo.append_array(n.get_children())
		var gi := n as GeometryInstance3D
		if gi == null or not gi.is_visible_in_tree():
			continue
		seen += 1
		var ab: AABB = gi.global_transform * gi.get_aabb()
		var r := Rect2()
		var first := true
		for i in 8:
			var w: Vector3 = ab.get_endpoint(i)
			if city.camera.is_position_behind(w):
				continue
			var sp: Vector2 = city.camera.unproject_position(w) * k
			r = Rect2(sp, Vector2.ZERO) if first else r.expand(sp)
			first = false
		if first or not r.grow(4.0).has_point(p):
			continue
		var mat: Material = gi.material_override
		var sh: String = (mat as ShaderMaterial).shader.resource_path if mat is ShaderMaterial and (mat as ShaderMaterial).shader != null else str(mat)
		print("B4CAP probe %s size=%s rect=%s shader=%s" % [str(gi.get_path()), str(ab.size.round()), str(r), sh])
	print("B4CAP probe seen=%d" % seen)


## Debug: each placed room's box and plate level, the run's look / head and the camera's forward (B4CAP box lines).
func _dump_boxes(v: Control) -> void:
	var fr: Dictionary = v.get("frontage")
	var cc: CityIsoCamera = v.get("cam")
	print("B4CAP boxes look=%s head=%s mid=%s fwd=%s" % [str(fr.get("look")), str(fr.get("head")), str(fr.get("mid")),
		str(cc.forward() if cc != null else Vector3.ZERO)])
	var r3: Variant = v.get("rooms3d")
	if r3 != null:
		print("B4CAP plane grade=%s pl=%s" % [str(fr.get("grade")), str((r3 as Object).get("_plane"))])
	var recs: Dictionary = v.get("_recs")
	for id in recs.keys():
		var rec: Dictionary = recs[id]
		var b: Dictionary = rec.get("box", {})
		if b.is_empty():
			continue
		print("B4CAP box id=%d level=%s c=%s half=%s s=%s t=%s" % [int(id), BStreetStage.plate_level(rec), str(b["centre"]),
			str(b["half"]), str(b["s"]), str(b["t"])])


# ---- A-220 contact sheet v2 (capture flags only)

## --clean: hides the street HUD (top bar, hover card, controls, street map) and the 3D stage's overlay (pencil and
## stickers) for the shots, and skips the hover; the stage's own picture is also saved (<tag>_NN_<state>_stage.png) with
## the rooms' rects in its px (rooms_<tag>_<state>_stage.json).
func _clean_view(v: Control) -> void:
	var hud: Variant = v.get("hud")
	if hud is CanvasItem:
		(hud as CanvasItem).visible = false
	var st: Variant = v.get("stage")
	if st is NetrunN3dStage and (st as NetrunN3dStage).stack != null and (st as NetrunN3dStage).stack.marks != null:
		(st as NetrunN3dStage).stack.marks.visible = false
	for n: Node in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if game.is_ancestor_of(n) and not v.is_ancestor_of(n):
			(n as CanvasLayer).visible = false  # the game's top bar and its other screen-space layers


## Saves the street stage's own picture (no HUD) and its rooms' rects in stage px, for the clean shots.
func _stage_shot(v: Control, state: String) -> void:
	var st: Variant = v.get("stage")
	if not (st is NetrunN3dStage):
		return
	var n3: NetrunN3dStage = st
	await RenderingServer.frame_post_draw
	var img: Image = n3.get_texture().get_image()
	var file: String = "%s_%02d_%s_stage.png" % [_tag, _n, state]
	img.save_png(_out.path_join(file))
	var rooms: Array = []
	for r: Dictionary in (n3.last_run().get("slice", {}) as Dictionary).get("rooms", []):
		var a: Vector2 = n3.project(Vector3(float(r["x0"]), float(r["y1"]), 0.0))
		var b: Vector2 = n3.project(Vector3(float(r["x1"]), float(r["y0"]), 0.0))
		var rr := Rect2(a, Vector2.ZERO).expand(b)
		rooms.append({"id": int(r["id"]), "kind": String(r["kind"]), "interior": String(r.get("interior", "")),
			"up": bool(r["up"]), "x": rr.position.x, "y": rr.position.y, "w": rr.size.x, "h": rr.size.y})
	var f := FileAccess.open(_out.path_join("rooms_%s_%s_stage.json" % [_tag, state]), FileAccess.WRITE)
	f.store_string(JSON.stringify(rooms, "  "))
	f.close()
	print("B4CAP stage shot %s (%s)" % [file, str(img.get_size())])


## --gallery: no campaign. Every interior set of every room kind (the kind_sets on the work host, the corp sets on the
## corp host) built as one room of the real 3D stage (NetrunN3dStage, the game's def and look), above grade and under
## grade (on the cut), each framed alone at the same scale with no overlay; saves <out>/gallery_<kind>_<set>_<up|under>.png
## (GALLERY_CELL px) and <out>/gallery.json.
const GALLERY_CELL := Vector2i(960, 640)
const GALLERY_ROOM_PX := Vector2(360, 240)
const GALLERY_PITCH := 480.0


func _gallery() -> void:
	await _settle_size()
	var cfg: CityConfig = load("res://content/config/city_config.tres")
	var stage := NetrunN3dStage.new()
	stage.size = _size
	add_child(stage)
	stage.setup(cfg)
	var it: Dictionary = stage.def3d.dims.get("interior", {})
	var kit3 := NetrunModuleKit.new(stage.def3d, 6)
	# every (kind, set, host, variant) to show: the kinds the game generates plus the stubs, each set once
	var kinds: Array = []
	for t: String in (cfg.zr_e_kit_c_rooms["kinds"] as Dictionary).keys():
		for k: String in cfg.zr_e_kit_c_rooms["kinds"][t]:
			var k3: String = k if stage.def3d.light_presets.has(k) else String((stage.def3d.dims.get("bridge", {}) as Dictionary).get("kind_fallback", "terminal"))
			if not kinds.has(k3):
				kinds.append(k3)
	IdSort.sort_ids(kinds)
	var cells: Array = []
	for k: String in kinds:
		var seen: Dictionary = {}
		for host: String in ["work", "corp"]:
			for v in 8:
				var sn: String = kit3.interior_set_of(k, host, v)
				if sn == "" or seen.has(sn):
					continue
				seen[sn] = true
				cells.append({"kind": k, "set": sn, "host": host, "variant": v})
	# a synthetic street of one column per set: the set above grade (row 0) and under grade (band 0)
	var rooms: Dictionary = {}
	var rin: Array = []
	var picks: Dictionary = {}
	for i in cells.size():
		for up: bool in [true, false]:
			var id: int = 1000 + i * 2 + (0 if up else 1)
			var y: float = -346.0 if up else 100.0
			rooms[id] = Rect2(150.0 + GALLERY_PITCH * i, y, GALLERY_ROOM_PX.x, GALLERY_ROOM_PX.y)
			rin.append({"id": id, "up": up, "state": "ahead", "name": "Room", "kind": String(cells[i]["kind"]), "col": i,
				"row": 0})
			picks[id] = String(cells[i]["kind"]) + "/0"
	var width: float = 300.0 + GALLERY_PITCH * float(cells.size())
	var blds: Array = []
	var x: float = 0.0
	var bi: int = 0
	while x < width:
		blds.append({"bid": "g%d" % bi, "x0": x, "x1": minf(x + 960.0, width), "storeys": 3.0, "type": "walkup", "age": 0.4})
		x += 960.0
		bi += 1
	var res: Dictionary = {"rooms": rooms, "picks": picks, "size": Vector2(width, 1375 + 920), "origin": Vector2(0, -920)}
	var inp: Dictionary = {"street_id": "gallery", "rooms": rin, "links": [], "bands": ["fill", "water_table", "rock"],
		"buildings": blds, "under": []}
	var sl: Dictionary = NetrunDioramaBridge.slice_from(res, inp, stage.kit, stage.def3d, {}, -1, 6)
	# each room takes its cell's set: its kind, host and variant, lit at the brightest step, unmirrored, no traces
	for r: Dictionary in sl["rooms"]:
		var c: Dictionary = cells[(int(r["id"]) - 1000) / 2]
		r["kind"] = String(c["kind"])
		r["host"] = String(c["host"])
		r["variant"] = int(c["variant"])
		r["interior"] = String(c["set"])
		r["mirror"] = false
		r["dim"] = 0
		r["lived"] = false
		r["state"] = "ahead"
	stage.def3d.slice = sl
	stage._digest = var_to_str(sl).hash()
	stage._last = {"inp": inp, "rooms": rooms, "slice": sl}
	stage._rebuild()
	if stage.stack.marks != null:
		stage.stack.marks.visible = false
	await _frames(SETTLE)
	var aim_z: float = float(stage.def3d.dims.get("aim_z", 4.0))
	var tilt: float = deg_to_rad(stage.def3d.tilt_deg)
	var out: Array = []
	for r: Dictionary in sl["rooms"]:
		var c: Dictionary = cells[(int(r["id"]) - 1000) / 2]
		var up: bool = bool(r["up"])
		var cx: float = (float(r["x0"]) + float(r["x1"])) * 0.5
		var cy: float = (float(r["y0"]) + float(r["y1"])) * 0.5
		var hm: float = float(r["y1"]) - float(r["y0"])
		stage.stack.set_view(Vector2(cx, cy + aim_z * tan(tilt)), hm / 0.72)
		await _frames(12)
		# re-aim on the room's projected centre (an under-grade room sits on the cut, deeper than the facade plane)
		var p: Vector2 = stage.project(Vector3(cx, cy, 0.0))
		var miss: Vector2 = (p - Vector2(_size) * 0.5) / float(_size.y) * (hm / 0.72)
		stage.stack.set_view(Vector2(cx + miss.x, cy + aim_z * tan(tilt) - miss.y), hm / 0.72)
		await _frames(24)
		await RenderingServer.frame_post_draw
		var img: Image = stage.get_texture().get_image()
		var ch: int = int(float(_size.y) * 0.92)
		var cw: int = int(float(ch) * float(GALLERY_CELL.x) / float(GALLERY_CELL.y))
		var q: Vector2 = stage.project(Vector3(cx, cy, 0.0))
		var rect := Rect2i(clampi(int(q.x) - cw / 2, 0, img.get_width() - cw), clampi(int(q.y) - ch / 2, 0, img.get_height() - ch), cw, ch)
		var crop: Image = img.get_region(rect)
		crop.resize(GALLERY_CELL.x, GALLERY_CELL.y, Image.INTERPOLATE_LANCZOS)
		var file: String = "gallery_%s_%s_%s.png" % [c["kind"], c["set"], "up" if up else "under"]
		crop.save_png(_out.path_join(file))
		out.append({"file": file, "kind": c["kind"], "set": c["set"], "host": c["host"], "up": up})
		print("B4CAP gallery %s" % file)
	var f := FileAccess.open(_out.path_join("gallery.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "  "))
	f.close()
	print("B4CAP gallery done %d cells" % out.size())
	await _frames(5)
	get_tree().quit(0)
