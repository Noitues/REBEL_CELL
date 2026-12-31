class_name NetrunDiorama
extends Node3D
## N3D spike 2 (A-214, "it's not 1 layer does all"): ONE LAYER of the netrun slice as a lit 3D diorama, built from
## NetrunModuleKit modules and the def's `slice` (content/netrun/netrun_3d_kit.tres), in its own world with its own
## environment and light (`def.layers[layer]`): "sky" the backdrop and far city, "street" the frontage facades, shop
## fronts, signs, the wet street and its life and turmoil, "under" the section under grade (strata with their depth ramp,
## the shaft, sewer, gallery, dressing, the cut rims), "rooms" the cut-open room interiors. NetrunLayerStack composites
## them with the 2D UI overlay (no route or tag geometry here: A-214). Every layer uses the same orthographic camera.
## View only.

const LAYERS: Array[String] = ["sky", "street", "under", "rooms"]
const INK3D := preload("res://shaders/netrun3d/n3d_edge3d.gdshader")

var def: NetrunKit3dDef
var kit: NetrunModuleKit
var layer: String = "street"
var camera: Camera3D
var env: Environment
var key_light: DirectionalLight3D
var _content: Node3D
var pose: String = "wide"
## Spike 6: this layer's ink material (its width follows the view).
var _ink_mat: ShaderMaterial = null


## Builds layer `p_layer` for `p_def` (a duplicate the caller may edit; the loaded resource is never changed).
func build(p_def: NetrunKit3dDef, p_layer: String) -> void:
	def = p_def
	layer = p_layer
	for c in get_children():
		remove_child(c)
		c.queue_free()
	kit = NetrunModuleKit.new(def, def.seed)
	if layer == "under":
		kit.ramp = lv("ramp", Vector3(0.0, -16.0, 0.0))
		kit.solid_k = float(lv("solid_k", 1.0))
	_content = Node3D.new()
	_content.name = "Layer_" + layer
	add_child(_content)
	_build_env()
	match layer:
		"sky":
			_build_sky()
		"street":
			_build_street()
		"under":
			_build_under()
		"rooms":
			_build_rooms()
	camera = Camera3D.new()
	camera.name = "N3DCamera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.near = 1.0
	camera.far = 400.0
	camera.current = true
	add_child(camera)
	_add_ink()
	set_pose(pose)


## Spike 3: the geometry ink (n3d_edge3d: depth steps and creases, never across flat faces) as a full-screen quad in this
## layer's world; numbers dims.ink3d, else layers.<layer>.ink3d; none on the sky, none when ink3d.alpha is 0.
func _add_ink() -> void:
	var ik: Dictionary = lv("ink3d", def.dims.get("ink3d", {}))
	if layer == "sky" or ik.is_empty() or float(ik.get("alpha", 0.0)) <= 0.0:
		return
	var m := ShaderMaterial.new()
	m.shader = INK3D
	for k: String in ik.keys():
		if k == "col":
			var c: Color = ik[k]
			m.set_shader_parameter(&"ink_color", Vector3(c.r, c.g, c.b))
		elif k != "px_by_view":
			m.set_shader_parameter(StringName({"alpha": "ink_alpha", "px": "ink_px"}.get(k, k)), float(ik[k]))
	_ink_mat = m
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.0)
	var mi := MeshInstance3D.new()
	mi.name = "Ink3D"
	mi.mesh = q
	mi.material_override = m
	mi.extra_cull_margin = 16384.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## The layer's look value `k` (def.layers[layer][k]), else `fallback`.
func lv(k: String, fallback: Variant) -> Variant:
	return (def.layers.get(layer, {}) as Dictionary).get(k, fallback)


## Re-applies this layer's environment and light numbers (the lab's live sliders; no rebuild).
func apply_look() -> void:
	if env == null:
		return
	env.tonemap_mode = def.tonemap as Environment.ToneMapper
	env.tonemap_exposure = float(lv("exposure", def.exposure))
	env.ambient_light_color = lv("ambient_color", def.ambient_color)
	env.ambient_light_energy = float(lv("ambient_energy", def.ambient_energy))
	env.glow_intensity = float(lv("glow_intensity", def.glow_intensity))
	env.glow_bloom = float(lv("glow_bloom", def.glow_bloom))
	env.glow_hdr_threshold = float(lv("glow_threshold", def.glow_threshold))
	env.ssao_intensity = float(lv("ssao", def.ssao_intensity))
	env.ssr_enabled = false
	env.fog_enabled = float(lv("fog_density", 0.0)) > 0.0
	env.fog_density = float(lv("fog_density", 0.0))
	env.fog_light_color = lv("fog_color", def.fog_color)
	env.fog_depth_begin = float(lv("fog_begin", 45.0))
	env.fog_depth_end = float(lv("fog_end", 160.0))
	env.volumetric_fog_enabled = float(lv("vol_fog", 0.0)) > 0.0
	env.volumetric_fog_density = float(lv("vol_fog", 0.0))
	env.volumetric_fog_albedo = def.vol_fog_albedo
	env.adjustment_saturation = float(lv("sat", def.adjust_sat))
	env.adjustment_contrast = float(lv("contrast", def.adjust_contrast))
	key_light.light_color = lv("key_color", def.key_color)
	key_light.light_energy = float(lv("key_energy", def.key_energy))
	var ka: Vector2 = lv("key_angle", def.key_angle)
	key_light.rotation_degrees = Vector3(ka.x, ka.y, 0.0)
	_light_k(_content, def.room_light_k)
	set_pose(pose)


## Spike 3: every light under `n` times `k` (a room's state: the current and next rooms full, the walked and ahead dimmer).
func _scale_lights(n: Node, k: float) -> void:
	for c in n.get_children():
		if c is Light3D:
			(c as Light3D).light_energy *= k
		_scale_lights(c, k)


## Scales every room / prop light under `n` by `k` against its built energy (kept in meta).
func _light_k(n: Node, k: float) -> void:
	for c in n.get_children():
		if c is OmniLight3D or c is SpotLight3D:
			var l := c as Light3D
			if not l.has_meta(&"e0"):
				l.set_meta(&"e0", l.light_energy / maxf(def.room_light_k, 0.001))
			l.light_energy = float(l.get_meta(&"e0")) * k
		_light_k(c, k)


## Points the orthographic camera: `p` "wide" (the whole slice) or "close" (the room "1"), the def's tilt.
func set_pose(p: String) -> void:
	pose = p
	if camera == null:
		return
	camera.transform = pose_transform(def, p)
	camera.size = float((def.pose_close if p == "close" else def.pose_wide).get("size", 20.0))
	_ink_by_view(camera.size)


## Spike 6 (crisp at overview): the ink's line width by the view's ortho height, from ink3d.px_by_view [Vector2(view
## m, px)] (linear between, clamped at the ends); without it the ink keeps its px.
func _ink_by_view(size_m: float) -> void:
	if _ink_mat == null:
		return
	var tab: Array = (lv("ink3d", def.dims.get("ink3d", {})) as Dictionary).get("px_by_view", [])
	if tab.is_empty():
		return
	var px: float = (tab[0] as Vector2).y
	for i in tab.size():
		var a: Vector2 = tab[i]
		if size_m >= a.x:
			px = a.y
			if i + 1 < tab.size():
				var b: Vector2 = tab[i + 1]
				px = lerpf(a.y, b.y, clampf((size_m - a.x) / maxf(b.x - a.x, 0.001), 0.0, 1.0))
	_ink_mat.set_shader_parameter(&"ink_px", px)


## Spike 3 (the game's framing): points the camera at stage centre `c` (m) with an ortho height `size_m`, as pose "view"
## (kept in the caller's def copy as pose_wide; the street view frames by the composer's rooms, not by the def's poses).
func set_view(c: Vector2, size_m: float) -> void:
	def.pose_wide = {"centre": c, "size": size_m}
	set_pose("wide")


## The camera transform of pose `p` (every layer's camera stands here). Pure.
static func pose_transform(d: NetrunKit3dDef, p: String) -> Transform3D:
	var pd: Dictionary = d.pose_close if p == "close" else d.pose_wide
	var c: Vector2 = pd.get("centre", Vector2.ZERO)
	var basis := Basis.from_euler(Vector3(-deg_to_rad(d.tilt_deg), 0.0, 0.0))
	var target := Vector3(c.x, c.y, float(d.dims.get("aim_z", 4.0)))
	return Transform3D(basis, target + basis.z * float(d.dims.get("cam_dist_m", 30.0)))


func _build_env() -> void:
	var we := WorldEnvironment.new()
	we.name = "N3DEnv_" + layer
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR if layer == "sky" else Environment.BG_CLEAR_COLOR
	env.background_color = def.sky_top
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_strength = 1.0
	var levels: Array = [0.0, 0.6, 0.8, 1.0, 0.8, 0.5, 0.3]
	for i in levels.size():
		env.set_glow_level(i, float(levels[i]))
	env.ssao_enabled = layer != "sky"
	env.ssao_radius = 1.2
	env.ssao_power = 1.4
	env.ssil_enabled = layer != "sky"
	env.ssil_radius = 3.0
	env.ssil_intensity = 0.8
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_curve = 1.2
	env.fog_sky_affect = 0.0
	env.volumetric_fog_length = float(def.dims.get("vol_fog_len_m", 140.0))
	env.volumetric_fog_anisotropy = 0.4
	env.adjustment_enabled = true
	we.environment = env
	add_child(we)
	key_light = DirectionalLight3D.new()
	key_light.name = "Key_" + layer
	key_light.shadow_enabled = layer != "sky"
	key_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key_light.directional_shadow_max_distance = 120.0
	key_light.light_volumetric_fog_energy = 0.4
	add_child(key_light)
	apply_look()


func _s() -> Dictionary:
	return def.slice


## The slice's stair shafts: its `shafts` list (spike 3, one per gap the composer's links cross grade in) and its one
## `shaft` (the spike slice). Pure.
static func shafts(s: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for sf: Dictionary in s.get("shafts", []):
		out.append(sf)
	if not (s.get("shaft", {}) as Dictionary).is_empty():
		out.append(s["shaft"])
	return out


## The slice's `key` entries: its `plural` list (spike 3, the composer's volumes; `<key>s` when empty) and its one
## `key` (the spike slice).
static func _list(s: Dictionary, key: String, plural: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Dictionary in s.get(plural if plural != "" else key + "s", []):
		out.append(e)
	if not (s.get(key, {}) as Dictionary).is_empty():
		out.append(s[key])
	return out


func _zc() -> float:
	return float(def.dims.get("cut_z", 10.0))


## L0: the sky card, two skyline layers and the A-208 neon in the far city (holo boards, sky lanes).
func _build_sky() -> void:
	var s := _s()
	var x0: float = float(s.get("x0", -30.0))
	var x1: float = float(s.get("x1", 30.0))
	var sky := NetrunModuleKit.quad(_content, "SkyCard", Vector3(0.0, 20.0, -150.0), Vector2(400.0, 80.0),
		kit.emit(def.sky_horizon, float(lv("sky_k", 1.0)), 5, def.sky_top))
	sky.name = "SkyCard"
	_content.add_child(kit.skyline(x0 - 40.0, x1 + 40.0, -40.0, 14.0, 34.0, 0))
	_content.add_child(kit.skyline(x0 - 60.0, x1 + 60.0, -85.0, 20.0, 60.0, 1))
	for i in int(lv("far_neon_n", 10)):
		var c: Color = def.sign_cols[int(kit.u(["farneon", i, "c"]) * 97.0) % def.sign_cols.size()]
		var p := Vector3(lerpf(x0 - 20.0, x1 + 20.0, kit.u(["farneon", i, "x"])), lerpf(10.0, 30.0, kit.u(["farneon", i, "y"])), -38.0)
		var w: float = lerpf(2.0, 6.0, kit.u(["farneon", i, "w"]))
		_far_holo(p, w, c, i)
	for i in int(lv("lanes_n", 3)):
		var c2: Color = def.sign_cols[(i * 3 + 1) % def.sign_cols.size()]
		var y: float = lerpf(16.0, 28.0, kit.u(["lane", i]))
		NetrunModuleKit.box_ab(_content, "SkyLane", Vector3(x0 - 60.0, y, -60.0 - 6.0 * float(i)),
			Vector3(x1 + 60.0, y + 0.08, -59.9 - 6.0 * float(i)), kit.emit(c2, 2.5), false)


## The kit's FarHolo billboard (a neon board and its halo) at `p`, `w` wide (the sky layer's, and PZ2L5's street level).
func _far_holo(p: Vector3, w: float, c: Color, i: int) -> void:
	NetrunModuleKit.quad(_content, "FarHolo", p, Vector2(w, w * 0.55), kit.emit(c, float(lv("far_neon_k", 3.0)), 3, c, Vector2(4, 1), float(i)))
	NetrunModuleKit.quad(_content, "FarHalo", p + Vector3(0, 0, -0.1), Vector2(w * 2.4, w * 1.6), kit.glow_mat(c, 0.35, 1))


## PZ2L5 (designer "3A"): the old flying car (assets/city/vehicles/flying_car.glb, nose +x) hovering at `c` {x, y, z, len, yaw}:
## the model scaled to `len` along its longest side, centred on its box.
func _hover_car(c: Dictionary, idx: int) -> void:
	var scn: PackedScene = load("res://assets/city/vehicles/flying_car.glb") as PackedScene
	if scn == null:
		return
	var inst: Node3D = scn.instantiate() as Node3D
	var root := Node3D.new()
	root.name = "HoverCar_%d" % idx
	root.position = Vector3(float(c["x"]), float(c["y"]), float(c["z"]))
	root.rotation.y = deg_to_rad(float(c.get("yaw", 0.0)))
	root.add_child(inst)
	var box: AABB = NetrunDiorama.aabb_of(inst)
	var k: float = float(c["len"]) / maxf(maxf(box.size.x, box.size.z), 0.001)
	inst.scale = Vector3.ONE * k
	inst.position = -(box.position + box.size * 0.5) * k
	_content.add_child(root)


## The box of every mesh under `n` in n's own space. Pure.
static func aabb_of(n: Node3D) -> AABB:
	var out := AABB()
	var first: bool = true
	var st: Array = [[n, Transform3D.IDENTITY]]
	while not st.is_empty():
		var e: Array = st.pop_back()
		var nd: Node = e[0]
		var xf: Transform3D = e[1]
		if nd is MeshInstance3D and (nd as MeshInstance3D).mesh != null:
			var a: AABB = xf * (nd as MeshInstance3D).mesh.get_aabb()
			out = a if first else out.merge(a)
			first = false
		for ch: Node in nd.get_children():
			if ch is Node3D:
				st.append([ch, xf * (ch as Node3D).transform])
	return out


## L1: the facades (rooms and shops cut open), shop fronts, signs, the street, its life and turmoil, the wet light, rain.
func _build_street() -> void:
	var s := _s()
	var x0: float = float(s.get("x0", -30.0))
	var x1: float = float(s.get("x1", 30.0))
	var zc: float = _zc()
	var rooms: Array = s.get("rooms", [])
	var gf: float = float(def.dims.get("ground_floor_m", 3.8))
	for b: Dictionary in s.get("buildings", []):
		var open: Array[Rect2] = []
		for r: Dictionary in rooms:
			if bool(r.get("up", false)) and float(r["x1"]) > float(b["x0"]) and float(r["x0"]) < float(b["x1"]):
				var cx0: float = maxf(float(r["x0"]), float(b["x0"]))
				var cx1: float = minf(float(r["x1"]), float(b["x1"]))
				open.append(Rect2(cx0, float(r["y0"]), cx1 - cx0, float(r["y1"]) - float(r["y0"])))
		for us: Dictionary in s.get("up_shafts", []):
			if float(us["x1"]) > float(b["x0"]) and float(us["x0"]) < float(b["x1"]):
				var ux0: float = maxf(float(us["x0"]), float(b["x0"]))
				var ux1: float = minf(float(us["x1"]), float(b["x1"]))
				open.append(Rect2(ux0, float(us["y0"]), ux1 - ux0, float(us["y1"]) - float(us["y0"])))
		for at: Dictionary in s.get("atria", []):
			if float(at["x1"]) > float(b["x0"]) and float(at["x0"]) < float(b["x1"]):
				var ax0: float = maxf(float(at["x0"]), float(b["x0"]))
				var ax1: float = minf(float(at["x1"]), float(b["x1"]))
				open.append(Rect2(ax0, float(at["y0"]), ax1 - ax0, float(at["y1"]) - float(at["y0"])))
		for sh: Dictionary in s.get("shops", []):
			if float(sh["x0"]) >= float(b["x0"]) and float(sh["x1"]) <= float(b["x1"]):
				open.append(Rect2(float(sh["x0"]), 0.0, float(sh["x1"]) - float(sh["x0"]), gf - 0.05))
		_content.add_child(kit.facade(b, open))
	var walk: float = float(def.dims.get("walk_m", 4.0))
	var wet := Node3D.new()
	wet.name = "WetStreaks"
	_content.add_child(wet)
	for sh: Dictionary in s.get("shops", []):
		var sc: Color = sh.get("col", Color(1, 0.3, 0.65))
		_content.add_child(kit.shop_front(float(sh["x0"]), float(sh["x1"]), gf, sc, String(sh.get("id", "shop")), String(sh.get("text", "NOODLES"))))
		var cx: float = (float(sh["x0"]) + float(sh["x1"])) * 0.5
		kit.wet_streak(wet, cx, float(sh["x1"]) - float(sh["x0"]), 0.05, walk - 0.3, sc, 1.0, String(sh.get("id", "shop")) + "w")
		kit.wet_streak(wet, cx, (float(sh["x1"]) - float(sh["x0"])) * 0.6, walk, zc, sc, 0.8, String(sh.get("id", "shop")) + "r")
	for bs: Dictionary in s.get("blades", []):
		var bc: Color = bs.get("col", Color(0.3, 0.85, 1.0))
		_content.add_child(kit.blade_sign(float(bs["x"]), float(bs["y0"]), float(bs["h"]), bc, String(bs.get("id", "blade")),
			float(bs.get("yaw", 30.0)), String(bs.get("text", "TEA"))))
		kit.wet_streak(wet, float(bs["x"]) + 0.4, 0.9, 0.05, walk - 0.3, bc, 0.9, String(bs.get("id", "blade")) + "w")
		kit.wet_streak(wet, float(bs["x"]) + 0.4, 0.7, walk, zc, bc, 0.9, String(bs.get("id", "blade")) + "r")
	for r: Dictionary in rooms:
		if bool(r.get("up", false)):
			var lp: Dictionary = def.light_presets.get(String(r.get("kind", "terminal")), {})
			var rc: Color = lp.get("screen", Color(0.4, 0.85, 1.0))
			kit.wet_streak(wet, (float(r["x0"]) + float(r["x1"])) * 0.5, float(r["x1"]) - float(r["x0"]), 0.05, walk - 0.3, rc, 0.7, "room%s" % str(r["id"]))
			# the room's light on the street in front of it (the room itself is the rooms layer)
			NetrunModuleKit.omni(_content, "RoomSpill", Vector3((float(r["x0"]) + float(r["x1"])) * 0.5, 1.6, 1.2), rc, 1.4, 5.0)
	if s.has("lamp_x"):
		kit.wet_streak(wet, float(s["lamp_x"]), 2.2, walk + 0.3, zc, def.lamp_color, 1.2, "lamp")
	var holes: Array[Rect2] = []
	for sf: Dictionary in shafts(s):
		holes.append(Rect2(float(sf["x0"]), float(sf["z0"]), float(sf["x1"]) - float(sf["x0"]), float(sf["open_z1"]) - float(sf["z0"])))
	_content.add_child(kit.street(x0, x1, zc, holes))
	# spike 5: each shaft's cut runs on across the street to the kerb (the leg crosses grade inside it)
	for sf2: Dictionary in shafts(s):
		_content.add_child(kit.stair_cut(float(sf2["x0"]), float(sf2["x1"]), float(sf2["open_z1"]), zc))
	if s.has("lamp_x"):
		_content.add_child(kit.lamp(float(s["lamp_x"]), walk - 0.4))
	for lx: Variant in s.get("lamps", []):  # PZ2L4: more street lamps (the lot's lamp_xs)
		kit.wet_streak(wet, float(lx), 2.2, walk + 0.3, zc, def.lamp_color, 1.2, "lamp%d" % int(float(lx) * 10.0))
		_content.add_child(kit.lamp(float(lx), walk - 0.4))
	for h: Dictionary in s.get("holos", []):  # PZ2L5 "1A": the kit's FarHolo billboard along the street
		var hc: Color = def.sign_cols[int(h["ci"]) % def.sign_cols.size()]
		_far_holo(Vector3(float(h["x"]), float(h["y"]) + float(h["w"]) * 0.275, float(h["z"])), float(h["w"]), hc, int(h["i"]))
	var ci2: int = 0
	for cr: Dictionary in s.get("cars", []):  # PZ2L5 "3A": the old flying car, hovering
		_hover_car(cr, ci2)
		ci2 += 1
	for v: Dictionary in s.get("vehicles", []):
		kit.vehicle(_content, float(v["x"]), float(v["z"]), String(v.get("id", "car")), bool(v.get("right", true)))
	for dr: Dictionary in s.get("drones", []):
		kit.drone(_content, dr["at"], dr.get("col", Color(0.3, 0.85, 1.0)), String(dr.get("id", "drone")))
	for sv: Dictionary in s.get("steam", []):
		kit.steam(_content, sv["at"], String(sv.get("id", "vent")), float(sv.get("h", 3.0)))
	var tm: Dictionary = s.get("turmoil", {})
	for g: Dictionary in tm.get("graffiti", []):
		kit.graffiti(_content, float(g["x"]), float(g["y"]), float(g.get("z", 0.0)), String(g["id"]))
	for pz: Dictionary in tm.get("posters", []):
		kit.poster(_content, float(pz["x"]), float(pz["y"]), float(pz.get("z", 0.0)), String(pz["id"]))
	for bz: Dictionary in tm.get("barricades", []):
		kit.barricade(_content, float(bz["x0"]), float(bz["x1"]), float(bz["z"]), String(bz["id"]))
	for sz: Dictionary in tm.get("shutters", []):
		kit.shutter_front(_content, float(sz["x0"]), float(sz["x1"]), gf, String(sz["id"]))
	for pt: Dictionary in tm.get("patches", []):
		kit.patch(_content, float(pt["x"]), float(pt["y"]), float(pt["w"]), float(pt["h"]), 0.0, String(pt["id"]))
	# spike 5 (turmoil): boarded panels, street puddles with the neon in them, the cable mess at a corp / working seam
	for bd2: Dictionary in tm.get("boards", []):
		kit.boards(_content, float(bd2["x"]), float(bd2["y"]), float(bd2["w"]), float(bd2["h"]), String(bd2["id"]))
	for pd: Dictionary in tm.get("puddles", []):
		kit.street_puddle(_content, Vector3(float(pd["x"]), 0.0, float(pd["z"])), float(pd["w"]), pd.get("col", Color(1, 0.3, 0.65)), String(pd["id"]))
	for cm: Dictionary in tm.get("cable_mess", []):
		kit.cable_mess(_content, float(cm["x"]), float(cm["y"]), float(cm.get("span", 3.0)), String(cm["id"]))
	for ns: Dictionary in s.get("neon_spill", []):
		kit.neon_spill(_content, ns["at"], ns["col"], float(ns.get("e", 2.0)), float(ns.get("r", 6.0)))
	if def.rain_n > 0:
		_content.add_child(kit.rain(def.rain_n, Vector3(x0, -0.2, 0.5), Vector3(x1, 16.0, zc + 1.0)))


## L2: the section under grade: the strata round the voids (rooms, shaft, sewer, gallery), the shaft, sewer and gallery,
## the dressing (rubble, foundations, cable runs, utility boxes), the cut rims, L2's own fill light.
func _build_under() -> void:
	var s := _s()
	var x0: float = float(s.get("x0", -30.0))
	var x1: float = float(s.get("x1", 30.0))
	var zc: float = _zc()
	var voids: Array[Rect2] = []
	var wt: float = float(def.dims.get("wall_m", 0.3))
	var sl: float = float(def.dims.get("slab_m", 0.3))
	var rim_c: Color = lv("rim_col", Color(0.6, 0.75, 1.0))
	var rim_k: float = float(lv("rim_k", 1.2))
	for r: Dictionary in s.get("rooms", []):
		if not bool(r.get("up", false)):
			var v := Rect2(float(r["x0"]) - wt, float(r["y0"]) - sl, float(r["x1"]) - float(r["x0"]) + wt * 2.0,
				float(r["y1"]) - float(r["y0"]) + sl * 2.0)
			voids.append(v)
			if rim_k > 0.0:  # PLU1 NR5: no emissive rim underground when rim_k is 0
				kit.cut_rim(_content, v, zc, rim_c, rim_k)
	for sf: Dictionary in shafts(s):
		var v2 := Rect2(float(sf["x0"]) - 0.3, float(sf["y_bot"]) - 0.3, float(sf["x1"]) - float(sf["x0"]) + 0.6, -float(sf["y_bot"]) + 0.3)
		voids.append(v2)
		if rim_k > 0.0:
			kit.cut_rim(_content, v2, zc, rim_c, rim_k)
		var shn: Node3D = kit.stair_shaft(float(sf["x0"]), float(sf["x1"]), float(sf["y_bot"]), float(sf["z0"]), zc, float(sf["open_z1"]))
		_content.add_child(shn)
		NetrunRoomLife.attach(kit, shn, {"x0": float(sf["x0"]), "x1": float(sf["x1"]), "y0": float(sf["y_bot"]), "y1": 0.0,
			"zb": float(sf["z0"]), "zf": zc}, "shaft", true, "shaft_%d" % _content.get_child_count())  # PLU1 NR4
	for sw: Dictionary in _list(s, "sewer"):
		var hw: float = float(sw["hw"])
		var v4 := Rect2(float(sw["x"]) - hw, float(sw["y"]) - hw, hw * 2.0, hw * 2.0)
		voids.append(v4)
		kit.cut_lip(_content, v4, zc, "sw%d" % voids.size())  # craft pass 2: a structural cut, not a pink frame
		var swn: Node3D = kit.sewer(float(sw["x"]), float(sw["y"]), float(sw["r"]), hw, zc, float(sw.get("len", 14.0)))
		swn.name = "%s_%d" % [swn.name, _content.get_child_count()]  # one name each (the craft pass lands several)
		_content.add_child(swn)
		var swy: float = float(sw["y"])
		NetrunRoomLife.attach(kit, swn, {"x0": float(sw["x"]) - hw, "x1": float(sw["x"]) + hw, "y0": swy - hw, "y1": swy + hw,
			"zb": zc - float(sw.get("len", 14.0)) * 0.5, "zf": zc}, "sewer", true, swn.name)  # PLU1 NR4
	for ga: Dictionary in _list(s, "gallery", "galleries"):
		var v3 := Rect2(float(ga["x0"]) - 0.25, float(ga["y0"]) - 0.25, float(ga["x1"]) - float(ga["x0"]) + 0.5, float(ga["y1"]) - float(ga["y0"]) + 0.5)
		voids.append(v3)
		kit.cut_lip(_content, v3, zc, String(ga.get("id", "g%d" % voids.size())))
		# spike 5: the metro / tunnel volume is a modeled rail tunnel (ribs, track, lamps; never a train); the rest galleries
		var gn: Node3D = null
		if (def.dims.get("rail", {}).get("kinds", ["metro", "tunnel"]) as Array).has(String(ga.get("kind", ""))):
			gn = kit.rail_tunnel(float(ga["x0"]), float(ga["x1"]), float(ga["y0"]), float(ga["y1"]), zc,
				float(ga.get("depth", 4.0)), String(ga.get("id", "rail")))
		else:
			gn = kit.gallery(float(ga["x0"]), float(ga["x1"]), float(ga["y0"]), float(ga["y1"]), zc, float(ga.get("depth", 4.0)),
				String(ga.get("style", "")))
		gn.name = "%s_%d" % [gn.name, _content.get_child_count()]
		_content.add_child(gn)
		var is_rail: bool = (def.dims.get("rail", {}).get("kinds", ["metro", "tunnel"]) as Array).has(String(ga.get("kind", "")))
		NetrunRoomLife.attach(kit, gn, {"x0": float(ga["x0"]), "x1": float(ga["x1"]), "y0": float(ga["y0"]), "y1": float(ga["y1"]),
			"zb": zc - float(ga.get("depth", 4.0)), "zf": zc}, "rail" if is_rail else "gallery", true, gn.name)  # PLU1 NR4
	_content.add_child(kit.strata(s.get("strata", []), x0, x1, zc, float(def.dims.get("strata_back_m", 24.0)), voids,
		float(s.get("ground_seg", 0.0)), s.get("ground_pool", PackedStringArray())))
	var ug: Dictionary = s.get("under_dress", {})
	for rb: Dictionary in ug.get("rubble", []):
		kit.rubble(_content, float(rb["x0"]), float(rb["x1"]), float(rb["y0"]), float(rb["y1"]), zc, int(rb.get("n", 20)), String(rb["id"]))
	for fd: Dictionary in ug.get("foundations", []):
		kit.foundation(_content, float(fd["x"]), float(fd.get("y", -0.7)), zc, String(fd["id"]))
	for cr: Dictionary in ug.get("cables", []):
		kit.cable_run(_content, float(cr["x0"]), float(cr["x1"]), float(cr["y"]), zc, int(cr.get("n", 3)), String(cr["id"]))
	for ub: Dictionary in ug.get("boxes", []):
		kit.utility_box(_content, ub["at"], int(ub.get("kind", 0)), String(ub["id"]))
	# L2's own cheat light: a cool front fill so the cut faces read
	NetrunModuleKit.omni(_content, "CutFill", Vector3((x0 + x1) * 0.5, -3.0, zc + 6.0), lv("fill_col", Color(0.55, 0.6, 0.9)),
		float(lv("fill_e", 0.0)), 40.0)
	# spike 5 (E7 inner light): each opening spills its own light onto the cut face round it (the strata get pools and
	# falloff instead of one flat fill); along a long opening, one pool every `spill_every_m`
	var se: float = float(lv("spill_e", 0.0))
	if se > 0.0:
		var sr: float = float(lv("spill_r", 4.0))
		var every: float = float(lv("spill_every_m", 8.0))
		var pal: Array = lv("spill_cols", [Color(1.0, 0.75, 0.45)])
		var k: int = 0
		for v: Rect2 in voids:
			var n: int = maxi(1, int(v.size.x / every))
			for i in n:
				var at := Vector3(lerpf(v.position.x, v.end.x, (float(i) + 0.5) / float(n)), v.position.y + v.size.y * 0.3, zc + 0.7)
				NetrunModuleKit.omni(_content, "CutSpill", at, pal[k % pal.size()], se, sr)
				k += 1


## L3: the cut-open rooms (their own exposure, so they pop without blowing out), a puddle on each floor under grade.
func _build_rooms() -> void:
	var s := _s()
	var zc: float = _zc()
	# spike 4: the stairwells a leg climbs above grade (the facade is holed over them in the street layer)
	for us: Dictionary in s.get("up_shafts", []):
		var h: float = float(us["y1"]) - float(us["y0"])
		var sw: Node3D = kit.stair_shaft(float(us["x0"]), float(us["x1"]), -h, -float(def.dims.get("stairwell_depth_m", 2.6)), 0.0, 0.0)
		sw.name = "Stairwell"
		sw.position.y = float(us["y1"])
		_content.add_child(sw)
	# craft pass 2: the atrium under a raised room, between its stairwells (the facade is holed over it)
	for at2: Dictionary in s.get("atria", []):
		var atn: Node3D = kit.atrium(float(at2["x0"]), float(at2["x1"]), float(at2["y0"]), float(at2["y1"]), 0.0,
			float(def.dims.get("room_depth_m", 6.0)), String(at2.get("id", "atrium")))
		_content.add_child(atn)
		NetrunRoomLife.attach(kit, atn, {"x0": float(at2["x0"]), "x1": float(at2["x1"]), "y0": float(at2["y0"]), "y1": float(at2["y1"]),
			"zb": -float(def.dims.get("room_depth_m", 6.0)), "zf": 0.0}, "atrium", false, atn.name)  # PLU1 NR4
	var slk: Dictionary = def.dims.get("state_light_k", {})
	for r: Dictionary in s.get("rooms", []):
		var lk: float = float(slk.get(String(r.get("state", "")), 1.0))
		if bool(r.get("up", false)):
			var ru := kit.room(r, 0.0, float(def.dims.get("room_depth_m", 6.0)), bool(r.get("lived", true)))
			_scale_lights(ru, lk)
			_content.add_child(ru)
		else:
			var rn := kit.room(r, zc, float(def.dims.get("ug_room_depth_m", 7.0)), bool(r.get("lived", true)))
			_scale_lights(rn, lk)
			_content.add_child(rn)
			kit.puddle(rn, Vector3((float(r["x0"]) + float(r["x1"])) * 0.5 - 1.2, float(r["y0"]), zc - 1.5), 1.6, "p%s" % str(r["id"]))
