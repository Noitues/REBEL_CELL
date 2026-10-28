class_name TideRibbon
extends Node3D
## P3 prototype: one tide beam laid on the street in the 3D city (shaders/raid/tide_ribbon*.gdshader). G1 round 9: the plates' beam, a braided double helix. Two thin hot strands twist
## round one centreline (offset +-amp * sin(2 PI s / period + {0, PI}) along the path's normal, s = the arc length, so the phase never resets at a corner), a white bead where the strands
## cross (sin = 0) and a soft halo strip under them; no dark fill, no caps, arrows or chevrons. Every corner is a round fillet arc and the braid flows through it. Two passes share one
## mesh: the solid pass is depth tested (buildings hide it), the ghost pass has no depth test at `ribbon_ghost_alpha` (the beam seen through the city). A view: it holds no game state.

const SHADER := preload("res://shaders/raid/tide_ribbon.gdshader")
const SHADER_GHOST := preload("res://shaders/raid/tide_ribbon_ghost.gdshader")
## The render priority of the ghost pass and of the solid pass over it.
const PRIO_GHOST := 10
const PRIO_SOLID := 11
## The arc length between the samples of the mesh (BU) and of a fillet arc.
const STEP_BU := 0.5
const ARC_STEP_BU := 0.25
## A fillet never turns tighter than this angle (rad) from a U-turn.
const MAX_TURN := PI - 0.05
## The beam's two ends taper to a point over this many BU.
const TAPER_BU := 4.0
## xz tolerance (BU) under which a point is collinear with its neighbours.
const COLLINEAR_BU := 0.05

var _mats: Array[ShaderMaterial] = []
var _length: float = 0.0


## Builds the beam along `pts` (world points on the ground, lifted by `ribbon_lift_bu`) for beam type `type`.
func build(pts: PackedVector3Array, type: String) -> void:
	var lk := TideFx.look()
	var mesh := braid_mesh(pts, lk)
	_length = TideFx.path_len(fillet(corners_of(pts), lk.ribbon_fillet_bu, 2))
	var col := TideFx.type_color(type)
	for ghost in [true, false]:
		var m := ShaderMaterial.new()
		m.shader = SHADER_GHOST if ghost else SHADER
		m.render_priority = PRIO_GHOST if ghost else PRIO_SOLID
		m.set_shader_parameter(&"beam_col", Vector3(col.r, col.g, col.b))
		m.set_shader_parameter(&"gain", lk.ribbon_e_gain if type == "E" else 1.0)
		m.set_shader_parameter(&"period_bu", lk.ribbon_helix_period_bu)
		m.set_shader_parameter(&"bead_bu", lk.ribbon_bead_bu)
		m.set_shader_parameter(&"wake_bu", lk.daemon_wake_bu)
		m.set_shader_parameter(&"wake_head", lk.ribbon_wake_head)
		m.set_shader_parameter(&"wake_tail", lk.ribbon_wake_tail)
		m.set_shader_parameter(&"tele_alpha", lk.ribbon_telegraph_alpha)
		m.set_shader_parameter(&"emit", lk.ribbon_emit)
		m.set_shader_parameter(&"glow_emit", lk.ribbon_glow_emit)
		m.set_shader_parameter(&"ghost_alpha", lk.ribbon_ghost_alpha)
		m.set_shader_parameter(&"hot_core", lk.ribbon_hot_core)
		m.set_shader_parameter(&"halo_gain", lk.ribbon_halo_gain)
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


## `pts` without repeated points and without the points that lie on the straight line between their neighbours (xz), the y of the kept ones untouched.
static func corners_of(pts: PackedVector3Array) -> PackedVector3Array:
	var p := corners_of_with_y(pts)
	if p.size() < 3:
		return p
	var out := PackedVector3Array([p[0]])
	for i in range(1, p.size() - 1):
		var a := Vector2(p[i].x - out[out.size() - 1].x, p[i].z - out[out.size() - 1].z)
		var b := Vector2(p[i + 1].x - p[i].x, p[i + 1].z - p[i].z)
		if absf(a.normalized().cross(b.normalized())) * minf(a.length(), b.length()) > COLLINEAR_BU:
			out.append(p[i])
	out.append(p[p.size() - 1])
	return out


## `pts` deduplicated by xz, every point kept (the terrain's y at each).
static func corners_of_with_y(pts: PackedVector3Array) -> PackedVector3Array:
	var p := PackedVector3Array()
	for q in pts:
		if p.is_empty() or Vector2(q.x - p[p.size() - 1].x, q.z - p[p.size() - 1].z).length() > 0.0001:
			p.append(q)
	return p


## `corners` with every inner corner replaced by a round arc of radius up to `radius` BU (clamped so its tangent length is at most half the shorter adjacent segment), the arc
## sampled with `arc_samples` inner points (< 0: one every ARC_STEP_BU). The y of an arc runs from its first to its last tangent point. Pure.
static func fillet(corners: PackedVector3Array, radius: float, arc_samples: int) -> PackedVector3Array:
	if corners.size() < 3 or radius <= 0.0:
		return corners
	var out := PackedVector3Array([corners[0]])
	for i in range(1, corners.size() - 1):
		var p := corners[i]
		var a := corners[i - 1]
		var b := corners[i + 1]
		var d0 := Vector2(p.x - a.x, p.z - a.z)
		var d1 := Vector2(b.x - p.x, b.z - p.z)
		var len0 := d0.length()
		var len1 := d1.length()
		d0 /= len0
		d1 /= len1
		var theta := minf(acos(clampf(d0.dot(d1), -1.0, 1.0)), MAX_TURN)
		if theta < 0.01:
			out.append(p)
			continue
		var half_tan := tan(theta * 0.5)
		var t := minf(radius * half_tan, 0.5 * minf(len0, len1))
		var r := t / half_tan
		var t0 := Vector2(p.x, p.z) - d0 * t
		var t1 := Vector2(p.x, p.z) + d1 * t
		var y0 := lerpf(a.y, p.y, (len0 - t) / len0)
		var y1 := lerpf(p.y, b.y, t / len1)
		var bis := (d1 - d0).normalized()
		var centre := Vector2(p.x, p.z) + bis * (r / cos(theta * 0.5))
		var a0 := (t0 - centre).angle()
		var da := wrapf((t1 - centre).angle() - a0, -PI, PI)
		var n := arc_samples if arc_samples >= 0 else maxi(1, int(ceil(absf(da) * r / ARC_STEP_BU)))
		out.append(Vector3(t0.x, y0, t0.y))
		for k in range(1, n + 1):
			var f := float(k) / float(n + 1)
			var ang := a0 + da * f
			out.append(Vector3(centre.x + cos(ang) * r, lerpf(y0, y1, f), centre.y + sin(ang) * r))
		out.append(Vector3(t1.x, y1, t1.y))
	out.append(corners[corners.size() - 1])
	return out


## `pts` resampled every `step` BU of arc length (xz), the last point kept: {"pts": PackedVector3Array, "s": PackedFloat32Array (arc length of each)}.
static func resample(pts: PackedVector3Array, step: float) -> Dictionary:
	var out := PackedVector3Array()
	var ss := PackedFloat32Array()
	if pts.size() < 2:
		return {"pts": out, "s": ss}
	var total := 0.0
	for i in range(1, pts.size()):
		total += Vector2(pts[i].x - pts[i - 1].x, pts[i].z - pts[i - 1].z).length()
	var n := maxi(1, int(ceil(total / step)))
	var seg := 1
	var run := 0.0
	var seg_len := Vector2(pts[1].x - pts[0].x, pts[1].z - pts[0].z).length()
	for k in range(n + 1):
		var s := total * float(k) / float(n)
		while seg < pts.size() - 1 and run + seg_len < s:
			run += seg_len
			seg += 1
			seg_len = Vector2(pts[seg].x - pts[seg - 1].x, pts[seg].z - pts[seg - 1].z).length()
		var f := clampf((s - run) / maxf(seg_len, 0.0001), 0.0, 1.0)
		out.append(pts[seg - 1].lerp(pts[seg], f))
		ss.append(s)
	return {"pts": out, "s": ss}


## The nearest point of polyline `pl` (xz) to `q`: {"y": its height, "d": the 3D distance along `pl` to it}; `cum` = the running 3D length at each vertex.
static func project(pl: PackedVector3Array, cum: PackedFloat32Array, q: Vector3) -> Dictionary:
	var best := INF
	var by := q.y
	var bd := 0.0
	for i in range(1, pl.size()):
		var a := Vector2(pl[i - 1].x, pl[i - 1].z)
		var ab := Vector2(pl[i].x, pl[i].z) - a
		var l2 := maxf(ab.length_squared(), 0.000001)
		var f := clampf((Vector2(q.x, q.z) - a).dot(ab) / l2, 0.0, 1.0)
		var d := (a + ab * f).distance_to(Vector2(q.x, q.z))
		if d < best:
			best = d
			by = lerpf(pl[i - 1].y, pl[i].y, f)
			bd = cum[i - 1] + (cum[i] - cum[i - 1]) * f
	return {"y": by, "d": bd}


static func _cum(pl: PackedVector3Array) -> PackedFloat32Array:
	var c := PackedFloat32Array([0.0])
	for i in range(1, pl.size()):
		c.append(c[i - 1] + pl[i - 1].distance_to(pl[i]))
	return c


## The strand offset (BU) at arc length `s` of a path `total` BU long: amp * sin(2 PI s / period + phase), faded in and out over half a period at the two ends so the braid starts and
## ends on the centreline.
static func strand_offset(s: float, total: float, amp: float, period: float, phase: float) -> float:
	var ramp := clampf(s / (0.5 * period), 0.0, 1.0) * clampf((total - s) / (0.5 * period), 0.0, 1.0)
	return amp * smoothstep(0.0, 1.0, ramp) * sin(TAU * s / period + phase)


## The width share (0..1) at arc length `s` of a path `total` BU long: the two ends taper to a point over TAPER_BU.
static func taper(s: float, total: float) -> float:
	return smoothstep(0.0, 1.0, clampf(minf(s, total - s) / TAPER_BU, 0.0, 1.0))


## The braided beam mesh along `pts` (dense world points on the ground): three surfaces, the halo strip (COLOR.g = 0) and the two strands (COLOR.g = 1), each a continuous triangle
## strip with a shared vertex pair at every sample. UV.x = the route distance (BU) of the sample along the head's polyline (the coarse fillet, so the lit head and the dashes follow the head
## icon), UV.y = -1..1 across; COLOR.r = sin of the strand's phase (the beads sit where it is 0).
static func braid_mesh(pts: PackedVector3Array, lk: TideLookData) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var corners := corners_of(pts)
	if corners.size() < 2:
		return mesh
	var fine := resample(fillet(corners, lk.ribbon_fillet_bu, -1), STEP_BU)
	var fp: PackedVector3Array = fine["pts"]
	var fs: PackedFloat32Array = fine["s"]
	if fp.size() < 2:
		return mesh
	var ground := corners_of_with_y(pts)
	var ground_cum := _cum(ground)
	var coarse := fillet(corners, lk.ribbon_fillet_bu, 2)
	var coarse_cum := _cum(coarse)
	var total: float = fs[fs.size() - 1]
	var n := fp.size()
	var tang: Array[Vector3] = []
	var us := PackedFloat32Array()
	var ys := PackedFloat32Array()
	var last_u := 0.0
	for i in n:
		var a := fp[maxi(i - 1, 0)]
		var b := fp[mini(i + 1, n - 1)]
		var t := Vector3(b.x - a.x, 0.0, b.z - a.z)
		tang.append(t.normalized() if t.length() > 0.0001 else Vector3.RIGHT)
		last_u = maxf(last_u, float(project(coarse, coarse_cum, fp[i])["d"]))
		us.append(last_u)
		ys.append(float(project(ground, ground_cum, fp[i])["y"]))
	var lift := lk.ribbon_lift_bu
	var halo := func(i: int, side: float) -> Array:
		var nrm := Vector3(-tang[i].z, 0.0, tang[i].x)
		var c := Vector3(fp[i].x, ys[i] + lift, fp[i].z)
		return [c + nrm * side * lk.ribbon_glow_bu * taper(fs[i], total), Vector2(us[i], side), Color(0.0, 0.0, 0.0, 1.0)]
	_strip(mesh, n, halo)
	for ph in [0.0, PI]:
		var strand := func(i: int, side: float) -> Array:
			var nrm := Vector3(-tang[i].z, 0.0, tang[i].x)
			var off := strand_offset(fs[i], total, lk.ribbon_helix_amp_bu, lk.ribbon_helix_period_bu, ph)
			var c := Vector3(fp[i].x, ys[i] + lift, fp[i].z) + nrm * off
			var sn := sin(TAU * fs[i] / lk.ribbon_helix_period_bu)
			return [c + nrm * side * lk.ribbon_strand_bu * 0.5 * taper(fs[i], total), Vector2(us[i], side), Color(sn * 0.5 + 0.5, 1.0, 0.0, 1.0)]
		_strip(mesh, n, strand)
	return mesh


## Adds one triangle-strip surface of `n` samples to `mesh`; `vert.call(i, side)` -> [position, uv, colour] for side +1 / -1.
static func _strip(mesh: ArrayMesh, n: int, vert: Callable) -> void:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in n:
		for side in [1.0, -1.0]:
			var v: Array = vert.call(i, side)
			verts.append(v[0])
			uvs.append(v[1])
			cols.append(v[2])
		if i > 0:
			var j := (i - 1) * 2
			idx.append_array(PackedInt32Array([j, j + 1, j + 2, j + 1, j + 3, j + 2]))
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
