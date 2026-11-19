class_name NetrunLayerStack
extends Control
## N3D spike 2 (A-214, "we can cheat and make multiple layers"): the netrun view as a composited stack. Each 3D layer is
## a NetrunDiorama in its own SubViewport (own world, own environment and light, transparent over the one below) at
## `render_size`; the stack draws them bottom to top (sky, under, rooms, street: the street's facades are holed
## where the rooms are and the rooms draw over the under layer, filling its voids, so the void floors never show),
## each 3D layer but the sky
## through the ink outline pass (n3d_ink2d), and the 2D UI overlay (NetrunN3dMarks: pencil routes and outlines,
## stickers) on top. The stack is laid out in the game canvas (1280 x 720 px); the overlay projects the slice's stage
## points through the shared camera. View only.

const INK := preload("res://shaders/netrun3d/n3d_ink2d.gdshader")
## Composite order, bottom to top.
const ORDER: Array[String] = ["sky", "under", "rooms", "street"]
const CANVAS := Vector2(1280.0, 720.0)

var def: NetrunKit3dDef
var render_size := Vector2i(1920, 1080)
var vps: Dictionary = {}  # layer -> SubViewport
var dioramas: Dictionary = {}  # layer -> NetrunDiorama
var rects: Dictionary = {}  # layer -> TextureRect
var marks: NetrunN3dMarks = null
var pose: String = "wide"


## Builds every layer and the overlay for `p_def` (a duplicate; the loaded content is never changed).
func build(p_def: NetrunKit3dDef) -> void:
	def = p_def
	for c in get_children():
		remove_child(c)
		c.queue_free()
	vps.clear()
	dioramas.clear()
	rects.clear()
	size = CANVAS
	for layer: String in ORDER:
		var vp := SubViewport.new()
		vp.name = "VP_" + layer
		vp.size = render_size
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
		tr.size = CANVAS
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if layer != "sky":
			tr.material = _ink_mat(layer)
		add_child(tr)
		rects[layer] = tr
	marks = NetrunN3dMarks.new()
	marks.size = CANVAS
	add_child(marks)
	set_pose(pose)


func _ink_mat(layer: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = INK
	var ik: Dictionary = def.layers.get(layer, {}).get("ink", def.dims.get("ink", {}))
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


## Stage point `w` (metres) -> overlay px, through the shared camera (pure maths of the ortho camera).
func project(w: Vector3) -> Vector2:
	var xf: Transform3D = NetrunDiorama.pose_transform(def, pose)
	var size_m: float = float((def.pose_close if pose == "close" else def.pose_wide).get("size", 20.0))
	var l: Vector3 = xf.affine_inverse() * w
	var k: float = CANVAS.y / size_m
	return Vector2(CANVAS.x * 0.5 + l.x * k, CANVAS.y * 0.5 - l.y * k)


## The px rect round the stage rect `r` (x, y) on the plane z `z`.
func project_rect(r: Rect2, z: float) -> Rect2:
	var a: Vector2 = project(Vector3(r.position.x, r.end.y, z))
	var b: Vector2 = project(Vector3(r.end.x, r.position.y, z))
	return Rect2(a, b - a).abs()


## The marks for the slice's real state (its route legs by state, the next rooms' outlines, the YOU / pick / vault
## stickers), projected for the current pose.
func _lay_marks() -> void:
	if marks == null or def == null:
		return
	var s: Dictionary = def.slice
	var zc: float = float(def.dims.get("cut_z", 10.0))
	var kit: NetrunModuleKit = (dioramas["under"] as NetrunDiorama).kit
	var sf: Dictionary = s.get("shaft", {})
	var routes: Array = []
	for leg: Dictionary in s.get("route", []):
		var pts3: Array = (leg.get("pts", []) as Array).duplicate()
		if bool(leg.get("via_shaft", false)) and not sf.is_empty():
			pts3.append_array(kit.shaft_path(float(sf["x0"]), float(sf["x1"]), float(sf["y_bot"]), float(sf["z0"]), zc,
				float(def.dims.get("route_lift_m", 0.25))))
			pts3.append_array(leg.get("post", []))
		var px := PackedVector2Array()
		for p3: Vector3 in pts3:
			px.append(project(p3))
		routes.append({"state": String(leg.get("state", "next")), "pts": px})
	var outlines: Array = []
	var tags: Array = []
	for r: Dictionary in s.get("rooms", []):
		var up: bool = bool(r.get("up", false))
		var rr := Rect2(float(r["x0"]), float(r["y0"]), float(r["x1"]) - float(r["x0"]), float(r["y1"]) - float(r["y0"]))
		var pr: Rect2 = project_rect(rr, 0.0 if up else zc)
		var st: String = String(r.get("state", "ahead"))
		if st == "next":
			outlines.append({"state": "next", "rect": pr})
		var tg: Dictionary = r.get("tag", {})
		if not tg.is_empty():
			var t: Dictionary = tg.duplicate()
			t["at"] = Vector2(pr.position.x + pr.size.x * float(tg.get("ax", 0.5)), pr.position.y + pr.size.y * float(tg.get("ay", 0.0)))
			# a room's tag shows only while its room is in frame (a YOU clamped onto the street would name the wrong
			# place); an edge tag (the vault) clamps to the frame edge on purpose
			if Rect2(Vector2.ZERO, CANVAS).intersection(pr).get_area() >= pr.get_area() * 0.5:
				tags.append(t)
	for t2: Dictionary in s.get("edge_tags", []):
		var t3: Dictionary = t2.duplicate()
		t3["at"] = project(t2["at"])
		tags.append(t3)
	marks.lay(routes, outlines, tags, Rect2(Vector2.ZERO, CANVAS))


## The textures of the layers alone, in ORDER (the strip), and of the stack.
func layer_texture(layer: String) -> Texture2D:
	return (vps[layer] as SubViewport).get_texture()
