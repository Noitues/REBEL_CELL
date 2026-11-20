extends Node
## Lab capture server (tools/dev/lab_server.py; README "Lab capture server"). ONE quiet windowed Godot per
## worktree that keeps a lab scene loaded and answers capture requests, so a capture costs frames, not a
## cold start. Launched only by lab_server.py (run_windowed mechanics: no focus, Dummy audio, off screen).
##   godot --path <wt> --audio-driver Dummy res://tools/dev/lab_server.tscn -- --dir=<req dir> --out_dir=<dir>
##         [--idle=600] [--poll_ms=50]
## IPC is a request-file folder: the client writes <id>.req.json (tmp + rename), the server takes the
## oldest, deletes it and answers <id>.resp.json (tmp + rename). Requests: tools/dev/lab_request.gd.
## A lab opts into reuse with four optional methods on its root (tools/city/city_lab.gd has them):
##   lab_is_ready() -> bool, lab_set_camera(cam: Dictionary) -> String (error or ""),
##   lab_capture() -> Image; and it reads its args from get_meta("lab_args") when has_meta("lab_server").
##   Optional fifth: lab_viewport() -> Viewport, the viewport `perf` times (else the root viewport).
## Without them the root viewport is captured and the camera fields go to the active Camera3D / Camera2D.

const LabRequest := preload("res://tools/dev/lab_request.gd")
const IDLE_DEFAULT_S := 600.0
const POLL_DEFAULT_MS := 50
## Frame cap between requests (keeps an idle 3D lab from burning the GPU); 0 = uncapped while capturing.
const IDLE_FPS := 10
const SIZE_SETTLE_FRAMES := 3
## Motion contact sheet: widest sheet, gutter between tiles and its colour.
const SHEET_MAX_W := 3840
const GAP := 6
const SHEET_BG := Color(0.08, 0.08, 0.1, 1.0)

var _dir := ""
var _out_dir := ""
var _idle_ms := int(IDLE_DEFAULT_S * 1000.0)
var _poll_ms := POLL_DEFAULT_MS
var _last_ms := 0
var _next_poll_ms := 0
var _busy := false
var _scene: Node = null
var _scene_key := ""
var _served := 0


func _ready() -> void:
	var opts := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.trim_prefix("--").split("=", true, 1)
			opts[kv[0]] = kv[1]
	_dir = String(opts.get("dir", ""))
	_out_dir = String(opts.get("out_dir", _dir))
	if _dir == "" or not DirAccess.dir_exists_absolute(_dir):
		push_error("lab_server: --dir= must name an existing folder")
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_out_dir)
	_idle_ms = int(float(opts.get("idle", str(IDLE_DEFAULT_S))) * 1000.0)
	_poll_ms = maxi(5, int(opts.get("poll_ms", str(POLL_DEFAULT_MS))))
	Engine.max_fps = IDLE_FPS
	_last_ms = Time.get_ticks_msec()
	_write_json(_dir.path_join("ready.json"), {"pid": OS.get_process_id(), "started_unix": Time.get_unix_time_from_system(),
		"idle_s": _idle_ms / 1000.0})
	print("LAB_SERVER ready pid=%d dir=%s idle_s=%.0f" % [OS.get_process_id(), _dir, _idle_ms / 1000.0])


func _process(_delta: float) -> void:
	if _busy or _dir == "":
		return
	var now := Time.get_ticks_msec()
	if now - _last_ms > _idle_ms:
		print("LAB_SERVER idle %.0f s, quitting after %d request(s)" % [_idle_ms / 1000.0, _served])
		_quit()
		return
	if now < _next_poll_ms:
		return
	_next_poll_ms = now + _poll_ms
	var reqs: Array[String] = []
	for f in DirAccess.get_files_at(_dir):
		if f.ends_with(".req.json"):
			reqs.append(f)
	if reqs.is_empty():
		return
	reqs.sort()
	_busy = true
	await _take(reqs[0])
	_last_ms = Time.get_ticks_msec()
	_busy = false


func _take(file: String) -> void:
	var path := _dir.path_join(file)
	var stem := file.trim_suffix(".req.json")
	var text := FileAccess.get_file_as_string(path)
	DirAccess.remove_absolute(path)
	var picked := Time.get_unix_time_from_system() * 1000.0
	var parsed := LabRequest.parse(text)
	_served += 1
	if not parsed["ok"]:
		_reply(stem, {"ok": false, "id": parsed["req"].get("id", ""), "error": parsed["error"]})
		return
	var req: Dictionary = parsed["req"]
	var queue_ms := maxf(0.0, picked - float(req["sent_ms"])) if float(req["sent_ms"]) > 0.0 else -1.0
	match String(req["cmd"]):
		"ping":
			_reply(stem, {"ok": true, "id": req["id"], "pid": OS.get_process_id(), "scene_key": _scene_key, "served": _served,
				"queue_ms": queue_ms})
		"quit":
			_reply(stem, {"ok": true, "id": req["id"], "pid": OS.get_process_id(), "quitting": true})
			_quit()
		_:
			Engine.max_fps = 0
			var res: Dictionary
			match String(req["cmd"]):
				"perf":
					res = await _perf(req)
				"motion":
					res = await _motion(req)
				_:
					res = await _capture(req)
			Engine.max_fps = IDLE_FPS
			res["id"] = req["id"]
			res["queue_ms"] = queue_ms
			res["server_ms"] = Time.get_unix_time_from_system() * 1000.0 - picked
			_reply(stem, res)


func _capture(req: Dictionary) -> Dictionary:
	var prep: Dictionary = await _prepare(req)
	if not prep["ok"]:
		return prep
	var t1 := Time.get_ticks_msec()
	await RenderingServer.frame_post_draw
	var img := _grab()
	if img == null or img.is_empty():
		return {"ok": false, "error": "capture returned no image"}
	var saved := _save(img, req)
	if saved.begins_with("!"):
		return {"ok": false, "error": saved.substr(1)}
	return {"ok": true, "png": saved, "width": img.get_width(), "height": img.get_height(), "reused": prep["reused"],
		"load_ms": prep["load_ms"], "render_ms": prep["settle_ms"] + Time.get_ticks_msec() - t1, "frames": int(req["frames"])}


## Frame cost at the request's pose: `measure` frames after the settle frames, uncapped and without vsync.
## GPU / CPU render times come from the lab's viewport (`lab_viewport()` when the lab has it, else the root
## viewport) plus the root viewport when that is a different one; frame_ms is the wall time between frames.
func _perf(req: Dictionary) -> Dictionary:
	var prep: Dictionary = await _prepare(req)
	if not prep["ok"]:
		return prep
	var rids: Array[RID] = [get_viewport().get_viewport_rid()]
	if _scene.has_method("lab_viewport"):
		var vp := _scene.call("lab_viewport") as Viewport
		if vp != null and vp.get_viewport_rid() != rids[0]:
			rids.append(vp.get_viewport_rid())
	for rid in rids:
		RenderingServer.viewport_set_measure_render_time(rid, true)
	var vsync := DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for i in SIZE_SETTLE_FRAMES:  # the measurement switch and vsync take effect
		await get_tree().process_frame
	var frame_ms: Array[float] = []
	var gpu_ms: Array[float] = []
	var cpu_ms: Array[float] = []
	var draws := 0.0
	var prims := 0.0
	var last := Time.get_ticks_usec()
	for i in int(req["measure"]):
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		frame_ms.append((now - last) / 1000.0)
		last = now
		var g := 0.0
		var c := 0.0
		for rid in rids:
			g += RenderingServer.viewport_get_measured_render_time_gpu(rid)
			c += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		gpu_ms.append(g)
		cpu_ms.append(c)
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	DisplayServer.window_set_vsync_mode(vsync)
	for rid in rids:
		RenderingServer.viewport_set_measure_render_time(rid, false)
	var n := float(int(req["measure"]))
	return {"ok": true, "reused": prep["reused"], "load_ms": prep["load_ms"], "measured": int(n),
		"frame_ms": _stats(frame_ms), "gpu_ms": _stats(gpu_ms), "cpu_ms": _stats(cpu_ms),
		"draws": draws / n, "prims": prims / n, "viewports": rids.size(),
		"vram_mb": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		"size": [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y]}


## Motion contact sheet: after the settle frames, `count` grabs `every` frames apart, tiled row-major into one
## PNG (tiles scaled so the sheet is at most SHEET_MAX_W wide, a GAP-pixel dark gutter between tiles).
func _motion(req: Dictionary) -> Dictionary:
	var prep: Dictionary = await _prepare(req)
	if not prep["ok"]:
		return prep
	var t1 := Time.get_ticks_msec()
	var tiles: Array[Image] = []
	var at_frames: Array[int] = []
	var count := int(req["count"])
	var every := int(req["every"])
	for i in count:
		if i > 0:
			for f in every:
				await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := _grab()
		if img == null or img.is_empty():
			return {"ok": false, "error": "capture returned no image (tile %d)" % i}
		tiles.append(img)
		at_frames.append(i * every)
	var cols := int(ceil(sqrt(float(count))))
	var rows := int(ceil(float(count) / cols))
	var tw := tiles[0].get_width()
	var th := tiles[0].get_height()
	var scale := minf(1.0, float(SHEET_MAX_W - GAP * (cols + 1)) / float(tw * cols))
	var sw := maxi(1, int(tw * scale))
	var sh := maxi(1, int(th * scale))
	var sheet := Image.create(GAP + cols * (sw + GAP), GAP + rows * (sh + GAP), false, Image.FORMAT_RGBA8)
	sheet.fill(SHEET_BG)
	for i in tiles.size():
		var t := tiles[i]
		t.convert(Image.FORMAT_RGBA8)
		if t.get_width() != sw or t.get_height() != sh:
			t.resize(sw, sh, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(t, Rect2i(0, 0, sw, sh), Vector2i(GAP + (i % cols) * (sw + GAP), GAP + (i / cols) * (sh + GAP)))
	var saved := _save(sheet, req)
	if saved.begins_with("!"):
		return {"ok": false, "error": saved.substr(1)}
	return {"ok": true, "png": saved, "width": sheet.get_width(), "height": sheet.get_height(), "reused": prep["reused"],
		"load_ms": prep["load_ms"], "render_ms": Time.get_ticks_msec() - t1, "count": count, "every": every,
		"cols": cols, "tile": [sw, sh], "at_frames": at_frames}


## Loads or reuses the scene, sizes the window, waits for lab_is_ready, applies the camera and waits the settle
## frames. Returns {ok, error, reused, load_ms, settle_ms}.
func _prepare(req: Dictionary) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	var key := LabRequest.scene_key(req)
	var reused := _scene != null and is_instance_valid(_scene) and key == _scene_key
	if not reused:
		var err := await _load_scene(req, key)
		if err != "":
			return {"ok": false, "error": err}
	if not (req["size"] as Array).is_empty():
		var want := Vector2i(int(req["size"][0]), int(req["size"][1]))
		if DisplayServer.window_get_size() != want:
			DisplayServer.window_set_size(want)
			for i in SIZE_SETTLE_FRAMES:
				await get_tree().process_frame
	if _scene.has_method("lab_is_ready"):
		var limit := Time.get_ticks_msec() + int(float(req["ready_timeout_s"]) * 1000.0)
		while not bool(_scene.call("lab_is_ready")):
			if Time.get_ticks_msec() > limit:
				return {"ok": false, "error": "scene not ready after %.0f s" % float(req["ready_timeout_s"])}
			await get_tree().process_frame
	var load_ms := Time.get_ticks_msec() - t0
	var t1 := Time.get_ticks_msec()
	var cam_err := ""
	if _scene.has_method("lab_set_camera"):
		cam_err = String(_scene.call("lab_set_camera", req["camera"]))
	elif not (req["camera"] as Dictionary).is_empty():
		cam_err = _generic_camera(req["camera"])
	if cam_err != "":
		return {"ok": false, "error": "camera: " + cam_err}
	for i in int(req["frames"]):
		await get_tree().process_frame
	return {"ok": true, "error": "", "reused": reused, "load_ms": load_ms, "settle_ms": Time.get_ticks_msec() - t1}


func _grab() -> Image:
	return _scene.call("lab_capture") if _scene.has_method("lab_capture") else get_viewport().get_texture().get_image()


## Saves to the request's out path (or <out_dir>/<id>.png). Returns the path, or "!<error>".
func _save(img: Image, req: Dictionary) -> String:
	var out := String(req["out"])
	if out == "":
		out = _out_dir.path_join("%s.png" % req["id"])
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var save_err := img.save_png(out)
	if save_err != OK:
		return "!save_png %s failed (%s)" % [out, error_string(save_err)]
	return out


## p50 / p95 / max / mean of a sample list (nearest-rank percentiles).
static func _stats(xs: Array[float]) -> Dictionary:
	if xs.is_empty():
		return {"p50": 0.0, "p95": 0.0, "max": 0.0, "mean": 0.0}
	var s := xs.duplicate()
	s.sort()
	var total := 0.0
	for x in s:
		total += x
	var at := func(q: float) -> float: return s[clampi(int(ceil(q * s.size())) - 1, 0, s.size() - 1)]
	return {"p50": at.call(0.5), "p95": at.call(0.95), "max": s[s.size() - 1], "mean": total / s.size()}


## Swaps in a new instance of the request's scene; a scene that cannot load leaves the current one in place.
func _load_scene(req: Dictionary, key: String) -> String:
	var path := String(req["scene"])
	if not ResourceLoader.exists(path, "PackedScene"):
		return "no scene at %s" % path
	var packed := ResourceLoader.load(path, "PackedScene") as PackedScene
	if packed == null or not packed.can_instantiate():
		return "cannot load %s" % path
	if _scene != null and is_instance_valid(_scene):
		_scene.queue_free()
		_scene = null
		_scene_key = ""
		await get_tree().process_frame
	var node := packed.instantiate()
	if node == null:
		return "cannot instantiate %s" % path
	node.set_meta("lab_server", true)
	node.set_meta("lab_args", LabRequest.lab_args(req))
	add_child(node)
	_scene = node
	_scene_key = key
	return ""


## Camera fields for a lab without lab_set_camera: the active Camera3D (position, rotation_deg, look_at,
## fov, zoom = orthogonal size), else the active Camera2D (at = position, zoom).
func _generic_camera(cam: Dictionary) -> String:
	var c3 := get_viewport().get_camera_3d()
	if c3 != null:
		if cam.has("position"):
			c3.position = Vector3(cam["position"][0], cam["position"][1], cam["position"][2])
		if cam.has("rotation_deg"):
			c3.rotation_degrees = Vector3(cam["rotation_deg"][0], cam["rotation_deg"][1], cam["rotation_deg"][2])
		if cam.has("look_at"):
			c3.look_at(Vector3(cam["look_at"][0], cam["look_at"][1], cam["look_at"][2]))
		if cam.has("fov"):
			c3.fov = float(cam["fov"])
		if cam.has("zoom"):
			c3.projection = Camera3D.PROJECTION_ORTHOGONAL
			c3.size = float(cam["zoom"])
		return "" if not cam.has("pose") else "pose needs the scene's lab_set_camera"
	var c2 := get_viewport().get_camera_2d()
	if c2 != null:
		if cam.has("at"):
			c2.position = Vector2(cam["at"][0], cam["at"][1])
		if cam.has("zoom"):
			c2.zoom = Vector2.ONE * float(cam["zoom"])
		return ""
	return "the scene has no lab_set_camera and no active camera"


func _reply(stem: String, data: Dictionary) -> void:
	var tmp := _dir.path_join(stem + ".resp.tmp")
	var dest := _dir.path_join(stem + ".resp.json")
	_write_json(tmp, data)
	if FileAccess.file_exists(dest):
		DirAccess.remove_absolute(dest)
	DirAccess.rename_absolute(tmp, dest)
	print("LAB_SERVER %s %s %s" % [stem, "ok" if data.get("ok", false) else "error", data.get("error", data.get("png", ""))])


func _write_json(path: String, data: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("lab_server: cannot write %s" % path)
		return
	f.store_string(JSON.stringify(data))
	f.close()


func _quit() -> void:
	var ready := _dir.path_join("ready.json")
	_dir = ""
	if FileAccess.file_exists(ready):
		DirAccess.remove_absolute(ready)
	get_tree().quit(0)
