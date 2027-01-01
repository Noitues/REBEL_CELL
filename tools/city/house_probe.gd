extends Control
## City HOUSE probe (art 2026-11-20, windowed only: `python tools/run_windowed.py --log <log> -- --path .
## res://tools/city/house_probe.tscn -- --out=<dir> --seed=1 --at=x,y --zoom=180 [--shots=name@x,y@zoom;...] [--probe=1]`).
## The real CityView3D of the seed (no network, no campaign: whatever shows is the bare city view). With --probe=1 each
## node of the 3D tree that holds visual geometry (depth <= PROBE_DEPTH under the view's world root) is hidden in turn and
## the frame's red-street pixels (HOUSE rule 4) and saturated-glow pixels are counted against the baseline, so the node
## that draws a violation is named. With --shots, a PNG per pose.

const SETTLE := 60
const HIDE_SETTLE := 4
const PROBE_DEPTH := 8
## A node is named when hiding it loses this many sampled pixels (rain and flicker move the counts by ~2000 red).
const RED_MIN := 4000
const GLOW_MIN := 600
const CONFIG := preload("res://content/config/city_config.tres")

var view: CityView3D
var _out := "user://house_probe"
var _seed := 1
var _probe := false
var _poses: Array[Dictionary] = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--seed="):
			_seed = int(a.substr(7))
		elif a.begins_with("--probe="):
			_probe = a.substr(8) == "1"
		elif a.begins_with("--shots="):
			for p in a.substr(8).split(";"):
				var f := p.split("@")
				var xy := f[1].split(",")
				_poses.append({"name": f[0], "at": Vector2(float(xy[0]), float(xy[1])), "zoom": float(f[2])})
	DirAccess.make_dir_recursive_absolute(_out)
	CityPlan.b_campaign_seed = _seed
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view = CityView3D.new()
	view.size = DisplayServer.window_get_size()
	add_child(view)
	var rect := TextureRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.texture = view.get_texture()
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(rect)
	view.model_ready.connect(func() -> void: _run.call_deferred(), CONNECT_ONE_SHOT)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _pose(p: Dictionary) -> void:
	view.set_network(null)
	view.set_iso(CityIsoCamera.make(CONFIG, view.ground_world(p["at"]), float(p["zoom"]), Vector2(DisplayServer.window_get_size())))
	await _frames(3)
	var cam := view.camera
	var sp := cam.unproject_position(view.ground_world(p["at"]))
	var miss := sp - Vector2(view.size) * 0.5
	var k := cam.size / float(view.size.y)
	var iso := view.iso.copy()
	iso.target += cam.global_basis.x * miss.x * k - cam.global_basis.y * miss.y * k
	view.set_iso(iso)
	await _frames(SETTLE)


## [red street px, saturated glow px] of the current frame. Red: r > 0.35, r > 2.2 g, r > 1.6 b. Glow: max channel > 0.8
## and saturation > 0.55 (neon rims, roof outlines, lane strokes).
func _count() -> Vector2i:
	var img := view.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var red := 0
	var glow := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var c := img.get_pixel(x, y)
			if c.r > 0.35 and c.r > 2.2 * c.g and c.r > 1.6 * c.b:
				red += 1
			var mx := maxf(c.r, maxf(c.g, c.b))
			var mn := minf(c.r, minf(c.g, c.b))
			if mx > 0.8 and (mx - mn) / mx > 0.55:
				glow += 1
	return Vector2i(red, glow)


func _has_visual(n: Node) -> bool:
	if n is VisualInstance3D:
		return true
	for c in n.get_children():
		if _has_visual(c):
			return true
	return false


## Hides each visual child of `n` in turn; a child whose hiding loses red or glow pixels is printed and descended into
## (a search down the tree, so only the branches that draw a violation are walked).
func _descend(pose: String, n: Node, depth: int) -> void:
	for c in n.get_children():
		if not _has_visual(c):
			continue
		if not (c is Node3D) or not (c as Node3D).visible:
			if depth < PROBE_DEPTH:
				await _descend(pose, c, depth + 1)
			continue
		var base := _count()
		(c as Node3D).visible = false
		await _frames(HIDE_SETTLE)
		var got := _count()
		(c as Node3D).visible = true
		await _frames(HIDE_SETTLE)
		var dr := base.x - got.x
		var dg := base.y - got.y
		if dr > RED_MIN or dg > GLOW_MIN:
			var info := ""
			if c is MeshInstance3D:
				var mat := (c as MeshInstance3D).material_override
				if mat is ShaderMaterial and (mat as ShaderMaterial).shader != null:
					info = " shader=%s" % (mat as ShaderMaterial).shader.resource_path
				elif mat != null:
					info = " mat=%s" % mat
			print("HPROBE %s node=%s class=%s lose_red=%d lose_glow=%d%s" % [pose, c.get_path(), c.get_class(), dr, dg, info])
			if depth < PROBE_DEPTH:
				await _descend(pose, c, depth + 1)


func _run() -> void:
	for p: Dictionary in _poses:
		await _pose(p)
		var path := _out.path_join("%s.png" % p["name"])
		view.get_texture().get_image().save_png(path)
		var base := _count()
		print("HPROBE shot %s red=%d glow=%d" % [path, base.x, base.y])
		if not _probe:
			continue
		await _descend(p["name"], get_tree().root, 0)
		await _frames(HIDE_SETTLE)
	print("HPROBE done")
	get_tree().quit()
