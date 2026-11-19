class_name NetrunDiorama
extends Node3D
## N3D spike: one slice of the netrun street as a lit 3D section-cut diorama, assembled from NetrunModuleKit modules and
## the def's `slice` (content/netrun/netrun_3d_kit.tres): the frontage above grade (the YOU room cut open), the wet street,
## the section under grade (strata, the next room "1", the sewer main, the pipe gallery, the stair shaft), the route, rain
## and the backdrop; the night environment (AgX, glow, SSAO, SSR, depth + volumetric fog) and an orthographic camera with
## a slight tilt, posed wide or close. View only.

var def: NetrunKit3dDef
var kit: NetrunModuleKit
var camera: Camera3D
var env: Environment
var key_light: DirectionalLight3D
var _content: Node3D
var pose: String = "wide"


## Builds everything for `p_def` (a duplicate the caller may edit; the loaded resource is never changed).
func build(p_def: NetrunKit3dDef) -> void:
	def = p_def
	for c in get_children():
		remove_child(c)
		c.queue_free()
	kit = NetrunModuleKit.new(def, def.seed)
	_content = Node3D.new()
	_content.name = "Slice"
	add_child(_content)
	_build_env()
	_build_slice()
	camera = Camera3D.new()
	camera.name = "N3DCamera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.near = 1.0
	camera.far = 400.0
	camera.current = true
	add_child(camera)
	set_pose(pose)


## Re-applies the environment and light numbers of `def` (the lab's live sliders; no rebuild).
func apply_look() -> void:
	if env == null:
		return
	env.tonemap_mode = def.tonemap as Environment.ToneMapper
	env.tonemap_exposure = def.exposure
	env.ambient_light_color = def.ambient_color
	env.ambient_light_energy = def.ambient_energy
	env.glow_intensity = def.glow_intensity
	env.glow_bloom = def.glow_bloom
	env.glow_hdr_threshold = def.glow_threshold
	env.ssao_intensity = def.ssao_intensity
	env.ssr_enabled = def.ssr_on
	env.fog_density = def.fog_density
	env.fog_light_color = def.fog_color
	env.volumetric_fog_density = def.vol_fog_density
	env.volumetric_fog_albedo = def.vol_fog_albedo
	env.adjustment_saturation = def.adjust_sat
	env.adjustment_contrast = def.adjust_contrast
	key_light.light_color = def.key_color
	key_light.light_energy = def.key_energy
	key_light.rotation_degrees = Vector3(def.key_angle.x, def.key_angle.y, 0.0)
	_light_k(_content, def.room_light_k)
	set_pose(pose)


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
	var pd: Dictionary = def.pose_close if p == "close" else def.pose_wide
	var c: Vector2 = pd.get("centre", Vector2.ZERO)
	camera.size = float(pd.get("size", 20.0))
	var tilt: float = deg_to_rad(def.tilt_deg)
	var basis := Basis.from_euler(Vector3(-tilt, 0.0, 0.0))
	var target := Vector3(c.x, c.y, float(def.dims.get("aim_z", 4.0)))
	camera.transform = Transform3D(basis, target + basis.z * float(def.dims.get("cam_dist_m", 80.0)))


func _build_env() -> void:
	var we := WorldEnvironment.new()
	we.name = "N3DEnv"
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = def.sky_top
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_strength = 1.0
	for i in 7:
		env.set_glow_level(i, [0.0, 0.6, 0.8, 1.0, 0.8, 0.5, 0.3][i])
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_power = 1.4
	env.ssil_enabled = true
	env.ssil_radius = 3.0
	env.ssil_intensity = 0.8
	env.ssr_max_steps = 96
	env.ssr_fade_in = 0.1
	env.ssr_fade_out = 2.0
	env.ssr_depth_tolerance = 0.4
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = float(def.dims.get("fog_begin_m", 70.0))
	env.fog_depth_end = float(def.dims.get("fog_end_m", 200.0))
	env.fog_depth_curve = 1.2
	env.fog_sky_affect = 0.0
	env.volumetric_fog_enabled = true
	env.volumetric_fog_length = float(def.dims.get("vol_fog_len_m", 140.0))
	env.volumetric_fog_detail_spread = 1.5
	env.volumetric_fog_gi_inject = 0.0
	env.volumetric_fog_anisotropy = 0.4
	env.adjustment_enabled = true
	we.environment = env
	add_child(we)
	key_light = DirectionalLight3D.new()
	key_light.name = "NightKey"
	key_light.shadow_enabled = true
	key_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key_light.directional_shadow_max_distance = 200.0
	key_light.light_volumetric_fog_energy = 0.4
	add_child(key_light)
	apply_look()


func _build_slice() -> void:
	var s: Dictionary = def.slice
	var x0: float = float(s.get("x0", -24.0))
	var x1: float = float(s.get("x1", 24.0))
	var zc: float = float(def.dims.get("cut_z", 10.0))
	var rooms: Array = s.get("rooms", [])
	# above grade: the frontage, each building holed by its rooms over grade (cut open toward the camera)
	for b: Dictionary in s.get("buildings", []):
		var open: Array[Rect2] = []
		for r: Dictionary in rooms:
			if bool(r.get("up", false)) and float(r["x0"]) >= float(b["x0"]) and float(r["x1"]) <= float(b["x1"]):
				open.append(Rect2(float(r["x0"]), float(r["y0"]), float(r["x1"]) - float(r["x0"]), float(r["y1"]) - float(r["y0"])))
		for sh: Dictionary in s.get("shops", []):
			if float(sh["x0"]) >= float(b["x0"]) and float(sh["x1"]) <= float(b["x1"]):
				open.append(Rect2(float(sh["x0"]), 0.0, float(sh["x1"]) - float(sh["x0"]), float(def.dims.get("ground_floor_m", 3.6)) - 0.05))
		_content.add_child(kit.facade(b, open))
	for r: Dictionary in rooms:
		if bool(r.get("up", false)):
			_content.add_child(kit.room(r, 0.0, float(def.dims.get("room_depth_m", 6.0)), bool(r.get("lived", true))))
		else:
			_content.add_child(kit.room(r, zc, float(def.dims.get("ug_room_depth_m", 7.0)), bool(r.get("lived", true))))
	var walk: float = float(def.dims.get("walk_m", 4.0))
	var wet := Node3D.new()
	wet.name = "WetStreaks"
	_content.add_child(wet)
	for sh: Dictionary in s.get("shops", []):
		var sc: Color = sh.get("col", Color(1, 0.3, 0.65))
		_content.add_child(kit.shop_front(float(sh["x0"]), float(sh["x1"]), float(def.dims.get("ground_floor_m", 3.6)),
			sc, String(sh.get("id", "shop")), String(sh.get("text", "NOODLES"))))
		var cx: float = (float(sh["x0"]) + float(sh["x1"])) * 0.5
		kit.wet_streak(wet, cx, float(sh["x1"]) - float(sh["x0"]), 0.05, walk - 0.3, sc, 1.0, String(sh.get("id", "shop")) + "w")
		kit.wet_streak(wet, cx, (float(sh["x1"]) - float(sh["x0"])) * 0.6, walk, zc, sc, 0.8, String(sh.get("id", "shop")) + "r")
	for bs: Dictionary in s.get("blades", []):
		var bc: Color = bs.get("col", Color(0.3, 0.85, 1.0))
		_content.add_child(kit.blade_sign(float(bs["x"]), float(bs["y0"]), float(bs["h"]), bc,
			String(bs.get("id", "blade")), float(bs.get("yaw", 30.0)), String(bs.get("text", "TEA"))))
		kit.wet_streak(wet, float(bs["x"]) + 0.4, 0.9, 0.05, walk - 0.3, bc, 0.9, String(bs.get("id", "blade")) + "w")
		kit.wet_streak(wet, float(bs["x"]) + 0.4, 0.7, walk, zc, bc, 0.9, String(bs.get("id", "blade")) + "r")
	for r: Dictionary in rooms:
		if bool(r.get("up", false)):
			var lp: Dictionary = def.light_presets.get(String(r.get("kind", "terminal")), {})
			var rc: Color = lp.get("screen", Color(0.4, 0.85, 1.0))
			kit.wet_streak(wet, (float(r["x0"]) + float(r["x1"])) * 0.5, float(r["x1"]) - float(r["x0"]), 0.05, walk - 0.3, rc, 0.7, "room%s" % str(r["id"]))
	if s.has("lamp_x"):
		kit.wet_streak(wet, float(s["lamp_x"]), 2.2, walk + 0.3, zc, def.lamp_color, 1.2, "lamp")
	for ws: Dictionary in s.get("wet_extra", []):
		kit.wet_streak(wet, float(ws["x"]), float(ws["w"]), walk, zc, ws.get("col", Color.WHITE), float(ws.get("k", 0.6)), String(ws.get("id", "x")))
	# the street and the shaft's hatch through the sidewalk
	var sf: Dictionary = s.get("shaft", {})
	var holes: Array[Rect2] = []
	if not sf.is_empty():
		holes.append(Rect2(float(sf["x0"]), float(sf["z0"]), float(sf["x1"]) - float(sf["x0"]), float(sf["open_z1"]) - float(sf["z0"])))
	_content.add_child(kit.street(x0, x1, zc, holes))
	if s.has("lamp_x"):
		_content.add_child(kit.lamp(float(s["lamp_x"]), float(def.dims.get("walk_m", 4.0)) - 0.4))
	# under grade: the voids, the strata round them, the shaft, sewer, gallery
	var voids: Array[Rect2] = []
	var wt: float = float(def.dims.get("wall_m", 0.3))
	var sl: float = float(def.dims.get("slab_m", 0.3))
	for r: Dictionary in rooms:
		if not bool(r.get("up", false)):
			voids.append(Rect2(float(r["x0"]) - wt, float(r["y0"]) - sl, float(r["x1"]) - float(r["x0"]) + wt * 2.0,
				float(r["y1"]) - float(r["y0"]) + sl * 2.0))
	if not sf.is_empty():
		voids.append(Rect2(float(sf["x0"]) - 0.3, float(sf["y_bot"]) - 0.3, float(sf["x1"]) - float(sf["x0"]) + 0.6, -float(sf["y_bot"]) + 0.3))
		_content.add_child(kit.stair_shaft(float(sf["x0"]), float(sf["x1"]), float(sf["y_bot"]), float(sf["z0"]), zc, float(sf["open_z1"])))
	var sw: Dictionary = s.get("sewer", {})
	if not sw.is_empty():
		var hw: float = float(sw["hw"])
		voids.append(Rect2(float(sw["x"]) - hw, float(sw["y"]) - hw, hw * 2.0, hw * 2.0))
		_content.add_child(kit.sewer(float(sw["x"]), float(sw["y"]), float(sw["r"]), hw, zc, float(sw.get("len", 14.0))))
	var ga: Dictionary = s.get("gallery", {})
	if not ga.is_empty():
		voids.append(Rect2(float(ga["x0"]) - 0.25, float(ga["y0"]) - 0.25, float(ga["x1"]) - float(ga["x0"]) + 0.5,
			float(ga["y1"]) - float(ga["y0"]) + 0.5))
		_content.add_child(kit.gallery(float(ga["x0"]), float(ga["x1"]), float(ga["y0"]), float(ga["y1"]), zc, float(ga.get("depth", 4.0))))
	_content.add_child(kit.strata(s.get("strata", []), x0, x1, zc, float(def.dims.get("strata_back_m", 24.0)), voids))
	# the backdrop: a sky gradient card and two skyline layers, hazed by the depth fog
	var sky := NetrunModuleKit.quad(_content, "SkyCard", Vector3(0.0, 20.0, -150.0), Vector2(400.0, 80.0),
		kit.emit(def.sky_horizon, 1.0, 5, def.sky_top))
	sky.name = "SkyCard"
	_content.add_child(kit.skyline(x0 - 40.0, x1 + 40.0, -40.0, 14.0, 34.0, 0))
	_content.add_child(kit.skyline(x0 - 60.0, x1 + 60.0, -85.0, 20.0, 60.0, 1))
	# life without people (A-213): parked cars, a drone, steam from a vent
	for v: Dictionary in s.get("vehicles", []):
		kit.vehicle(_content, float(v["x"]), float(v["z"]), String(v.get("id", "car")), bool(v.get("right", true)))
	for dr: Dictionary in s.get("drones", []):
		kit.drone(_content, dr["at"], dr.get("col", Color(0.3, 0.85, 1.0)), String(dr.get("id", "drone")))
	for sv: Dictionary in s.get("steam", []):
		kit.steam(_content, sv["at"], String(sv.get("id", "vent")), float(sv.get("h", 3.0)))
	# the route: walked and next legs, the tags
	var cols: Dictionary = s.get("route_cols", {})
	for leg: Dictionary in s.get("route", []):
		var st: String = String(leg.get("state", "next"))
		var pts: Array = (leg.get("pts", []) as Array).duplicate()
		if bool(leg.get("via_shaft", false)) and not sf.is_empty():
			pts.append_array(kit.shaft_path(float(sf["x0"]), float(sf["x1"]), float(sf["y_bot"]), float(sf["z0"]), zc,
				float(def.dims.get("route_lift_m", 0.25))))
			pts.append_array(leg.get("post", []))
		_content.add_child(kit.route(pts, cols.get(st, Color(1, 0.55, 0.1)), st, st == "next"))
	for t: Dictionary in s.get("tags", []):
		_content.add_child(kit.tag(String(t["text"]), t["at"], t.get("col", Color.WHITE), int(t.get("px", 96)),
			t.get("plate", Color(0, 0, 0, 0)), t.get("plate_size", Vector2.ZERO)))
	# rain over the street, in front of the frontage
	var rn: int = def.rain_n
	if rn > 0:
		_content.add_child(kit.rain(rn, Vector3(x0, -1.0, 0.5), Vector3(x1, 16.0, zc + 1.0)))
	# the wet street's reflections: a box-projected probe over the street (SSR's fallback under the ortho camera)
	var probe := ReflectionProbe.new()
	probe.name = "StreetProbe"
	probe.box_projection = true
	probe.size = Vector3(x1 - x0, 16.0, zc + 2.0)
	probe.position = Vector3((x0 + x1) * 0.5, 7.0, zc * 0.5)
	probe.origin_offset = Vector3(0.0, -6.0, 0.0)
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.intensity = 1.0
	probe.interior = false
	probe.max_distance = 120.0
	_content.add_child(probe)
