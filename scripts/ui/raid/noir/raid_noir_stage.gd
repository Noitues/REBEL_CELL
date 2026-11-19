class_name RaidNoirStage
extends SubViewport
## A-196 raid noir stage (integration): the dedicated 3D stage the raid view shows behind RaidLook.noir (the netrun
## lane's pattern: a purpose-built scene, not a recolor of the live city). Built from a RaidNoirSpec (the campaign's
## real city map round the plan's focus, the real route legs and stop buildings): dark extruded massing with a sparse
## window shader, the street network as soft blue light strands, the raid legs as brighter braids in their ink, ring
## sigils on the junctions, the node buildings lit with their own lights, a wet asphalt ground with SSR and a faked
## streak reflection, fog and glow. Its camera is the view's seated CityIsoCamera (perspective), so every 2D mark the
## view projects through that camera (the board's cells, the stop marks) sits on this picture. View only: it reads
## the spec and the camera it is handed (Call Down) and owns no game state.

const STRAND_SHADER := preload("res://shaders/raid_noir/noir_strand.gdshader")
const TOWER_SHADER := preload("res://shaders/raid_noir/noir_tower.gdshader")
const GROUND_SHADER := preload("res://shaders/raid_noir/noir_ground.gdshader")
const SIGIL_SHADER := preload("res://shaders/raid_noir/noir_sigil.gdshader")
const STREAK_SHADER := preload("res://shaders/raid_noir/noir_streak.gdshader")
const STRAND_XRAY_SHADER := preload("res://shaders/raid_noir/noir_strand_xray.gdshader")
const BEAM_SHADER := preload("res://shaders/raid_noir/noir_beam.gdshader")
## Route segments the street shader dims next to (its uniform array size).
const SEGS_MAX := 64
## The ground plane's size (BU) round the focus.
const GROUND_BU := 4000.0
## The render layer the mirror camera leaves out (the wet ground itself and the streak pass).
const GROUND_LAYER := 2
## The render layer of the light on the ground (strands, legs, sigils): left out of the mirror too (it lies on the
## mirror plane, so its reflection would only double it).
const LIGHT_LAYER := 3
## int19: the street strands' layer, which the mirror keeps (its wide blur is the street glow on the wet asphalt).
const STREET_LAYER := 4

var look: RaidNoirStageLook = RaidNoirStageLook.shared()
var camera: Camera3D = null
var env: Environment = null
var _root: Node3D = null
var _key: String = ""
var _street_mat: ShaderMaterial = null
## The node buildings' roof centres (world) with their id and ink, for the view's tags: [{id, ink, top}].
var node_tops: Array[Dictionary] = []
## The planar mirror (the N6 plan): the same world seen from the camera mirrored in the ground, at a share of the
## picture's size; the wet ground samples it (streaked, through its puddle mask).
var mirror: SubViewport = null
var mirror_cam: Camera3D = null
var _ground_mat: ShaderMaterial = null
## A-196 blend: the planning zone's radius (BU, 0 = none), set by the view before a build; the streets dim inside it.
var zone_r: float = 0.0
## A-203 holo: the holoboard share shown (0 = the noir city, 1 = the holoboard), the towers' sink, and the incoming
## legs' reveal clock (s since it started; < 0 = drawn whole).
var holo: float = 0.0
var holo_sink: float = 0.0
var _reveal_t: float = -1.0
var _tower_mat: ShaderMaterial = null


func _init() -> void:
	name = "RaidNoirStage"
	own_world_3d = true
	transparent_bg = false
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	camera = Camera3D.new()
	camera.name = "NoirCamera"
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.current = true
	add_child(camera)
	var we := WorldEnvironment.new()
	env = Environment.new()
	we.environment = env
	add_child(we)
	_root = Node3D.new()
	_root.name = "NoirCity"
	add_child(_root)
	_apply_env()
	if look.mirror_on:
		mirror = SubViewport.new()
		mirror.name = "NoirMirror"
		mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		mirror_cam = Camera3D.new()
		mirror_cam.keep_aspect = Camera3D.KEEP_WIDTH
		mirror_cam.cull_mask = 0xFFFFF & ~(1 << (GROUND_LAYER - 1)) & ~(1 << (LIGHT_LAYER - 1))
		mirror_cam.current = true
		mirror.add_child(mirror_cam)
		add_child(mirror)


func _ready() -> void:
	if mirror != null:
		mirror.world_3d = find_world_3d()


## True once a spec is built.
func built() -> bool:
	return _key != ""


## True when the stage shows the spec built for `key` already.
## A-205: the stops' positions only (node_tops) from `spec`, without building the stage (the holoboard off).
func tops_only(spec: Dictionary, key: String) -> void:
	if key == _key:
		return
	_key = key
	for ch in _root.get_children():
		_root.remove_child(ch)
		ch.queue_free()
	node_tops = []
	for tw: Dictionary in spec["towers"]:
		if bool(tw["node"]):
			var rc: Vector2 = (tw["rect"] as Rect2).get_center()
			node_tops.append({"id": String(tw["id"]), "ink": tw["ink"], "top": Vector3(rc.x, float(tw["h"]), rc.y)})


func has_key(key: String) -> bool:
	return key == _key


## Builds the stage from spec `spec` (RaidNoirSpec.make) once per `key` (a new key rebuilds it).
func build(spec: Dictionary, key: String) -> void:
	if key == _key:
		return
	_key = key
	# A-203: the old build leaves the tree now, so the new meshes keep their names (the materials are found by name)
	for ch in _root.get_children():
		_root.remove_child(ch)
		ch.queue_free()
	var lk: RaidNoirStageLook = look
	_root.add_child(_ground(spec))
	_root.add_child(_towers(spec["towers"], spec.get("props", []), spec["focus"]))
	_root.add_child(_streets(spec))
	# A-203: each leg's start along the incoming reveal (the legs in route order, the corp's end first)
	var start_bu: float = 0.0
	for lg: Dictionary in spec["legs"]:
		var ln: float = 0.0
		var lp: PackedVector2Array = lg["pts"]
		for i in range(1, lp.size()):
			ln += lp[i - 1].distance_to(lp[i])
		var lm: MeshInstance3D = _leg(lg)
		lm.set_meta(&"start_bu", start_bu)
		lm.set_meta(&"len_bu", ln)
		_root.add_child(lm)
		if String(lg["kind"]) == "target" and lk.leg_xray_k > 0.0:
			var lx: MeshInstance3D = _leg(lg, true)
			lx.set_meta(&"start_bu", start_bu)
			lx.set_meta(&"len_bu", ln)
			_root.add_child(lx)
		start_bu += ln
	_root.add_child(_sigils(spec["junctions"]))
	var moon := DirectionalLight3D.new()
	moon.name = "Moon"
	moon.light_color = Palette.NOIR_RIM_COOL
	moon.light_energy = lk.moon_energy
	moon.rotation_degrees = lk.moon_rot_deg
	_root.add_child(moon)
	var nn: int = 0
	for tw0: Dictionary in spec["towers"]:
		nn += 1 if bool(tw0["node"]) else 0
	print("NOIRSTAGE build towers=%d nodes=%d chains=%d junctions=%d legs=%d segs=%d" % [(spec["towers"] as Array).size(), nn,
		(spec["chains"] as Array).size(), (spec["junctions"] as Array).size(), (spec["legs"] as Array).size(), (spec["segs"] as Array).size()])
	node_tops = []
	for tw: Dictionary in spec["towers"]:
		if bool(tw["node"]):
			_node_lights(tw)
			if not bool(tw.get("lost", false)):
				_root.add_child(_beam(tw))
			var rc: Vector2 = (tw["rect"] as Rect2).get_center()
			node_tops.append({"id": String(tw["id"]), "ink": tw["ink"], "top": Vector3(rc.x, float(tw["h"]), rc.y)})
	for lg2: Dictionary in spec["legs"]:
		_leg_lights(lg2)
	if lk.streak_on:
		_root.add_child(_streak())
	_holo_params(spec)
	set_holo(holo, holo_sink)
	if _reveal_t >= 0.0:
		_apply_reveal()


## A-203: the holoboard's numbers on the towers, ground and street strands (RaidNoirStageLook Holoboard).
func _holo_params(spec: Dictionary) -> void:
	var lk: RaidNoirStageLook = look
	var fall: float = lk.bu(lk.holo_falloff_m)
	for ch in _root.get_children():
		var mi := ch as MeshInstance3D
		if mi == null or not (mi.material_override is ShaderMaterial):
			continue
		var m: ShaderMaterial = mi.material_override
		match String(mi.name):
			"Towers":
				m.set_shader_parameter(&"holo_relief", lk.holo_relief)
				m.set_shader_parameter(&"dissolve_bu", lk.bu(lk.holo_dissolve_m))
				m.set_shader_parameter(&"bldg_line", lk.holo_bldg_line)
				m.set_shader_parameter(&"bldg_gain", lk.holo_bldg_gain)
				m.set_shader_parameter(&"bldg_fill", lk.holo_bldg_fill)
				m.set_shader_parameter(&"bldg_fill_a", lk.holo_bldg_fill_alpha)
				m.set_shader_parameter(&"w_bldg_px", lk.holo_w_bldg_px)
				m.set_shader_parameter(&"w_node_px", lk.holo_w_node_px)
				m.set_shader_parameter(&"line_emit", lk.holo_line_emit)
				m.set_shader_parameter(&"node_fill_emit", lk.holo_node_fill_emit)
				m.set_shader_parameter(&"node_floor", lk.bu(lk.holo_node_floor_m))
				m.set_shader_parameter(&"fall_floor", lk.holo_falloff_floor)
				m.set_shader_parameter(&"fall_bu", fall)
			"WetGround":
				m.set_shader_parameter(&"plate", lk.holo_plate)
				m.set_shader_parameter(&"grid_col", lk.holo_grid_line)
				m.set_shader_parameter(&"grid_gain", lk.holo_grid_gain)
				m.set_shader_parameter(&"grid_bu", lk.bu(lk.holo_grid_m))
				m.set_shader_parameter(&"w_grid_px", lk.holo_w_grid_px)
				m.set_shader_parameter(&"line_emit", lk.holo_line_emit)
				m.set_shader_parameter(&"fall_floor", lk.holo_falloff_floor)
				m.set_shader_parameter(&"fall_bu", fall)
				m.set_shader_parameter(&"zone_c", spec["focus"])
				m.set_shader_parameter(&"zone_r", zone_r)
				m.set_shader_parameter(&"zone_col", lk.tac_zone)
				m.set_shader_parameter(&"zone_glow", Palette.NOIR_NODE_CYAN)
				m.set_shader_parameter(&"zone_dash", Vector2(lk.bu(lk.tac_zone_dash_m.x), lk.bu(lk.tac_zone_dash_m.y)))
				m.set_shader_parameter(&"zone_w", lk.bu(lk.tac_zone_w_m))
				m.set_shader_parameter(&"zone_fill", lk.tac_zone_fill)
			"StreetStrands":
				m.set_shader_parameter(&"holo_ink", lk.strand_holo_ink)
				m.set_shader_parameter(&"holo_hot", lk.strand_holo_hot)
				m.set_shader_parameter(&"strand_e", lk.strand_e)
				m.set_shader_parameter(&"strand_route_bu", lk.bu(lk.strand_route_m))


## Seats the stage camera on `cam` (the view's seated camera, perspective) for a picture `size` px.
func set_camera(cam: CityIsoCamera, px: Vector2i) -> void:
	if px.x > 0 and px.y > 0 and size != px:
		size = px
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = cam.fov_deg
	camera.near = look.bu(look.near_m)
	# the blend's narrow lens stands far back: the far plane reaches past the target by the stage's own depth
	camera.far = look.bu(look.far_m) + cam.eye_distance()
	camera.global_transform = cam.transform()
	if mirror != null:
		var ms := Vector2i((Vector2(size) * look.mirror_scale).round())
		if mirror.size != ms:
			mirror.size = ms
		mirror_cam.fov = camera.fov
		mirror_cam.near = camera.near
		mirror_cam.far = camera.far
		var t: Transform3D = camera.global_transform
		var f: Vector3 = -t.basis.z
		var u: Vector3 = t.basis.y
		var fm := Vector3(f.x, -f.y, f.z)
		var um := Vector3(u.x, -u.y, u.z)
		mirror_cam.global_transform = Transform3D(Basis.looking_at(fm, um), Vector3(t.origin.x, -t.origin.y, t.origin.z))
		if _ground_mat != null:
			_ground_mat.set_shader_parameter(&"mirror_tex", mirror.get_texture())


## A-196 blend: the dissolve, `street_g` on the street strands, sigils and node columns and on the legs but the
## active one (1 = drawn as built).
func set_blend(street_g: float) -> void:
	if _root == null:
		return
	for ch in _root.get_children():
		var mi := ch as MeshInstance3D
		if mi == null or not (mi.material_override is ShaderMaterial):
			continue
		var m: ShaderMaterial = mi.material_override
		var n: String = String(mi.name)
		if n.begins_with("Leg_"):
			m.set_shader_parameter(&"blend_gain", 1.0 if bool(mi.get_meta(&"active", false)) else street_g)
		elif n == "StreetStrands" or n == "Sigils":
			m.set_shader_parameter(&"blend_gain", street_g)
		elif n.begins_with("Beam_"):
			m.set_shader_parameter(&"k", look.beam_k * street_g)


## A-203: the holoboard share `h` (city dissolved, the glass plate, grid, zone boundary and holo strands up) and
## the towers' sink `sink` (0 = full height).
func set_holo(h: float, sink: float) -> void:
	holo = h
	holo_sink = sink
	if _root == null:
		return
	var lk: RaidNoirStageLook = look
	for ch in _root.get_children():
		var mi := ch as MeshInstance3D
		if mi == null or not (mi.material_override is ShaderMaterial):
			continue
		var m: ShaderMaterial = mi.material_override
		var n: String = String(mi.name)
		if n == "Towers" or n == "WetGround" or n == "StreetStrands":
			m.set_shader_parameter(&"holo", h)
		if n == "Towers":
			m.set_shader_parameter(&"holo_sink", sink)
			m.set_shader_parameter(&"relief_shade", lk.holo_relief_shade)
		elif n.begins_with("Beam_"):
			# the stop buildings' light columns grow on the holoboard (raid_table T3 landmark columns)
			m.set_shader_parameter(&"k", lk.beam_k * lerpf(1.0, lk.holo_beam_k, h))
		elif n == "WetStreak":
			mi.visible = h < 0.5
	env.fog_density = lk.fog_density_m * lk.m_per_bu * lk.fog_cap * (1.0 - h)
	env.fog_height_density = lk.height_fog_k * (1.0 - h)
	env.background_color = Palette.NOIR_SKY.lerp(lk.holo_plate * 0.4, h)
	env.ssr_enabled = lk.ssr_on and h < 0.5


## A-203: the incoming raid's legs draw in from their start (the corp's end first), one after another.
func start_reveal() -> void:
	_reveal_t = 0.0
	_apply_reveal()


func _process(delta: float) -> void:
	if _reveal_t >= 0.0:
		_reveal_t += delta * Motion.speed
		_apply_reveal()


func _apply_reveal() -> void:
	if _root == null:
		return
	var at: float = _reveal_t * look.reveal_bu_s
	var done: bool = true
	for ch in _root.get_children():
		var mi := ch as MeshInstance3D
		if mi == null or not String(mi.name).begins_with("Leg_") or not (mi.material_override is ShaderMaterial):
			continue
		var r: float = at - float(mi.get_meta(&"start_bu", 0.0))
		(mi.material_override as ShaderMaterial).set_shader_parameter(&"reveal", r)
		(mi.material_override as ShaderMaterial).set_shader_parameter(&"reveal_head", look.reveal_head_bu)
		if r < float(mi.get_meta(&"len_bu", 0.0)) + look.reveal_head_bu:
			done = false
	if done:
		_reveal_t = -1.0
		for ch in _root.get_children():
			if String(ch.name).begins_with("Leg_") and (ch as MeshInstance3D).material_override is ShaderMaterial:
				((ch as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter(&"reveal", 1e9)


func _apply_env() -> void:
	var lk: RaidNoirStageLook = look
	env.background_mode = Environment.BG_COLOR
	env.background_color = Palette.NOIR_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Palette.NOIR_STRAND_HALO
	env.ambient_light_energy = lk.ambient_energy
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = lk.exposure
	env.glow_enabled = true
	env.glow_hdr_threshold = lk.glow_threshold
	env.glow_intensity = lk.glow_intensity
	env.glow_bloom = lk.glow_bloom
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	for i in mini(7, lk.glow_levels.size()):
		env.set_glow_level(i, lk.glow_levels[i])
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Palette.NOIR_SKY.lightened(0.05)
	env.fog_density = lk.fog_density_m * lk.m_per_bu * lk.fog_cap
	env.fog_sky_affect = 0.0
	env.fog_height = lk.bu(lk.height_fog_m)
	env.fog_height_density = lk.height_fog_k
	env.ssr_enabled = lk.ssr_on
	env.ssr_max_steps = lk.ssr_steps
	env.ssr_fade_in = 0.05
	env.ssr_fade_out = 1.5
	env.ssr_depth_tolerance = 0.4


func _ground(spec: Dictionary) -> MeshInstance3D:
	var lk: RaidNoirStageLook = look
	var mi := MeshInstance3D.new()
	mi.name = "WetGround"
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * GROUND_BU
	mi.mesh = pm
	var f: Vector2 = spec["focus"]
	mi.position = Vector3(f.x, 0.0, f.y)
	var m := ShaderMaterial.new()
	m.shader = GROUND_SHADER
	m.set_shader_parameter(&"asphalt", Palette.NOIR_ASPHALT)
	m.set_shader_parameter(&"puddle_scale", lk.puddle_scale * lk.m_per_bu)
	m.set_shader_parameter(&"puddle_share", lk.puddle_share)
	m.set_shader_parameter(&"puddle_rough", lk.puddle_rough)
	m.set_shader_parameter(&"wet_rough", lk.wet_rough)
	m.set_shader_parameter(&"spec", lk.ground_specular)
	m.set_shader_parameter(&"mirror_on", mirror != null)
	m.set_shader_parameter(&"refl_puddle", lk.refl_puddle)
	m.set_shader_parameter(&"refl_wet", lk.refl_wet)
	m.set_shader_parameter(&"refl_streak_px", lk.refl_streak_px)
	m.set_shader_parameter(&"refl_taps", lk.refl_taps)
	m.set_shader_parameter(&"refl_wobble_px", lk.refl_wobble_px)
	m.set_shader_parameter(&"refl_wide_px", lk.refl_wide_px)
	m.set_shader_parameter(&"refl_wide_taps", lk.refl_wide_taps)
	m.set_shader_parameter(&"refl_wide_k", lk.refl_wide_k)
	var spots := PackedVector3Array()
	for tw: Dictionary in spec["towers"]:
		if bool(tw["node"]) and spots.size() < 8:
			var nr: Rect2 = tw["rect"]
			spots.append(Vector3(nr.get_center().x, nr.get_center().y, nr.size.length() * 0.5 + lk.bu(lk.node_puddle_m)))
	var sn: int = spots.size()
	spots.resize(8)
	m.set_shader_parameter(&"spot_n", sn)
	m.set_shader_parameter(&"focus", spec["focus"])
	m.set_shader_parameter(&"quiet_k", lk.quiet_k)
	m.set_shader_parameter(&"quiet_r", lk.bu(lk.quiet_m))
	m.set_shader_parameter(&"spots", spots)
	if mirror != null:
		m.set_shader_parameter(&"mirror_tex", mirror.get_texture())
	mi.material_override = m
	mi.layers = 1 << (GROUND_LAYER - 1)
	_ground_mat = m
	return mi


func _towers(towers: Array, props: Array, focus: Vector2) -> MeshInstance3D:
	var lk: RaidNoirStageLook = look
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tw: Dictionary in towers:
		var node: bool = bool(tw["node"])
		var r: Rect2 = tw["rect"]
		var h: float = float(tw["h"])
		var ink: Color = tw["ink"]
		var hid: float = fposmod(float(hash(String(tw["id"]))) / 9973.0, 1.0)
		if node:
			# a podium, then the tower inset to node_tower_k
			var ph: float = minf(lk.bu(lk.node_podium_m), h * 0.4)
			# A-196 blend: a stop the corp took is drawn as dark massing (its windows out), not a lit node
			var nk: float = 0.0 if bool(tw.get("lost", false)) else 2.0
			_box(st, r, 0.0, ph, h, Color(ink, hid), nk)
			var inset: Vector2 = r.size * (1.0 - lk.node_tower_k) * 0.5
			_box(st, Rect2(r.position + inset, r.size - inset * 2.0), ph, h, h, Color(ink, hid), nk)
		else:
			_box(st, r, 0.0, h, h, Color(ink, hid), 0.0)
	for pr: Dictionary in props:
		var py1: float = float(pr["y1"])
		_box(st, pr["rect"], float(pr["y0"]), py1, py1, Color(pr["ink"], 0.0), float(pr["kind"]))
	var mi := MeshInstance3D.new()
	mi.name = "Towers"
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = TOWER_SHADER
	m.set_shader_parameter(&"wall_dark", Palette.NOIR_WALL)
	m.set_shader_parameter(&"wall_node", Palette.NOIR_NODE_WALL)
	m.set_shader_parameter(&"win_lo", Palette.NOIR_WIN_WARM_LO)
	m.set_shader_parameter(&"win_hi", Palette.NOIR_WIN_WARM_HI)
	m.set_shader_parameter(&"win_w", lk.bu(lk.win_w_m))
	m.set_shader_parameter(&"win_h", lk.bu(lk.win_h_m))
	m.set_shader_parameter(&"lit_dark", lk.lit_dark)
	m.set_shader_parameter(&"lit_node", lk.lit_node)
	m.set_shader_parameter(&"win_emit", lk.win_emit)
	m.set_shader_parameter(&"win_emit_dark", lk.win_emit_dark)
	m.set_shader_parameter(&"slab_every", float(lk.slab_every))
	m.set_shader_parameter(&"slab_k", lk.slab_k)
	m.set_shader_parameter(&"lobby_h", lk.bu(lk.node_lobby_m))
	m.set_shader_parameter(&"lobby_emit", lk.node_lobby_emit)
	m.set_shader_parameter(&"crown_h", lk.bu(lk.node_crown_m))
	m.set_shader_parameter(&"crown_emit", lk.node_crown_emit)
	m.set_shader_parameter(&"strip_emit", lk.node_strip_emit)
	m.set_shader_parameter(&"ink_sat", lk.node_ink_sat)
	m.set_shader_parameter(&"lobby_ink", lk.node_lobby_ink)
	m.set_shader_parameter(&"wall_wash", lk.node_wall_wash)
	m.set_shader_parameter(&"wall_wash_ink", lk.node_wall_wash_ink)
	m.set_shader_parameter(&"wall_wash_h", lk.bu(lk.node_wall_wash_h_m))
	m.set_shader_parameter(&"bounce_col", Palette.NOIR_STRAND_HALO)
	m.set_shader_parameter(&"bounce_k", lk.bounce_k)
	m.set_shader_parameter(&"bounce_h", lk.bu(lk.bounce_h_m))
	m.set_shader_parameter(&"roof_k", lk.roof_k)
	m.set_shader_parameter(&"focus", focus)
	m.set_shader_parameter(&"lit_near", lk.lit_near)
	m.set_shader_parameter(&"near_r", lk.bu(lk.lit_near_m))
	m.set_shader_parameter(&"sign_emit", lk.sign_emit)
	m.set_shader_parameter(&"sign_band", lk.bu(lk.sign_band_m))
	mi.material_override = m
	return mi


## A box over world rect `r` from `y0` to `y1` (walls and a roof); UV = (along the face, height from the ground),
## UV2 = (kind x 1000 + face width, building height `bh`), COLOR = `c`.
static func _box(st: SurfaceTool, r: Rect2, y0: float, y1: float, bh: float, c: Color, kind: float) -> void:
	var p := [Vector2(r.position.x, r.position.y), Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.end.y), Vector2(r.position.x, r.end.y)]
	for i in 4:
		var a: Vector2 = p[i]
		var b: Vector2 = p[(i + 1) % 4]
		var w: float = a.distance_to(b)
		var k2: float = kind * 1000.0 + minf(w, 999.0)
		var quad := [Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y)]
		var uvs := [Vector2(0.0, y0), Vector2(w, y0), Vector2(w, y1), Vector2(0.0, y1)]
		var mid: Vector2 = (a + b) * 0.5 - r.get_center()
		var nrm := Vector3(mid.x, 0.0, mid.y).normalized()
		for idx in [0, 2, 1, 0, 3, 2]:
			st.set_normal(nrm)
			st.set_color(c)
			st.set_uv(uvs[idx])
			st.set_uv2(Vector2(k2, bh))
			st.add_vertex(quad[idx])
	var top := [Vector3(p[0].x, y1, p[0].y), Vector3(p[1].x, y1, p[1].y), Vector3(p[2].x, y1, p[2].y), Vector3(p[3].x, y1, p[3].y)]
	for idx2 in [0, 1, 2, 0, 2, 3]:
		st.set_normal(Vector3.UP)
		st.set_color(c)
		st.set_uv(Vector2(top[idx2].x, top[idx2].z))
		st.set_uv2(Vector2((kind + 1.0) * 1000.0, bh))
		st.add_vertex(top[idx2])


## A ribbon `hw` BU half wide along world XZ polyline `pts` at height `y`: UV.x = the length along (BU), UV.y = across
## (BU), COLOR = `c`. Corners are mitred (the miter capped at twice the half width).
static func ribbon(st: SurfaceTool, pts: PackedVector2Array, hw: float, y: float, c: Color) -> void:
	if pts.size() < 2:
		return
	var along: float = 0.0
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var prev_a: float = 0.0
	for i in pts.size():
		var d_in: Vector2 = (pts[i] - pts[i - 1]).normalized() if i > 0 else (pts[1] - pts[0]).normalized()
		var d_out: Vector2 = (pts[i + 1] - pts[i]).normalized() if i < pts.size() - 1 else d_in
		var tdir: Vector2 = (d_in + d_out).normalized()
		if tdir.length() < 0.001:
			tdir = d_out
		var n := Vector2(-tdir.y, tdir.x)
		var miter: float = clampf(1.0 / maxf(n.dot(Vector2(-d_out.y, d_out.x)), 0.5), 1.0, 2.0)
		if i > 0:
			along += pts[i].distance_to(pts[i - 1])
		var l := Vector3(pts[i].x + n.x * hw * miter, y, pts[i].y + n.y * hw * miter)
		var r := Vector3(pts[i].x - n.x * hw * miter, y, pts[i].y - n.y * hw * miter)
		if i > 0:
			for v in [[prev_l, Vector2(prev_a, hw)], [prev_r, Vector2(prev_a, -hw)], [r, Vector2(along, -hw)],
					[prev_l, Vector2(prev_a, hw)], [r, Vector2(along, -hw)], [l, Vector2(along, hw)]]:
				st.set_color(c)
				st.set_uv(v[1])
				st.set_normal(Vector3.UP)
				st.add_vertex(v[0])
		prev_l = l
		prev_r = r
		prev_a = along


func _streets(spec: Dictionary) -> MeshInstance3D:
	var lk: RaidNoirStageLook = look
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var max_off: float = 0.0
	for o in lk.strand_offsets_m:
		max_off = maxf(max_off, absf(o))
	var hw: float = lk.bu((max_off + lk.weave_amp_m.y + lk.halo_w_m * lk.width_k.y) * lk.street_k)
	var chains: Array = spec["chains"]
	for i in chains.size():
		var h: float = fposmod(float(i) * 0.618034, 1.0)
		ribbon(st, chains[i], hw, lk.bu(lk.strand_lift_m), Color(0.0, 0.0, 0.0, h))
	var mi := MeshInstance3D.new()
	mi.name = "StreetStrands"
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 1 << (STREET_LAYER - 1)
	var m := ShaderMaterial.new()
	m.shader = STRAND_SHADER
	var sk: float = lk.street_k
	var offs: Vector3 = Vector3.ZERO
	for k in mini(3, lk.strand_offsets_m.size()):
		offs[k] = lk.bu(lk.strand_offsets_m[k] * sk)
	m.set_shader_parameter(&"leg_mode", false)
	m.set_shader_parameter(&"offsets", offs)
	m.set_shader_parameter(&"amp", Vector2(lk.bu(lk.weave_amp_m.x * sk), lk.bu(lk.weave_amp_m.y * sk)))
	m.set_shader_parameter(&"wave", Vector2(lk.bu(lk.weave_len_m.x), lk.bu(lk.weave_len_m.y)))
	m.set_shader_parameter(&"wk", lk.width_k)
	m.set_shader_parameter(&"core_w", lk.bu(lk.core_w_m * sk))
	m.set_shader_parameter(&"mid_w", lk.bu(lk.mid_w_m * sk))
	m.set_shader_parameter(&"halo_w", lk.bu(lk.halo_w_m * sk))
	m.set_shader_parameter(&"core_col", Palette.NOIR_STRAND_CORE)
	m.set_shader_parameter(&"mid_col", Palette.NOIR_STRAND_MID)
	m.set_shader_parameter(&"halo_col", Palette.NOIR_STRAND_HALO)
	m.set_shader_parameter(&"core_emit", lk.core_emit)
	m.set_shader_parameter(&"mid_emit", lk.mid_emit)
	m.set_shader_parameter(&"halo_emit", lk.halo_emit)
	m.set_shader_parameter(&"focus", spec["focus"])
	m.set_shader_parameter(&"fade_near", lk.bu(lk.fade_near_m))
	m.set_shader_parameter(&"fade_far", lk.bu(lk.fade_far_m))
	m.set_shader_parameter(&"fade_floor", lk.fade_floor)
	m.set_shader_parameter(&"far_col", Palette.NOIR_STRAND_FAR)
	m.set_shader_parameter(&"far_mix", lk.far_mix)
	m.set_shader_parameter(&"route_far", lk.bu(lk.route_far_m))
	m.set_shader_parameter(&"zone_c", spec["focus"])
	m.set_shader_parameter(&"zone_r", zone_r)
	m.set_shader_parameter(&"zone_k", lk.zone_dim_k)
	m.set_shader_parameter(&"route_far_floor", lk.route_far_floor)
	m.set_shader_parameter(&"route_dim", lk.bu(lk.route_dim_m))
	m.set_shader_parameter(&"route_dim_k", lk.route_dim_k)
	m.set_shader_parameter(&"min_px", lk.min_px)
	var segs: Array = spec["segs"]
	var sg := PackedVector4Array()
	sg.resize(SEGS_MAX)
	var step: int = maxi(1, ceili(float(segs.size()) / float(SEGS_MAX)))
	var n: int = 0
	for i2 in range(0, segs.size(), step):
		if n >= SEGS_MAX:
			break
		var a: Vector4 = segs[i2]
		var b: Vector4 = segs[mini(i2 + step - 1, segs.size() - 1)]
		sg[n] = Vector4(a.x, a.y, b.z, b.w)
		n += 1
	m.set_shader_parameter(&"segs", sg)
	m.set_shader_parameter(&"seg_n", n)
	mi.material_override = m
	_street_mat = m
	return mi


func _leg(lg: Dictionary, xray: bool = false) -> MeshInstance3D:
	var lk: RaidNoirStageLook = look
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var target: bool = String(lg["kind"]) == "target"
	var amp: float = lk.bu(lk.leg_amp_target_m if target else lk.leg_amp_m) * lk.street_k
	var hw: float = maxf(amp + lk.bu(lk.leg_w_m), lk.bu(lk.leg_halo_w_m.y * 0.5 * 1.6))
	var ink: Color = lg["ink"]
	ribbon(st, lg["pts"], hw, lk.bu(lk.leg_lift_m), Color(ink, float(lg["k"])))
	var mi := MeshInstance3D.new()
	mi.name = "Leg_%s%s" % [String(lg["kind"]), "_xray" if xray else ""]
	mi.set_meta(&"active", bool(lg.get("active", false)))
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 1 << (LIGHT_LAYER - 1)
	var m := ShaderMaterial.new()
	m.shader = STRAND_XRAY_SHADER if xray else STRAND_SHADER
	m.set_shader_parameter(&"leg_mode", true)
	m.set_shader_parameter(&"leg_gain", lk.leg_xray_k if xray else 1.0)
	var chev: bool = lk.chev_kinds.has(String(lg["kind"]))
	m.set_shader_parameter(&"chev_on", chev)
	m.set_shader_parameter(&"chev_every", lk.bu(lk.chev_every_m))
	m.set_shader_parameter(&"chev_w", lk.bu(lk.chev_w_m))
	m.set_shader_parameter(&"chev_slope", lk.chev_slope)
	m.set_shader_parameter(&"chev_emit", lk.chev_emit)
	m.set_shader_parameter(&"core_k", lk.chev_core_k if chev else 1.0)
	m.set_shader_parameter(&"pulse_on", bool(lg.get("active", false)) and not xray)
	m.set_shader_parameter(&"pulse_every", lk.bu(lk.pulse_every_m))
	m.set_shader_parameter(&"pulse_len", lk.bu(lk.pulse_len_m))
	m.set_shader_parameter(&"pulse_speed", lk.bu(lk.pulse_mps))
	m.set_shader_parameter(&"pulse_emit", lk.pulse_emit)
	m.set_shader_parameter(&"leg_w", lk.bu(lk.leg_w_m))
	m.set_shader_parameter(&"leg_amp", amp)
	m.set_shader_parameter(&"leg_len", lk.bu(lk.leg_len_m))
	m.set_shader_parameter(&"leg_emit", lk.leg_emit)
	m.set_shader_parameter(&"leg_core_w", lk.bu(lk.leg_core_w_m))
	m.set_shader_parameter(&"leg_core_emit", lk.leg_core_emit)
	m.set_shader_parameter(&"leg_halo_w", Vector2(lk.bu(lk.leg_halo_w_m.x), lk.bu(lk.leg_halo_w_m.y)))
	m.set_shader_parameter(&"leg_halo_emit", lk.leg_halo_emit)
	m.set_shader_parameter(&"leg_core_white", lk.chev_core_white if chev else lk.leg_core_white)
	m.set_shader_parameter(&"leg_sat", lk.leg_sat)
	m.set_shader_parameter(&"flow_speed", lk.bu(lk.leg_flow_mps))
	m.set_shader_parameter(&"min_px", lk.min_px)
	mi.material_override = m
	return mi


func _sigils(juncs: Array) -> MeshInstance3D:
	var lk: RaidNoirStageLook = look
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r: float = lk.bu(lk.sigil_r_m)
	var y: float = lk.bu(lk.strand_lift_m) * 0.5
	for j: Dictionary in juncs:
		var p: Vector2 = j["p"]
		var on: bool = bool(j["route"])
		var c := Color(j["ink"], lk.sigil_route_emit if on else lk.sigil_emit)
		var q := [Vector3(p.x - r, y, p.y - r), Vector3(p.x + r, y, p.y - r), Vector3(p.x + r, y, p.y + r), Vector3(p.x - r, y, p.y + r)]
		var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for idx in [0, 1, 2, 0, 2, 3]:
			st.set_color(c)
			st.set_uv(uv[idx])
			st.set_normal(Vector3.UP)
			st.add_vertex(q[idx])
	var mi := MeshInstance3D.new()
	mi.name = "Sigils"
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 1 << (LIGHT_LAYER - 1)
	var m := ShaderMaterial.new()
	m.shader = SIGIL_SHADER
	m.set_shader_parameter(&"ink_sat", lk.leg_sat)
	mi.material_override = m
	return mi


func _node_lights(tw: Dictionary) -> void:
	var lk: RaidNoirStageLook = look
	var r: Rect2 = tw["rect"]
	var c: Vector2 = r.get_center()
	var hh: float = lk.bu(lk.node_wash_h_m)
	var reach: float = maxf(r.size.x, r.size.y) * 0.5 + lk.bu(lk.node_wash_h_m)
	for i in lk.node_wash_n:
		var a: float = TAU * (float(i) + 0.5) / float(maxi(1, lk.node_wash_n))
		var o := OmniLight3D.new()
		o.light_color = Palette.NOIR_WIN_WARM_LO
		o.light_energy = lk.node_wash_energy
		o.omni_range = lk.bu(lk.node_wash_range_m)
		o.omni_attenuation = 1.4
		o.position = Vector3(c.x + cos(a) * reach, hh, c.y + sin(a) * reach)
		_root.add_child(o)
	var ink: Color = tw["ink"]
	var rim := OmniLight3D.new()
	rim.light_color = ink
	rim.light_energy = lk.node_rim_energy
	rim.omni_range = lk.bu(lk.node_rim_range_m)
	rim.position = Vector3(c.x, float(tw["h"]) + lk.bu(lk.node_wash_h_m), c.y)
	_root.add_child(rim)


## int22: the soft light column over node tower `tw`: two crossed quads in its ink (noir_beam.gdshader).
func _beam(tw: Dictionary) -> MeshInstance3D:
	var lk: RaidNoirStageLook = look
	var r: Rect2 = tw["rect"]
	var c: Vector2 = r.get_center()
	var y0: float = float(tw["h"])
	var y1: float = y0 + lk.bu(lk.beam_h_m)
	var hw: float = minf(r.size.x, r.size.y) * lk.node_tower_k * lk.beam_w_k * 0.5
	var ink: Color = tw["ink"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for d: Vector2 in [Vector2(hw, 0.0), Vector2(0.0, hw)]:
		var q := [Vector3(c.x - d.x, y0, c.y - d.y), Vector3(c.x + d.x, y0, c.y + d.y), Vector3(c.x + d.x, y1, c.y + d.y), Vector3(c.x - d.x, y1, c.y - d.y)]
		var uv := [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)]
		for idx in [0, 1, 2, 0, 2, 3]:
			st.set_color(ink)
			st.set_uv(uv[idx])
			st.add_vertex(q[idx])
	var mi := MeshInstance3D.new()
	mi.name = "Beam_%s" % String(tw["id"])
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 1 << (LIGHT_LAYER - 1)
	var m := ShaderMaterial.new()
	m.shader = BEAM_SHADER
	m.set_shader_parameter(&"k", lk.beam_k)
	m.set_shader_parameter(&"ink_sat", lk.node_ink_sat)
	m.set_shader_parameter(&"fall", lk.beam_fall)
	mi.material_override = m
	return mi


func _leg_lights(lg: Dictionary) -> void:
	var lk: RaidNoirStageLook = look
	var pts: PackedVector2Array = lg["pts"]
	var every: float = lk.bu(lk.leg_light_every_m)
	var carry: float = every * 0.5
	var ink: Color = lg["ink"]
	for i in range(1, pts.size()):
		var a: Vector2 = pts[i - 1]
		var b: Vector2 = pts[i]
		var l: float = a.distance_to(b)
		var t: float = carry
		while t < l:
			var p: Vector2 = a.lerp(b, t / l)
			var o := OmniLight3D.new()
			o.light_color = ink
			o.light_energy = lk.leg_light_energy * float(lg["k"])
			o.omni_range = lk.bu(lk.leg_light_range_m)
			o.omni_attenuation = 1.2
			o.position = Vector3(p.x, lk.bu(lk.leg_light_h_m), p.y)
			_root.add_child(o)
			t += every
		carry = t - l


func _streak() -> MeshInstance3D:
	var lk: RaidNoirStageLook = look
	var mi := MeshInstance3D.new()
	mi.name = "WetStreak"
	var q := QuadMesh.new()
	mi.mesh = q
	mi.extra_cull_margin = 16384.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = STREAK_SHADER
	mi.layers = 1 << (GROUND_LAYER - 1)
	m.set_shader_parameter(&"near_px", lk.streak_near_px)
	m.set_shader_parameter(&"far_px", lk.streak_far_px)
	m.set_shader_parameter(&"k", lk.streak_k)
	m.set_shader_parameter(&"taps", lk.streak_taps)
	m.set_shader_parameter(&"threshold", lk.streak_threshold)
	m.set_shader_parameter(&"mist_col", Palette.NOIR_MIST)
	m.set_shader_parameter(&"mist_k", lk.mist_k)
	m.set_shader_parameter(&"mist_h", lk.bu(lk.mist_h_m))
	m.set_shader_parameter(&"mist_near", lk.bu(lk.mist_near_m))
	m.set_shader_parameter(&"mist_far", lk.bu(lk.mist_far_m))
	mi.material_override = m
	return mi
