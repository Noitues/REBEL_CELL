class_name CityLifeMatte
extends RefCounted
## LIFE2: the occluders of the motion overlay. The overlay (CityView3D.set_life_overlay) draws only the moving lights, with no
## depth from the held city picture, so a car behind a building would show through it. The matte is a black, depth-writing copy of
## the static city's solids (buildings and landmarks inside the camera's frustum) on the overlay's render layer: a RenderingServer
## instance per node (no scene nodes) that shares the node's mesh, with the building shader turned black (its own vertex and
## discard code, so a building the street clears or flattens is cleared in the matte too) or a plain black material. Black adds
## nothing to the overlay's additive composite; it only hides what is behind it.

## The static layers whose solids occlude.
const LAYERS: Array[StringName] = [&"buildings", &"landmarks"]

## LIFE3: the facade life. The matte keeps the building shader's own emission (the lit windows, the neon trim, the signs) and
## drives each lit window (its hue at full value, weighted by how lit it is) by its own slow pulse, a share of them flicker off in bursts and a share shift colour: the held picture
## is frozen, this is the part of the wall that moves. Dark wall (emission under `life_lit_min`) stays black. A window's cell is
## fixed in world space, so a window keeps its rhythm; reduce effects freeze rc_time (a held glow, no flicker).
const FACADE_CODE := """uniform float life_gain = 0.6;
uniform float life_lit_min = 0.22;
uniform float life_flicker_share = 0.2;
uniform float life_hue_share = 0.15;
vec3 life_facade(vec3 em, vec3 w, float time) {
	float lum = dot(em, vec3(0.299, 0.587, 0.114));
	if (lum < life_lit_min) {
		return vec3(0.0);
	}
	// the window's own hue at full value (the board dims and blurs the picture, so a dim glow would vanish), weighted by how lit it is
	vec3 hue = em / max(max(em.r, max(em.g, em.b)), 0.0001);
	float lit = smoothstep(life_lit_min, life_lit_min * 4.0, lum);
	vec3 cell = floor(vec3(w.x / 1.6, w.y / 1.9, w.z / 1.6));
	float h = fract(sin(dot(cell, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	float h2 = fract(h * 7.13 + 0.31);
	float t = rc_time(time);
	float pulse = 0.5 + 0.5 * sin(t * (0.7 + 2.3 * h2) + h * 6.2831853);
	float burst = step(1.0 - life_flicker_share, h) * step(0.55, fract(t * (1.3 + 2.5 * h2) + h * 9.0));
	vec3 col = mix(hue, hue.gbr, step(1.0 - life_hue_share, h2) * pulse);
	return col * lit * life_gain * (0.05 + 0.95 * pulse) * (1.0 - 0.9 * burst);
}
"""

## The camera transform the matte was built for.
var built_at: Transform3D = Transform3D()
var _instances: Array[RID] = []
var _black: StandardMaterial3D = null
var _building: ShaderMaterial = null


## The matte's shader source from the building shader's: black, unshaded, no light function; its fragment's end writes black.
static func matte_code(code: String) -> String:
	var rm := RegEx.create_from_string("render_mode[^;]*;")
	var out := rm.sub(code, "render_mode cull_disabled, unshaded;")
	var li := out.find("void light()")
	if li >= 0:
		var end := _close_of(out, out.find("{", li))
		out = out.substr(0, li) + out.substr(end + 1)
	var fi := out.find("void fragment()")
	if fi >= 0:
		var fend := _close_of(out, out.find("{", fi))
		out = out.substr(0, fend) + "\tALBEDO = life_facade(EMISSION, v_world, TIME);\n\tEMISSION = vec3(0.0);\n" + out.substr(fend)
		out = out.substr(0, fi) + FACADE_CODE + out.substr(fi)
	return out


## Index of the brace closing the one opened at `open` in `s` (the last character when none closes).
static func _close_of(s: String, open: int) -> int:
	var depth := 0
	for i in range(open, s.length()):
		var ch := s[i]
		if ch == "{":
			depth += 1
		elif ch == "}":
			depth -= 1
			if depth == 0:
				return i
	return s.length() - 1


## The black copy of the shader material `src`: the matte shader and the same parameters.
static func matte_material(src: ShaderMaterial) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = matte_code(src.shader.code)
	m.shader = sh
	for u: Dictionary in src.shader.get_shader_uniform_list():
		var n: StringName = u["name"]
		m.set_shader_parameter(n, src.get_shader_parameter(n))
	var cfg: CityConfig = CityView3D.CONFIG
	m.set_shader_parameter(&"life_gain", cfg.life_facade_gain)
	m.set_shader_parameter(&"life_lit_min", cfg.life_facade_lit_min)
	m.set_shader_parameter(&"life_flicker_share",cfg.life_facade_flicker_share)
	m.set_shader_parameter(&"life_hue_share", cfg.life_facade_hue_share)
	return m


## The frustum planes of `cam` with every normal pointing out of the frustum (a point over a plane is outside it): the engine's
## orientation is read off a point inside the frustum, on the camera's axis.
static func outward_planes(cam: Camera3D) -> Array[Plane]:
	var planes: Array[Plane] = cam.get_frustum()
	var inside: Vector3 = cam.global_position - cam.global_basis.z * (cam.near + (cam.far - cam.near) * 0.1)
	var out: Array[Plane] = []
	for p: Plane in planes:
		out.append(Plane(-p.normal, -p.d) if p.distance_to(inside) > 0.0 else p)
	return out


## True when the world box `box` is at least partly inside the frustum `planes` (Camera3D.get_frustum).
static func in_frustum(box: AABB, planes: Array[Plane]) -> bool:
	for p: Plane in planes:
		# the box's corner deepest inside this plane's half space: over the plane means the whole box is outside
		var near := Vector3(box.position.x + (box.size.x if p.normal.x < 0.0 else 0.0), box.position.y + (box.size.y if p.normal.y < 0.0 else 0.0),
			box.position.z + (box.size.z if p.normal.z < 0.0 else 0.0))
		if p.is_point_over(near):
			return false
	return true


## Number of matte instances.
func count() -> int:
	return _instances.size()


## Builds the matte for `view`'s solids that the camera sees, on render layer `bit` (1 to 20). Returns the instance count.
func build(view: CityView3D, cam: Camera3D, bit: int) -> int:
	clear()
	if cam == null or not cam.is_inside_tree():
		return 0
	built_at = cam.global_transform
	var scenario: RID = view.find_world_3d().scenario
	var planes: Array[Plane] = outward_planes(cam)
	_black = StandardMaterial3D.new()
	_black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_black.albedo_color = Color.BLACK
	_black.cull_mode = BaseMaterial3D.CULL_DISABLED
	var bm := view.building_material()
	if bm != null and bm.shader != null:
		_building = matte_material(bm)
	for ln: StringName in LAYERS:
		var holder := view.layer(ln)
		if holder != null:
			_add_tree(holder, scenario, planes, bit, bm)
	return _instances.size()


func _add_tree(n: Node, scenario: RID, planes: Array[Plane], bit: int, bm: ShaderMaterial) -> void:
	if n is Node3D and not (n as Node3D).visible:
		return
	if n is MeshInstance3D or n is MultiMeshInstance3D:
		var gi := n as GeometryInstance3D
		var base := RID()
		var mat: Material = _black
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			var mi := n as MeshInstance3D
			base = mi.mesh.get_rid()
			if _building != null and mi.get_active_material(0) == bm:
				mat = _building
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
			var mm := n as MultiMeshInstance3D
			base = mm.multimesh.get_rid()
			if _building != null and (mm.material_override == bm or (mm.multimesh.mesh != null and mm.multimesh.mesh.surface_get_material(0) == bm)):
				mat = _building
		var box: AABB = gi.global_transform * gi.get_aabb()
		if base.is_valid() and in_frustum(box, planes):
			var inst := RenderingServer.instance_create2(base, scenario)
			RenderingServer.instance_set_transform(inst, gi.global_transform)
			RenderingServer.instance_set_layer_mask(inst, 1 << (bit - 1))
			RenderingServer.instance_geometry_set_material_override(inst, mat.get_rid())
			RenderingServer.instance_geometry_set_cast_shadows_setting(inst, RenderingServer.SHADOW_CASTING_SETTING_OFF)
			_instances.append(inst)
	for c: Node in n.get_children():
		_add_tree(c, scenario, planes, bit, bm)


## Frees every matte instance.
func clear() -> void:
	for r: RID in _instances:
		RenderingServer.free_rid(r)
	_instances.clear()
	_black = null
	_building = null
