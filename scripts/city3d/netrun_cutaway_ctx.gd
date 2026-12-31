class_name NetrunCutawayCtx
extends RefCounted
## N3D spike 7 (A-217): the drawing context the cutaway prop recipes run in (NetrunCutawayProps, ported from the
## combat-backdrop kit, and NetrunInteriorProps, the new sets in the same module language). A prop is drawn in its
## own frame (u across from its left, v depth back from its front, z up; metres) and lands in the room at `origin`
## (its front-left floor corner: x, y floor, z its front face): world = origin + (u, z, -v). Faces collect into two
## merged meshes per room (lit, vertex colour; emissive, unshaded HDR), so a room's interior is two draw calls. The
## palette is `dims.interior.pal` (sRGB); emissive faces are scaled by `emit_k`. Pure geometry, no Node until `commit`.

var origin := Vector3.ZERO
var palette: Dictionary = {}
var emit_k: float = 1.6
## The lit faces' gain (linear) and, for emissive faces over `big_m2`, their softer gain.
var lit_gain: float = 1.0
var big_emit_k: float = 1.0
var big_m2: float = 1000.0
## A 0..1 draw for the pyramids' turn (the kit stream, from the room's key), set by the builder.
var draw: Callable
## Spike 8 (the diorama's finish): the lit faces' remap to the room's body tones. `tone` (linear) is the set's hue,
## derived from its light rig and the house neutral; a face keeps `sat_k` of its own saturation, takes `tone_mix` of the
## tone's hue, and its value lands between `val_lo` and `val_hi` (linear), so bodies are desaturated mid values.
## A `tone` with alpha 0 leaves the colours as drawn (spike 7).
var tone := Color(0.0, 0.0, 0.0, 0.0)
var sat_k: float = 1.0
var tone_mix: float = 0.0
var val_lo: float = 0.0
var val_hi: float = 1.0
## The source value (linear) that lands on `val_hi`.
var val_ref: float = 0.6
## The value curve (1 linear; under 1 lifts the kit's many near-black parts toward the mid values).
var val_gamma: float = 1.0
## Spike 8: saturated colour only in small emitters, capped at `emit_cap` of `room_m2` (the room's opening, m2) of
## camera-facing emitter area; an emitter past the cap, or one bigger than `big_m2`, is drawn as body instead.
var emit_cap: float = 1.0
var room_m2: float = 1.0
var emit_front: float = 0.0
var _lit := SurfaceTool.new()
var _emit := SurfaceTool.new()
var _n_lit: int = 0
var _n_emit: int = 0
var _pyr_n: int = 0


func _init(p_palette: Dictionary, p_emit_k: float) -> void:
	palette = p_palette
	emit_k = p_emit_k
	_lit.begin(Mesh.PRIMITIVE_TRIANGLES)
	_emit.begin(Mesh.PRIMITIVE_TRIANGLES)


## Palette colour `name` (magenta when the kit names one the palette lacks: it shows in review).
func pal(name: Variant) -> Color:
	return palette.get(String(name), Color(1.0, 0.0, 1.0))


## A box from (u, v, z), uw across, vd deep, h high.
func box(u: float, v: float, z: float, uw: float, vd: float, h: float, col: Variant, emit: bool = false, k: float = 1.0) -> void:
	var a := Vector3(u, v, z)
	var b := Vector3(u + uw, v + vd, z + h)
	var cc: Color = _c(col)
	_face([Vector3(a.x, a.y, b.z), Vector3(b.x, a.y, b.z), Vector3(b.x, b.y, b.z), Vector3(a.x, b.y, b.z)], cc, emit, k)  # top
	_face([Vector3(a.x, a.y, a.z), Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z), Vector3(a.x, a.y, b.z)], cc, emit, k)  # front
	_face([Vector3(b.x, a.y, a.z), Vector3(b.x, b.y, a.z), Vector3(b.x, b.y, b.z), Vector3(b.x, a.y, b.z)], cc, emit, k)  # right
	_face([Vector3(a.x, b.y, a.z), Vector3(a.x, a.y, a.z), Vector3(a.x, a.y, b.z), Vector3(a.x, b.y, b.z)], cc, emit, k)  # left
	_face([Vector3(b.x, b.y, a.z), Vector3(a.x, b.y, a.z), Vector3(a.x, b.y, b.z), Vector3(b.x, b.y, b.z)], cc, emit, k)  # back


## A cylinder (a prism of `seg` sides) at (u, v), from z, radius r (to r2 at the top when r2 >= 0), h high.
func cyl(u: float, v: float, z: float, r: float, h: float, col: Variant, seg: int = 10, emit: bool = false, cap: bool = true,
		k: float = 1.0, r2: float = -1.0) -> void:
	var rt: float = r if r2 < 0.0 else r2
	var cc: Color = _c(col)
	var top: Array[Vector3] = []
	for i in seg:
		var a0: float = TAU * float(i) / float(seg) + PI / float(seg)
		var a1: float = TAU * float(i + 1) / float(seg) + PI / float(seg)
		_face([Vector3(u + r * cos(a0), v + r * sin(a0), z), Vector3(u + r * cos(a1), v + r * sin(a1), z),
			Vector3(u + rt * cos(a1), v + rt * sin(a1), z + h), Vector3(u + rt * cos(a0), v + rt * sin(a0), z + h)], cc, emit, k)
		top.append(Vector3(u + rt * cos(a0), v + rt * sin(a0), z + h))
	if cap:
		_face(top, cc, emit, k)


## A pyramid (a cone of `seg` sides) at (u, v) from z, radius r, h high; its turn drawn on the kit stream.
func pyr(u: float, v: float, z: float, r: float, h: float, col: Variant, seg: int = 4, emit: bool = false, k: float = 1.0) -> void:
	_pyr_n += 1
	var rot: float = float(draw.call(_pyr_n)) if draw.is_valid() else 0.0
	var cc: Color = _c(col)
	var ap := Vector3(u, v, z + h)
	for i in seg:
		var a0: float = TAU * float(i) / float(seg) + rot
		var a1: float = TAU * float(i + 1) / float(seg) + rot
		_face([Vector3(u + r * cos(a0), v + r * sin(a0), z), Vector3(u + r * cos(a1), v + r * sin(a1), z), ap], cc, emit, k)


## A small lit strip (the kit's LEDs).
func led(u: float, v: float, z: float, uw: float, vd: float, h: float, col: Variant) -> void:
	box(u, v, z, uw, vd, h, col, true)


## A screen on a prop's front face.
func screen(u: float, v: float, z: float, uw: float, h: float, col: Variant = null, depth: float = 0.04) -> void:
	box(u, v - depth, z, uw, depth, h, col if col != null else pal("cyan"), true)


## Faces drawn so far (lit, emissive).
func counts() -> Vector2i:
	return Vector2i(_n_lit, _n_emit)


## Spike 8: the camera-facing emitter area so far, as a share of the room's opening.
func emit_share() -> float:
	return emit_front / maxf(room_m2, 0.001)


## Spike 8: a lit colour (linear) remapped to the room's body tones (see `tone`).
func body(c: Color) -> Color:
	if tone.a <= 0.0:
		return c * lit_gain
	var l: float = c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722
	var d: Color = Color(l, l, l).lerp(c, sat_k)
	var tl: float = maxf(tone.r * 0.2126 + tone.g * 0.7152 + tone.b * 0.0722, 0.001)
	var tinted: Color = d.lerp(tone * (l / tl), tone_mix)
	var l2: float = lerpf(val_lo, val_hi, pow(clampf(l / maxf(val_ref, 0.001), 0.0, 1.0), val_gamma))
	var out: Color = tinted * (l2 / maxf(l, 0.0001))
	out.a = 1.0
	return out


## The merged meshes under `parent`: lit with `lit_mat`, emissive with `emit_mat` (either skipped when empty).
func commit(parent: Node3D, lit_mat: Material, emit_mat: Material, nm: String) -> void:
	if _n_lit > 0:
		var mi := MeshInstance3D.new()
		mi.name = nm + "Lit"
		mi.mesh = _lit.commit()
		mi.material_override = lit_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # the room lights stay unblocked (their cube shadows dimmed whole rooms)
		parent.add_child(mi)
	if _n_emit > 0:
		var me := MeshInstance3D.new()
		me.name = nm + "Glow"
		me.mesh = _emit.commit()
		me.material_override = emit_mat
		me.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(me)


func _c(col: Variant) -> Color:
	return col if col is Color else pal(col)


## One planar face (prop frame), fanned into triangles; its normal from its first three points, facing out.
func _face(pts: Array, col: Color, emit: bool, k: float) -> void:
	if pts.size() < 3:
		return
	var w: Array[Vector3] = []
	for p: Vector3 in pts:
		w.append(origin + Vector3(p.x, p.z, -p.y))
	var n: Vector3 = (w[1] - w[0]).cross(w[2] - w[0])
	if n.length_squared() < 1e-12:
		return
	n = n.normalized()
	var cc: Color = col.srgb_to_linear()
	var big: bool = false
	if emit:
		var area: float = 0.0
		for i2 in range(1, w.size() - 1):
			area += (w[i2] - w[0]).cross(w[i2 + 1] - w[0]).length() * 0.5
		big = area > big_m2
		if tone.a > 0.0:
			# spike 8: a big glowing face is body (no flat unlit fills); a small one glows while the room's emitter
			# share is under the cap
			var front: float = area * maxf(n.z, 0.0)
			if big or (emit_front + front) / maxf(room_m2, 0.001) > emit_cap:
				emit = false
			else:
				emit_front += front
	var st: SurfaceTool = _emit if emit else _lit
	if emit:
		# a big glowing face (a tank, a panel) glows softly; the small ones (LEDs, screens) at full gain
		cc = cc * (k * emit_k * (big_emit_k if big else 1.0))
		# alpha 0 tells the emit shader this is a big face (it draws scan rows on it)
		cc.a = 0.0 if big else 1.0
		_n_emit += 1
	else:
		# the body tones (spike 8), or the kit's palette lifted for the netrun room lights (spike 7)
		cc = body(cc)
		cc.a = 1.0
		_n_lit += 1
	for i in range(1, w.size() - 1):
		for q: Vector3 in [w[0], w[i + 1], w[i]]:
			st.set_normal(n)
			st.set_color(cc)
			st.add_vertex(q)
