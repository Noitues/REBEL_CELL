class_name NetrunLayerStack
extends Control
## N3D spike 2 / 3 (A-214, "we can cheat and make multiple layers"): the netrun view as a composited stack. Each 3D layer
## is a NetrunDiorama in its own SubViewport (own world, own environment and light, transparent over the one below) at
## `render_size` times its `res_k` (spike 3 cost: the rooms and the sky render smaller and stretch); the stack draws them
## bottom to top (sky, under, rooms, street: the street's facades are holed where the rooms are and the rooms draw over
## the under layer, filling its voids, so the void floors never show). Each 3D layer inks its own geometry (n3d_edge3d:
## depth steps and creases; the spike 2 picture-space pass n3d_ink2d only when dims.ink.alpha is over 0), and the 2D UI
## overlay (NetrunN3dMarks: pencil routes, the hovered room's pencil outline, the stickers) draws on top. The stack is laid
## out at `canvas` px; the overlay projects the slice's stage points through the shared camera. View only.

const INK := preload("res://shaders/netrun3d/n3d_ink2d.gdshader")
## Composite order, bottom to top.
const ORDER: Array[String] = ["sky", "under", "street", "rooms"]
const CANVAS := Vector2(1280.0, 720.0)

var def: NetrunKit3dDef
var render_size := Vector2i(1920, 1080)
## The stack's layout size (px): the game canvas in the lab, the stage's size in the game.
var canvas: Vector2 = CANVAS
var vps: Dictionary = {}  # layer -> SubViewport
var dioramas: Dictionary = {}  # layer -> NetrunDiorama
var rects: Dictionary = {}  # layer -> TextureRect
var marks: NetrunN3dMarks = null
var pose: String = "wide"
## Spike 3: the hovered room (its pencil outline shows; -1: none).
var hover: int = -1
## Spike 3: stage px per game-canvas px (the stage renders at the window's resolution; the overlay's pencil and stickers
## keep their game-canvas size).
var ui_k: float = 1.0
## Spike 5: the current view's ortho height (m) (the close threshold reads it).
var view_m: float = 0.0
## PERF4: true (the game's street) builds a new slice's layers on a worker, off the tree, and swaps them in one frame; the
## layers shown stay until then. False (labs, tests): built in place.
var async_build: bool = false
## The worker build: {"task", "gen", "out": {layer: NetrunDiorama}} (empty: none).
var _job: Dictionary = {}
## PCN1: the overlay's pen reveal and sticker gate (NetrunN3dMarks.set_reveal), kept here so a rebuilt overlay takes them.
var reveal_pen: float = -1.0
var reveal_wiped: float = 0.0
var reveal_stickers: bool = true
var _gen: int = 0


## Builds every layer and the overlay for `p_def` (a duplicate; the loaded content is never changed).
func build(p_def: NetrunKit3dDef) -> void:
	def = p_def
	size = canvas
	_gen += 1  # a worker build still running is stale now
	if _reusable():
		if async_build:
			_start_layers()
			return
		_rebuild_layers()
		return
	_drop_job()
	for c in get_children():
		remove_child(c)
		c.queue_free()
	vps.clear()
	dioramas.clear()
	rects.clear()
	for layer: String in ORDER:
		var vp := SubViewport.new()
		vp.name = "VP_" + layer
		vp.size = _layer_size(layer)
		vp.own_world_3d = true
		vp.transparent_bg = layer != "sky"
		vp.msaa_3d = Viewport.MSAA_4X
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		vp.positional_shadow_atlas_size = 4096
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		var dio := NetrunDiorama.new()
		dio.name = "Dio_" + layer
		vp.add_child(dio)
		dio.pose = pose
		dio.build(def, layer)
		vps[layer] = vp
		dioramas[layer] = dio
		var tr := TextureRect.new()
		tr.name = "Layer_" + layer
		tr.texture = vp.get_texture()
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		tr.size = canvas
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if layer != "sky":
			var im: ShaderMaterial = _ink_mat(layer)
			if im != null:
				tr.material = im
		add_child(tr)
		rects[layer] = tr
	marks = NetrunN3dMarks.new()
	marks.scale = Vector2(ui_k, ui_k)
	marks.size = canvas / ui_k
	add_child(marks)
	set_pose(pose)


## PERF4: true when every layer's viewport is already built at the size this build wants (a new slice on the same stage: a
## room cleared, the street after a fight). Its viewports, their render targets and shadow atlases are kept then; only the
## layers' geometry is built again (recreating them cost a frame of ~0.3 s each time the street changed).
func _reusable() -> bool:
	if vps.size() != ORDER.size() or marks == null or not is_instance_valid(marks):
		return false
	for layer: String in ORDER:
		var vp: SubViewport = vps.get(layer)
		if vp == null or not is_instance_valid(vp) or vp.size != _layer_size(layer):
			return false
		if not dioramas.has(layer) or not rects.has(layer):
			return false
	return true


## PERF4: the new slice's dioramas built on a worker from a copy of `def` (the live def's view keeps moving meanwhile).
func _start_layers() -> void:
	_drop_job()
	var d: NetrunKit3dDef = def.duplicate(true) as NetrunKit3dDef
	d.layers = def.layers.duplicate(true)
	d.dims = def.dims.duplicate(true)
	d.slice = def.slice.duplicate(true)
	var p := pose
	var out := {}
	var task := WorkerThreadPool.add_task(func() -> void:
		for layer: String in ORDER:
			var dio := NetrunDiorama.new()
			dio.name = "Dio_" + layer
			dio.pose = p
			dio.build(d, layer)
			out[layer] = dio, true, "NetrunLayers")
	_job = {"task": task, "gen": _gen, "out": out}
	set_process(true)


func _process(_delta: float) -> void:
	if _job.is_empty():
		set_process(false)
		return
	if not WorkerThreadPool.is_task_completed(int(_job["task"])):
		return
	WorkerThreadPool.wait_for_task_completion(int(_job["task"]))
	var job := _job
	_job = {}
	set_process(false)
	var out: Dictionary = job["out"]
	if int(job["gen"]) != _gen or not _reusable():
		for dio: Node in out.values():
			dio.free()
		return
	for layer: String in ORDER:
		var old: NetrunDiorama = dioramas[layer]
		var vp: SubViewport = vps[layer]
		vp.remove_child(old)
		old.queue_free()
		var dio: NetrunDiorama = out[layer]
		dio.def = def  # the live def: set_view moves its pose from here on
		vp.add_child(dio)
		dioramas[layer] = dio
		var tr: TextureRect = rects[layer]
		tr.size = canvas
		if layer != "sky":
			tr.material = _ink_mat(layer)
	marks.scale = Vector2(ui_k, ui_k)
	marks.size = canvas / ui_k
	var pw: Dictionary = def.pose_wide
	if pose == "wide" and pw.has("centre"):
		set_view(pw["centre"], float(pw.get("size", view_m)))  # the LOD groups and the cameras of the new layers
	else:
		set_pose(pose)


## A worker build waited out and its layers freed (a rebuild in place or the stack's exit).
func _drop_job() -> void:
	if _job.is_empty():
		return
	WorkerThreadPool.wait_for_task_completion(int(_job["task"]))
	for dio: Node in (_job["out"] as Dictionary).values():
		dio.free()
	_job = {}


func _exit_tree() -> void:
	_drop_job()


## The render size of `layer`'s viewport (render_size x its res_k).
func _layer_size(layer: String) -> Vector2i:
	var rk: float = float((def.layers.get(layer, {}) as Dictionary).get("res_k", 1.0))
	return Vector2i((Vector2(render_size) * rk).round())


## PERF4: every layer's diorama built again for `def` in its kept viewport, the layer rects and the overlay laid out again.
func _rebuild_layers() -> void:
	for layer: String in ORDER:
		var dio: NetrunDiorama = dioramas[layer]
		dio.pose = pose
		dio.build(def, layer)
		var tr: TextureRect = rects[layer]
		tr.size = canvas
		if layer != "sky":
			tr.material = _ink_mat(layer)
	marks.scale = Vector2(ui_k, ui_k)
	marks.size = canvas / ui_k
	set_pose(pose)


## The spike 2 picture-space ink for `layer`, or null when its alpha is 0 (spike 3 inks the geometry instead).
func _ink_mat(layer: String) -> ShaderMaterial:
	var ik: Dictionary = def.layers.get(layer, {}).get("ink", def.dims.get("ink", {}))
	if float(ik.get("alpha", 0.0)) <= 0.0:
		return null
	var m := ShaderMaterial.new()
	m.shader = INK
	m.set_shader_parameter(&"ink_px", float(ik.get("px", 1.4)))
	m.set_shader_parameter(&"edge_lo", float(ik.get("lo", 0.05)))
	m.set_shader_parameter(&"edge_hi", float(ik.get("hi", 0.16)))
	m.set_shader_parameter(&"ink_alpha", float(ik.get("alpha", 0.85)))
	m.set_shader_parameter(&"alpha_edge", float(ik.get("alpha_edge", 1.0)))
	var c: Color = ik.get("col", Color(0.04, 0.03, 0.07))
	m.set_shader_parameter(&"ink_color", Vector3(c.r, c.g, c.b))
	return m


## Re-applies every layer's look (the lab's sliders).
func apply_look() -> void:
	for layer: String in dioramas:
		(dioramas[layer] as NetrunDiorama).apply_look()


## Poses every layer's camera and re-lays the overlay for pose `p`.
func set_pose(p: String) -> void:
	pose = p
	for layer: String in dioramas:
		(dioramas[layer] as NetrunDiorama).set_pose(p)
	_lay_marks.call_deferred()


## Spike 3 (the game frames by its rooms): every layer's camera on stage centre `c` (m) with ortho height `size_m`.
func set_view(c: Vector2, size_m: float) -> void:
	pose = "wide"
	def.pose_wide = {"centre": c, "size": size_m}
	view_m = size_m
	# spike 5 (close softness): a layer renders at `res_k_close` once the view is closer than its `close_m`
	for layer: String in vps:
		var lc: Dictionary = def.layers.get(layer, {})
		var rk: float = float(lc.get("res_k", 1.0))
		if lc.has("close_m") and size_m < float(lc["close_m"]):
			rk = float(lc.get("res_k_close", rk))
		var want := Vector2i((Vector2(render_size) * rk).round())
		if (vps[layer] as SubViewport).size != want:
			(vps[layer] as SubViewport).size = want
	# spike 8 (fewer, bigger silhouettes at overview): the interiors' clutter shows only closer than interior.lod_close_m
	var near: bool = size_m < float((def.dims.get("interior", {}) as Dictionary).get("lod_close_m", 1.0e9))
	if is_inside_tree():
		for n: Node in get_tree().get_nodes_in_group(NetrunModuleKit.LOD_CLOSE_GROUP):
			if is_ancestor_of(n):
				(n as Node3D).visible = near
	for layer: String in dioramas:
		(dioramas[layer] as NetrunDiorama).set_pose("wide")
	_lay_marks.call_deferred()


## Spike 3: the hovered room `id` (-1: none); re-lays the overlay.
func set_hover(id: int) -> void:
	if id != hover:
		hover = id
		_lay_marks.call_deferred()


## Stage point `w` (metres) -> overlay px, through the shared camera (pure maths of the ortho camera).
func project(w: Vector3) -> Vector2:
	var xf: Transform3D = NetrunDiorama.pose_transform(def, pose)
	var size_m: float = float((def.pose_close if pose == "close" else def.pose_wide).get("size", 20.0))
	var l: Vector3 = xf.affine_inverse() * w
	var k: float = canvas.y / size_m
	return Vector2(canvas.x * 0.5 + l.x * k, canvas.y * 0.5 - l.y * k)


## The px rect round the stage rect `r` (x, y) on the plane z `z`.
func project_rect(r: Rect2, z: float) -> Rect2:
	var a: Vector2 = project(Vector3(r.position.x, r.end.y, z))
	var b: Vector2 = project(Vector3(r.end.x, r.position.y, z))
	return Rect2(a, b - a).abs()


## The px rect of slice room `r` (above grade on the facade plane, under it on the cut).
func room_px(r: Dictionary) -> Rect2:
	var rr := Rect2(float(r["x0"]), float(r["y0"]), float(r["x1"]) - float(r["x0"]), float(r["y1"]) - float(r["y0"]))
	return project_rect(rr, 0.0 if bool(r.get("up", false)) else float(def.dims.get("cut_z", 10.0)))


## The marks for the slice's real state, projected for the current pose: its route legs by state (walked, next, the ahead
## path to the vault), the hovered room's pencil outline, and one sticker per tagged room (spike 3 restraint): YOU on the
## current room, a pick sticker "n NAME" on each next room, THE VAULT on the vault room (an edge sticker when off frame).
## A room's explicit `tag` (the lab's slice) wins over the one by state.
func _lay_marks() -> void:
	if marks == null or def == null:
		return
	var s: Dictionary = def.slice
	var zc: float = float(def.dims.get("cut_z", 10.0))
	var kit: NetrunModuleKit = (dioramas["under"] as NetrunDiorama).kit
	var sf: Dictionary = s.get("shaft", {})
	var screen := Rect2(Vector2.ZERO, canvas)
	var inv: float = 1.0 / maxf(ui_k, 0.001)
	var routes: Array = []
	for leg: Dictionary in s.get("route", []):
		var pts3: Array = (leg.get("pts", []) as Array).duplicate()
		if bool(leg.get("via_shaft", false)) and not sf.is_empty():
			pts3.append_array(kit.shaft_path(float(sf["x0"]), float(sf["x1"]), float(sf["y_bot"]), float(sf["z0"]), zc,
				float(def.dims.get("route_lift_m", 0.25))))
			pts3.append_array(leg.get("post", []))
		var px := PackedVector2Array()
		for p3: Vector3 in pts3:
			px.append(project(p3) * inv)
		routes.append({"state": String(leg.get("state", "next")), "pts": px})
	var outlines: Array = []
	var tags: Array = []
	var room_rects: Array[Rect2] = []
	for r: Dictionary in s.get("rooms", []):
		var pr: Rect2 = room_px(r)
		room_rects.append(pr)
		if screen.intersects(pr):  # PTN1 NR19: every room outlined by its state (the boss rack included, never circled)
			outlines.append({"state": _outline_state(r), "rect": Rect2(pr.position * inv, pr.size * inv)})
		var t: Dictionary = _tag_of(r)
		if t.is_empty():
			continue
		var in_frame: bool = screen.intersection(pr).get_area() >= pr.get_area() * 0.5
		if not in_frame and String(t["kind"]) != "vault":
			continue  # a room's tag shows only while its room is in frame; the vault clamps to the edge (an edge sticker)
		t["room"] = Rect2(pr.position * inv, pr.size * inv)
		t["at"] = Vector2(pr.position.x + pr.size.x * float(t.get("ax", 0.0)), pr.position.y + pr.size.y * float(t.get("ay", 0.0))) * inv
		tags.append(t)
	for t2: Dictionary in s.get("edge_tags", []):
		var t3: Dictionary = t2.duplicate()
		t3["at"] = project(t2["at"]) * inv
		tags.append(t3)
	marks.pen_k = reveal_pen
	marks.pen_wiped = reveal_wiped
	marks.stickers_on = reveal_stickers
	marks.lay(routes, outlines, tags, Rect2(Vector2.ZERO, canvas * inv), room_rects)


## PCN1 (CY5 beats 10-11, NR14 beat 1): the overlay's pen traced to `pen` (-1: AUTO), wiped `wiped`, the stickers let show.
func set_reveal(pen: float, wiped: float, stickers: bool) -> void:
	reveal_pen = pen
	reveal_wiped = wiped
	reveal_stickers = stickers
	if marks != null and is_instance_valid(marks):
		marks.set_reveal(pen, wiped, stickers)


## PTN1 NR19: the pen state of room `r`'s outline: visited yellow, past unvisited / unreachable gray, next orange, ahead white.
static func _outline_state(r: Dictionary) -> String:
	if bool(r.get("cut", false)):
		return "past"
	match String(r.get("state", "")):
		"walked", "current":
			return "visited"
		"next":
			return "next"
	return "ahead"


## Room `r`'s sticker by its state (or its explicit `tag`): {} for none.
func _tag_of(r: Dictionary) -> Dictionary:
	if r.has("tag"):
		return (r["tag"] as Dictionary).duplicate()
	var tg: Dictionary = def.dims.get("tags", {})
	# PTS1 NR11: the final room carries no "THE VAULT" sticker (its pick / YOU sticker, if any, is the room's like any other)
	match String(r.get("state", "")):
		"current":
			var y: Dictionary = (tg.get("you", {}) as Dictionary).duplicate()
			y["kind"] = "you"
			return y
		"next":
			if int(r.get("n", 0)) > 0:  # PTN1 NR16: the sticker names the room, no number
				var p: Dictionary = (tg.get("pick", {}) as Dictionary).duplicate()
				p["kind"] = "pick"
				p["number"] = int(r["n"])
				p["text"] = String(r.get("name", "")).to_upper()
				return p
	return {}


## The textures of the layers alone, in ORDER (the strip), and of the stack.
func layer_texture(layer: String) -> Texture2D:
	return (vps[layer] as SubViewport).get_texture()
