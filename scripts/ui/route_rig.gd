class_name RouteRig
extends Control
## NA-23a: the street netrun's 3D rig. The game's own city (`CityView3D`, the full model) seen through the netrun camera
## (`NetrunFrustum.apply`, a derive pose), the route's rooms (`StreetRoomKit` interiors lit behind windows cut from the route
## buildings' walls by the `city_building` shader), the 7.1 occlusion (`OcclusionHelper` states written per building as
## `NetrunInstancePack` words, eased over `occlusion.ease_s`), the street section and the fog. View only: it reads the derive and
## never changes game state; the overlay and the screen build on the projections it gives.
## Headless and under reduce effects every move and ease lands at once (the end state).

## The model, its chunks and the rooms are in place.
signal prepared
## The displayed pose changed (the overlay redraws).
signal pose_changed

const NEAR := 0.5
const FAR := 3000.0
## NA-25: the far plane is at least this many camera distances (the dive's start is beyond FAR).
const FAR_PAD := 1.5
## The Environment tonemap and the look this rig holds on the city (the netrun look in full).
const LOOK_BLEND := 1.0
const ROOM_MAX := 32

var data: StreetRouteData = null
var view: CityView3D = null
## The displayed pose (the camera's).
var pose: NetrunPose = null

var _tex: TextureRect = null
var _grade: ShaderMaterial = null
var _rooms: Dictionary = {}  # node id -> MeshInstance3D
var _room_mats: Dictionary = {}  # node id -> ShaderMaterial
var _prism_geom: Dictionary = {}  # bid -> Array of [prism index, y0, h]
var _route_bids: Dictionary = {}
var _built := false
var _extras: Array[Node3D] = []
var _clock_mats: Array = []
## The street dressing (NA-24): signs, lamps, lanes, beams, plumes by reveal tier.
var dressing: StreetDressing = null
## The street r2 frontage (P2 step 2).
var frontage: StreetR2Builder = null
## The street's real coloured local lights (AAA-2, `StreetLightRig`).
var lights: StreetLightRig = null
var _anim_t := 0.0
var _anim_frozen := false
# The camera move.
var _from: NetrunPose = null
var _to: NetrunPose = null
var _move_t := 1.0
var _move_dur := 0.0
# The occlusion ease: bid -> [cut, opacity] now / from / target.
var _occ_cur: Dictionary = {}
var _occ_from: Dictionary = {}
var _occ_tgt: Dictionary = {}
var _occ_t := 1.0
var _bid_cut_full: Dictionary = {}  # bid -> top
# The building shader's room windows: slot of each room, its window volume, and the arrays as written (a closed room's slot is empty).
var _room_slot: Dictionary = {}  # node id -> slot
var _room_vol: Dictionary = {}  # node id -> {"box": Vector4, "z": Vector2}
var _win_boxes := PackedVector4Array()
var _win_zs := PackedVector2Array()
var _win_open := PackedFloat32Array()
var _haze_cur := -1.0
## Module 19 (a): the zoom-eased street wash (gain, floors lo, floors hi); x < 0 until the first pose.
var _wash_cur := Vector3(-1.0, 0.0, 0.0)
## Module 19 (b): the zoom-eased post uniforms of look.post_zoom (empty until the first pose).
var _post_cur: Dictionary = {}
## Tools: a fixed post exposure (the exposure solve); 0 = the framing's solved value.
var exposure_override := 0.0
var _grit_skip: Dictionary = {}
var _depth_quad: MeshInstance3D = null


## Builds the rig for `p_data` on `model` (the game's full city). Call once, after adding to the tree.
func setup(p_data: StreetRouteData, model: CityModel) -> void:
	data = p_data
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view = CityView3D.new()
	view.size = render_px()
	add_child(view)
	_tex = TextureRect.new()
	_tex.name = "CityTexture"
	_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tex.texture = view.get_texture()
	_grade = ShaderMaterial.new()
	_grade.shader = load("res://shaders/city/route_grade.gdshader")
	_tex.material = _grade
	add_child(_tex)
	view.grit_filter = _grit_near
	view.use_model(model)
	view.set_look_blend(LOOK_BLEND)
	_index_buildings(model)
	_mount_rooms()
	_mount_route_buildings()
	_apply_street_look()
	_apply_section()
	_build_atmosphere()
	_build_dressing()
	pose = data.overview_state()["pose"]
	_apply_pose()
	view.model_ready.connect(_on_model_ready, CONNECT_ONE_SHOT)
	if not RenderingServer.frame_pre_draw.is_connected(_hold_overrides):
		RenderingServer.frame_pre_draw.connect(_hold_overrides)
	if not CityView3D.can_render():
		_on_model_ready.call_deferred()
	set_process(true)


## AAA-2 facet grit (`CityView3D.grit_filter`): the buildings within `aaa.grit.reach` BU of the street segment draw with their own fgrid mesh.
func _grit_near(pr: Dictionary, n: int) -> bool:
	if _grit_skip.is_empty():
		for bid: String in data.route_bids():
			for k: int in data.bid_prisms[bid]:
				_grit_skip[k] = true
	if _grit_skip.has(n):
		return false  # a route building keeps its plane: the room windows are cut from a thin box of it
	var reach: float = float(CityShaderConfigData.shipped().aaa["grit"]["reach"])
	var poly: PackedVector2Array = pr["poly"]
	var c := Vector2.ZERO
	for p: Vector2 in poly:
		c += p
	c /= float(poly.size())
	var st: Dictionary = data.derive["street"]
	var a := Vector2(float(st["a"][0]), float(st["a"][1]))
	var b := Vector2(float(st["c"][0]), float(st["c"][1]))
	var plan := Vector2(c.x, -c.y)
	return Geometry2D.get_closest_point_to_segment(plan, a, b).distance_to(plan) <= reach


## Camera move seconds (config `rig`): a step to the next decision, the OVERVIEW <-> DECISION zoom, a hover in and out.
func t_step_seconds() -> float:
	return float(_rig_cfg()["t_step"])


func t_zoom_seconds() -> float:
	return float(_rig_cfg()["t_zoom"])


func t_hover_in_seconds() -> float:
	return float(_rig_cfg()["t_hover_in"])


func t_hover_out_seconds() -> float:
	return float(_rig_cfg()["t_hover_out"])


## The 2D grade material over the city texture (the hover power cut's uniforms: `mask`, `k`, `cut_level`, ...).
func grade() -> ShaderMaterial:
	return _grade


## True once the city's chunks are drawn.
func is_prepared() -> bool:
	return _built


func _on_model_ready() -> void:
	if _built:
		return
	_built = true
	prepared.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and view != null:
		_resize_view()
	elif what == NOTIFICATION_PREDELETE and RenderingServer.frame_pre_draw.is_connected(_hold_overrides):
		RenderingServer.frame_pre_draw.disconnect(_hold_overrides)


## `CityView3D.set_view_size` re-applies the iso camera, so the netrun pose goes back on after it.
func _resize_view() -> void:
	view.set_view_size(render_px())
	if pose != null:
		_apply_pose()


## The city's render size: this control's logical size times the window's stretch scale (the game's stretch mode is canvas_items,
## so a 1080p window draws the 3D at 1920 x 1080, not 1280 x 720 scaled up).
func render_px() -> Vector2i:
	var st := get_viewport().get_final_transform().get_scale().x if is_inside_tree() else 1.0
	return Vector2i((size * maxf(st, 1.0) * _render_share).round()).max(Vector2i(2, 2))


## The share of its full size the city is drawn at (a sleeping street gives most of its picture memory back).
var _render_share := 1.0


## Draws the city at `share` of its size from now on.
func set_render_share(share: float) -> void:
	if is_equal_approx(share, _render_share):
		return
	_render_share = share
	if view != null:
		_resize_view()


func _instant() -> bool:
	return DisplayServer.get_name() == "headless" or Settings.reduce_effects


func _rig_cfg() -> Dictionary:
	return NetrunArtConfigData.shipped().rig


# --- Scene ------------------------------------------------------------------------------------

func _index_buildings(model: CityModel) -> void:
	for bid: String in data.bid_prisms:
		var geo: Array = []
		var top := 0.0
		for n: int in data.bid_prisms[bid]:
			var pr: Dictionary = model.prisms[n]
			geo.append([n, float(pr["y0"]), float(pr["h"])])
			top = maxf(top, float(pr["y0"]) + float(pr["h"]))
		_prism_geom[bid] = geo
		_bid_cut_full[bid] = top
	for bid: String in data.route_bids():
		_route_bids[bid] = true


## The room meshes (one per route node) and the windows the building shader cuts.
func _mount_rooms() -> void:
	var cfg := StreetRouteConfigData.shipped()
	var rooms: Dictionary = data.rooms()
	var ids: Array = rooms.keys()
	IdSort.sort_ids(ids)
	var elite: Dictionary = {}
	for n: Dictionary in data.run_graph["nodes"]:
		elite[String(n["id"])] = bool(n["elite"])
	var boxes := PackedVector4Array()
	var zs := PackedVector2Array()
	boxes.resize(ROOM_MAX)
	zs.resize(ROOM_MAX)
	_win_open.resize(ROOM_MAX)
	var n_win := 0
	for id: String in ids:
		var room: Dictionary = rooms[id]
		var kind := String(room["kind"])
		var is_elite: bool = bool(elite.get(id, false))
		var rgb: Array = cfg.rooms["elite"] if is_elite and kind == "router" else cfg.rooms["colors"][kind]
		var mesh := StreetRoomKit.build_mesh(room, kind, is_elite, Color(float(rgb[0]), float(rgb[1]), float(rgb[2])), cfg.rooms)
		if mesh == null:
			push_error("RouteRig: room %s of kind '%s' cannot be drawn" % [id, kind])
			continue
		var mi := MeshInstance3D.new()
		mi.name = "Room_%s" % id
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/city/route_room.gdshader")
		mat.set_shader_parameter(&"energy", float(cfg.rooms["energy_idle"]))
		mat.set_shader_parameter(&"door", int((cfg.rooms["doors"] as Dictionary).get(kind, 0)))
		mat.set_shader_parameter(&"walked_light", _light_color(cfg.rooms["walked_light"]))
		var art := StreetRouteOverlay.art_for(kind, is_elite)
		if art != null:
			mat.set_shader_parameter(&"mark", art)
		# In a fight room the lock hangs on that door, no sticker (docs/storyboards/transitions/fight_rest.md on the fight's branch).
		mat.set_shader_parameter(&"mark_k", 0.0 if kind == FIGHT_KIND else 1.0)
		mat.set_shader_parameter(&"store_light", _light_color(cfg.rooms["store_light"]))
		mat.set_shader_parameter(&"store_gain", float(cfg.rooms["store_gain"]))
		mat.set_shader_parameter(&"store_depth", float(cfg.rooms["store_depth"]))
		var crest_at := String(cfg.rooms["crest"]) % data.corp_id
		if ResourceLoader.exists(crest_at):
			mat.set_shader_parameter(&"crest", load(crest_at))
			mat.set_shader_parameter(&"crest_k", float(cfg.rooms["crest_k"]))
		var ours := load(String(cfg.rooms["cell_sticker"])) as Texture2D
		mat.set_shader_parameter(&"mark_b", ours)
		mat.set_shader_parameter(&"mark_b_aspect", float(ours.get_width()) / maxf(1.0, float(ours.get_height())))
		var layer_i := int(room["layer"])
		# G is the node's 1-based place in the run graph's order (layer, index): one value per room, so a check can box a room
		# by G alone (the layer is in B).
		var idx: int = data.node_ids.find(id) + 1
		mat.set_shader_parameter(&"id_color", Vector3(5.0, float(idx), float(layer_i)) / 255.0)
		mi.material_override = mat
		view.add_to_layer(&"props", mi)
		_rooms[id] = mi
		_room_mats[id] = mat
		var vol := StreetRoomKit.volume(room, float(cfg.rooms["glass_pad_bu"]))
		if not vol.is_empty() and n_win < ROOM_MAX:
			boxes[n_win] = vol["box"]
			zs[n_win] = vol["z"]
			_room_slot[id] = n_win
			_room_vol[id] = vol
			_win_open[n_win] = 1.0
			n_win += 1
	_win_boxes = boxes
	_win_zs = zs
	var bm := view.building_material()
	bm.set_shader_parameter(&"room_n", n_win)
	bm.set_shader_parameter(&"room_box", boxes)
	bm.set_shader_parameter(&"room_z", zs)
	bm.set_shader_parameter(&"room_open", _win_open)


## The route buildings carry the `route` bit: the shader cuts the room windows out of their walls.
func _mount_route_buildings() -> void:
	for bid: String in _route_bids:
		for g: Array in _prism_geom.get(bid, []):
			view.set_prism_w(int(g[0]), NetrunInstancePack.pack(float(g[2]), float(g[2]), 1.0, 0.0, 0.0, false, true))


## The street's own look on the city (`StreetRouteConfigData.look`): the building uniforms of the route street (wash, floor bands)
## and the quiet lane lines (`route_lane`: desaturated, dimmed). Only this view sets them; the page and the other netrun views keep
## the shared NA-22 numbers. Slab fix (designer 2026-10-22): the ground material's structure faces as dry concrete
## (`look.ground`, wet_street's struct_*) and, from this camera only, the A2 features hidden (`look.hide_a2_features`: the
## elevated decks and pillars stood across the street's foreground); the city map and the HQ keep them.
func _apply_street_look() -> void:
	var lk: Dictionary = StreetRouteConfigData.shipped().look
	var lane := view.lane_material()
	if lane != null:
		var ln: Dictionary = lk["lane"]
		lane.shader = load("res://shaders/city/route_lane.gdshader")
		lane.set_shader_parameter(&"street_gain", float(ln["gain"]))
		lane.set_shader_parameter(&"lane_sat", float(ln["sat"]))
	if view.features != null:
		view.features.visible = not bool(lk["hide_a2_features"])
	_hold_overrides()


## Module 19: every street override as [material, {uniform: value}]: look.building and the zoom haze on the building material,
## look.ground on the ground, look.post on the post chain (street only; city_post's code is unchanged).
func street_overrides() -> Array:
	var lk: Dictionary = StreetRouteConfigData.shipped().look
	var out: Array = []
	var b := _uniforms(lk["building"])
	if _haze_cur >= 0.0:
		b["haze_k"] = _haze_cur
	if _wash_cur.x >= 0.0:
		b["wash_gain"] = _wash_cur.x
		b["wash_floors"] = Vector2(_wash_cur.y, _wash_cur.z)
	out.append([view.building_material(), b])
	var gm := _ground_material()
	if gm != null:
		out.append([gm, _uniforms(lk["ground"])])
	if view.post_material() != null:
		var pd := _uniforms(lk["post"])
		pd.merge(_post_cur, true)
		out.append([view.post_material(), pd])
	return out


func _uniforms(d: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: String in d:
		var v: Variant = d[k]
		if v is Array:
			var a: Array = v
			if a.size() == 2:
				out[k] = Vector2(float(a[0]), float(a[1]))
			elif a.size() == 4:
				out[k] = Vector4(float(a[0]), float(a[1]), float(a[2]), float(a[3]))
			else:
				out[k] = Vector3(float(a[0]), float(a[1]), float(a[2]))
		else:
			out[k] = v if v is bool else float(v)
	return out


## Module 19 live hold (art-pass): puts back every street override a view call changed (CityView3D re-runs _whole_building on
## set_night_share and setup_post on look / exposure changes). On every frame_pre_draw and after the rig's own view calls.
func _hold_overrides() -> void:
	if view == null or not is_instance_valid(view) or view.building_material() == null:
		return
	for pair: Array in street_overrides():
		var m: ShaderMaterial = pair[0]
		var d: Dictionary = pair[1]
		for k: String in d:
			if m.get_shader_parameter(StringName(k)) != d[k]:
				m.set_shader_parameter(StringName(k), d[k])


## The view's ground material (city_ground / wet_street by look blend), as its A2 feature parts carry it (CityA2Features.make:
## the solid parts take the view's ground material); null without features (no A2, or headless).
func _ground_material() -> ShaderMaterial:
	if view.features == null:
		return null
	for n: Node in view.features.get_children():
		var m := (n as MeshInstance3D).material_override as ShaderMaterial if n is MeshInstance3D else null
		if m != null and (m.shader == CityMaterials.WET_STREET or m.shader == CityMaterials.GROUND) and not bool(m.get_shader_parameter(&"lane")):
			return m
	return null


## Opens or closes room `id` at once (`set_room_dissolve` at 1 or 0): closed, the building keeps its facade over the room (no window
## cut into the wall, the room mesh hidden), so an unrevealed room never reads as a black box.
func set_room_open(id: String, open: bool) -> void:
	set_room_dissolve(id, 1.0 if open else 0.0)


## NA-25b: the facade of room `id` dissolved into its cutaway room by `k` (0 = the closed facade, 1 = the window cut and the room
## whole). The REVEAL drives `k` by its timeline (`EntryBeats.up_k`, `entry_reveal_dissolve` seconds), so scrubbing, the jack-out reverse
## and a skip all land on the same end state; under reduce effects the view passes 0 or 1 only. A share of the window's pixels is cut
## by a Bayer order (`city_building` `room_open`).
func set_room_dissolve(id: String, k: float) -> void:
	k = clampf(k, 0.0, 1.0)
	var m: MeshInstance3D = _rooms.get(id)
	if m != null:
		m.visible = k > 0.0
	if not _room_slot.has(id):
		return
	var slot: int = _room_slot[id]
	var vol: Dictionary = _room_vol[id]
	var open: bool = k > 0.0
	var want_box: Vector4 = vol["box"] if open else Vector4()
	var want_z: Vector2 = vol["z"] if open else Vector2()
	if _win_boxes[slot] == want_box and _win_zs[slot] == want_z and is_equal_approx(_win_open[slot], k):
		return
	_win_boxes[slot] = want_box
	_win_zs[slot] = want_z
	_win_open[slot] = k
	var bm := view.building_material()
	bm.set_shader_parameter(&"room_box", _win_boxes)
	bm.set_shader_parameter(&"room_z", _win_zs)
	bm.set_shader_parameter(&"room_open", _win_open)


## How far room `id`'s facade has dissolved open (0 closed .. 1 whole).
func room_dissolve_of(id: String) -> float:
	return _win_open[_room_slot[id]] if _room_slot.has(id) else (1.0 if room_is_open(id) else 0.0)


## True when room `id` is open (drawn, its window cut).
func room_is_open(id: String) -> bool:
	var m: MeshInstance3D = _rooms.get(id)
	return m != null and m.visible


## The street section: the corridor along the street, cut to the zoom's height (zoom_dive 1 on every street view).
func _apply_section() -> void:
	var st: Dictionary = data.derive["street"]
	var a: Array = st["a"]
	var c: Array = st["c"]
	var nrm: Array = data.derive["nrm"]
	var zcut := NetrunSection.zcut(1.0)
	NetrunShaderKit.set_section(view.building_material(), Vector2(float(a[0]), float(a[1])), Vector2(float(c[0]), float(c[1])),
		Vector2(float(nrm[0]), float(nrm[1])), 0.0, zcut)


## The fog volume, its fog-only lights and the exposure (the NA-22 calibration frame).
func _build_atmosphere() -> void:
	var env := view.environment()
	NetrunShaderKit.configure_environment(env)
	var st: Dictionary = data.derive["street"]
	var a := Vector2(float(st["a"][0]), float(st["a"][1]))
	var c := Vector2(float(st["c"][0]), float(st["c"][1]))
	var nrm: Array = data.derive["nrm"]
	var mid := (a + c) * 0.5
	var centre := Vector3(mid.x, 0.0, -mid.y)
	var fv := NetrunShaderKit.fog_volume(centre)
	var fm := fv.material as ShaderMaterial
	fm.set_shader_parameter(&"look_blend", LOOK_BLEND)
	fm.set_shader_parameter(&"sec_a", a)
	fm.set_shader_parameter(&"sec_c", c)
	fm.set_shader_parameter(&"sec_nrm", Vector2(float(nrm[0]), float(nrm[1])))
	var atm: Dictionary = StreetRouteConfigData.shipped().atmosphere
	fm.set_shader_parameter(&"front_sym", float(atm["front_sym"]))
	# One fog density on both framings (art-pass 2026-10-22: the OVERVIEW / DECISION pair was equal).
	fm.set_shader_parameter(&"density_mul", float(atm["density"]))
	# The night air's one colour (blue-black, as the raid board and the city view have it; the city's own fog leans violet).
	var air: Array = atm["air"]
	for tint: StringName in [&"scatter", &"tint_c"]:
		fm.set_shader_parameter(tint, Vector3(float(air[0]), float(air[1]), float(air[2])))
	fm.set_shader_parameter(&"haze_mul", float(atm["haze_mul"]))
	# The street's value-band solve (12.1, both seeds' OVERVIEW) with the dressing on: the exposure of this view.
	view.set_aaa_exposure(float(atm["exposure"]))
	view.add_to_layer(&"props", fv)
	_extras.append(fv)
	_clock_mats.append(fm)
	# The fog-only lights (the 18 city-glow lights and the beam spots) are part of the street's light rig (`_build_dressing`).
	NetrunShaderKit.set_clock(_clock_mats, 0.0, 0.0)


## The street dressing of NA-24 (signs, lamps, glows, washes, beams, lanes, plumes): placed from the derive and the city only, one
## group per reveal tier. Held in `_extras`, so the id pass hides it; its materials join the netrun clock after the fog's.
func _build_dressing() -> void:
	dressing = StreetDressing.build(data.derive, data.city, {}, true)
	view.add_to_layer(&"props", dressing.root)
	_extras.append(dressing.root)
	_clock_mats.append_array(dressing.clock_mats)
	# P2 step 2: the plate's street frontage (facade kits, planned signs, kit props, lamps, crowns) replaces the old signs and shops.
	frontage = StreetR2Builder.build(data.city, data.derive, data.city["layout_seed"])
	view.add_to_layer(&"props", frontage.root)
	_extras.append(frontage.root)
	# the building's binary bits (the dissolve) run on the same clock
	_clock_mats.append(view.building_material())
	NetrunShaderKit.set_clock(_clock_mats, 0.0, 0.0)
	# AAA-2: the street's real coloured local lights (A-022); the emissive ground / wall discs that stood in for them are hidden.
	var sources := dressing.light_sources(data.derive)
	sources["lamps"] = frontage.lamp_lights(float(CityShaderConfigData.shipped().aaa["lights"]["lamp"]["height"]))
	lights = StreetLightRig.build(sources)
	view.add_to_layer(&"props", lights.root)
	_extras.append(lights.root)
	if bool(CityShaderConfigData.shipped().aaa["lights"]["hide_discs"]):
		for g: String in ["lamp_spill", "glow", "wash"]:
			for n: Variant in dressing.nodes.get(g, []):
				(n as Node3D).visible = false


# --- Camera -----------------------------------------------------------------------------------

## Houses nearer to the camera than `depth` (BU) are not drawn (0 = all are): those before a room's window give way. The street stays.
func set_near_cut(depth: float) -> void:
	view.building_material().set_shader_parameter(&"near_cut", depth)
	for m in _house_part_mats():
		m.set_shader_parameter(&"near_cut", depth)


## Nothing of a house (a neighbour's corner strip, a pipe) stands inside room `id` while the camera goes there ("" = off).
func keep_clear(id: String) -> void:
	var on := _room_slot.has(id)
	for m in _house_part_mats():
		m.set_shader_parameter(&"clear_box", _win_boxes[_room_slot[id]] if on else Vector4())
		m.set_shader_parameter(&"clear_z", _win_zs[_room_slot[id]] if on else Vector2())


var _part_mats: Array[ShaderMaterial] = []


## The materials of the strips, pipes and props that hang on the street's houses (found once the frontage stands).
func _house_part_mats() -> Array[ShaderMaterial]:
	if _part_mats.is_empty() and frontage != null and frontage.root != null:
		var seen := {}
		for n: Node in frontage.root.find_children("*", "GeometryInstance3D", true, false):
			var found: Array[Material] = [(n as GeometryInstance3D).material_override]
			var mesh: Mesh = (n as MeshInstance3D).mesh if n is MeshInstance3D else ((n as MultiMeshInstance3D).multimesh.mesh if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null else null)
			if mesh != null:
				for i in mesh.get_surface_count():
					found.append(mesh.surface_get_material(i))
			if n is MeshInstance3D:
				for i in (n as MeshInstance3D).get_surface_override_material_count():
					found.append((n as MeshInstance3D).get_surface_override_material(i))
			for m in found:
				var sm := m as ShaderMaterial
				if sm != null and sm.shader != null and sm.shader.resource_path == HOUSE_PART_SHADER and not seen.has(sm):
					seen[sm] = true
					_part_mats.append(sm)
	return _part_mats


const HOUSE_PART_SHADER := "res://shaders/street_r2/street_r2_surface.gdshader"


func _apply_pose() -> void:
	# NA-25: the dive starts on the HQ page pose, farther than FAR (3833 BU): the far plane follows the camera.
	NetrunFrustum.apply_render(view.camera, pose, NEAR, maxf(FAR, pose.dist * FAR_PAD))
	_apply_zoom_look()
	pose_changed.emit()


## The zoom-dependent look by `zoom_detail` (0 .. 1 over the camera distance): puddles, fog length, depth haze, room frames, exposure.
func _apply_zoom_look() -> void:
	if _clock_mats.is_empty() or data == null:
		return
	var z: Dictionary = data.derive["decision"]
	var d_ov: float = NetrunPose.from_json(data.derive["overview"]).dist
	var d_dec: float = NetrunPose.from_json(z).dist
	var zd := RevealTiers.zoom_detail(pose.dist, d_ov, d_dec)
	view.set_puddles_sharp(RevealTiers.band(pose.dist, "puddles_sharp"))
	view.environment().volumetric_fog_length = NetrunShaderKit.fog_length_for(pose.dist)
	# The depth haze is calibrated on the far OVERVIEW; the near DECISION frame keeps its facades (`look.haze` = [OVERVIEW, DECISION]).
	var hz: Array = StreetRouteConfigData.shipped().look["haze"]
	var haze := lerpf(float(hz[0]), float(hz[1]), zd)
	if not is_equal_approx(haze, _haze_cur):
		_haze_cur = haze
		view.building_material().set_shader_parameter(&"haze_k", haze)
	# Module 19 (a): the street wash eases from the OVERVIEW's lit lower blocks to the DECISION's (`look.wash_zoom`).
	var wz: Dictionary = StreetRouteConfigData.shipped().look["wash_zoom"]
	_wash_cur = Vector3(lerpf(float(wz["gain"][0]), float(wz["gain"][1]), zd), lerpf(float(wz["floors_lo"][0]), float(wz["floors_lo"][1]), zd),
			lerpf(float(wz["floors_hi"][0]), float(wz["floors_hi"][1]), zd))
	# Module 19 (b): the wet reflections ease from the OVERVIEW's to the DECISION's (`look.post_zoom`).
	var pz: Dictionary = StreetRouteConfigData.shipped().look["post_zoom"]
	for k: String in pz:
		var a: Variant = pz[k][0]
		var c: Variant = pz[k][1]
		if a is Array:
			var va: Vector4 = _uniforms({"v": a})["v"]
			var vc: Vector4 = _uniforms({"v": c})["v"]
			_post_cur[k] = va.lerp(vc, zd)
		else:
			_post_cur[k] = lerpf(float(a), float(c), zd)
	# The value band holds on both framings: the exposure eases from the OVERVIEW solve to the DECISION solve (`look.exposure`).
	var fk: Array = StreetRouteConfigData.shipped().look["frame"]
	for rid: String in _room_mats:
		(_room_mats[rid] as ShaderMaterial).set_shader_parameter(&"frame_k", lerpf(float(fk[0]), float(fk[1]), zd))
	var ex: Array = StreetRouteConfigData.shipped().look["exposure"]
	var expo: float = exposure_override if exposure_override > 0.0 else lerpf(float(ex[0]), float(ex[1]), zd)
	view.set_aaa_exposure(expo)
	_hold_overrides()
	_scale_transparent_emitters(expo)


## AAA-2: the transparent emitters (beam shafts, plumes, sign flickers: drawn after the post's screen copy, so the chain does not
## see them) take the exposure themselves, as the Environment tonemap exposure used to scale them.
func _scale_transparent_emitters(expo: float) -> void:
	for m: Variant in _clock_mats:
		var sm := m as ShaderMaterial
		if sm == null or sm.shader == null:
			continue
		var path: String = sm.shader.resource_path
		if path.ends_with("dress_neon.gdshader") or path.ends_with("beam_shaft.gdshader"):
			sm.set_shader_parameter(&"emission_multiplier", expo)
		elif path.ends_with("dress_plume.gdshader"):
			sm.set_shader_parameter(&"emit", float(DressingConfigData.shipped().plume["emit"]) * expo)


## Puts the camera on `p` at once (no move).
func set_pose(p: NetrunPose) -> void:
	pose = p
	_to = null
	_move_t = 1.0
	_apply_pose()


## Moves the camera to `p` over `seconds` (smoothstep, `dist` in log space: `NetrunPose.mix`). Instant when headless or under
## reduce effects.
func move_to(p: NetrunPose, seconds: float) -> void:
	if _instant() or seconds <= 0.0 or not _built:
		set_pose(p)
		return
	_from = pose
	_to = p
	_move_t = 0.0
	_move_dur = seconds


## True while the camera is moving.
func moving() -> bool:
	return _to != null


## Ends a move at its target (the MotionSkip rule).
func complete_move() -> void:
	if _to != null:
		set_pose(_to)


# --- Id pass ----------------------------------------------------------------------------------

## The id pass of PIPELINE_SPEC 12.0 on or off (`CityView3D.set_id_pass`, the rooms' flat class 5 / room / layer colours, no fog
## volume). A capture reads `view.get_texture()` between the two calls, a frame after `on`.
func set_id_pass(on: bool) -> void:
	view.set_id_pass(on)
	for id: String in _room_mats:
		(_room_mats[id] as ShaderMaterial).set_shader_parameter(&"id_mode", on)
	for n in _extras:
		if is_instance_valid(n):
			n.visible = not on
	_tex.material = null if on else _grade


## The depth pass of PIPELINE_SPEC 12.0 on or off: a full-screen quad writing the linear camera depth in BU x 100 as 16 bits (R =
## high byte, G = low byte). Use it between `set_id_pass(true)` and `set_id_pass(false)` (the id pass hides the fog and the dressing),
## a few frames before reading `view.get_texture()`; `tools/city/png16.gd` packs the result into `depth.png`.
func set_depth_pass(on: bool) -> void:
	if on == (_depth_quad != null):
		return
	if on:
		_depth_quad = IdCapture.make_depth_quad()
		view.camera.add_child(_depth_quad)
	else:
		_depth_quad.queue_free()
		_depth_quad = null


# --- Occlusion --------------------------------------------------------------------------------

## Sets the 7.1 occlusion of a pose record (`rec["occlusion"]["buildings"]`: bid, cut_height, opacity): each listed building eases
## to its cut and ghost, every other one back to its full height over `occlusion.ease_s` (0 under reduce effects / headless).
func set_occlusion(rec: Dictionary) -> void:
	var rows: Array = (rec["occlusion"] as Dictionary)["buildings"]
	var tgt: Dictionary = {}
	for r: Dictionary in rows:
		var bid := String(r["bid"])
		if not _prism_geom.has(bid) or _route_bids.has(bid):
			continue
		tgt[bid] = [float(r["cut_height"]), float(r["opacity"])]
	_occ_from = {}
	for bid: String in _occ_cur:
		_occ_from[bid] = _occ_cur[bid]
	for bid: String in tgt:
		if not _occ_from.has(bid):
			_occ_from[bid] = [float(_bid_cut_full[bid]), 1.0]
	_occ_tgt = tgt
	_occ_t = 0.0
	if _instant() or float(NetrunArtConfigData.shipped().occlusion["ease_s"]) <= 0.0:
		_occ_t = 1.0
		_write_occlusion(1.0)


## The eased [cut, opacity] of building `bid` now (full height, opaque when untouched).
func occlusion_of(bid: String) -> Array:
	return _occ_cur.get(bid, [float(_bid_cut_full.get(bid, 0.0)), 1.0])


func _write_occlusion(k: float) -> void:
	var oc: Dictionary = NetrunArtConfigData.shipped().occlusion
	var edge := float(oc["edge"])
	var keys: Array = _occ_from.keys()
	for bid: String in _occ_tgt:
		if not keys.has(bid):
			keys.append(bid)
	var cur: Dictionary = {}
	for bid: String in keys:
		var top: float = _bid_cut_full[bid]
		var f: Array = _occ_from.get(bid, [top, 1.0])
		var t: Array = _occ_tgt.get(bid, [top, 1.0])
		var cut := lerpf(float(f[0]), float(t[0]), k)
		var op := lerpf(float(f[1]), float(t[1]), k)
		var untouched: bool = cut >= top - 0.0001 and op >= 0.9999
		for g: Array in _prism_geom[bid]:
			var h: float = g[2]
			var rel: float = cut - float(g[1])
			var w := 0.0 if untouched else NetrunInstancePack.pack(h, rel, op, edge if op < 0.9999 else 0.0, 0.0)
			view.set_prism_w(int(g[0]), w)
		if not untouched:
			cur[bid] = [cut, op]
	_occ_cur = cur
	if k >= 1.0:
		_occ_from = cur.duplicate()


# --- Rooms ------------------------------------------------------------------------------------

## Brightens (or dims) room `id`: `1` the idle look, the config `energy_lit` the options / the hovered branch.
func set_room_energy(id: String, energy: float) -> void:
	var m: ShaderMaterial = _room_mats.get(id)
	if m != null:
		m.set_shader_parameter(&"energy", energy)


## Room `id` stands in the light of a walked room (lime) by `k` (0 = its kind's own light, 1 = lime).
func set_room_walked(id: String, k: float) -> void:
	var m: ShaderMaterial = _room_mats.get(id)
	if m != null:
		m.set_shader_parameter(&"walked_k", k)


## The kind of room that is fought in: its door is the lock, and opens when the fight is won.
const FIGHT_KIND := "router"


## The door of fight room `id` stands open by `k` (0 = shut, 1 = both leaves in the wall, the store behind in the light).
func set_room_door(id: String, k: float) -> void:
	var m: ShaderMaterial = _room_mats.get(id)
	if m != null and String(data.rooms()[id]["kind"]) == FIGHT_KIND:
		m.set_shader_parameter(&"door_open", clampf(k, 0.0, 1.0) * float(StreetRouteConfigData.shipped().rooms["door_gap"]))


## Room `id` gives up `k` of its colour (a fight's papers and ring carry the colour then).
func set_room_drain(id: String, k: float) -> void:
	var m: ShaderMaterial = _room_mats.get(id)
	if m != null:
		m.set_shader_parameter(&"drain", k)


## How far the door of room `id` stands open (0..1).
func room_door_of(id: String) -> float:
	var m: ShaderMaterial = _room_mats.get(id)
	var at: Variant = m.get_shader_parameter(&"door_open") if m != null else null
	return float(at) / float(StreetRouteConfigData.shipped().rooms["door_gap"]) if at != null else 0.0


## How far room `id` stands in the walked rooms' light (0..1).
func room_walked_of(id: String) -> float:
	var m: ShaderMaterial = _room_mats.get(id)
	return float(m.get_shader_parameter(&"walked_k")) if m != null and m.get_shader_parameter(&"walked_k") != null else 0.0


## The share of room `id`'s props still drawn (1 = all): a camera going in takes them out of its way at the end.
func set_room_props(id: String, k: float) -> void:
	var m: ShaderMaterial = _room_mats.get(id)
	if m != null:
		m.set_shader_parameter(&"props_k", k)


static func _light_color(rgb: Array) -> Color:
	return Color(float(rgb[0]), float(rgb[1]), float(rgb[2]))


## The room mesh of node `id` (null when it could not be drawn).
func room_mesh(id: String) -> MeshInstance3D:
	return _rooms.get(id)


## Room `id` without its props and details (`bare`), or whole again.
func set_room_bare(id: String, bare: bool) -> void:
	var m: MeshInstance3D = _rooms.get(id)
	if m == null:
		return
	if not bare:
		m.mesh = _whole.get(id, m.mesh)
		return
	_whole[id] = m.mesh
	var cfg: Dictionary = StreetRouteConfigData.shipped().rooms
	var room: Dictionary = data.rooms()[id]
	var kind := String(room["kind"])
	var elite := false
	for n: Dictionary in data.run_graph["nodes"]:
		elite = elite or String(n["id"]) == id and bool(n["elite"])
	m.mesh = StreetRoomKit.build_mesh(room, kind, elite, _light_color(cfg["elite"] if elite and kind == "router" else cfg["colors"][kind]), cfg, true)


var _whole: Dictionary = {}  # node id -> the mesh with everything in it, while the room is bare


## The node ids that have a drawn room.
func room_ids() -> Array:
	var out: Array = _rooms.keys()
	IdSort.sort_ids(out)
	return out


# --- Projection -------------------------------------------------------------------------------

## The screen px (in this control) of plan point `p` ([x, y, z], z above ground) under the displayed pose; `Vector2(INF, INF)` behind
## the camera. The pose's 1920 x 1080 reference frame scaled to the width (keep-width projection).
func to_screen(p: Array, at: NetrunPose = null) -> Vector2:
	var ps: NetrunPose = pose if at == null else at
	var q: Array = ps.proj(p)
	if q.is_empty():
		return Vector2(INF, INF)
	var rg := _rig_cfg()
	var k := size.x / float(rg["ref_w"])
	return Vector2(size.x * 0.5 + (float(q[0]) - float(rg["ref_w"]) * 0.5) * k, size.y * 0.5 + (float(q[1]) - float(rg["ref_h"]) * 0.5) * k)


## The four front corners of room `id` in screen px (empty when one is behind the camera).
func room_corners_px(id: String, at: NetrunPose = null) -> PackedVector2Array:
	var out := PackedVector2Array()
	var room: Dictionary = data.rooms().get(id, {})
	if room.is_empty():
		return out
	var gz := float(room.get("ground_z", 0.0))
	for q: Array in room["front"]:
		var s := to_screen([q[0], q[1], float(q[2]) + gz], at)
		if not s.is_finite():
			return PackedVector2Array()
		out.append(s)
	return out


## The bounding box of room `id`'s front in screen px (empty Rect2 when not in front of the camera).
func room_box_px(id: String, at: NetrunPose = null) -> Rect2:
	var pts := room_corners_px(id, at)
	if pts.is_empty():
		return Rect2()
	var r := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		r = r.expand(p)
	return r


# --- Frame loop -------------------------------------------------------------------------------

## The always-alive loops' clock (s).
func anim_t() -> float:
	return _anim_t


## NA-ID: holds the loops' clock at `t` (on) or lets it run on from `t` (off); the id capture freezes it around a frame.
func freeze_anim(on: bool, t: float) -> void:
	_anim_frozen = on
	_anim_t = t
	if not _clock_mats.is_empty():
		NetrunShaderKit.set_clock(_clock_mats, _anim_t, 0.0)


func _process(delta: float) -> void:
	if view == null:
		return
	if Vector2i(view.size) != render_px():
		_resize_view()
	if not _clock_mats.is_empty() and not _anim_frozen:
		# The always-alive loops (T = loop_s): the clock of the dressing, lanes, beams and fog.
		_anim_t = fposmod(_anim_t + delta, float(CityShaderConfigData.shipped().streak["loop_s"]))
		NetrunShaderKit.set_clock(_clock_mats, _anim_t, 0.0)
	if _to != null:
		_move_t = minf(1.0, _move_t + delta / maxf(_move_dur, 0.001))
		if _move_t >= 1.0:
			set_pose(_to)
		else:
			pose = _from.mix(_to, NetrunCameraRig.ease(_move_t))
			_apply_pose()
	if _occ_t < 1.0:
		var ease_s := float(NetrunArtConfigData.shipped().occlusion["ease_s"])
		_occ_t = minf(1.0, _occ_t + delta / maxf(ease_s, 0.001))
		_write_occlusion(NetrunCameraRig.ease(_occ_t) if _occ_t < 1.0 else 1.0)
	_hold_overrides()
