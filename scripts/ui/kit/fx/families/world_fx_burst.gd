class_name WorldFxBurst
extends Node3D
## FX2-D: plays one WorldFxPlan in the 3D city (a child of the city's world) on real time, then frees itself. Real
## light: the flash is an OmniLight3D on the buildings and the ground; sparks, glow, rings, beams and tracers are
## emissive (they add light); smoke, dust and debris are lit by the city; a scorch decal marks the ground. The
## grease-pen mark draws on a Control over the city's picture (`pen_host`), on twos with a seeded imperfect line that
## holds still once drawn. The shake moves the camera's h / v offset and puts it back. MotionSkip: any press shows the
## end at once (register_passive). Reduce effects and headless never play (the family's play returns null).

signal finished

## The plan playing and real seconds into it.
var plan: Dictionary = {}
var t: float = 0.0
## The city's camera (its unproject maps world to the city's picture) and how its px map to the pen host's
## (`to_host`: Callable(Vector2) -> Vector2; empty = the same px).
var cam: Camera3D = null
var to_host: Callable = Callable()
## World BU per host px (the camera shake's px as an offset).
var bu_per_px: float = 1.0
var pen_host: Control = null
var _pen: Control = null
var _done: bool = false
var _rest_h: float = 0.0
var _rest_v: float = 0.0
var _light: OmniLight3D = null
var _glow: MeshInstance3D = null
var _sparks: MultiMeshInstance3D = null
var _smoke: MultiMeshInstance3D = null
var _debris: MultiMeshInstance3D = null
var _ring: MeshInstance3D = null
var _column: MeshInstance3D = null
var _decal: Decal = null
var _drop: MeshInstance3D = null
var _tracer: MeshInstance3D = null
var _sight: MeshInstance3D = null
var _glint: MeshInstance3D = null
var _mats: Dictionary = {}

## Shape constants (the meshes' geometry and how the pieces move, not tuning).
const RING_SEGMENTS := 48
const COLUMN_SIDES := 16
## The share of a piece's life it fades over at its end; a debris chunk's bounce (share of its speed kept).
const FADE := 0.4
const BOUNCE := 0.3
## The decal's depth (share of its size) and the last share of the plan it fades over.
const DECAL_DEPTH := 0.6
const DECAL_FADE := 0.3
## The shake's frequency (Hz) and the pen's under-shadow offset (px).
const SHAKE_HZ := 28.0
const PEN_SHADOW_PX := Vector2(1.5, 2.0)
## The emissive pieces' HDR gain (their ink past 1.0, so the city's grade and glow read them as light, not paint).
const ADD_GAIN := 3.0
## The soft sprite's falloff: where its knee sits (share of the radius) and how bright it is there.
const SOFT_KNEE := 0.35
const SOFT_KNEE_ALPHA := 0.55


## Starts `p` in `world` (the city's 3D root) seen by `camera`; the pen draws on `host` (null: no pen).
func start(p: Dictionary, camera: Camera3D, host: Control, host_map: Callable = Callable(), host_bu_per_px: float = 1.0) -> void:
	plan = p
	cam = camera
	pen_host = host
	to_host = host_map
	bu_per_px = host_bu_per_px
	t = 0.0
	top_level = true
	global_position = p.get("at", Vector3.ZERO)
	_build()
	if cam != null:
		_rest_h = cam.h_offset
		_rest_v = cam.v_offset
	MotionSkip.register_passive(self)
	set_process(true)
	_apply()


## Seconds the plan lasts (real).
func total() -> float:
	return float(plan.get("end", 0.0))


## Moves the plan to real time `at` (a lab's scrub, a test).
func seek(at: float) -> void:
	t = clampf(at, 0.0, total())
	_apply()


func motion_running() -> bool:
	return not _done


## MotionSkip: the end at once (the event's result already shows; the burst only replays it).
func complete_motion() -> void:
	if _done:
		return
	_done = true
	_restore_camera()
	if _pen != null and is_instance_valid(_pen):
		_pen.queue_free()
	finished.emit()
	queue_free()


func _process(delta: float) -> void:
	if _done:
		return
	t += delta
	if t >= total():
		complete_motion()
		return
	_apply()


func _exit_tree() -> void:
	if not _done:
		_restore_camera()
		if _pen != null and is_instance_valid(_pen):
			_pen.queue_free()


func _restore_camera() -> void:
	if cam != null and is_instance_valid(cam):
		cam.h_offset = _rest_h
		cam.v_offset = _rest_v


# --- build ------------------------------------------------------------------------------------------------------------

static func _soft_tex() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Palette.WHITE_HOT)
	g.set_color(1, _a(Palette.WHITE_HOT, 0.0))
	g.add_point(SOFT_KNEE, _a(Palette.WHITE_HOT, SOFT_KNEE_ALPHA))
	var tx := GradientTexture2D.new()
	tx.gradient = g
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(0.5, 0.5)
	tx.fill_to = Vector2(1.0, 0.5)
	return tx


## An emissive (added) material: the piece adds its colour to the city's light.
static func add_mat(tex: Texture2D = null) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.vertex_color_use_as_albedo = true
	m.disable_fog = true
	if tex != null:
		m.albedo_texture = tex
	return m


## A lit material: the city's lights and the flash light it (smoke, dust, debris, the dropped body).
static func lit_mat(tex: Texture2D = null, alpha: bool = true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	if alpha:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	if tex != null:
		m.albedo_texture = tex
	return m


func _mm(mesh: Mesh, mat: Material, n: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _mesh(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _build() -> void:
	var soft: GradientTexture2D = _soft_tex()
	if plan.has("flash"):
		_light = OmniLight3D.new()
		_light.light_color = (plan["hot"] as Color).lerp(plan["owner"] as Color, 0.35)
		_light.omni_range = float(plan["flash"]["range"])
		_light.omni_attenuation = 1.2
		_light.shadow_enabled = false
		_light.position = Vector3(0, float(plan["flash"]["lift"]), 0)
		_light.light_energy = 0.0
		add_child(_light)
	if plan.has("glow"):
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		_glow = _mesh(q, add_mat(soft))
	var sp: Array = plan.get("sparks", [])
	if not sp.is_empty():
		var b := BoxMesh.new()
		b.size = Vector3.ONE
		_sparks = _mm(b, add_mat(), sp.size())
	var sm: Array = plan.get("smoke", [])
	if not sm.is_empty():
		var q2 := QuadMesh.new()
		q2.size = Vector2.ONE
		_smoke = _mm(q2, lit_mat(soft), sm.size())
	var db: Array = plan.get("debris", [])
	if not db.is_empty():
		var b2 := BoxMesh.new()
		b2.size = Vector3.ONE
		_debris = _mm(b2, lit_mat(null, false), db.size())
	if plan.has("ring"):
		var tm := TorusMesh.new()
		tm.inner_radius = 1.0 - float(plan["ring"]["w"]) / maxf(float(plan["ring"]["r"]), 0.001)
		tm.outer_radius = 1.0
		tm.rings = RING_SEGMENTS
		tm.ring_segments = 4
		_ring = _mesh(tm, add_mat())
		_mats["ring"] = _ring.material_override
	if plan.has("column"):
		var cy := CylinderMesh.new()
		cy.top_radius = 0.5
		cy.bottom_radius = 0.5
		cy.height = 1.0
		cy.radial_segments = COLUMN_SIDES
		cy.cap_top = false
		cy.cap_bottom = false
		_column = _mesh(cy, add_mat())
		_mats["column"] = _column.material_override
	if plan.has("decal"):
		_decal = Decal.new()
		var dg := Gradient.new()
		dg.set_color(0, Palette.TOON_INK)
		dg.set_color(1, _a(Palette.TOON_INK, 0.0))
		var dt := GradientTexture2D.new()
		dt.gradient = dg
		dt.fill = GradientTexture2D.FILL_RADIAL
		dt.fill_from = Vector2(0.5, 0.5)
		dt.fill_to = Vector2(1.0, 0.5)
		_decal.texture_albedo = dt
		var s: float = float(plan["decal"]["size"])
		_decal.size = Vector3(s, s * DECAL_DEPTH, s)
		_decal.rotation.y = float(plan["decal"]["turn"])
		_decal.modulate = _a(Palette.NO_TINT, 0.0)
		add_child(_decal)
	if plan.has("drop"):
		var pm := PrismMesh.new()
		pm.size = Vector3.ONE
		_drop = _mesh(pm, lit_mat(null, false))
		var dm: StandardMaterial3D = _drop.material_override
		dm.vertex_color_use_as_albedo = false
		dm.albedo_color = (plan["owner"] as Color).darkened(0.55)
		dm.emission_enabled = true
		dm.emission = plan["owner"]
		dm.emission_energy_multiplier = 1.5
		_drop.rotation.x = PI
	if plan.has("tracer"):
		var tb := BoxMesh.new()
		tb.size = Vector3.ONE
		_tracer = _mesh(tb, add_mat())
		_mats["tracer"] = _tracer.material_override
		if float(plan["tracer"]["sight"]) > 0.0:
			_sight = _mesh(tb, add_mat())
			_mats["sight"] = _sight.material_override
		if float(plan["tracer"]["glint"]) > 0.0:
			var gq := QuadMesh.new()
			gq.size = Vector2.ONE
			_glint = _mesh(gq, add_mat(soft))
			_mats["glint"] = _glint.material_override
	if _glow != null:
		_mats["glow"] = _glow.material_override
	if plan.has("pen") and pen_host != null:
		_pen = Control.new()
		_pen.name = "WorldFxPen"
		_pen.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pen.set_anchors_preset(Control.PRESET_FULL_RECT)
		_pen.draw.connect(_draw_pen)
		pen_host.add_child(_pen)


# --- play -------------------------------------------------------------------------------------------------------------

static func _u(q: Dictionary, t: float) -> float:
	var l: float = float(q["len"]) if q.has("len") else float(q["life"])
	return (t - float(q["t0"])) / maxf(l, 0.0001)


static func _fade(u: float) -> float:
	return clampf((1.0 - u) / FADE, 0.0, 1.0)


func _face() -> Basis:
	return cam.global_transform.basis if cam != null else Basis.IDENTITY


func _set_col(key: String, c: Color) -> void:
	var m: StandardMaterial3D = _mats.get(key)
	if m != null:
		m.albedo_color = hdr(c)


## `c` lifted by ADD_GAIN (alpha kept).
static func hdr(c: Color) -> Color:
	var o: Color = c * ADD_GAIN
	o.a = c.a
	return o


## `c` with its alpha times `a`.
static func _a(c: Color, a: float) -> Color:
	var o: Color = c
	o.a *= a
	return o


func _apply() -> void:
	var owner_c: Color = plan.get("owner", Palette.NO_TINT)
	var hot: Color = plan.get("hot", Palette.WHITE_HOT)
	var face: Basis = _face()
	if _light != null:
		var u: float = _u(plan["flash"], t)
		_light.light_energy = float(plan["flash"]["energy"]) * (0.0 if u < 0.0 or u > 1.0 else pow(1.0 - u, 2.0))
	if _glow != null:
		var u: float = _u(plan["glow"], t)
		var on: bool = u >= 0.0 and u <= 1.0
		var s: float = float(plan["glow"]["size"]) * (0.6 + 0.6 * clampf(u, 0.0, 1.0))
		_glow.visible = on
		_glow.transform = Transform3D(face.scaled(Vector3(s, s, s)), Vector3(0, float(plan.get("flash", {}).get("lift", 0.0)), 0))
		_set_col("glow", _a(hot.lerp(owner_c, clampf(u, 0.0, 1.0)), _fade(u)))
	if _sparks != null:
		_play_sparks(plan["sparks"], hot, owner_c)
	if _smoke != null:
		_play_smoke(plan["smoke"], face)
	if _debris != null:
		_play_debris(plan["debris"], owner_c)
	if _ring != null:
		var q: Dictionary = plan["ring"]
		var u: float = _u(q, t)
		_ring.visible = u >= 0.0 and u <= 1.0
		var e: float = 1.0 - pow(1.0 - clampf(u, 0.0, 1.0), 3.0)
		var r: float = float(q["r"]) * (1.0 - e * 0.85 if bool(q["in"]) else 0.15 + 0.85 * e)
		_ring.scale = Vector3(r, 1.0, r)
		_ring.position = Vector3(0, float(q["w"]) * 0.25, 0)
		_set_col("ring", _a(owner_c.lerp(hot, 0.3), _fade(u) if not bool(q["in"]) else clampf(u * 3.0, 0.0, 1.0)))
	if _column != null:
		var q: Dictionary = plan["column"]
		var u: float = _u(q, t)
		_column.visible = u >= 0.0 and u <= 1.0
		var h: float = float(q["h"]) * clampf(u * 2.5, 0.05, 1.0)
		var w: float = float(q["w"]) * (1.0 - 0.6 * clampf(u, 0.0, 1.0))
		_column.scale = Vector3(w, h, w)
		_column.position = Vector3(0, h * 0.5, 0)
		_set_col("column", _a(owner_c.lerp(hot, 0.4 * (1.0 - clampf(u, 0.0, 1.0))), _fade(u) * 0.85))
	if _decal != null:
		var q: Dictionary = plan["decal"]
		var on: float = clampf((t - float(q["t0"])) / 0.03, 0.0, 1.0)
		var out: float = clampf((total() - t) / maxf(total() * DECAL_FADE, 0.001), 0.0, 1.0)
		_decal.modulate = _a(Palette.NO_TINT, float(q["alpha"]) * on * out)
	if _drop != null:
		var q: Dictionary = plan["drop"]
		var u: float = clampf(_u(q, t), 0.0, 1.0)
		var after: bool = t > float(q["t0"]) + float(q["len"])
		var sz: float = float(q["size"])
		var y: float = float(q["h"]) * (1.0 - u * u) + sz * 0.5
		var squash: float = 1.0
		if after:
			var su: float = clampf((t - float(q["len"])) / maxf(total() - float(q["len"]), 0.001), 0.0, 1.0)
			squash = 1.0 - 0.35 * sin(su * PI) * (1.0 - su)
			y = sz * 0.5 * squash
		_drop.position = Vector3(0, y, 0)
		_drop.scale = Vector3(sz / squash, sz * squash, sz / squash)
		_drop.visible = after or u > 0.0 or float(q["len"]) <= 0.0
	if _tracer != null:
		_play_tracer(plan["tracer"], hot, owner_c, face)
	if _pen != null:
		_pen.queue_redraw()
	_apply_shake()


func _play_sparks(sp: Array, hot: Color, owner_c: Color) -> void:
	var mm: MultiMesh = _sparks.multimesh
	for i in sp.size():
		var q: Dictionary = sp[i]
		var u: float = _u(q, t)
		if u < 0.0 or u > 1.0:
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
			continue
		var tt: float = t - float(q["t0"])
		var v0: Vector3 = q["v"]
		var fall: float = float(q["fall"])
		var pos: Vector3 = v0 * tt + Vector3(0, -0.5 * fall * tt * tt, 0)
		var v: Vector3 = v0 + Vector3(0, -fall * tt, 0)
		var len: float = maxf(v.length() * float(q["streak"]), float(q["size"]))
		var dir: Vector3 = v.normalized() if v.length() > 0.001 else Vector3.UP
		var side: Vector3 = dir.cross(Vector3.FORWARD if absf(dir.y) > 0.9 else Vector3.UP).normalized()
		var up2: Vector3 = side.cross(dir).normalized()
		var s: float = float(q["size"])
		var b := Basis(side * s, dir * len, up2 * s)
		mm.set_instance_transform(i, Transform3D(b, pos - dir * len * 0.5))
		mm.set_instance_color(i, hdr(_a(hot.lerp(owner_c, clampf(u * 1.6, 0.0, 1.0)), _fade(u))))


func _play_smoke(sm: Array, face: Basis) -> void:
	var mm: MultiMesh = _smoke.multimesh
	var col: Color = plan.get("smoke_color", Palette.TOON_INK)
	for i in sm.size():
		var q: Dictionary = sm[i]
		var u: float = _u(q, t)
		if u < 0.0 or u > 1.0:
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
			continue
		var e: float = 1.0 - pow(1.0 - u, 2.0)
		var s: float = float(q["size"]) * lerpf(1.0, float(q["grow"]), e)
		var pos: Vector3 = (q["off"] as Vector3) * (0.4 + 0.6 * e) + Vector3(0, float(q["rise"]) * e + s * 0.3, 0)
		var b: Basis = face.rotated(face.z.normalized(), float(q["turn"])).scaled(Vector3(s, s, s))
		mm.set_instance_transform(i, Transform3D(b, pos))
		var a: float = float(q["alpha"]) * clampf(u * 6.0, 0.0, 1.0) * (1.0 - u)
		mm.set_instance_color(i, _a(col, a / maxf(col.a, 0.001)))


func _play_debris(db: Array, owner_c: Color) -> void:
	var mm: MultiMesh = _debris.multimesh
	var ink: Color = owner_c.darkened(0.5)
	for i in db.size():
		var q: Dictionary = db[i]
		var u: float = _u(q, t)
		if u < 0.0 or u > 1.0:
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
			continue
		var tt: float = t - float(q["t0"])
		var v0: Vector3 = q["v"]
		var fall: float = float(q["fall"])
		var t_hit: float = 2.0 * v0.y / maxf(fall, 0.001)
		var pos: Vector3
		if tt < t_hit:
			pos = v0 * tt + Vector3(0, -0.5 * fall * tt * tt, 0)
		else:
			var t2: float = tt - t_hit
			var v1 := Vector3(v0.x, v0.y, v0.z) * BOUNCE
			pos = v0 * t_hit * Vector3(1, 0, 1) + v1 * t2 + Vector3(0, -0.5 * fall * t2 * t2, 0)
			pos.y = maxf(pos.y, 0.0)
		var s: float = float(q["size"])
		var rot: Vector3 = (q["spin"] as Vector3) * tt
		var b: Basis = Basis.from_euler(rot).scaled(Vector3(s, s * 0.6, s))
		mm.set_instance_transform(i, Transform3D(b, pos + Vector3(0, s * 0.3, 0)))
		mm.set_instance_color(i, ink)


func _play_tracer(q: Dictionary, hot: Color, owner_c: Color, face: Basis) -> void:
	var a: Vector3 = (plan["from"] as Vector3) - global_position
	var lift: float = float(q["w"]) * 4.0
	a.y += lift
	var b: Vector3 = Vector3(0, lift, 0)
	var d: Vector3 = b - a
	var l: float = d.length()
	if l < 0.001:
		_tracer.visible = false
		return
	var dir: Vector3 = d / l
	var side: Vector3 = dir.cross(Vector3.UP).normalized()
	var up2: Vector3 = side.cross(dir).normalized()
	var c: float = float(plan["contact"])
	# the shot: a hot line that snaps along its whole length, then thins and cools from the shooter's end
	var u: float = _u(q, t)
	_tracer.visible = u >= 0.0 and u <= 1.0
	var tail: float = clampf(u * 1.2, 0.0, 1.0)
	var w: float = float(q["w"]) * (1.0 - 0.7 * clampf(u, 0.0, 1.0))
	var seg0: Vector3 = a + d * tail * 0.85
	var seg_l: float = (b - seg0).length()
	_tracer.transform = Transform3D(Basis(side * w, up2 * w, dir * seg_l), (seg0 + b) * 0.5)
	_set_col("tracer", _a(hot.lerp(owner_c, clampf(u * 1.5, 0.0, 1.0)), _fade(u)))
	# the sight: laid through the wind-up, narrowing to the shot
	if _sight != null:
		var su: float = t / maxf(c, 0.001)
		_sight.visible = su >= 0.0 and su < 1.0
		var sw: float = float(q["sight"]) * (1.0 - 0.8 * clampf(su, 0.0, 1.0))
		var reach: float = clampf(su * 2.0, 0.0, 1.0)
		_sight.transform = Transform3D(Basis(side * sw, up2 * sw, dir * l * reach), a + d * reach * 0.5)
		_set_col("sight", _a(owner_c, 0.35 + 0.45 * clampf(su, 0.0, 1.0)))
	# the glint at the shooter: it swells through the wind-up and pops at the shot
	if _glint != null:
		var gu: float = t / maxf(c + float(q["len"]) * 0.3, 0.001)
		_glint.visible = gu >= 0.0 and gu <= 1.0
		var gs: float = float(q["glint"]) * (0.3 + 0.7 * clampf(gu, 0.0, 1.0)) * (1.6 if t >= c else 1.0)
		_glint.transform = Transform3D(face.scaled(Vector3(gs, gs, gs)), a)
		_set_col("glint", _a(hot.lerp(owner_c, 0.4), 1.0 - clampf((gu - 0.75) * 4.0, 0.0, 1.0)))


func _apply_shake() -> void:
	if cam == null or not plan.has("shake"):
		return
	var q: Dictionary = plan["shake"]
	var tt: float = t - float(q["t0"])
	var off := Vector2.ZERO
	if tt >= 0.0 and tt < float(q["settle"]):
		var seed: int = int(plan.get("seed", 0))
		var amp: float = float(q["px"]) * exp(-float(q["decay"]) * tt)
		off = Vector2(sin(TAU * SHAKE_HZ * tt + FxKit.h(seed, 11) * TAU), cos(TAU * SHAKE_HZ * 0.83 * tt + FxKit.h(seed, 12) * TAU)) * amp
	cam.h_offset = _rest_h + off.x * bu_per_px
	cam.v_offset = _rest_v + off.y * bu_per_px


# --- pen --------------------------------------------------------------------------------------------------------------

func _host_pt(w: Vector3) -> Vector2:
	if cam == null:
		return Vector2.ZERO
	var q: Vector2 = cam.unproject_position(w)
	return to_host.call(q) if to_host.is_valid() else q


## The pen's progress at real time `t`, stepped on the tier's drawn frame rate (on twos), 0..1.
func pen_u() -> float:
	var q: Dictionary = plan["pen"]
	var tt: float = t - float(q["t0"])
	if tt < 0.0:
		return -1.0
	var fps: float = float(plan.get("drawn_fps", 0.0))
	if fps > 0.0:
		tt = (floorf(tt * fps) + 1.0) / fps  # each drawn frame shows where the pen gets by its end
	return clampf(tt / maxf(float(q["len"]), 0.0001), 0.0, 1.0)


func _draw_pen() -> void:
	if _done or not plan.has("pen"):
		return
	var u: float = pen_u()
	if u < 0.0:
		return
	var q: Dictionary = plan["pen"]
	var ink: Color = plan.get("pen_ink", Palette.PENCIL_PLAN)
	var px: float = float(q["px"])
	var strokes: Array = q["strokes"]
	var lines: Array = []
	if StringName(q["kind"]) == &"dash_line":
		var a: Vector2 = _host_pt(plan["from"])
		var b: Vector2 = _host_pt(global_position)
		var n: Vector2 = (b - a).orthogonal().normalized()
		var pts := PackedVector2Array()
		for p0 in strokes[0]:
			pts.append(a.lerp(b, (p0 as Vector2).x) + n * (p0 as Vector2).y * float(q["size"]))
		lines.append(pts)
	else:
		var c: Vector2 = _host_pt(global_position)
		var s: float = float(q["size"])
		for st in strokes:
			var pts := PackedVector2Array()
			for p0 in st:
				pts.append(c + (p0 as Vector2) * s)
			lines.append(pts)
	# the strokes are laid one after another over the pen's time, each to where the pen has got
	var total_n: int = 0
	for l in lines:
		total_n += maxi((l as PackedVector2Array).size() - 1, 0)
	var reach: float = u * float(total_n)
	var dashed: bool = StringName(q["kind"]) == &"dash_line"
	for l in lines:
		var pts: PackedVector2Array = l
		var segs: int = pts.size() - 1
		if reach <= 0.0 or segs <= 0:
			break
		var take: float = minf(reach, float(segs))
		reach -= float(segs)
		var whole: int = floori(take)
		var part := PackedVector2Array()
		for i in whole + 1:
			part.append(pts[i])
		if take > float(whole) and whole < segs:
			part.append(pts[whole].lerp(pts[whole + 1], take - float(whole)))
		if dashed:
			for i in range(0, part.size() - 1, 2):
				draw_seg(_pen, part[i], part[i + 1], ink, px)
		else:
			_pen.draw_polyline(_offset(part, PEN_SHADOW_PX), Palette.PENCIL_SHADOW, px + 1.5, true)
			_pen.draw_polyline(part, ink, px, true)


static func _offset(pts: PackedVector2Array, d: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p + d)
	return out


## One wax dash with its dark under-shadow.
static func draw_seg(ci: CanvasItem, a: Vector2, b: Vector2, ink: Color, px: float) -> void:
	ci.draw_line(a + PEN_SHADOW_PX, b + PEN_SHADOW_PX, Palette.PENCIL_SHADOW, px + 1.5, true)
	ci.draw_line(a, b, ink, px, true)
