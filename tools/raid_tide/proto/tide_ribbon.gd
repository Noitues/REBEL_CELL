class_name TideRibbon
extends Node3D
## P3 prototype: one tide beam laid on the street in the 3D city as an emissive ribbon (shaders/raid/tide_ribbon*.gdshader). Two passes share one mesh: the solid pass is
## depth tested (buildings hide it) and the ghost pass has no depth test at `ribbon_ghost_alpha` (the beam seen through the city). A view: it holds no game state.

const SHADER := preload("res://shaders/raid/tide_ribbon.gdshader")
const SHADER_GHOST := preload("res://shaders/raid/tide_ribbon_ghost.gdshader")
const PATTERN := {"D": 0, "N": 1, "E": 2}
## The render priority of the ghost pass and of the solid pass over it.
const PRIO_GHOST := 10
const PRIO_SOLID := 11
## The longest a mitred joint may stretch (x the half width) before it is cut off flat.
const MITRE_LIMIT := 2.5

var _mats: Array[ShaderMaterial] = []
var _length: float = 0.0


## Builds the ribbon along `pts` (world points on the ground, lifted by `ribbon_lift_bu`) for beam type `type`.
func build(pts: PackedVector3Array, type: String) -> void:
	var lk := TideFx.look()
	var mesh := strip_mesh(pts, lk.ribbon_glow_bu, lk.ribbon_lift_bu)
	_length = TideFx.path_len(pts)
	var col := TideFx.type_color(type)
	for ghost in [true, false]:
		var m := ShaderMaterial.new()
		m.shader = SHADER_GHOST if ghost else SHADER
		m.render_priority = PRIO_GHOST if ghost else PRIO_SOLID
		m.set_shader_parameter(&"beam_col", Vector3(col.r, col.g, col.b))
		m.set_shader_parameter(&"pattern", int(PATTERN.get(type, 0)))
		m.set_shader_parameter(&"gain", lk.ribbon_e_gain if type == "E" else 1.0)
		m.set_shader_parameter(&"core_bu", lk.ribbon_core_bu)
		m.set_shader_parameter(&"casing_bu", lk.ribbon_casing_bu)
		m.set_shader_parameter(&"glow_bu", lk.ribbon_glow_bu)
		m.set_shader_parameter(&"period_bu", lk.ribbon_period_bu)
		m.set_shader_parameter(&"wake_bu", lk.daemon_wake_bu)
		m.set_shader_parameter(&"wake_head", lk.ribbon_wake_head)
		m.set_shader_parameter(&"wake_tail", lk.ribbon_wake_tail)
		m.set_shader_parameter(&"tele_alpha", lk.ribbon_telegraph_alpha)
		m.set_shader_parameter(&"emit", lk.ribbon_emit)
		m.set_shader_parameter(&"glow_emit", lk.ribbon_glow_emit)
		m.set_shader_parameter(&"ghost_alpha", lk.ribbon_ghost_alpha)
		m.set_shader_parameter(&"hot_core", lk.ribbon_hot_core)
		m.set_shader_parameter(&"ink_under_bu", lk.ribbon_ink_under_bu)
		m.set_shader_parameter(&"halo_gain", lk.ribbon_halo_gain)
		m.set_shader_parameter(&"hot_width", lk.ribbon_hot_width)
		m.set_shader_parameter(&"base_lit_d", lk.ribbon_base_lit_d)
		m.set_shader_parameter(&"base_lit", lk.ribbon_base_lit)
		m.set_shader_parameter(&"link_ring", lk.ribbon_link_ring)
		m.set_shader_parameter(&"rung_gain", lk.ribbon_rung_gain)
		var mi := MeshInstance3D.new()
		mi.name = "Ghost" if ghost else "Solid"
		mi.mesh = mesh
		mi.material_override = m
		if OS.get_environment("RIBBON_DBG") != "":
			var sm := StandardMaterial3D.new()
			sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			sm.albedo_color = Color(1, 0, 0)
			sm.no_depth_test = true
			mi.material_override = sm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.layers = 1 << (CityView3D.WORLD_LAYER - 1)
		mi.extra_cull_margin = 4096.0
		add_child(mi)
		_mats.append(m)


## The lit length (BU) from the start (the head's distance along the route) and the pattern's scroll (BU).
func set_state(s_head: float, scroll: float) -> void:
	for m in _mats:
		m.set_shader_parameter(&"s_head", s_head)
		m.set_shader_parameter(&"scroll", scroll)


## The ribbon's total length (BU).
func length() -> float:
	return _length


## A strip along `pts`: one quad per segment (a corner never spikes), each end that meets another segment extended by `half_w` so the corner has no gap;
## UV.x = distance along (BU), UV.y = -1..1 across `half_w`.
static func strip_mesh(pts: PackedVector3Array, half_w: float, lift: float) -> ArrayMesh:
	# One continuous strip: a shared vertex pair at every point, offset along the mitre of the two adjoining segments (length clamped), so the joints neither gap nor overlap
	# (no stacked alpha) and the whole ribbon is a single triangle strip drawn in one pass.
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var p: Array[Vector3] = []
	for q in pts:
		if p.is_empty() or Vector2(q.x - p[p.size() - 1].x, q.z - p[p.size() - 1].z).length() > 0.0001:
			p.append(q)
	if p.size() < 2:
		return ArrayMesh.new()
	var dirs: Array[Vector3] = []
	for i in range(p.size() - 1):
		var d := p[i + 1] - p[i]
		d.y = 0.0
		dirs.append(d.normalized())
	var run := 0.0
	for i in p.size():
		var n0 := Vector3(-dirs[maxi(i - 1, 0)].z, 0.0, dirs[maxi(i - 1, 0)].x)
		var n1 := Vector3(-dirs[mini(i, dirs.size() - 1)].z, 0.0, dirs[mini(i, dirs.size() - 1)].x)
		var m := (n0 + n1)
		m = m.normalized() if m.length() > 0.0001 else n0
		var k := clampf(1.0 / maxf(m.dot(n0), 0.0001), 1.0, MITRE_LIMIT)
		if i > 0:
			run += p[i - 1].distance_to(p[i])
		var c := p[i] + Vector3(0.0, lift, 0.0)
		verts.append(c + m * half_w * k)
		verts.append(c - m * half_w * k)
		uvs.append(Vector2(run, 1.0))
		uvs.append(Vector2(run, -1.0))
		if i > 0:
			var j := (i - 1) * 2
			idx.append_array(PackedInt32Array([j, j + 1, j + 2, j + 1, j + 3, j + 2]))
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	if verts.size() >= 4:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh
