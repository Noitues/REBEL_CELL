class_name NetrunModuleKit
extends RefCounted
## N3D spike (2026-11-18): the lit 3D netrun diorama's module builder. Every module (room shell by kind, facade segment,
## strata slab stack, sewer bore, pipe gallery, stair shaft, street strip, lamp, signs, vehicles, drones, steam, rain, turmoil, underground dressing, backdrop; A-213: no people; A-214: no route or tag geometry, the overlay draws those in pencil and stickers) is
## built from parameters and NetrunKit3dDef (content/netrun/netrun_3d_kit.tres) as plain low-poly meshes under one
## Node3D, lit by the scene. Deterministic: every choice is a draw ArtSeed.derive(seed, NETRUN_KIT_STREAM, ["n3d", ...]),
## so the same def, seed and parameters give the same nodes (`digest`). View only; it never reads or writes game state.
## Stage metres: x along the street, y up from grade, z toward the camera; the frontage's facades at z 0.

const SURFACE := preload("res://shaders/netrun3d/n3d_surface.gdshader")
const WINDOW := preload("res://shaders/netrun3d/n3d_window.gdshader")
const EMIT := preload("res://shaders/netrun3d/n3d_emit.gdshader")
const RAIN := preload("res://shaders/netrun3d/n3d_rain.gdshader")
const GLOW := preload("res://shaders/netrun3d/n3d_glow.gdshader")
const VCOL_EMIT := preload("res://shaders/netrun3d/n3d_vcol_emit.gdshader")
## Spike 8: nodes shown only at close (the interiors' clutter); NetrunLayerStack.set_view toggles them by view height.
const LOD_CLOSE_GROUP := &"n3d_lod_close"
## Small offsets (m) that keep coplanar layers apart.
const EPS := 0.01

var def: NetrunKit3dDef
var seed: int
var _mats: Dictionary = {}
var _win_mat: ShaderMaterial = null
## N3D2 (L2's cheat): every surface this kit makes darkens with depth: (y0, y1, k) (k 0 = off).
var ramp: Vector3 = Vector3(0.0, -16.0, 0.0)


func _init(p_def: NetrunKit3dDef, p_seed: int) -> void:
	def = p_def
	seed = p_seed


## A draw in [0, 1) for `keys` (pure: ArtSeed on NETRUN_KIT_STREAM; never a global RNG).
func u(keys: Array) -> float:
	return ArtSeed.uniform(ArtSeed.derive(seed, String(RngStreams.NETRUN_KIT_STREAM), ["n3d"] + keys))


## A dimension of the def (m).
func d(key: String) -> float:
	return float(def.dims.get(key, 0.0))


# ---------------------------------------------------------------------------------------------------------- materials

## The lit surface material for swatch `name`, with grime `grime` over the wall foot..top (shared per arguments).
func surface(name: String, grime: float = 0.0, foot: float = 0.0, top: float = 10.0, var_seed: float = 0.0) -> ShaderMaterial:
	var key: String = "%s|%.3f|%.2f|%.2f|%.2f" % [name, grime, foot, top, var_seed]
	if _mats.has(key):
		return _mats[key]
	var s: Dictionary = def.mat(name)
	var m := ShaderMaterial.new()
	m.shader = SURFACE
	var c: Color = s.get("albedo", Color(0.4, 0.4, 0.4))
	m.set_shader_parameter(&"albedo", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter(&"rough", float(s.get("rough", 0.85)))
	m.set_shader_parameter(&"metal", float(s.get("metal", 0.0)))
	m.set_shader_parameter(&"pattern", int(s.get("pattern", 0)))
	m.set_shader_parameter(&"scale", s.get("scale", Vector2.ONE))
	m.set_shader_parameter(&"var_k", float(s.get("var_k", 0.18)))
	m.set_shader_parameter(&"wet", float(s.get("wet", 0.0)))
	var e: Color = s.get("emit", Color.BLACK)
	m.set_shader_parameter(&"emit", Vector3(e.r, e.g, e.b))
	m.set_shader_parameter(&"emit_k", float(s.get("emit_k", 0.0)))
	m.set_shader_parameter(&"contrast", float(s.get("contrast", 1.0)))
	m.set_shader_parameter(&"stain", float(s.get("stain", 0.0)))
	var stc: Color = s.get("stain_col", Color(0.12, 0.14, 0.3))
	m.set_shader_parameter(&"stain_col", Vector3(stc.r, stc.g, stc.b))
	m.set_shader_parameter(&"seed", var_seed)
	m.set_shader_parameter(&"grime", grime)
	m.set_shader_parameter(&"foot_y", foot)
	m.set_shader_parameter(&"top_y", top)
	m.set_shader_parameter(&"splash_m", d("splash_m"))
	m.set_shader_parameter(&"streak_per_m", d("streak_per_m"))
	m.set_shader_parameter(&"ramp_y0", ramp.x)
	m.set_shader_parameter(&"ramp_y1", ramp.y)
	m.set_shader_parameter(&"ramp_k", ramp.z)
	_mats[key] = m
	return m


## An emissive (unshaded HDR) material: `mode` per n3d_emit.gdshader, colours `c` / `c2`, gain `k`.
func emit(c: Color, k: float, mode: int = 0, c2: Color = Color.WHITE, cells: Vector2 = Vector2(6, 18), var_seed: float = 0.0,
		vertical: bool = false) -> ShaderMaterial:
	var key: String = "e|%s|%.2f|%d|%s|%s|%.2f|%s" % [c.to_html(), k, mode, c2.to_html(), str(cells), var_seed, str(vertical)]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = EMIT
	m.set_shader_parameter(&"col", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter(&"col2", Vector3(c2.r, c2.g, c2.b))
	m.set_shader_parameter(&"k", k)
	m.set_shader_parameter(&"mode", mode)
	m.set_shader_parameter(&"cells", cells)
	m.set_shader_parameter(&"seed", var_seed)
	m.set_shader_parameter(&"vertical", vertical)
	_mats[key] = m
	return m


## The one window material (per-window instance uniforms).
func window_mat() -> ShaderMaterial:
	if _win_mat == null:
		_win_mat = ShaderMaterial.new()
		_win_mat.shader = WINDOW
		_win_mat.set_shader_parameter(&"emit_k", def.window_emit)
		var g: Color = def.mat("glass").get("albedo", Color(0.05, 0.07, 0.12))
		_win_mat.set_shader_parameter(&"glass", Vector3(g.r, g.g, g.b))
		var rf: Color = def.mat("glass").get("refl", Color(0.4, 0.5, 0.8))
		_win_mat.set_shader_parameter(&"refl", Vector3(rf.r, rf.g, rf.b))
		_win_mat.set_shader_parameter(&"refl_k", float(def.mat("glass").get("refl_k", 0.0)))
		_win_mat.set_shader_parameter(&"dim_k", float(def.mat("glass").get("dim_k", 0.0)))
	return _win_mat


# --------------------------------------------------------------------------------------------------------- primitives

## A box of `size` centred at `c` under `parent` in `mat`.
static func box(parent: Node3D, nm: String, c: Vector3, size: Vector3, mat: Material, shadow: bool = true) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = bm
	mi.position = c
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## A box between corners `a` and `b`.
static func box_ab(parent: Node3D, nm: String, a: Vector3, b: Vector3, mat: Material, shadow: bool = true) -> MeshInstance3D:
	return box(parent, nm, (a + b) * 0.5, (b - a).abs(), mat, shadow)


## A quad facing +z (w x h) centred at `c`.
static func quad(parent: Node3D, nm: String, c: Vector3, size: Vector2, mat: Material) -> MeshInstance3D:
	var qm := QuadMesh.new()
	qm.size = size
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = qm
	mi.position = c
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## A cylinder along y (radius `r`, height `h`) centred at `c`; `rot` turns it (Euler, rad).
static func cyl(parent: Node3D, nm: String, c: Vector3, r: float, h: float, mat: Material, rot: Vector3 = Vector3.ZERO,
		segs: int = 12) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 1
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = cm
	mi.position = c
	mi.rotation = rot
	mi.material_override = mat
	parent.add_child(mi)
	return mi


## An omni light.
static func omni(parent: Node3D, nm: String, at: Vector3, col: Color, energy: float, rng: float, shadow: bool = false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = nm
	l.position = at
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.2
	l.shadow_enabled = shadow
	parent.add_child(l)
	return l


## A down-facing spot light.
static func spot(parent: Node3D, nm: String, at: Vector3, col: Color, energy: float, rng: float, angle_deg: float,
		shadow: bool = true) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.name = nm
	l.position = at
	l.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	l.light_color = col
	l.light_energy = energy
	l.spot_range = rng
	l.spot_angle = angle_deg
	l.spot_attenuation = 0.9
	l.shadow_enabled = shadow
	l.light_volumetric_fog_energy = 2.0
	parent.add_child(l)
	return l


## Rect pieces of `r` (x, y) minus `holes` (CityStreetRooms.sub_rects, the shelved stage's cutter).
static func cut(r: Rect2, holes: Array[Rect2]) -> Array[Rect2]:
	return CityStreetRooms.sub_rects(r, holes)


# ------------------------------------------------------------------------------------------------------------ modules

## True when rect `r` meets any of `rs`.
static func _hits(r: Rect2, rs: Array[Rect2]) -> bool:
	for o: Rect2 in rs:
		if o.intersects(r):
			return true
	return false


## Spike 3 (panel: the office facade read as a flat panel grid): a corp front's depth: vertical fins proud of the wall at
## every bay (`fin_m` proud), a darker spandrel cap per storey, a set-back crown with a plant screen and a mast, and the
## crown's holo mark (A-208 cyan / magenta, never red). Above the ground floor and clear of the cut rooms `open`.
func corp_dress(root: Node3D, x0: float, x1: float, top: float, bay: float, open: Array[Rect2], bid: String) -> void:
	var gf: float = d("ground_floor_m")
	var fin: ShaderMaterial = surface("metal_fin")
	var nb: int = maxi(1, int(floor((x1 - x0) / bay)))
	var bw: float = (x1 - x0) / float(nb)
	var proud: float = float(def.dims.get("fin_m", 0.28))
	for i in nb + 1:
		var fx: float = x0 + bw * float(i)
		var fr := Rect2(fx - 0.09, gf, 0.18, top - gf)
		for piece: Rect2 in cut(fr, open):
			box_ab(root, "Fin", Vector3(piece.position.x, piece.position.y, 0.0), Vector3(piece.end.x, piece.end.y, proud), fin)
	var ch: float = float(def.dims.get("crown_m", 2.2))
	var inset: float = float(def.dims.get("crown_inset_m", 1.2))
	box_ab(root, "Crown", Vector3(x0 + inset, top, -d("bld_depth_m") + 1.0), Vector3(x1 - inset, top + ch, -inset), fin)
	box_ab(root, "CrownLip", Vector3(x0 + inset - 0.1, top + ch, -d("bld_depth_m") + 0.9), Vector3(x1 - inset + 0.1, top + ch + 0.15, -inset + 0.1), fin)
	var mx: float = lerpf(x0 + inset + 1.0, x1 - inset - 1.0, u([bid, "mast"]))
	box_ab(root, "Mast", Vector3(mx - 0.06, top + ch, -inset - 1.0), Vector3(mx + 0.06, top + ch + float(def.dims.get("mast_m", 5.0)), -inset - 0.88), fin)
	var hc: Color = def.sign_cols[int(u([bid, "holo"]) * 97.0) % def.sign_cols.size()]
	var hw: float = minf((x1 - x0) * 0.35, 6.0)
	quad(root, "CrownHolo", Vector3((x0 + x1) * 0.5, top + ch * 0.5, -inset + 0.03), Vector2(hw, ch * 0.6), emit(hc, 2.2, 3, hc, Vector2(4, 1)))


## A facade segment: building `b` {id, x0, x1, storeys, type, family, wealth, age}; its front wall at z 0 holed by its
## windows and by `open` (rects x, y cut open toward the camera), storey slabs and cornice bands, sills, piers, a parapet,
## a roof with clutter by A-208 clutter_k, its side returns and depth. Corp types get ribbon glazing.
func facade(b: Dictionary, open: Array[Rect2] = []) -> Node3D:
	var root := Node3D.new()
	var bid: String = String(b.get("id", "b"))
	root.name = "Facade_" + bid
	var x0: float = float(b["x0"])
	var x1: float = float(b["x1"])
	var n: int = int(b.get("storeys", 3))
	var gf: float = d("ground_floor_m")
	var sm: float = d("storey_m")
	var top: float = gf + sm * float(n - 1)
	var wealth: float = float(b.get("wealth", 0.5))
	var age: float = float(b.get("age", 0.5))
	var grime: float = def.grime_of(wealth, age)
	var fam: String = String(b.get("family", "concrete"))
	var corp: bool = String(b.get("type", "")) in ["corp_tower", "office_tower", "office_slab"]
	var wall: ShaderMaterial = surface(fam, grime, 0.0, top + d("parapet_m"), u([bid, "tone"]) * 10.0)
	var trim: ShaderMaterial = surface(String(b.get("trim", "concrete")), grime * 0.8, 0.0, top + d("parapet_m"), 3.0)
	var depth: float = d("bld_depth_m")
	var wt: float = d("wall_m")
	# the window holes: per storey above the ground floor (the ground floor is shop / room fronts)
	var holes: Array[Rect2] = []
	var wins: Array[Dictionary] = []
	var bay: float = d("bay_corp_m") if corp else d("bay_m")
	var nb: int = maxi(1, int(floor((x1 - x0 - 0.6) / bay)))
	var bw: float = (x1 - x0) / float(nb)
	# PZ2C (perf: the netrun lot's overview, CityNetrunLot "over"): dims.facade_plain builds the wall without its window holes
	# and panes (a few boxes a building instead of thousands of parts at a frame where a window is a pixel or two)
	var plain: bool = bool(def.dims.get("facade_plain", false))
	for s in range(1, 1 if plain else n):
		var fy: float = gf + sm * float(s - 1)
		if corp:
			var r := Rect2(x0 + 0.35, fy + d("ribbon_sill_m"), x1 - x0 - 0.7, d("ribbon_h_m"))
			holes.append(r)
			# per-bay panes, each its own light (offices lit by the bay, not by the floor)
			var nc: int = maxi(1, int(floor(r.size.x / bay)))
			var pw: float = r.size.x / float(nc)
			for i in nc:
				var pr := Rect2(r.position.x + pw * float(i), r.position.y, pw, r.size.y)
				if not _hits(pr, open):
					wins.append({"r": pr, "s": s, "i": i, "corp": true})
			continue
		for i in nb:
			var cx: float = x0 + bw * (float(i) + 0.5)
			var r := Rect2(cx - d("win_w") * 0.5, fy + d("sill_m"), d("win_w"), d("win_h"))
			if _hits(r, open):
				continue  # the cut room shows there (no pane over it)
			holes.append(r)
			wins.append({"r": r, "s": s, "i": i, "corp": false})
	# the ground floor fronts: shop glass where not cut open
	var gholes: Array[Rect2] = []
	for o: Rect2 in open:
		gholes.append(o)
	var all_holes: Array[Rect2] = holes.duplicate()
	all_holes.append_array(gholes)
	for r: Rect2 in cut(Rect2(x0, 0.0, x1 - x0, top + d("parapet_m")), all_holes):
		box_ab(root, "Wall", Vector3(r.position.x, r.position.y, -wt), Vector3(r.end.x, r.end.y, 0.0), wall)
	# the depth: side returns and the back, the roof slab (so the cut rooms read as inside a building)
	box_ab(root, "SideL", Vector3(x0, 0.0, -depth), Vector3(x0 + wt, top + d("parapet_m"), -wt), wall)
	box_ab(root, "SideR", Vector3(x1 - wt, 0.0, -depth), Vector3(x1, top + d("parapet_m"), -wt), wall)
	for rb: Rect2 in cut(Rect2(x0, 0.0, x1 - x0, top), gholes):  # holed behind the cut rooms: L3 shows through, not a dark back
		box_ab(root, "Back", Vector3(rb.position.x, rb.position.y, -depth), Vector3(rb.end.x, rb.end.y, -depth + wt), wall)
	box_ab(root, "Roof", Vector3(x0, top - d("slab_m"), -depth), Vector3(x1, top, -wt), trim)
	# storey slabs (cornice bands proud of the wall) and the parapet cap
	for s in range(1, n):
		var y: float = gf + sm * float(s - 1)
		for r: Rect2 in cut(Rect2(x0, y - d("band_m") * 0.5, x1 - x0, d("band_m")), gholes):
			box_ab(root, "Band", Vector3(r.position.x, r.position.y, -wt), Vector3(r.end.x, r.end.y, d("band_proud_m")), trim)
	box_ab(root, "Cap", Vector3(x0 - 0.1, top + d("parapet_m"), -depth), Vector3(x1 + 0.1, top + d("parapet_m") + 0.18,
		d("band_proud_m")), trim)
	box_ab(root, "Pier", Vector3(x0, 0.0, -wt), Vector3(x0 + d("pier_m"), top + d("parapet_m"), d("band_proud_m") * 0.6), trim)
	box_ab(root, "Pier", Vector3(x1 - d("pier_m"), 0.0, -wt), Vector3(x1, top + d("parapet_m"), d("band_proud_m") * 0.6), trim)
	# the windows: a pane recessed in the hole, a sill under it, its light by A-208 shares
	var wm: ShaderMaterial = window_mat()
	var fams: Dictionary = def.window_cols.get(String(b.get("type", "walkup")), def.window_cols.get("walkup", {}))
	var ls_d: Dictionary = def.window_cols.get("lit_share", {})
	var lit_share: float = float(ls_d.get(String(b.get("type", "walkup")), ls_d.get("default", 0.5)))
	var sillm: ShaderMaterial = trim
	for w: Dictionary in wins:
		var r: Rect2 = w["r"]
		var key: Array = [bid, "win", int(w["s"]), int(w["i"])]
		var pane := quad(root, "Pane", Vector3(r.get_center().x, r.get_center().y, -wt * 0.6), r.size, wm)
		var lit: bool = u(key + ["lit"]) < lit_share
		var lc: Color = _pick_col(fams, u(key + ["col"]))
		pane.set_instance_shader_parameter(&"light_col", Vector3(lc.r, lc.g, lc.b))
		var ek: float = float(def.window_cols.get("emit_k", {}).get(String(b.get("type", "walkup")), 1.0))
		pane.set_instance_shader_parameter(&"lit", lerpf(0.55, 1.0, u(key + ["lk"])) * ek if lit else 0.0)
		pane.set_instance_shader_parameter(&"curtain", 0.0 if bool(w["corp"]) else lerpf(0.2, 0.95, u(key + ["cur"])))
		pane.set_instance_shader_parameter(&"vseed", u(key + ["vs"]) * 100.0)
		if bool(w["corp"]):
			# mullions over the ribbon
			var mx: float = r.position.x + d("mullion_every_m")
			while mx < r.end.x - 0.2:
				box_ab(root, "Mullion", Vector3(mx - 0.04, r.position.y, -wt * 0.6), Vector3(mx + 0.04, r.end.y, -wt * 0.3), trim, false)
				mx += d("mullion_every_m")
		else:
			box_ab(root, "Sill", Vector3(r.position.x - 0.12, r.position.y - 0.1, -wt), Vector3(r.end.x + 0.12, r.position.y,
				0.14), sillm)
			box_ab(root, "Lintel", Vector3(r.position.x - 0.06, r.end.y, -wt), Vector3(r.end.x + 0.06, r.end.y + 0.14, 0.05), sillm)
		# a lit window throws a little light out onto the street (every few: the budget)
		if lit and u(key + ["spill"]) < d("win_spill_share"):
			omni(root, "WinSpill", Vector3(r.get_center().x, r.get_center().y, 0.8), lc, d("win_spill_e"), d("win_spill_r"))
	_clutter(root, b, top, grime)
	if corp:
		corp_dress(root, x0, x1, top + d("parapet_m"), bay, open, bid)
	# spike 6 (no flat wall at overview): every bay x storey cell with no window, room, stairwell or shop gets structure
	for c: Dictionary in cell_plan(b, open):
		if String(c["kind"]) != "flat":
			_dress_cell(root, c, bid, corp, trim, grime)
	return root


## Spike 6: the facade's bay x storey cells (ground floor included) and what each holds: "window" (a pane or ribbon is
## there), "open" (a cut room, stairwell or shop), else a structure drawn on the kit stream from `facade_fill` (corp:
## lobby glass, louvres; working: a shutter bay, a bricked-up window, a sign bracket, AC and pipes), "flat" only while
## the flat share stays under `facade_fill.max_flat_share`. Pure.
func cell_plan(b: Dictionary, open: Array[Rect2] = []) -> Array[Dictionary]:
	var ff: Dictionary = def.dims.get("facade_fill", {})
	var bid: String = String(b.get("id", "b"))
	var x0: float = float(b["x0"])
	var x1: float = float(b["x1"])
	var n: int = int(b.get("storeys", 3))
	var gf: float = d("ground_floor_m")
	var sm: float = d("storey_m")
	var corp: bool = String(b.get("type", "")) in ["corp_tower", "office_tower", "office_slab"]
	var bay: float = d("bay_corp_m") if corp else d("bay_m")
	var nb: int = maxi(1, int(floor((x1 - x0 - 0.6) / bay)))
	var bw: float = (x1 - x0) / float(nb)
	var kinds: Array = ff.get("corp_kinds" if corp else "work_kinds", ["flat"])
	var max_flat: float = float(ff.get("max_flat_share", 0.15))
	var cells: Array[Dictionary] = []
	var tot: float = 0.0
	var flat_a: float = 0.0
	for s in range(0, n):
		var y0: float = 0.0 if s == 0 else gf + sm * float(s - 1)
		var y1: float = gf if s == 0 else y0 + sm
		for i in nb:
			var r := Rect2(x0 + bw * float(i) + 0.15, y0 + 0.2, bw - 0.3, y1 - y0 - 0.4)
			tot += r.get_area()
			var kind: String = ""
			if _hits(r.grow(-0.2), open):
				kind = "open"
			elif s > 0:
				kind = "window"  # every upper cell holds a pane (walk-ups) or the ribbon (corp)
			else:
				var pick: float = u([bid, "cell", s, i])
				kind = String(kinds[int(pick * float(kinds.size())) % kinds.size()]) if not kinds.is_empty() else "flat"
				if kind == "flat" and (flat_a + r.get_area()) / maxf(tot, 0.001) > max_flat:
					kind = String(kinds[(int(pick * float(kinds.size())) + 1) % kinds.size()])
				if kind == "flat":
					flat_a += r.get_area()
			cells.append({"r": r, "kind": kind, "s": s, "i": i})
	return cells


## Spike 6: the flat share of building `b`'s facade (the cells left plain, by area) under `cell_plan`. Pure.
func flat_share(b: Dictionary, open: Array[Rect2] = []) -> float:
	var tot: float = 0.0
	var flat: float = 0.0
	for c: Dictionary in cell_plan(b, open):
		var a: float = (c["r"] as Rect2).get_area()
		tot += a
		if String(c["kind"]) == "flat":
			flat += a
	return flat / maxf(tot, 0.001)


## Spike 6: one cell's structure (readable at overview: big shapes, strong value steps).
func _dress_cell(root: Node3D, c: Dictionary, bid: String, corp: bool, trim: ShaderMaterial, grime: float) -> void:
	var r: Rect2 = c["r"]
	var key: Array = [bid, "cell", int(c["s"]), int(c["i"])]
	var cx: float = r.get_center().x
	match String(c["kind"]):
		"lobby":
			box_ab(root, "LobbyGlass", Vector3(r.position.x, r.position.y, -0.12), Vector3(r.end.x, r.end.y - 0.4, -0.08), surface("corp_glass"), false)
			var lc: Color = def.light_presets.get("corp", {}).get("key", Color(0.55, 0.48, 1.0))
			box_ab(root, "LobbyGlow", Vector3(r.position.x + 0.3, r.position.y, -0.6), Vector3(r.end.x - 0.3, r.end.y - 0.6, -0.55), emit(lc, 0.5), false)
			var mx: float = r.position.x
			while mx <= r.end.x + 0.01:
				box_ab(root, "LobbyMullion", Vector3(mx - 0.05, r.position.y, -0.1), Vector3(mx + 0.05, r.end.y - 0.4, 0.04), surface("metal_fin"), false)
				mx += r.size.x / 3.0
			box_ab(root, "LobbyCanopy", Vector3(r.position.x - 0.15, r.end.y - 0.45, 0.0), Vector3(r.end.x + 0.15, r.end.y - 0.3, 1.2), surface("metal_fin"))
		"louvre":
			var ly: float = r.position.y + 0.4
			while ly < r.end.y - 0.3:
				box_ab(root, "Louvre", Vector3(r.position.x, ly, -0.05), Vector3(r.end.x, ly + 0.12, 0.12), surface("metal_fin"), false)
				ly += 0.32
		"shutter":
			box_ab(root, "BayShutter", Vector3(r.position.x, r.position.y - 0.2, 0.02), Vector3(r.end.x, r.end.y - 0.6, 0.1), surface("shutter", 0.7, r.position.y, r.end.y, 7.0))
			box_ab(root, "BayShutterBox", Vector3(r.position.x - 0.1, r.end.y - 0.6, 0.0), Vector3(r.end.x + 0.1, r.end.y - 0.25, 0.3), surface("metal_dirty", 0.6))
			if u(key + ["g"]) < 0.5:
				graffiti(root, cx, r.position.y + 1.0, 0.11, "cg%s%d" % [bid, int(c["i"])])
		"bricked":
			var w: float = minf(r.size.x * 0.6, d("win_w") * 1.2)
			box_ab(root, "BrickedWin", Vector3(cx - w * 0.5, r.position.y + 0.9, -0.08), Vector3(cx + w * 0.5, r.end.y - 0.5, 0.0), surface("brick", 0.8, r.position.y, r.end.y, 5.0), false)
			box_ab(root, "BrickedLintel", Vector3(cx - w * 0.5 - 0.1, r.end.y - 0.5, -0.05), Vector3(cx + w * 0.5 + 0.1, r.end.y - 0.32, 0.08), trim)
		"sign":
			var sc: Color = def.sign_cols[int(u(key + ["c"]) * 97.0) % def.sign_cols.size()]
			box(root, "SignBracket", Vector3(cx, r.end.y - 0.7, 0.45), Vector3(0.08, 0.08, 0.9), surface("metal_dark"), false)
			box(root, "SignBox", Vector3(cx, r.end.y - 1.2, 0.85), Vector3(0.14, 0.8, 0.6), surface("sign_box"))
			box(root, "SignFace", Vector3(cx + 0.08, r.end.y - 1.2, 0.85), Vector3(0.02, 0.62, 0.46), emit(sc, 2.4), false)
			box_ab(root, "SignWall", Vector3(r.position.x + 0.2, r.position.y + 0.6, -0.04), Vector3(r.end.x - 0.2, r.end.y - 1.9, 0.02), surface("plank", grime), false)
		"ac":
			var ay: float = r.position.y + r.size.y * 0.55
			box(root, "CellAC", Vector3(cx, ay, 0.35), Vector3(0.9, 0.6, 0.6), surface("metal_dirty", grime))
			box(root, "CellACGrille", Vector3(cx, ay, 0.66), Vector3(0.7, 0.44, 0.02), surface("metal_dark"), false)
			cyl(root, "DrainPipe", Vector3(r.end.x - 0.25, (r.position.y + r.end.y) * 0.5, 0.12), 0.07, r.size.y + 0.4, surface("pipe_water"), Vector3.ZERO, 8)
			box_ab(root, "WallPanel", Vector3(r.position.x + 0.2, r.position.y, -0.03), Vector3(cx - 0.6, r.end.y - 0.6, 0.02), surface("panel", grime), false)


func _pick_col(fams: Dictionary, x: float) -> Color:
	var keys: Array = fams.keys()
	IdSort.sort_ids(keys)
	var acc: float = 0.0
	var tot: float = 0.0
	for k: String in keys:
		tot += float(fams[k])
	for k: String in keys:
		acc += float(fams[k]) / maxf(tot, 0.001)
		if x <= acc:
			return def.window_cols.get("families", {}).get(k, Color(1.0, 0.7, 0.4))
	return Color(1.0, 0.7, 0.4)


## Working-class dressing (A-208 clutter_k): AC units under windows, a tank and a shack on the roof, a dish; corp: a clean
## plant screen and a crown strip in the corp colour.
func _clutter(root: Node3D, b: Dictionary, top: float, grime: float) -> void:
	var bid: String = String(b.get("id", "b"))
	var x0: float = float(b["x0"])
	var x1: float = float(b["x1"])
	var ck: float = def.clutter_of(float(b.get("wealth", 0.5)))
	var metal: ShaderMaterial = surface("metal_dirty", grime, 0.0, top, 2.0)
	var roof_top: float = top + d("parapet_m") + 0.18
	if ck <= 0.0:
		var cc: Color = def.light_presets.get("corp", {}).get("key", Color(0.55, 0.48, 1.0))
		box_ab(root, "CrownStrip", Vector3(x0, top + d("parapet_m") - 0.12, d("band_proud_m") + EPS), Vector3(x1, top +
			d("parapet_m"), d("band_proud_m") + 0.03), emit(cc, def.sign_emit * 0.6), false)
		box_ab(root, "PlantScreen", Vector3(x0 + 2.0, roof_top, -6.0), Vector3(x1 - 3.0, roof_top + 1.6, -5.6), surface("panel_clean"))
		return
	var xx: float = x0 + 1.2
	var i: int = 0
	while xx < x1 - 1.0:
		if u([bid, "ac", i]) < float(def.dims.get("ac_share", 0.3)) * ck * 2.0:
			var y: float = d("ground_floor_m") + d("storey_m") * float(int(u([bid, "acy", i]) * 2.0)) + 0.4
			box(root, "AC", Vector3(xx, y, 0.35), Vector3(0.8, 0.55, 0.6), metal)
			box(root, "ACGrille", Vector3(xx, y, 0.66), Vector3(0.6, 0.4, 0.02), surface("metal_dark"), false)
		xx += d("bay_m")
		i += 1
	if u([bid, "tank"]) < 0.4 + ck * 0.5:
		var tx: float = lerpf(x0 + 2.0, x1 - 2.0, u([bid, "tx"]))
		cyl(root, "Tank", Vector3(tx, roof_top + 1.3, -4.0), 1.0, 2.0, metal)
		for k in 4:
			box(root, "TankLeg", Vector3(tx - 0.7 + 1.4 * float(k % 2), roof_top + 0.15, -4.0 - 0.7 + 1.4 * float(k >> 1)),
				Vector3(0.1, 0.5, 0.1), metal)
	if u([bid, "shack"]) < ck:
		var sx: float = lerpf(x0 + 1.5, x1 - 4.0, u([bid, "sx"]))
		box_ab(root, "Shack", Vector3(sx, roof_top, -7.0), Vector3(sx + 2.6, roof_top + 2.0, -4.6), surface("metal_rust", grime, roof_top, roof_top + 2.0))
		var lc: Color = def.window_cols.get("families", {}).get("warm", Color(1, 0.7, 0.4))
		box_ab(root, "ShackWin", Vector3(sx + 0.6, roof_top + 0.8, -4.6), Vector3(sx + 1.4, roof_top + 1.5, -4.55), emit(lc, 2.0), false)
	if u([bid, "dish"]) < 0.6 * ck:
		var dx: float = lerpf(x0 + 1.0, x1 - 1.0, u([bid, "dx"]))
		var dish := cyl(root, "Dish", Vector3(dx, roof_top + 0.9, -1.5), 0.55, 0.08, metal, Vector3(deg_to_rad(70.0), 0.0, deg_to_rad(20.0)))
		dish.name = "Dish"
		box(root, "DishPole", Vector3(dx, roof_top + 0.4, -1.6), Vector3(0.06, 0.8, 0.06), metal)
	# laundry line across a window bay (cloth colours of look208)
	if u([bid, "laundry"]) < 0.5 * ck:
		var ly: float = d("ground_floor_m") + d("storey_m") + d("sill_m") - 0.2
		var lx: float = lerpf(x0 + 1.0, x1 - 4.0, u([bid, "lx"]))
		box(root, "Line", Vector3(lx + 1.5, ly, 0.55), Vector3(3.0, 0.02, 0.02), metal, false)
		var cols: PackedColorArray = def.dims.get("cloth_cols", PackedColorArray([Color(0.9, 0.85, 0.75)]))
		for k in 5:
			var cc2: Color = cols[int(u([bid, "cloth", k]) * 97.0) % cols.size()]
			var cm := surface("cloth")
			var mat2: ShaderMaterial = cm.duplicate() as ShaderMaterial
			mat2.set_shader_parameter(&"albedo", Vector3(cc2.r, cc2.g, cc2.b))
			box(root, "Cloth", Vector3(lx + 0.3 + 0.55 * float(k), ly - 0.35, 0.55), Vector3(0.42, lerpf(0.4, 0.75, u([bid, "ch", k])), 0.03), mat2)


## A room shell cut open toward the camera: `r` {id, kind, x0, x1, y0, y1} at its open face `zf`, `depth` deep; floor,
## ceiling, side and back walls, the kind's props and lights (light_presets), the traces of use when `lived` (A-213: never a body).
func room(r: Dictionary, zf: float, depth: float, lived: bool = true) -> Node3D:
	var root := Node3D.new()
	var rid: String = str(r.get("id", "r"))
	var kind: String = String(r.get("kind", "terminal"))
	root.name = "Room_%s_%s" % [rid, kind]
	var x0: float = float(r["x0"])
	var x1: float = float(r["x1"])
	var y0: float = float(r["y0"])
	var y1: float = float(r["y1"])
	var wt: float = d("wall_m")
	var zb: float = zf - depth
	var lp: Dictionary = def.light_presets.get(kind, def.light_presets.get("terminal", {})).duplicate()
	# spike 4 (room variety): the room's own look from its host and a hash of its id (the bridge sets variant / host /
	# mirror / temp / wear so no two neighbours match; the lab's rooms fall back to the hash)
	var rv: Dictionary = room_look(r)
	var corp_host: bool = String(rv["host"]) == "corp"
	var rl: Dictionary = def.dims.get("room_look", {})
	var t: float = float(rv["temp"])
	var warm: Color = rl.get("warm", Color(1.0, 0.68, 0.4))
	var cold: Color = rl.get("cold", Color(0.7, 0.86, 1.0))
	var kc: Color = lp.get("key", Color(1.0, 0.75, 0.5))
	lp["key"] = kc.lerp(warm, t) if t > 0.0 else kc.lerp(cold, -t)
	if not corp_host:
		var sc: Color = lp.get("screen", Color(0.4, 0.85, 1.0))
		lp["screen"] = sc.lerp(def.sign_cols[int(rv["variant"]) % def.sign_cols.size()], float(rl.get("screen_mix", 0.45)))
	var wall_name: String = String(rl.get("corp_wall", "panel_clean")) if corp_host else String(lp.get("wall", "plaster"))
	var grime_r: float = float(lp.get("grime", 0.25)) * (0.3 if corp_host else 1.0 + float(rl.get("work_grime", 0.5)))
	var wall: ShaderMaterial = surface(wall_name, grime_r, y0, y1, u([rid, "w"]) * 10.0)
	var floor_m: ShaderMaterial = surface(String(rl.get("corp_floor", "floor_epoxy")) if corp_host else String(lp.get("floor", "tile")))
	var shell: ShaderMaterial = surface("concrete_cut")
	box_ab(root, "Floor", Vector3(x0, y0 - d("slab_m"), zb), Vector3(x1, y0, zf), floor_m)
	box_ab(root, "Ceiling", Vector3(x0, y1, zb), Vector3(x1, y1 + d("slab_m"), zf), shell)
	box_ab(root, "Back", Vector3(x0, y0, zb - wt), Vector3(x1, y1, zb), wall)
	box_ab(root, "SideL", Vector3(x0 - wt, y0 - d("slab_m"), zb - wt), Vector3(x0, y1 + d("slab_m"), zf), shell)
	box_ab(root, "SideR", Vector3(x1, y0 - d("slab_m"), zb - wt), Vector3(x1 + wt, y1 + d("slab_m"), zf), shell)
	# wainscot / cable tray detail on the back wall
	box_ab(root, "Skirting", Vector3(x0, y0, zb), Vector3(x1, y0 + 0.12, zb + 0.04), surface("metal_dark"), false)
	box_ab(root, "Tray", Vector3(x0, y1 - 0.35, zb), Vector3(x1, y1 - 0.25, zb + 0.35), surface("metal_dirty"))
	var key: Color = lp.get("key", Color(1.0, 0.75, 0.5))
	var acc: Color = lp.get("accent", Color(0.4, 0.8, 1.0))
	var kk: float = def.room_light_k
	# spike 5 (value at overview): the back wall's structure, a hard key from one side (or the centre) and how dark the
	# room is come from the room's frame, so neighbours differ in silhouette and value, not only in hue
	_room_frame(root, rid, int(rv["back"]), int(rv["soffit"]), bool(rv["ladder"]), x0, x1, y0, y1, zb, zf, corp_host)
	var dim_k: Array = rl.get("dim_k", [1.0, 0.55, 0.28])
	var dk: float = float(dim_k[clampi(int(rv["dim"]), 0, dim_k.size() - 1)])
	var side_at: Array = rl.get("key_side_at", [0.12, 0.88, 0.5])
	var lx: float = lerpf(x0, x1, float(side_at[clampi(int(rv["key_side"]), 0, side_at.size() - 1)]))
	var reach: float = float(rl.get("side_reach", 0.75)) if int(rv["key_side"]) != 2 else 0.9
	box(root, "Fixture", Vector3(lx, y1 - 0.06, zb + depth * 0.45), Vector3(1.4, 0.08, 0.3), emit(key.lerp(Color.WHITE, 0.4), 6.0 * maxf(dk, 0.4)), false)
	omni(root, "Key", Vector3(lx, y1 - 0.4, zb + depth * 0.5), key, float(lp.get("key_e", 2.0)) * kk * dk, (x1 - x0) * reach, true)
	omni(root, "Fill", Vector3((x0 + x1) * 0.5, y0 + 1.0, zf - 0.6), key.lerp(acc, 0.5), float(lp.get("fill_e", 0.5)) * kk * lerpf(1.0, dk, 0.6), (x1 - x0) * 0.8)
	# the props in their own node, mirrored about the room's centre for half the variants (a different room, same kit)
	var props := Node3D.new()
	props.name = "Props"
	root.add_child(props)
	var pset: Array = (rl.get("kind_props", {}) as Dictionary).get(kind, [kind])
	var prop_kind: String = String(pset[int(rv["variant"]) % pset.size()]) if not pset.is_empty() else kind
	# spike 7 (A-217): the modeled interior (the combat-backdrop cutaway kit's sets, and the new ones in its language);
	# the spike 4 prop sets stay as the fallback when the def has no interior sets
	if _interior(props, rid, kind, rv, corp_host, x0, x1, y0, y1, zb, zf, lp):
		prop_kind = ""
	match prop_kind:
		"":
			pass
		"server_rack":
			_props_racks(props, rid, x0, x1, y0, y1, zb, zf, lp)
		"router":
			_props_router(props, rid, x0, x1, y0, y1, zb, zf, lp)
		"mainframe":
			_props_mainframe(props, rid, x0, x1, y0, y1, zb, zf, lp)
		"cache":
			_props_cache(props, rid, x0, x1, y0, y1, zb, zf, lp)
		"vault":
			_props_vault(props, rid, x0, x1, y0, y1, zb, zf, lp)
		_:
			_props_terminal(props, rid, x0, x1, y0, y1, zb, zf, lp)
	if lived and not corp_host:
		var tx: float = lerpf(x0 + 1.2, x1 - 1.2, float(lp.get("traces_at", 0.5)))
		traces(props, rid, Vector3(tx, y0, zb + float(lp.get("traces_z", 0.6))), float(lp.get("desk_y", 0.8)))
	_room_accent(props, rid, int(rv["wear"]), corp_host, x0, x1, y0, y1, zb, zf, lp)
	if bool(rv["mirror"]):
		props.transform = Transform3D(Basis.from_scale(Vector3(-1.0, 1.0, 1.0)), Vector3(x0 + x1, 0.0, 0.0))
	# the cut's poché edge: the shell's faces toward the camera read lighter (a thin trim at the opening)
	NetrunRoomLife.attach(self, root, {"x0": x0, "x1": x1, "y0": y0, "y1": y1, "zb": zb, "zf": zf}, kind, not bool(r.get("up", false)), rid)  # PLU1 NR4
	var edge: ShaderMaterial = surface("cut_edge")
	box_ab(root, "EdgeT", Vector3(x0 - wt, y1 + d("slab_m"), zf - 0.05), Vector3(x1 + wt, y1 + d("slab_m") + 0.06, zf + EPS), edge, false)
	box_ab(root, "EdgeB", Vector3(x0 - wt, y0 - d("slab_m") - 0.06, zf - 0.05), Vector3(x1 + wt, y0 - d("slab_m"), zf + EPS), edge, false)
	return root


## Spike 4: room `r`'s look: {variant, host ("corp" clean cold glass / "work" warm clutter), mirror, temp (-1 cold ..
## 1 warm), wear (the accent)}; the bridge's values, else drawn from the room's id.
func room_look(r: Dictionary) -> Dictionary:
	var rid: String = str(r.get("id", "r"))
	var host: String = String(r.get("host", "work"))
	var v: int = int(r.get("variant", int(u([rid, "variant"]) * 8.0)))
	var tdef: float = (-0.45 - 0.4 * u([rid, "temp"])) if host == "corp" else (0.1 + 0.55 * u([rid, "temp"]))
	var fr: int = int(u([rid, "frame"]) * 36.0)
	return {"variant": v, "host": host, "mirror": bool(r.get("mirror", v % 2 == 1)), "temp": float(r.get("temp", tdef)),
		"wear": int(r.get("wear", v / 2 % 4)), "back": int(r.get("back", fr / 9)), "key_side": int(r.get("key_side", (fr / 3) % 3)),
		"dim": int(r.get("dim", fr % 3)), "soffit": int(r.get("soffit", int(u([rid, "soffit"]) * 3.0))),
		"ladder": bool(r.get("ladder", u([rid, "ladder"]) < 0.3)), "rig": int(r.get("rig", 0))}


## Spike 7 (A-217): the interior set for a room of `kind` on `host` with `variant` (dims.interior: kind_sets lists the
## sets a kind may take, the variant picks one; a corp host takes corp_sets first for the kinds in corp_kinds), "" when
## the def has none. Pure.
func interior_set_of(kind: String, host: String, variant: int) -> String:
	return interior_set_in(def.dims.get("interior", {}), kind, host, variant)


## Craft pass: the light rig families set `set_name` may take (interior.rig.set_families: family names into
## rig.families, the set's home first); [] when the set has one fixed hue (rig.cols). Pure.
static func rig_families_in(it: Dictionary, set_name: String) -> Array:
	return ((it.get("rig", {}) as Dictionary).get("set_families", {}) as Dictionary).get(set_name, [])


## Craft pass: the hue of set `set_name`'s light rig `rig` (an index into its families, wrapping), else the set's fixed
## rig.cols hue ("vault_b" lights as "vault"). Pure.
static func rig_col_in(it: Dictionary, set_name: String, rig: int) -> Color:
	var rd: Dictionary = it.get("rig", {})
	var fams: Array = rig_families_in(it, set_name)
	if not fams.is_empty():
		var fc: Dictionary = rd.get("families", {})
		var fn: String = String(fams[posmod(rig, fams.size())])
		if fc.has(fn):
			return fc[fn]
	var cols: Dictionary = rd.get("cols", {})
	return cols.get(set_name, cols.get(set_name.trim_suffix("_b"), Color(1.0, 0.8, 0.5)))


## Craft pass: the family a room of set `set_name` on rig `rig` lights in (what reads as "the same rig" down a row): its
## family name, else the family nearest its fixed hue (ties by name). Pure.
static func rig_key_in(it: Dictionary, set_name: String, rig: int) -> String:
	var fams: Array = rig_families_in(it, set_name)
	if not fams.is_empty():
		return String(fams[posmod(rig, fams.size())])
	var fc: Dictionary = (it.get("rig", {}) as Dictionary).get("families", {})
	var col: Color = rig_col_in(it, set_name, rig)
	var best: String = set_name
	var best_d: float = INF
	var names: Array = fc.keys()
	IdSort.sort_ids(names)
	for fn: String in names:
		var f: Color = fc[fn]
		var dd: float = Vector3(f.r - col.r, f.g - col.g, f.b - col.b).length()
		if dd < best_d:
			best_d = dd
			best = fn
	return best


## The same lookup on a def's dims.interior dictionary `it` (the bridge uses it to keep adjacent rooms' sets apart). Pure.
static func interior_set_in(it: Dictionary, kind: String, host: String, variant: int) -> String:
	var ks: Dictionary = it.get("kind_sets", {})
	if ks.is_empty():
		return ""
	var lst: Array = ks.get(kind, ks.get("_", []))
	if host == "corp" and (it.get("corp_kinds", []) as Array).has(kind):
		lst = it.get("corp_sets", lst)
	return String(lst[posmod(variant, lst.size())]) if not lst.is_empty() else ""


## Spike 7: the interior's layout for room `rid` of set `set_name` (w m wide, h m high, d m deep). Spike 8 (fewer, bigger
## silhouettes): the set's hero against the back wall, then 2-3 supporting props (interior.support_n): the back row's
## wall props first, the rest in the open row in front (no taller than interior.open_h_m, so the back row reads over
## them); the clutter at a front corner is its own row (shown only at close, see _interior). Each entry {name, u (m
## from the room's left), v_back (m from the back wall to the prop's back), row}. Drawn on the kit stream; pure.
func interior_plan(rid: String, set_name: String, w: float, h: float, d: float, variant: int) -> Array[Dictionary]:
	var it: Dictionary = def.dims.get("interior", {})
	var st: Dictionary = (it.get("sets", {}) as Dictionary).get(set_name, {})
	var out: Array[Dictionary] = []
	if st.is_empty():
		return out
	var gap: float = float(it.get("gap_m", 0.15))
	var hmax: float = h - float(it.get("head_m", 0.3))
	var open_h: float = float(it.get("open_h_m", 1.5))
	var sn: Array = it.get("support_n", [2, 3])
	var n_sup: int = int(sn[0]) + int(u([rid, "support"]) * float(int(sn[sn.size() - 1]) - int(sn[0]) + 1))
	var wall: Array = (st.get("wall", []) as Array).duplicate()
	var shift: int = posmod(variant + int(u([rid, "wall"]) * 7.0), maxi(wall.size(), 1))
	for i in shift:
		wall.push_back(wall.pop_front())
	var hero: String = String(st.get("hero", ""))
	if hero != "" and u([rid, "hero"]) < float(it.get("hero_share", 1.0)):
		wall.push_front(hero)
	# the back row: the hero (or the first wall prop that fits) and up to n_sup - 1 wall props beside it
	var x: float = gap
	var i2: int = 0
	var n_back: int = 0
	while i2 < wall.size() and x < w - 0.6 and n_back < n_sup:
		var nm: String = String(wall[i2])
		i2 += 1
		var cat: Array = prop_cat(nm)
		if cat.is_empty() or float(cat[2]) > hmax or float(cat[0]) > w - x - gap or float(cat[1]) > d * 0.45:
			continue
		out.append({"name": nm, "u": x, "v_back": float(it.get("back_gap_m", 0.1)), "row": "back"})
		x += float(cat[0]) + gap
		n_back += 1
	# the open row: the remaining support (at least one), low enough to read over
	var left_n: int = maxi(n_sup + 1 - n_back, 1)
	var opens: Array = (st.get("open", []) as Array).duplicate()
	var ox: float = gap + u([rid, "ox"]) * 0.6
	var back_d: float = float(it.get("back_row_m", 1.2))
	for k in opens.size():
		if left_n <= 0:
			break
		var nm2: String = String(opens[posmod(k + variant, opens.size())])
		var cat2: Array = prop_cat(nm2)
		if cat2.is_empty() or float(cat2[2]) > minf(open_h, hmax) or float(cat2[0]) > w - ox - gap:
			continue
		out.append({"name": nm2, "u": ox, "v_back": back_d + float(it.get("open_gap_m", 0.5)), "row": "open"})
		ox += float(cat2[0]) + gap + float(it.get("open_spacing_m", 0.6))
		left_n -= 1
		if ox > w - 1.0:
			break
	# clutter: one at a front corner, by the draw
	var cl: Array = st.get("clutter", [])
	if not cl.is_empty():
		var nm3: String = String(cl[int(u([rid, "clutter"]) * float(cl.size())) % cl.size()])
		var cat3: Array = prop_cat(nm3)
		if not cat3.is_empty() and float(cat3[0]) < w - 0.4:
			var left: bool = u([rid, "cside"]) < 0.5
			out.append({"name": nm3, "u": gap if left else w - float(cat3[0]) - gap, "v_back": d - float(cat3[1]) - float(it.get("front_gap_m", 0.5)), "row": "clutter"})
	return out


## Spike 7: a prop's footprint [cells across, deep, height m] from the ported kit or the new sets ([] when unknown).
static func prop_cat(nm: String) -> Array:
	if NetrunCutawayProps.CAT.has(nm):
		return NetrunCutawayProps.CAT[nm]
	if NetrunInteriorProps.CAT.has(nm):
		return NetrunInteriorProps.CAT[nm]
	return []


## Spike 7: builds the room's modeled interior into `props` (false when the def has no interior sets): the set by kind,
## host and variant, laid out by interior_plan, every prop through NetrunCutawayCtx into one lit and one glowing mesh.
func _interior(props: Node3D, rid: String, kind: String, rv: Dictionary, corp: bool, x0: float, x1: float, y0: float,
		y1: float, zb: float, zf: float, lp: Dictionary = {}) -> bool:
	var set_name: String = interior_set_of(kind, "corp" if corp else "work", int(rv["variant"]))
	if set_name == "":
		return false
	var it: Dictionary = def.dims.get("interior", {})
	var rig: Dictionary = it.get("rig", {})
	# the set's rig hue ("vault_b" lights as "vault"), pulled toward the room's key (warm work / cool corp: contrast
	# between neighbours, spike 6's warmth)
	var set_col: Color = rig_col_in(it, set_name, int(rv.get("rig", 0)))
	var col: Color = set_col.lerp(lp.get("key", set_col), float(rig.get("wash_temp_mix", 0.0)))
	var plan: Array[Dictionary] = interior_plan(rid, set_name, x1 - x0, y1 - y0, zf - zb, int(rv["variant"]))
	# spike 8: the hero and support in one pass, the clutter in its own (close-only) node
	var used: float = 0.0
	for pass_i in 2:
		var ctx: NetrunCutawayCtx = interior_ctx(rid, set_name, col, (x1 - x0) * (y1 - y0))
		ctx.emit_front = used  # one emitter cap per room, clutter included
		var n: int = 0
		for p: Dictionary in plan:
			if (String(p["row"]) == "clutter") != (pass_i == 1):
				continue
			var cat: Array = prop_cat(String(p["name"]))
			# the prop's front-left floor corner: its back v_back off the back wall
			ctx.origin = Vector3(x0 + float(p["u"]), y0, zb + float(p["v_back"]) + float(cat[1]))
			if not NetrunCutawayProps.build(ctx, String(p["name"])):
				NetrunInteriorProps.build(ctx, String(p["name"]))
			n += 1
		used = ctx.emit_front
		if n == 0:
			continue
		var holder: Node3D = props
		if pass_i == 1:
			holder = Node3D.new()
			holder.name = "InteriorClutter"
			holder.add_to_group(LOD_CLOSE_GROUP)
			props.add_child(holder)
		ctx.commit(holder, _interior_body(rid, y0, y1), _interior_glow(), "Interior_%s_" % set_name)
	# the set's own light rig: a coloured wash on the back wall (the set's hue, like the cutaway rooms' practicals)
	# and a softer front light so the furniture's fronts read; both follow the room's dim step (value variety)
	var rl: Dictionary = def.dims.get("room_look", {})
	var dim_k: Array = rl.get("dim_k", [1.0])
	var dk: float = float(dim_k[clampi(int(rv["dim"]), 0, dim_k.size() - 1)])
	var w: float = x1 - x0
	omni(props, "InteriorWash", Vector3((x0 + x1) * 0.5, lerpf(y0, y1, float(rig.get("wash_y_k", 0.55))), zb + float(rig.get("wash_z_m", 1.1))),
		col, float(rig.get("wash_e", 2.0)) * def.room_light_k * dk, w * float(rig.get("wash_reach_k", 0.75)))
	omni(props, "InteriorFront", Vector3((x0 + x1) * 0.5, y0 + 1.2, zf - float(rig.get("front_z_m", 0.9))),
		col.lerp(Color.WHITE, float(rig.get("front_mix", 0.35))), float(rig.get("front_e", 1.0)) * def.room_light_k * lerpf(1.0, dk, 0.5), Vector2(w, zf - zb).length() * float(rig.get("front_reach_k", 0.7)))
	props.set_meta(&"interior", set_name)
	return true


## Spike 8: the drawing context for a room of set `set_name` whose wash is `col`, opening `room_m2`: the kit palette,
## the emitter cap and the body tones (the rig hue toward the house neutral, interior.body). Pure.
func interior_ctx(rid: String, set_name: String, col: Color, room_m2: float) -> NetrunCutawayCtx:
	var it: Dictionary = def.dims.get("interior", {})
	var bd: Dictionary = it.get("body", {})
	var ctx := NetrunCutawayCtx.new(it.get("pal", {}), float(it.get("emit_k", 1.6)))
	ctx.lit_gain = float(it.get("lit_gain", 1.0))
	ctx.big_emit_k = float(it.get("big_emit_k", 1.0))
	ctx.big_m2 = float(it.get("big_emit_m2", 1000.0))
	ctx.draw = func(n: int) -> float: return u([rid, "pyr", n]) * TAU
	ctx.emit_cap = float(it.get("emit_cap", 1.0))
	ctx.room_m2 = room_m2
	if not bd.is_empty():
		var neutral: Color = bd.get("neutral", Color(0.4, 0.4, 0.45))
		ctx.tone = neutral.lerp(col, float(bd.get("tone_rig_k", 0.3))).srgb_to_linear()
		ctx.tone.a = 1.0
		ctx.sat_k = float(bd.get("sat_k", 0.25))
		ctx.tone_mix = float(bd.get("tone_mix", 0.5))
		ctx.val_lo = float(bd.get("val_lo", 0.04))
		ctx.val_hi = float(bd.get("val_hi", 0.2))
		ctx.val_ref = float(bd.get("val_ref", 0.6))
		ctx.val_gamma = float(bd.get("val_gamma", 1.0))
	return ctx


## Spike 8: the props' lit material: the walls' surface shader (value noise, grime from the room's floor `y0` to its
## ceiling `y1`, the layer's ink) on the vertex colours, one per room (its grime frame and seed).
func _interior_body(rid: String, y0: float, y1: float) -> Material:
	var bd: Dictionary = (def.dims.get("interior", {}) as Dictionary).get("body", {})
	var key: String = "interior_body|%s" % rid
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = SURFACE
		m.set_shader_parameter(&"vcol", true)
		m.set_shader_parameter(&"albedo", Vector3.ONE)
		m.set_shader_parameter(&"rough", float(bd.get("rough", 0.75)))
		m.set_shader_parameter(&"var_k", float(bd.get("var_k", 0.2)))
		m.set_shader_parameter(&"grime", float(bd.get("grime", 0.3)))
		m.set_shader_parameter(&"foot_y", y0)
		m.set_shader_parameter(&"top_y", y1)
		m.set_shader_parameter(&"seed", u([rid, "body"]) * 9.0)
		m.set_shader_parameter(&"splash_m", d("splash_m"))
		m.set_shader_parameter(&"streak_per_m", d("streak_per_m"))
		m.set_shader_parameter(&"ramp_y0", ramp.x)
		m.set_shader_parameter(&"ramp_y1", ramp.y)
		m.set_shader_parameter(&"ramp_k", ramp.z)
		_mats[key] = m
	return _mats[key]


func _interior_glow() -> Material:
	if not _mats.has("interior_glow"):
		var m := ShaderMaterial.new()
		m.shader = VCOL_EMIT
		var it: Dictionary = def.dims.get("interior", {})
		m.set_shader_parameter(&"row_m", float(it.get("glow_row_m", 0.09)))
		m.set_shader_parameter(&"row_dark", float(it.get("glow_row_dark", 0.45)))
		_mats["interior_glow"] = m
	return _mats["interior_glow"]


## Spike 5: the room's structure (silhouette at overview): back wall `back` 0 plain, 1 high windows (cold light behind
## frosted panes, mullions), 2 a full-height shelving wall, 3 exposed brick with a riser pipe; a dropped soffit /
## bulkhead over one side (`soffit` 1 left, 2 right) that cuts the opening's outline; a steel ladder to a ceiling hatch.
func _room_frame(root: Node3D, rid: String, back: int, soffit: int, ladder: bool, x0: float, x1: float, y0: float, y1: float,
		zb: float, zf: float, corp: bool) -> void:
	var rl: Dictionary = def.dims.get("room_look", {})
	var w: float = x1 - x0
	var h: float = y1 - y0
	match back:
		1:
			var wc: Color = rl.get("window_col", Color(0.55, 0.7, 1.0))
			var n: int = 3 if w > 5.0 else 2
			var pw: float = (w - 1.2) / float(n)
			for i in n:
				var cx: float = x0 + 0.6 + pw * (float(i) + 0.5)
				box(root, "BackWindow", Vector3(cx, y1 - 0.75 - 0.35, zb + 0.02), Vector3(pw - 0.25, 0.7, 0.02), emit(wc, float(rl.get("window_k", 1.4))), false)
				box(root, "Mullion", Vector3(cx, y1 - 1.1, zb + 0.05), Vector3(0.05, 0.72, 0.05), surface("metal_dark"), false)
				box(root, "Sill", Vector3(cx, y1 - 1.47, zb + 0.08), Vector3(pw - 0.15, 0.06, 0.16), surface("concrete_cut"), false)
		2:
			var sx0: float = lerpf(x0, x1, 0.08)
			var sx1: float = lerpf(x0, x1, 0.62)
			for s in 5:
				var sy: float = y0 + 0.15 + (h - 0.5) * float(s) / 4.0
				box_ab(root, "Shelf", Vector3(sx0, sy, zb), Vector3(sx1, sy + 0.05, zb + 0.45), surface("metal_dark"), false)
				var bx: float = sx0 + 0.1
				var j: int = 0
				while bx < sx1 - 0.4 and s < 4:
					var bw: float = lerpf(0.25, 0.6, u([rid, "sb", s, j]))
					var bh: float = lerpf(0.2, 0.5, u([rid, "sh", s, j]))
					if u([rid, "se", s, j]) > 0.2:
						box_ab(root, "Stock", Vector3(bx, sy + 0.05, zb + 0.05), Vector3(bx + bw, sy + 0.05 + bh, zb + 0.42), surface(["box_a", "box_b", "box_c"][j % 3]), false)
					bx += bw + 0.06
					j += 1
			for px: float in [sx0, sx1]:
				box_ab(root, "Upright", Vector3(px - 0.03, y0, zb), Vector3(px + 0.03, y1 - 0.3, zb + 0.45), surface("metal_dark"), false)
		3:
			if not corp:
				box_ab(root, "BrickBack", Vector3(x0, y0, zb - 0.01), Vector3(x1, y1, zb + 0.01), surface("brick", 0.6, y0, y1, u([rid, "br"]) * 9.0), false)
				cyl(root, "Riser", Vector3(lerpf(x0, x1, 0.9), (y0 + y1) * 0.5, zb + 0.18), 0.09, h, surface("pipe_water"), Vector3.ZERO, 8)
	if soffit > 0:
		var a: float = x0 if soffit == 1 else lerpf(x0, x1, 0.55)
		var b: float = lerpf(x0, x1, 0.45) if soffit == 1 else x1
		box_ab(root, "Soffit", Vector3(a, y1 - float(rl.get("soffit_m", 0.85)), zb), Vector3(b, y1, zf), surface("concrete_cut"))
	if ladder:
		var lx: float = x1 - 0.55 if soffit != 2 else x0 + 0.55
		for side: float in [-0.22, 0.22]:
			box_ab(root, "LadderRail", Vector3(lx + side - 0.02, y0, zb + 0.15), Vector3(lx + side + 0.02, y1, zb + 0.2), surface("metal_rust"), false)
		var ry: float = y0 + 0.3
		while ry < y1 - 0.2:
			box(root, "Rung", Vector3(lx, ry, zb + 0.17), Vector3(0.44, 0.03, 0.03), surface("metal_rust"), false)
			ry += 0.32
		box_ab(root, "Hatch", Vector3(lx - 0.35, y1 - 0.02, zb + 0.05), Vector3(lx + 0.35, y1, zb + 0.75), surface("metal_dark"), false)


## Spike 4: one accent per room: a corp host gets a glass partition and a cold logo panel; a working room one wear
## accent by `wear`: a torn poster, a water stain, a sagging cable loop or a tarp over the stock, plus floor clutter.
func _room_accent(root: Node3D, rid: String, wear: int, corp: bool, x0: float, x1: float, y0: float, y1: float, zb: float,
		zf: float, lp: Dictionary) -> void:
	if corp:
		var g := quad(root, "GlassPartition", Vector3(lerpf(x0, x1, 0.62), (y0 + y1) * 0.5, zb + 2.2), Vector2(0.06, y1 - y0 - 0.1), surface("corp_glass"))
		g.rotation.y = PI * 0.5
		var lc: Color = lp.get("accent", Color(0.4, 0.85, 1.0))
		quad(root, "LogoPanel", Vector3(lerpf(x0, x1, 0.22), y0 + 2.0, zb + 0.03), Vector2(0.9, 0.5), emit(lc, 1.6))
		box_ab(root, "CleanDesk", Vector3(lerpf(x0, x1, 0.66), y0 + 0.72, zb + 1.6), Vector3(lerpf(x0, x1, 0.92), y0 + 0.76, zb + 2.6), surface("panel_clean"))
		return
	match wear:
		0:
			var pz := quad(root, "WallPoster", Vector3(lerpf(x0, x1, 0.18 + 0.2 * u([rid, "pz"])), y0 + 1.9, zb + 0.02), Vector2(0.55, 0.78), surface("paper"))
			pz.rotation.z = lerpf(-0.08, 0.08, u([rid, "pzr"]))
		1:
			quad(root, "WaterStain", Vector3(lerpf(x0, x1, 0.3 + 0.4 * u([rid, "ws"])), y1 - 0.9, zb + 0.015), Vector2(1.4, 1.5), surface("seam"))
		2:
			for k in 6:
				var cx: float = lerpf(x0 + 0.8, x1 - 0.8, float(k) / 5.0)
				var sag: float = sin(float(k) / 5.0 * PI) * 0.55
				box(root, "CableLoop", Vector3(cx, y1 - 0.35 - sag, zb + 1.4), Vector3((x1 - x0 - 1.6) / 5.0 + 0.05, 0.04, 0.04), surface("cable"), false)
		_:
			var tp := box_ab(root, "Tarp", Vector3(x1 - 1.45, y0, zb + 0.05), Vector3(x1 - 0.1, y0 + 1.2, zb + 0.7), surface("cloth"))
			tp.rotation.z = 0.04
	# floor clutter: a crate and a box stacked by the door
	box(root, "FloorCrate", Vector3(lerpf(x0, x1, 0.55 + 0.3 * u([rid, "fc"])), y0 + 0.22, zf - 1.0), Vector3(0.55, 0.44, 0.45), surface(["box_a", "box_b", "box_c"][wear % 3]))


## Spike 4 (router): a wall cabinet with patch panels, cable looms dropping from the tray, a workbench with a task lamp,
## parts bins, a stool.
func _props_router(root: Node3D, rid: String, x0: float, x1: float, y0: float, y1: float, zb: float, zf: float,
		lp: Dictionary) -> void:
	var dark: ShaderMaterial = surface("rack")
	var led: Color = lp.get("screen", Color(1.0, 0.45, 0.8))
	var acc: Color = lp.get("accent", Color(0.35, 0.85, 1.0))
	var cw: float = minf(1.5, (x1 - x0) * 0.32)
	box_ab(root, "Cabinet", Vector3(x0 + 0.3, y0 + 0.6, zb + 0.05), Vector3(x0 + 0.3 + cw, y1 - 0.5, zb + 0.6), dark)
	for k in 4:
		var py: float = y0 + 0.9 + 0.38 * float(k)
		quad(root, "Patch", Vector3(x0 + 0.3 + cw * 0.5, py, zb + 0.61), Vector2(cw - 0.15, 0.16),
			emit(led if k % 2 == 0 else acc, 3.0, 1, acc, Vector2(14.0, 2.0), u([rid, "patch", k]) * 80.0))
	for k in 3:
		var lx: float = x0 + 0.5 + cw * (0.2 + 0.3 * float(k))
		box_ab(root, "Loom", Vector3(lx, y0 + 0.9 + 0.38 * 3.0, zb + 0.62), Vector3(lx + 0.07, y1 - 0.3, zb + 0.7), surface("cable"), false)
	var bx0: float = x0 + cw + 0.8
	var bx1: float = x1 - 0.5
	box_ab(root, "Bench", Vector3(bx0, y0 + 0.86, zb + 0.15), Vector3(bx1, y0 + 0.92, zb + 1.0), surface("desk"))
	box_ab(root, "BenchLeg", Vector3(bx0 + 0.05, y0, zb + 0.2), Vector3(bx0 + 0.12, y0 + 0.86, zb + 0.9), dark)
	box_ab(root, "BenchLeg", Vector3(bx1 - 0.12, y0, zb + 0.2), Vector3(bx1 - 0.05, y0 + 0.86, zb + 0.9), dark)
	var n: int = 3 + int(u([rid, "bins"]) * 3.0)
	for k in n:
		var bw: float = (bx1 - bx0) / float(n)
		box_ab(root, "Bin", Vector3(bx0 + bw * float(k) + 0.04, y0 + 1.6, zb + 0.08), Vector3(bx0 + bw * float(k + 1) - 0.04, y0 + 1.85, zb + 0.4),
			surface(["box_a", "box_b", "box_c"][k % 3]))
	var lampx: float = lerpf(bx0 + 0.5, bx1 - 0.5, u([rid, "task"]))
	box(root, "TaskLamp", Vector3(lampx, y0 + 1.25, zb + 0.6), Vector3(0.25, 0.06, 0.18), emit(Color(1.0, 0.8, 0.55), 5.0), false)
	omni(root, "TaskLight", Vector3(lampx, y0 + 1.15, zb + 0.9), Color(1.0, 0.75, 0.5), float(lp.get("accent_e", 1.0)) * def.room_light_k * 0.8, 2.6)
	quad(root, "BenchScreen", Vector3(lerpf(bx0, bx1, 0.3), y0 + 1.2, zb + 0.2), Vector2(0.6, 0.38), emit(led, 2.4, 2, acc, Vector2.ONE, u([rid, "bs"]) * 50.0))
	box(root, "Stool", Vector3(lerpf(bx0, bx1, 0.55), y0 + 0.32, zb + 1.5), Vector3(0.36, 0.64, 0.36), dark)


## Spike 4 (mainframe): a bank of tall cabinets with glowing core strips on a raised floor, cold and clean.
func _props_mainframe(root: Node3D, rid: String, x0: float, x1: float, y0: float, y1: float, zb: float, zf: float,
		lp: Dictionary) -> void:
	var shell: ShaderMaterial = surface("panel_clean")
	var core: Color = lp.get("screen", Color(0.8, 0.55, 1.0))
	var acc: Color = lp.get("accent", Color(0.75, 0.45, 1.0))
	box_ab(root, "RaisedFloor", Vector3(x0, y0, zb), Vector3(x1, y0 + 0.12, zf - 0.4), surface("tile"))
	var n: int = 2 + int(u([rid, "mf"]) * 2.0)
	var span: float = (x1 - x0 - 1.0)
	var w: float = span / float(n) - 0.25
	for k in n:
		var cx0: float = x0 + 0.5 + (span / float(n)) * float(k)
		var h: float = minf(y1 - y0 - 0.45, 2.4) - 0.2 * float(k % 2)
		box_ab(root, "Cabinet", Vector3(cx0, y0 + 0.12, zb + 0.3), Vector3(cx0 + w, y0 + 0.12 + h, zb + 1.3), shell)
		box_ab(root, "Core", Vector3(cx0 + w * 0.42, y0 + 0.3, zb + 1.3), Vector3(cx0 + w * 0.58, y0 + h - 0.1, zb + 1.32),
			emit(core, 4.0, 1, acc, Vector2(1.0, 24.0), u([rid, "core", k]) * 90.0), false)
	omni(root, "CoreGlow", Vector3((x0 + x1) * 0.5, y0 + 1.3, zb + 2.2), core, float(lp.get("accent_e", 1.5)) * def.room_light_k, 5.0)


## Spike 4 (cache): stock piled on pallets behind a mesh cage, a hand cart, a bare bulb.
func _props_cache(root: Node3D, rid: String, x0: float, x1: float, y0: float, y1: float, zb: float, zf: float,
		lp: Dictionary) -> void:
	var x: float = x0 + 0.4
	var k: int = 0
	while x < x1 - 1.4:
		var w: float = lerpf(0.6, 1.1, u([rid, "pile", k]))
		var hn: int = 1 + int(u([rid, "pileh", k]) * 3.0)
		box_ab(root, "Pallet", Vector3(x, y0, zb + 0.2), Vector3(x + w, y0 + 0.12, zb + 1.3), surface("plank"))
		for j in hn:
			box_ab(root, "Crate", Vector3(x + 0.04, y0 + 0.12 + 0.5 * float(j), zb + 0.25), Vector3(x + w - 0.04, y0 + 0.6 + 0.5 * float(j), zb + 1.25),
				surface(["box_a", "box_b", "box_c"][(k + j) % 3]))
		x += w + 0.15
		k += 1
	for i in int((x1 - x0) / 0.35):
		box_ab(root, "Mesh", Vector3(x0 + 0.35 * float(i), y0, zb + 1.55), Vector3(x0 + 0.35 * float(i) + 0.025, y1 - 0.3, zb + 1.58), surface("metal_dark"), false)
	box_ab(root, "Cart", Vector3(x1 - 1.2, y0 + 0.1, zf - 1.6), Vector3(x1 - 0.5, y0 + 0.9, zf - 1.1), surface("metal_rust"))
	var bx: float = lerpf(x0 + 1.0, x1 - 1.0, u([rid, "bulb"]))
	box(root, "Bulb", Vector3(bx, y1 - 0.6, zb + 2.0), Vector3(0.1, 0.12, 0.1), emit(Color(1.0, 0.78, 0.45), 8.0), false)
	omni(root, "BulbLight", Vector3(bx, y1 - 0.8, zb + 2.0), Color(1.0, 0.75, 0.45), float(lp.get("accent_e", 1.0)) * def.room_light_k, 4.5, true)


## Spike 4 (vault): the round vault door on the back wall, a holo case, rails.
func _props_vault(root: Node3D, rid: String, x0: float, x1: float, y0: float, y1: float, zb: float, zf: float,
		lp: Dictionary) -> void:
	var metal: ShaderMaterial = surface("metal_dark")
	var acc: Color = lp.get("screen", Color(1.0, 0.4, 0.75))
	var r: float = minf((y1 - y0) * 0.4, 1.3)
	var dc := Vector3(lerpf(x0, x1, 0.38), y0 + r + 0.2, zb + 0.15)
	cyl(root, "VaultDoor", dc, r, 0.3, metal, Vector3(PI * 0.5, 0.0, 0.0), 24)
	cyl(root, "VaultRing", dc + Vector3(0, 0, 0.16), r * 0.82, 0.04, emit(acc, 2.0), Vector3(PI * 0.5, 0.0, 0.0), 24)
	box(root, "VaultBar", dc + Vector3(0, 0, 0.2), Vector3(r * 1.3, 0.12, 0.08), metal)
	var hx: float = lerpf(x0, x1, 0.78)
	box_ab(root, "Case", Vector3(hx - 0.4, y0, zb + 1.0), Vector3(hx + 0.4, y0 + 0.9, zb + 1.8), metal)
	quad(root, "Holo", Vector3(hx, y0 + 1.4, zb + 1.4), Vector2(0.7, 0.8), emit(acc, 2.6, 3, lp.get("accent", acc), Vector2(3, 6), u([rid, "holo"]) * 30.0))
	omni(root, "HoloGlow", Vector3(hx, y0 + 1.4, zb + 1.9), acc, float(lp.get("accent_e", 1.5)) * def.room_light_k, 3.5)


func _props_terminal(root: Node3D, rid: String, x0: float, x1: float, y0: float, y1: float, zb: float, zf: float,
		lp: Dictionary) -> void:
	var dark: ShaderMaterial = surface("desk")
	var scr_c: Color = lp.get("screen", Color(0.4, 0.85, 1.0))
	var acc: Color = lp.get("accent", Color(0.4, 0.8, 1.0))
	# a long desk on the back wall, monitors on it, a wall screen, a chair, shelves with stock
	var dz: float = zb + 0.55
	box_ab(root, "Desk", Vector3(x0 + 0.6, y0 + 0.74, zb + 0.1), Vector3(x1 - 1.6, y0 + 0.8, zb + 1.0), dark)
	box_ab(root, "DeskBody", Vector3(x0 + 0.6, y0, zb + 0.15), Vector3(x0 + 1.4, y0 + 0.74, zb + 0.95), dark)
	var mx: float = x0 + 1.0
	var i: int = 0
	while mx < x1 - 2.4:
		var w: float = lerpf(0.55, 0.85, u([rid, "mon", i]))
		box(root, "MonBack", Vector3(mx + w * 0.5, y0 + 1.12, dz - 0.05), Vector3(w + 0.06, 0.48, 0.06), dark)
		quad(root, "MonScreen", Vector3(mx + w * 0.5, y0 + 1.12, dz - 0.015), Vector2(w, 0.42),
			emit(scr_c, 2.6, 2, acc, Vector2.ONE, u([rid, "ms", i]) * 50.0))
		mx += w + 0.12
		i += 1
	quad(root, "WallScreen", Vector3((x0 + x1) * 0.5 + 0.4, y0 + 2.15, zb + 0.03), Vector2(2.2, 0.9),
		emit(scr_c, 2.0, 2, acc, Vector2.ONE, u([rid, "ws"]) * 50.0))
	omni(root, "ScreenGlow", Vector3((x0 + x1) * 0.5, y0 + 1.3, zb + 1.2), scr_c, float(lp.get("accent_e", 1.0)) * def.room_light_k, 4.5)
	# shelf with boxes (stock / parts) at the right
	var sx: float = x1 - 1.3
	for k in 3:
		var sy: float = y0 + 0.5 + 0.7 * float(k)
		box_ab(root, "Shelf", Vector3(sx, sy, zb + 0.05), Vector3(x1 - 0.15, sy + 0.04, zb + 0.6), dark)
		var bx: float = sx + 0.05
		var j: int = 0
		while bx < x1 - 0.4:
			var bw: float = lerpf(0.18, 0.4, u([rid, "stock", k, j]))
			var bh: float = lerpf(0.2, 0.5, u([rid, "stockh", k, j]))
			var tint: String = ["box_a", "box_b", "box_c"][int(u([rid, "stockc", k, j]) * 3.0) % 3]
			box_ab(root, "Stock", Vector3(bx, sy + 0.04, zb + 0.12), Vector3(bx + bw, sy + 0.04 + bh, zb + 0.5), surface(tint))
			bx += bw + 0.04
			j += 1
	# a chair
	var cx: float = x0 + 2.0
	box(root, "ChairSeat", Vector3(cx, y0 + 0.48, dz + 0.9), Vector3(0.5, 0.08, 0.5), dark)
	box(root, "ChairBack", Vector3(cx, y0 + 0.85, dz + 1.15), Vector3(0.5, 0.65, 0.06), dark)
	box(root, "ChairPost", Vector3(cx, y0 + 0.24, dz + 0.9), Vector3(0.06, 0.48, 0.06), dark)
	# cables on the floor and a crate
	box(root, "Crate", Vector3(x1 - 2.4, y0 + 0.3, zf - 1.2), Vector3(0.8, 0.6, 0.6), surface("box_b"))


func _props_racks(root: Node3D, rid: String, x0: float, x1: float, y0: float, y1: float, zb: float, zf: float,
		lp: Dictionary) -> void:
	var dark: ShaderMaterial = surface("rack")
	var led_a: Color = lp.get("screen", Color(1.0, 0.75, 0.3))
	var led_b: Color = lp.get("accent", Color(0.4, 0.85, 1.0))
	var n: int = 4 + int(u([rid, "racks"]) * 2.0)
	var rw: float = 0.62
	var gap: float = 0.16
	var rx: float = x0 + 0.5
	var rh: float = minf(y1 - y0 - 0.5, 2.3)
	for k in n:
		if rx + rw > x1 - 1.6:
			break
		var rz: float = zb + 0.65
		box_ab(root, "Rack", Vector3(rx, y0, rz - 0.6), Vector3(rx + rw, y0 + rh, rz + 0.3), dark)
		quad(root, "RackLeds", Vector3(rx + rw * 0.5, y0 + rh * 0.5, rz + 0.3 + EPS), Vector2(rw - 0.1, rh - 0.2),
			emit(led_a, 3.2, 1, led_b, Vector2(5.0, 22.0), u([rid, "led", k]) * 90.0))
		rx += rw + gap
	# the aisle light pooling from the racks
	omni(root, "RackGlow", Vector3((x0 + rx) * 0.5, y0 + 1.2, zb + 1.6), led_a, float(lp.get("accent_e", 1.2)) * def.room_light_k, 4.0)
	# the console at the right: a desk and a big screen
	var cx0: float = x1 - 1.5
	box_ab(root, "Console", Vector3(cx0, y0, zb + 0.3), Vector3(x1 - 0.2, y0 + 0.9, zb + 1.2), dark)
	quad(root, "ConsoleScreen", Vector3((cx0 + x1 - 0.2) * 0.5, y0 + 1.55, zb + 0.4), Vector2(1.2, 0.75),
		emit(led_b, 2.4, 2, led_a, Vector2.ONE, u([rid, "cs"]) * 50.0))
	omni(root, "ScreenGlow", Vector3((cx0 + x1) * 0.5, y0 + 1.4, zb + 1.5), led_b, float(lp.get("accent_e", 1.2)) * def.room_light_k * 0.8, 3.5)
	# cable bundles from the tray down to the racks
	for k in 3:
		var cx: float = x0 + 0.8 + float(k) * 1.1
		box_ab(root, "Cable", Vector3(cx, y0 + rh, zb + 0.3), Vector3(cx + 0.08, y1 - 0.3, zb + 0.4), surface("cable"), false)


## A-213 (no people anywhere): the traces that a room is in use, never a body: a chair pushed back from the desk, a
## half-drunk cup with its steam, a jacket over the chair back, a takeaway box, cables across the floor.
func traces(parent: Node3D, rid: String, at: Vector3, desk_y: float) -> void:
	var cup := cyl(parent, "Cup", at + Vector3(0.0, desk_y + 0.06, 0.0), 0.045, 0.12, surface("cup"), Vector3.ZERO, 8)
	cup.name = "Cup"
	var steam := quad(parent, "CupSteam", at + Vector3(0.02, desk_y + 0.32, 0.03), Vector2(0.22, 0.38), glow_mat(Color(0.8, 0.82, 0.9), d("steam_k"), 1))
	steam.name = "CupSteam"
	box(parent, "Takeaway", at + Vector3(0.35, desk_y + 0.05, 0.05), Vector3(0.18, 0.1, 0.14), surface("box_c"))
	var jk: ShaderMaterial = surface(["cloth_a", "cloth_b"][int(u([rid, "jacket"]) * 2.0) % 2])
	box(parent, "Jacket", at + Vector3(-0.55, desk_y - 0.18, 0.48), Vector3(0.5, 0.42, 0.08), jk)  # over the desk edge
	for k in 3:
		var cz: float = at.z + 0.6 + 0.25 * float(k)
		box(parent, "FloorCable", Vector3(at.x - 0.6 + 0.4 * float(k), at.y + 0.015, cz), Vector3(1.6, 0.025, 0.03), surface("cable"), false)


## A parked car on the road at (x, z): low-poly body and cabin, dark glass, headlights and amber tail lights (no red:
## foes own it), its light pooled on the wet road, rain beading as roughness.
func vehicle(parent: Node3D, x: float, z: float, key: String, facing_right: bool = true) -> Node3D:
	var root := Node3D.new()
	root.name = "Car_" + key
	root.position = Vector3(x, 0.0, z)
	parent.add_child(root)
	var cols: Array = ["car_a", "car_b", "car_c"]
	var body: ShaderMaterial = surface(String(cols[int(u([key, "col"]) * 97.0) % cols.size()]))
	var glass: ShaderMaterial = surface("car_glass")
	var dark: ShaderMaterial = surface("metal_dark")
	var s: float = 1.0 if facing_right else -1.0
	box(root, "Body", Vector3(0.0, 0.55, 0.0), Vector3(4.2, 0.6, 1.8), body)
	box(root, "Cabin", Vector3(-0.25 * s, 1.08, 0.0), Vector3(2.3, 0.5, 1.6), glass)
	box(root, "Roof", Vector3(-0.25 * s, 1.35, 0.0), Vector3(2.0, 0.06, 1.55), body)
	for wx: float in [-1.35, 1.35]:
		cyl(root, "Wheel", Vector3(wx, 0.33, 0.85), 0.33, 0.24, dark, Vector3(PI * 0.5, 0.0, 0.0), 10)
	var head: Color = def.lamp_color.lerp(Color(1, 1, 0.95), 0.6)
	var tail: Color = def.dims.get("tail_col", Color(1.0, 0.55, 0.12))
	box(root, "Headlamp", Vector3(2.1 * s, 0.68, 0.55), Vector3(0.04, 0.12, 0.35), emit(head, 6.0), false)
	box(root, "Headlamp", Vector3(2.1 * s, 0.68, -0.55), Vector3(0.04, 0.12, 0.35), emit(head, 6.0), false)
	box(root, "Tail", Vector3(-2.1 * s, 0.7, 0.6), Vector3(0.04, 0.1, 0.3), emit(tail, 4.0), false)
	box(root, "Tail", Vector3(-2.1 * s, 0.7, -0.6), Vector3(0.04, 0.1, 0.3), emit(tail, 4.0), false)
	var hl := spot(root, "HeadBeam", Vector3(2.15 * s, 0.7, 0.0), head, d("car_beam_e"), 14.0, 28.0, false)
	hl.rotation = Vector3(0.0, -PI * 0.5 * s, 0.0)
	var pool := quad(root, "TailPool", Vector3(-2.6 * s, 0.03, 0.0), Vector2(1.6, 2.0), glow_mat(tail, d("halo_k") * 0.8, 1))
	pool.rotation.x = -PI * 0.5
	return root


## A delivery drone hovering at `at`: a body, four rotor rings, a nav light and its down-light cone in the rain.
func drone(parent: Node3D, at: Vector3, col: Color, key: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Drone_" + key
	root.position = at
	parent.add_child(root)
	var dark: ShaderMaterial = surface("metal_dark")
	box(root, "Body", Vector3.ZERO, Vector3(0.7, 0.22, 0.5), dark, false)  # spike 6: no cast shadow (its soft shadow was the dark smudge on the facade)
	box(root, "Parcel", Vector3(0.0, -0.3, 0.0), Vector3(0.4, 0.3, 0.35), surface("box_a"), false)
	for k in 4:
		var p := Vector3(-0.5 + 1.0 * float(k % 2), 0.1, -0.35 + 0.7 * float(k >> 1))
		box(root, "Arm", p * 0.5, Vector3(absf(p.x) + 0.05, 0.04, 0.05), dark, false)
		cyl(root, "Rotor", p, 0.26, 0.02, emit(col, 1.2), Vector3.ZERO, 12)
	box(root, "Nav", Vector3(0.0, -0.12, 0.26), Vector3(0.12, 0.06, 0.02), emit(col, 8.0), false)
	cone(root, 0.0, -0.15, 0.0, 0.3, 2.4, col, d("cone_k") * 0.5)
	(root.get_node("LampCone") as Node3D).position.y = 0.0
	omni(root, "DroneLight", Vector3(0.0, -0.6, 0.3), col, 0.8, 4.0)
	return root


## Steam rising from a vent at `at` (grade): stacked soft puffs, wider and fainter as they rise, lit by what is near.
func steam(parent: Node3D, at: Vector3, key: String, h: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Steam_" + key
	root.position = at
	parent.add_child(root)
	box(root, "Grate", Vector3(0.0, 0.02, 0.0), Vector3(0.9, 0.04, 0.6), surface("metal_dark"), false)
	var n: int = int(d("steam_puffs"))
	for i in n:
		var t: float = float(i) / float(maxi(n - 1, 1))
		var w: float = lerpf(0.6, 2.4, t) * lerpf(0.8, 1.2, u([key, "w", i]))
		var q := quad(root, "Puff", Vector3(lerpf(-0.3, 0.6, u([key, "x", i])) * t, h * t + 0.3, 0.1 + 0.05 * float(i)), Vector2(w, w * 0.8),
			glow_mat(Color(0.78, 0.78, 0.88), d("steam_k") * lerpf(1.0, 0.35, t), 1, float(i)))
		q.name = "Puff"
	return root


## The strata under grade: `layers` [{name, y0, y1, mat}] top down, from x0 to x1, their cut face at `zc` (toward the
## camera) and `back` m deep, with `voids` (rects x, y) cut through them. Value steps come from the swatches.
## PZ2L5 (designer "2A"): `seg` > 0: every `seg` m along x each stratum takes, by a hash of its segment, one of the existing
## strata materials in `pool` (or keeps its own, a third of the segments): the ground alternates along the street.
func strata(layers: Array, x0: float, x1: float, zc: float, back: float, voids: Array[Rect2], seg: float = 0.0,
		pool: PackedStringArray = PackedStringArray()) -> Node3D:
	var root := Node3D.new()
	root.name = "Strata"
	for i in layers.size():
		var l: Dictionary = layers[i]
		var y0: float = float(l["y0"])
		var y1: float = float(l["y1"])
		var m: ShaderMaterial = _solid(surface(String(l["mat"]), 0.0, 0.0, 10.0, float(i) * 3.7), String(l["mat"]))
		for r: Rect2 in cut(Rect2(x0, minf(y0, y1), x1 - x0, absf(y1 - y0)), voids):
			var xa: float = r.position.x
			while xa < r.end.x - 0.001:
				var xb: float = r.end.x
				var mm: ShaderMaterial = m
				if seg > 0.0 and not pool.is_empty() and String(l["mat"]) != "stratum_water":
					var sk: int = int(floor(xa / seg))
					xb = minf(r.end.x, (float(sk) + 1.0) * seg)
					var hv: int = int(CityNetrunLot.hash01(sk, i + 5) * 65535.0)
					if hv % 3 != 0:
						var pn: String = String(pool[hv % pool.size()])
						mm = _solid(surface(pn, 0.0, 0.0, 10.0, float(i) * 3.7), pn)
				box_ab(root, "Stratum_" + String(l["name"]), Vector3(xa, r.position.y, zc - back), Vector3(xb, r.end.y, zc), mm, false)
				xa = xb
		# a thin darker seam at each boundary (the cut reads as slabs)
		if i > 0:
			for r2: Rect2 in cut(Rect2(x0, maxf(y0, y1) - 0.04, x1 - x0, 0.08), voids):
				box_ab(root, "Seam", Vector3(r2.position.x, r2.position.y, zc - 0.1), Vector3(r2.end.x, r2.end.y, zc + EPS), surface("seam"), false)
	return root


## PLU1 NR5: the layer's solid-ground darkening (`solid_k`, under layer): `m` with its albedo scaled, shared per source material.
var solid_k: float = 1.0


func _solid(m: ShaderMaterial, name: String) -> ShaderMaterial:
	if is_equal_approx(solid_k, 1.0):
		return m
	var key: String = "solid|%d" % m.get_instance_id()
	if _mats.has(key):
		return _mats[key]
	var dm: ShaderMaterial = m.duplicate() as ShaderMaterial
	var c: Color = def.mat(name).get("albedo", Color(0.4, 0.4, 0.4))
	dm.set_shader_parameter(&"albedo", Vector3(c.r, c.g, c.b) * solid_k)
	_mats[key] = dm
	return dm


## A sewer main crossing under the street, cut in section: a square concrete encasement (half `hw`) with a round bore
## (radius `r`) along z, brick-lined, water in its invert, a far light down the bore. Centre (x, y), cut face `zc`.
func sewer(x: float, y: float, r: float, hw: float, zc: float, length: float) -> Node3D:
	var root := Node3D.new()
	root.name = "SewerMain"
	var segs: int = 20
	var conc: ShaderMaterial = surface("concrete_cut")
	var lining: ShaderMaterial = surface("brick_sewer")
	# the encasement's front face: square outer, round inner, as one mesh; then the bore's lining tube
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		var a0: float = TAU * float(i) / float(segs)
		var a1: float = TAU * float(i + 1) / float(segs)
		var p0 := Vector2(cos(a0), sin(a0))
		var p1 := Vector2(cos(a1), sin(a1))
		var o0: Vector2 = p0 / maxf(absf(p0.x), absf(p0.y)) * hw
		var o1: Vector2 = p1 / maxf(absf(p1.x), absf(p1.y)) * hw
		var i0: Vector2 = p0 * r
		var i1: Vector2 = p1 * r
		st.set_normal(Vector3(0, 0, 1))
		for q: Vector2 in [i0, o0, o1, i0, o1, i1]:
			st.add_vertex(Vector3(q.x, q.y, 0.0))
	var face := MeshInstance3D.new()
	face.name = "Encasement"
	face.mesh = st.commit()
	face.material_override = conc
	face.position = Vector3(x, y, zc)
	root.add_child(face)
	# the outer block behind the face (so it sits in the strata hole)
	for side: Array in [[Vector3(-hw, -hw, -length), Vector3(hw, -hw + 0.3, 0)], [Vector3(-hw, hw - 0.3, -length), Vector3(hw, hw, 0)],
			[Vector3(-hw, -hw, -length), Vector3(-hw + 0.3, hw, 0)], [Vector3(hw - 0.3, -hw, -length), Vector3(hw, hw, 0)]]:
		box_ab(root, "Block", Vector3(x, y, zc) + (side[0] as Vector3), Vector3(x, y, zc) + (side[1] as Vector3), conc, false)
	# the bore: inward-facing tube
	var tube := CylinderMesh.new()
	tube.top_radius = r
	tube.bottom_radius = r
	tube.height = length
	tube.radial_segments = segs
	tube.rings = 1
	tube.cap_top = false
	tube.cap_bottom = false
	tube.flip_faces = true
	var bore := MeshInstance3D.new()
	bore.name = "Bore"
	bore.mesh = tube
	bore.material_override = lining
	bore.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	bore.position = Vector3(x, y, zc - length * 0.5)
	root.add_child(bore)
	# the fill between the bore and the block (dark), so nothing shows through behind the face
	box_ab(root, "BackPlug", Vector3(x - hw, y - hw, zc - length - 0.3), Vector3(x + hw, y + hw, zc - length), conc, false)
	# water in the invert: a flat sheet at 30 % of the bore, wet and dark, a glint line
	var wy: float = y - r * 0.55
	var ww: float = sqrt(maxf(r * r - (wy - y) * (wy - y), 0.0))
	box_ab(root, "Water", Vector3(x - ww, wy - 0.02, zc - length), Vector3(x + ww, wy, zc - 0.02), surface("sewer_water"), false)
	var wc: Color = def.light_presets.get("sewer", {}).get("key", Color(0.35, 0.9, 0.6))
	omni(root, "BoreLight", Vector3(x, y + r * 0.5, zc - length * 0.4), wc, float(def.light_presets.get("sewer", {}).get("key_e", 1.0)) * def.room_light_k, r * 3.0)
	box(root, "BoreLamp", Vector3(x, y + r * 0.85, zc - length * 0.4), Vector3(0.3, 0.1, 0.5), emit(wc, 5.0), false)
	omni(root, "WaterGlint", Vector3(x, wy + 0.4, zc - 0.8), wc.lerp(Color.WHITE, 0.3), 0.6 * def.room_light_k, 2.5)
	# step irons down the side
	for k in 4:
		box(root, "StepIron", Vector3(x + r * 0.75, y - r * 0.3 + 0.35 * float(k), zc - 0.4), Vector3(0.25, 0.04, 0.04), surface("metal_rust"), false)
	return root


## A pipe gallery: a box void (x0..x1, y0..y1) open at the cut `zc`, `depth` deep, with pipes along x on brackets
## (colours by service) and a service light.
func gallery(x0: float, x1: float, y0: float, y1: float, zc: float, depth: float, style: String = "") -> Node3D:
	var root := Node3D.new()
	root.name = "PipeGallery" if style == "" else "Gallery_" + style
	var conc: ShaderMaterial = surface("concrete_cut")
	var zb: float = zc - depth
	box_ab(root, "Floor", Vector3(x0, y0 - 0.25, zb), Vector3(x1, y0, zc), conc)
	box_ab(root, "Roof", Vector3(x0, y1, zb), Vector3(x1, y1 + 0.25, zc), conc)
	box_ab(root, "Back", Vector3(x0, y0, zb - 0.25), Vector3(x1, y1, zb), surface("concrete_wall", 0.5, y0, y1, 2.0))
	box_ab(root, "SideL", Vector3(x0 - 0.25, y0 - 0.25, zb - 0.25), Vector3(x0, y1 + 0.25, zc), conc)
	box_ab(root, "SideR", Vector3(x1, y0 - 0.25, zb - 0.25), Vector3(x1 + 0.25, y1 + 0.25, zc), conc)
	# craft pass (the under band read as tiling): a style picks its own runs (dims.gallery_styles.<style>.pipes: a conduit
	# run's thin bundles, say) and its lamp spacing; the plain gallery keeps gallery_pipes
	var sty: Dictionary = (def.dims.get("gallery_styles", {}) as Dictionary).get(style, {})
	var pipes: Array = sty.get("pipes", def.dims.get("gallery_pipes", []))
	for i in pipes.size():
		var p: Dictionary = pipes[i]
		var py: float = y0 + float(p["y"])
		var pz: float = zb + float(p["z"])
		var pr: float = float(p["r"])
		var pm: ShaderMaterial = surface(String(p["mat"]))
		cyl(root, "Pipe", Vector3((x0 + x1) * 0.5, py, pz), pr, x1 - x0, pm, Vector3(0.0, 0.0, PI * 0.5), 10)
		var bx: float = x0 + 0.6
		var bi: int = 0
		while bx < x1:
			box(root, "Bracket", Vector3(bx, py - pr - 0.05, pz), Vector3(0.08, 0.1, pr * 2.2 + 0.1), surface("metal_dark"), false)
			# craft pass 2 (the long runs read as smeared streaks): a flange every other bracket, so a run reads in lengths
			if bi % 2 == 1 and pr >= float(sty.get("flange_min_r", 0.12)):
				box(root, "Flange", Vector3(bx, py, pz), Vector3(0.1, pr * 2.5, pr * 2.5), surface("metal_dark"), false)
			bx += 1.6
			bi += 1
	# spike 5 (E7 inner light): caged bulkhead lamps at intervals, each with its own pool (no long strip: it smeared)
	var gc: Color = def.light_presets.get("gallery", {}).get("key", Color(0.9, 0.95, 1.0))
	var ge: float = float(def.light_presets.get("gallery", {}).get("key_e", 1.0)) * def.room_light_k
	var lm: float = (d("gallery_lamp_m") if d("gallery_lamp_m") > 0.0 else 5.0) * float(sty.get("lamp_k", 1.0))
	gc = sty.get("lamp_col", gc)
	var n: int = maxi(1, int((x1 - x0) / lm))
	var jb: float = float(sty.get("box_m", 0.0))
	if jb > 0.0:
		# junction boxes on the back wall along the run (a conduit run's taps)
		var jx: float = x0 + jb * 0.5
		while jx < x1 - 0.4:
			box(root, "JunctionBox", Vector3(jx, (y0 + y1) * 0.5, zb + 0.18), Vector3(0.5, 0.6, 0.3), surface("metal_dark"), false)
			jx += jb
	for i in n:
		var lx: float = lerpf(x0, x1, (float(i) + 0.5) / float(n))
		box(root, "Bulkhead", Vector3(lx, y1 - 0.1, zb + 0.12), Vector3(0.36, 0.14, 0.2), emit(gc, 3.0), false)
		box(root, "Cage", Vector3(lx, y1 - 0.1, zb + 0.24), Vector3(0.42, 0.18, 0.04), surface("metal_dark"), false)
		omni(root, "GalleryLight", Vector3(lx, y1 - 0.45, zb + depth * 0.45), gc, ge, minf(lm * 0.8, 4.5), i == 0)
	return root


## Spike 5: a rail tunnel (the PG8a metro / tunnel volume) cut open: an arched lining tube along x with ribs every
## `rail.rib_m`, a ballast bed with two rails on sleepers, a cable tray and a walkway on the back wall, wall lamps every
## `rail.lamp_m` with their pools and a signal head. Empty: never a train, never a figure (A-213).
func rail_tunnel(x0: float, x1: float, y0: float, y1: float, zc: float, depth: float, key: String) -> Node3D:
	var root := Node3D.new()
	root.name = "RailTunnel"
	var rd: Dictionary = def.dims.get("rail", {})
	var conc: ShaderMaterial = surface("concrete_cut")
	var lining: ShaderMaterial = surface(String(rd.get("lining", "concrete_wall")), 0.55, y0, y1, 4.0)
	var r: float = (y1 - y0) * 0.5
	var cy: float = y0 + r
	var cz: float = zc - minf(depth * 0.5, r)
	var zb: float = zc - depth
	# craft pass 2 (A-220 panel: the rail band read smeared and stretched: a tube's inside, under the planar world uv,
	# smeared its texture along the bore): the lining is flat faces toward the cut (a back wall of segment panels, a
	# crown slab, haunches steeper than 45 deg), so every face maps its texture 1:1 in metres
	box_ab(root, "Lining", Vector3(x0, y0, zb - 0.25), Vector3(x1, y1, zb), lining)
	box_ab(root, "Crown", Vector3(x0, y1 - 0.22, zb), Vector3(x1, y1, zc), conc, false)
	var hz: float = minf(depth * 0.35, r * 0.6)
	box_ab(root, "Haunch", Vector3(x0, y1 - 0.22 - r * 0.45, zb), Vector3(x1, y1 - 0.22, zb + hz), lining, false)
	# the ribs: steel frames on the back wall and under the crown every rail.rib_m
	var rib_m: float = float(rd.get("rib_m", 2.0))
	var rib_w: float = float(rd.get("rib_w", 0.18))
	var rm: ShaderMaterial = surface(String(rd.get("rib_mat", "metal_dark")))
	var rx: float = x0 + rib_m * 0.5
	while rx < x1:
		box_ab(root, "Rib_%d" % root.get_child_count(), Vector3(rx - rib_w * 0.5, y0, zb), Vector3(rx + rib_w * 0.5, y1, zb + float(rd.get("rib_depth", 0.14))), rm, false)
		box_ab(root, "RibCrown_%d" % root.get_child_count(), Vector3(rx - rib_w * 0.5, y1 - 0.3, zb), Vector3(rx + rib_w * 0.5, y1 - 0.22, zc - 0.1), rm, false)
		rx += rib_m
	# the track bed, faced toward the cut so it reads in section: a concrete invert, a ballast shoulder with its stones at
	# 1:1 (its front face at the cut), the sleepers' ends in a row along it, two rails on them, each rail head with a lit
	# edge (the tunnel lamps' catch light: rail.edge_k)
	var by: float = y0 + float(rd.get("bed_m", 0.45))
	box_ab(root, "Invert", Vector3(x0, y0, zb), Vector3(x1, y0 + 0.12, zc), conc, false)
	box_ab(root, "Ballast", Vector3(x0, y0 + 0.12, zb + 0.3), Vector3(x1, by, zc - 0.05), surface(String(rd.get("ballast", "stratum_fill")), 0.0, 0.0, 10.0, 5.1), false)
	var sl_m: float = float(rd.get("sleeper_m", 0.9))
	var sx: float = x0 + sl_m * 0.5
	var slm: ShaderMaterial = surface(String(rd.get("sleeper", "concrete_cut")))
	var tz0: float = zc - float(rd.get("track_z_m", 1.4))
	while sx < x1:
		box_ab(root, "Sleeper_%d" % root.get_child_count(), Vector3(sx - 0.13, by - 0.04, tz0 - 1.3), Vector3(sx + 0.13, by + 0.08, zc - 0.12), slm, false)
		sx += sl_m
	var rail_m: ShaderMaterial = surface(String(rd.get("rail", "metal_rail")))
	var lc0: Color = rd.get("lamp_col", Color(1.0, 0.8, 0.55))
	var edge: ShaderMaterial = emit(lc0, float(rd.get("edge_k", 1.4)))
	for rz: float in [tz0 - 0.75, tz0 + 0.75]:
		box_ab(root, "Rail" if root.get_node_or_null("Rail") == null else "Rail_%d" % root.get_child_count(), Vector3(x0, by + 0.08, rz - 0.04), Vector3(x1, by + 0.22, rz + 0.04), rail_m, false)
		box_ab(root, "RailEdge_%d" % root.get_child_count(), Vector3(x0, by + 0.22, rz - 0.035), Vector3(x1, by + 0.235, rz + 0.035), edge, false)
	# the walkway on the far side, its handrail, the cable tray on the wall above it
	var wy: float = cy - r * 0.35
	box_ab(root, "Walkway", Vector3(x0, wy - 0.1, cz - r * 0.95), Vector3(x1, wy, cz - r * 0.55), surface("grating"), false)
	box_ab(root, "Handrail", Vector3(x0, wy + 0.95, cz - r * 0.55), Vector3(x1, wy + 1.0, cz - r * 0.5), surface("metal_dark"), false)
	cable_run(root, x0, x1, cy + r * 0.25, cz - r * 0.92, 3, key + "c")
	# lamps on the wall, each with its own pool; a signal head (red / green by the draw)
	var lc: Color = rd.get("lamp_col", Color(1.0, 0.8, 0.55))
	var lm: float = float(rd.get("lamp_m", 6.0))
	var lx: float = x0 + lm * 0.5
	var i: int = 0
	while lx < x1:
		# spike 6 (readable at 26.5 m): a big lamp housing and a tight bright pool, so each reads as a distinct spot
		var ls: Vector2 = rd.get("lamp_size", Vector2(0.5, 0.12))
		box(root, "WallLamp", Vector3(lx, cy + r * 0.55, cz - r * 0.75), Vector3(ls.x, ls.y, 0.12), emit(lc, float(rd.get("lamp_k", 3.0))), false)
		omni(root, "TunnelLight", Vector3(lx, cy + r * 0.3, cz - r * 0.2), lc, float(rd.get("light_e", 1.2)) * def.room_light_k, lm * float(rd.get("pool_k", 0.75)), i == 0)
		lx += lm
		i += 1
	var sig: Color = Color(1.0, 0.15, 0.2) if u([key, "sig"]) < 0.5 else Color(0.2, 1.0, 0.45)
	var gx: float = lerpf(x0 + 2.0, x1 - 2.0, u([key, "sx"]))
	box(root, "SignalPost", Vector3(gx, by + 0.9, cz - 1.1), Vector3(0.1, 1.8, 0.1), surface("metal_dark"), false)
	box(root, "SignalHead", Vector3(gx, by + 1.9, cz - 1.1), Vector3(0.28, 0.5, 0.2), surface("metal_dark"), false)
	box(root, "SignalLamp", Vector3(gx, by + 2.0, cz - 0.99), Vector3(0.12, 0.12, 0.02), emit(sig, 8.0), false)
	omni(root, "SignalGlow", Vector3(gx, by + 2.0, cz - 0.6), sig, 0.5 * def.room_light_k, 2.5)
	return root


## A stair shaft from grade down to `y_bot` (x0..x1), z from `z0` (its back) to the cut `zc`: walls, switchback flights
## along x (each `flight_m` high) as stepped boxes with landings, a rail, a hatch opening at grade from z0 to `open_z1`
## (the deck covers the rest), a light per landing.
func stair_shaft(x0: float, x1: float, y_bot: float, z0: float, zc: float, open_z1: float) -> Node3D:
	var root := Node3D.new()
	root.name = "StairShaft"
	var conc: ShaderMaterial = surface("concrete_cut")
	var wall: ShaderMaterial = surface("concrete_wall", 0.55, y_bot, 0.0, 7.0)
	var step_m: ShaderMaterial = surface("concrete_step")
	box_ab(root, "Back", Vector3(x0, y_bot, z0 - 0.3), Vector3(x1, 0.0, z0), wall)
	box_ab(root, "SideL", Vector3(x0 - 0.3, y_bot - 0.3, z0 - 0.3), Vector3(x0, 0.0, zc), conc)
	box_ab(root, "SideR", Vector3(x1, y_bot - 0.3, z0 - 0.3), Vector3(x1 + 0.3, 0.0, zc), conc)
	box_ab(root, "Pit", Vector3(x0, y_bot - 0.3, z0), Vector3(x1, y_bot, zc), conc)
	# the deck over the shaft beyond the hatch (the road slab)
	box_ab(root, "Deck", Vector3(x0 - 0.3, -d("deck_m"), open_z1), Vector3(x1 + 0.3, 0.0, zc), conc)
	var fh: float = d("flight_m")
	var n: int = maxi(1, int(round(-y_bot / fh)))
	fh = -y_bot / float(n)
	var land: float = d("landing_m")
	var zmid: float = (z0 + zc) * 0.5
	var rail: ShaderMaterial = surface("metal_dark")
	var lc: Color = def.light_presets.get("shaft", {}).get("key", Color(0.9, 0.9, 1.0))
	for f in n:
		var ya: float = -fh * float(f)
		var yb: float = ya - fh
		var right: bool = f % 2 == 0
		# a switchback: the even flights in the shaft's rear half, the odd in its front half (an X in section)
		var sz0: float = z0 + 0.2 if right else zmid + 0.05
		var sz1: float = zmid - 0.05 if right else zc - 0.05
		var xa: float = x0 + land if right else x1 - land
		var xb: float = x1 - land if right else x0 + land
		var steps: int = int(round(fh / d("riser_m")))
		for s in steps:
			var t0: float = float(s) / float(steps)
			var t1: float = float(s + 1) / float(steps)
			var sx0: float = lerpf(xa, xb, t0)
			var sx1: float = lerpf(xa, xb, t1)
			var sy: float = lerpf(ya, yb, t1)
			box_ab(root, "Step", Vector3(minf(sx0, sx1), sy - 0.18, sz0), Vector3(maxf(sx0, sx1), sy, sz1), step_m, true)
		# the flight's soffit (a sloped slab under the steps, as boxes)
		# landing at the bottom of the flight
		var lx0: float = x1 - land if right else x0
		box_ab(root, "Landing", Vector3(lx0, yb - 0.22, z0 + 0.2), Vector3(lx0 + land, yb, zc - 0.05), step_m)
		# the rail along the flight (a thin box at 0.9 m over the nosings)
		var rail_mi := box(root, "Rail", Vector3((xa + xb) * 0.5, (ya + yb) * 0.5 + 0.9, sz1 - 0.1),
			Vector3(Vector2(xb - xa, yb - ya).length(), d("rail_m"), d("rail_m")), rail, false)
		rail_mi.rotation.z = atan2(yb - ya, xb - xa) if right else atan2(ya - yb, xa - xb)
		# a caged bulkhead light per landing
		var lamp_x: float = lx0 + land * 0.5
		box(root, "Bulkhead", Vector3(lamp_x, yb + 2.1, z0 + 0.05), Vector3(0.3, 0.16, 0.1), emit(lc, 5.0), false)
		omni(root, "ShaftLight", Vector3(lamp_x, yb + 1.9, z0 + 1.2), lc, float(def.light_presets.get("shaft", {}).get("key_e", 1.0)) * def.room_light_k, 4.2)
	# the hatch at grade: railings round the opening (on the sidewalk)
	for xr: float in [x0, x1]:
		box_ab(root, "HatchRail", Vector3(xr - 0.03, 0.0, z0), Vector3(xr + 0.03, 1.0, open_z1), rail, false)
		box_ab(root, "HatchTop", Vector3(xr - 0.04, 0.98, z0), Vector3(xr + 0.04, 1.04, open_z1), rail, false)
	box_ab(root, "HatchBack", Vector3(x0, 0.98, z0 - 0.04), Vector3(x1, 1.04, z0 + 0.04), rail, false)
	return root


## The route down stair_shaft(x0, x1, y_bot, z0, zc, _): from the hatch, along each flight's nosings (`lift` m over
## them) and across each landing, to the foot of the last flight. Pure.
func shaft_path(x0: float, x1: float, y_bot: float, z0: float, zc: float, lift: float) -> Array:
	var fh: float = d("flight_m")
	var n: int = maxi(1, int(round(-y_bot / fh)))
	fh = -y_bot / float(n)
	var land: float = d("landing_m")
	var zmid: float = (z0 + zc) * 0.5
	var zr: float = (z0 + 0.2 + zmid) * 0.5
	var zf: float = (zmid + zc) * 0.5
	var pts: Array = []
	for f in n:
		var ya: float = -fh * float(f)
		var yb: float = ya - fh
		var right: bool = f % 2 == 0
		var z: float = zr if right else zf
		var xa: float = x0 + land if right else x1 - land
		var xb: float = x1 - land if right else x0 + land
		var xl: float = x1 - land * 0.5 if right else x0 + land * 0.5
		pts.append(Vector3(xa, ya + lift, z))
		pts.append(Vector3(xb, yb + lift, z))
		pts.append(Vector3(xl, yb + lift, z))
		if f < n - 1:
			pts.append(Vector3(xl, yb + lift, zf if right else zr))
	return pts


## The street strip from the facades (z 0) to the cut `zc`: the sidewalk (paving), the kerb, the wet road with puddles and
## lane marks, x0..x1; `holes` (x0, x1, z0, z1) cut the sidewalk (the shaft hatch).
func street(x0: float, x1: float, zc: float, holes: Array[Rect2] = []) -> Node3D:
	var root := Node3D.new()
	root.name = "Street"
	var walk: float = d("walk_m")
	var curb: float = d("curb_h")
	var pave: ShaderMaterial = surface("paving", 0.0, 0.0, 1.0, 1.0)
	var road: ShaderMaterial = surface("asphalt")
	var kerb: ShaderMaterial = surface("kerb")
	# the sidewalk as rects in x / z (Rect2: x, z), minus the hatch holes
	for r: Rect2 in cut(Rect2(x0, 0.0, x1 - x0, walk), holes):
		box_ab(root, "Walk", Vector3(r.position.x, -0.35, r.position.y), Vector3(r.end.x, curb, r.end.y), pave, false)
	box_ab(root, "Kerb", Vector3(x0, -0.35, walk - 0.25), Vector3(x1, curb + 0.02, walk), kerb, false)
	var road_holes: Array[Rect2] = []
	for h: Rect2 in holes:
		if h.end.y > walk:
			road_holes.append(h)
	for r: Rect2 in cut(Rect2(x0, walk, x1 - x0, zc - walk), road_holes):
		box_ab(root, "Road", Vector3(r.position.x, -0.35, r.position.y), Vector3(r.end.x, 0.0, r.end.y), road, false)
	# lane dashes near the cut
	var dash: ShaderMaterial = surface("lane_paint")
	var lx: float = x0 + 0.5
	while lx < x1:
		box_ab(root, "Dash", Vector3(lx, 0.0, zc - 1.2), Vector3(lx + 2.0, 0.012, zc - 1.05), dash, false)
		lx += 4.5
	return root


## A street lamp at (x, kerb z): pole, arm over the road, a sodium head, its spot (shadowed) and a soft omni.
func lamp(x: float, z: float) -> Node3D:
	var root := Node3D.new()
	root.name = "StreetLamp"
	var pole: ShaderMaterial = surface("metal_dark")
	var h: float = d("lamp_h")
	cyl(root, "Pole", Vector3(x, h * 0.5, z), 0.09, h, pole)
	box(root, "Base", Vector3(x, 0.4, z), Vector3(0.3, 0.8, 0.3), pole)
	box_ab(root, "Arm", Vector3(x - 0.05, h - 0.1, z), Vector3(x + 0.05, h, z + 1.8), pole)
	box(root, "LampHead", Vector3(x, h - 0.15, z + 1.8), Vector3(0.45, 0.16, 0.7), pole)
	box(root, "Bulb", Vector3(x, h - 0.25, z + 1.8), Vector3(0.36, 0.04, 0.55), emit(def.lamp_color, 8.0), false)
	spot(root, "LampSpot", Vector3(x, h - 0.3, z + 1.8), def.lamp_color, def.lamp_energy, h * 2.2, 52.0, true)
	omni(root, "LampHalo", Vector3(x, h - 0.6, z + 1.8), def.lamp_color, def.lamp_energy * 0.08, 6.0)
	cone(root, x, h - 0.3, z + 1.8, 0.4, d("cone_w_m"), def.lamp_color, d("cone_k"))
	var hq := quad(root, "LampGlow", Vector3(x, h - 0.3, z + 1.9), Vector2(2.2, 2.2), glow_mat(def.lamp_color, d("halo_k") * 1.4, 1))
	hq.name = "LampGlow"
	return root


## A blade sign standing off the facade at (x, y0..y0+h), turned `yaw_deg` so its face reads side-on; neon word strokes,
## the bracket, its light on the wall.
func blade_sign(x: float, y0: float, h: float, col: Color, key: String, yaw_deg: float, text: String = "TEA") -> Node3D:
	var root := Node3D.new()
	root.name = "BladeSign_" + key
	var w: float = d("blade_w")
	var pivot := Node3D.new()
	pivot.position = Vector3(x, y0, 0.0)
	pivot.rotation.y = deg_to_rad(yaw_deg)
	root.add_child(pivot)
	box_ab(pivot, "Bracket", Vector3(-0.05, h * 0.85, 0.0), Vector3(0.05, h * 0.85 + 0.08, 0.9), surface("metal_dark"), false)
	box_ab(pivot, "Bracket", Vector3(-0.05, h * 0.12, 0.0), Vector3(0.05, h * 0.12 + 0.08, 0.9), surface("metal_dark"), false)
	box_ab(pivot, "Box", Vector3(-0.12, 0.0, 0.3), Vector3(0.12, h, 0.3 + w), surface("sign_box"))
	# the word: stacked neon letters on the face toward +x (the pivot's yaw turns it to the camera)
	var lab := neon_text(text, col, h * 0.8 / maxf(float(text.length()), 1.0), true)
	lab.position = Vector3(0.125, h * 0.5, 0.3 + w * 0.5)
	lab.rotation.y = PI * 0.5
	pivot.add_child(lab)
	box_ab(pivot, "Edge", Vector3(-0.13, -0.03, 0.3 + w), Vector3(0.13, h + 0.03, 0.34 + w), emit(col, def.sign_emit * 0.8), false)
	box_ab(pivot, "EdgeTop", Vector3(-0.13, h, 0.3), Vector3(0.13, h + 0.04, 0.3 + w), emit(col, def.sign_emit * 0.5), false)
	var l := omni(root, "SignLight", Vector3(x + 0.6, y0 + h * 0.5, 1.2), col, def.sign_emit * 0.35, h * 1.6)
	l.light_volumetric_fog_energy = 3.0
	# its halo on the wall behind
	var hl := quad(root, "Halo", Vector3(x + 0.4, y0 + h * 0.5, EPS * 3.0), Vector2(h * 1.3, h * 1.5), glow_mat(col, d("halo_k"), 1))
	hl.name = "Halo"
	return root


## Neon lettering (Label3D in the display face, HDR colour so the glow takes it); `vertical` stacks the letters.
func neon_text(text: String, col: Color, letter_m: float, vertical: bool = false) -> Label3D:
	var l := Label3D.new()
	l.name = "Neon_" + text.replace(" ", "_")
	l.text = "\n".join(text.split("")) if vertical else text
	l.font = Palette.display()
	l.font_size = 128
	l.pixel_size = letter_m / 128.0
	l.line_spacing = -24.0 if vertical else 0.0
	l.modulate = Color(col.r * def.sign_emit * 0.5, col.g * def.sign_emit * 0.5, col.b * def.sign_emit * 0.5, 1.0)
	l.outline_size = 12
	l.outline_modulate = Color(col.r, col.g, col.b, 0.35)
	l.shaded = false
	return l


## An additive light material (n3d_glow.gdshader): mode 0 a wet streak, 1 a halo, 2 a cone.
func glow_mat(col: Color, k: float, mode: int, var_seed: float = 0.0) -> ShaderMaterial:
	var key: String = "g|%s|%.2f|%d|%.2f" % [col.to_html(), k, mode, var_seed]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = GLOW
	m.set_shader_parameter(&"col", Vector3(col.r, col.g, col.b))
	m.set_shader_parameter(&"k", k)
	m.set_shader_parameter(&"mode", mode)
	m.set_shader_parameter(&"seed", var_seed)
	_mats[key] = m
	return m


## A wet reflection streak of a light at x (width `w`) on the street plane from z `z0` (bright, the source's foot) to `z1`.
func wet_streak(parent: Node3D, x: float, w: float, z0: float, z1: float, col: Color, k: float, key: String) -> void:
	var q := quad(parent, "Wet_" + key, Vector3(x, 0.02 if z0 >= d("walk_m") - 0.01 else d("curb_h") + 0.02, (z0 + z1) * 0.5),
		Vector2(w, z1 - z0), glow_mat(col, k * d("wet_k"), 0, u([key, "wet"]) * 50.0))
	q.rotation.x = -PI * 0.5


## A lamp's cone of light in the rain haze: from (x, y_top, z) `top_w` wide down to grade `bot_w` wide.
func cone(parent: Node3D, x: float, y_top: float, z: float, top_w: float, bot_w: float, col: Color, k: float) -> void:
	# craft pass (A-220 panel: the cone read as a hard flat triangle): a grid over the trapezoid, u running 0..1 across
	# its width at every height (one quad's affine uv bent the falloff into hard edges), so the glow shader's mode 2 fades
	# it softly to both sides, from the lamp and toward the ground
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx: int = maxi(2, int(d("cone_cols")))
	var ny: int = maxi(2, int(d("cone_rows")))
	for j in ny:
		for i in nx:
			var q: Array[Vector2] = [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]
			for c: int in [0, 1, 2, 0, 2, 3]:
				var uv := Vector2(q[c].x / float(nx), q[c].y / float(ny))
				var w: float = lerpf(top_w, bot_w, uv.y)
				st.set_uv(uv)
				st.add_vertex(Vector3(x + (uv.x - 0.5) * w, y_top * (1.0 - uv.y), z))
	var mi := MeshInstance3D.new()
	mi.name = "LampCone"
	mi.mesh = st.commit()
	mi.material_override = glow_mat(col, k, 2)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## A shop front on the ground floor (x0..x1, 0..h): recessed lit glass with a stocked interior glow, a fascia sign over it
## (lit letters), an awning, a half-down shutter.
func shop_front(x0: float, x1: float, h: float, col: Color, key: String, text: String = "NOODLES") -> Node3D:
	var root := Node3D.new()
	root.name = "Shop_" + key
	var frame: ShaderMaterial = surface("metal_dark")
	var gh: float = h - 1.0
	box_ab(root, "Stall", Vector3(x0, 0.0, -0.35), Vector3(x1, 0.5, -0.2), frame)
	var glass := quad(root, "Glass", Vector3((x0 + x1) * 0.5, 0.5 + (gh - 0.5) * 0.5, -0.3), Vector2(x1 - x0, gh - 0.5),
		emit(col.lerp(Color(1.0, 0.85, 0.7), 0.55), 1.4, 4, col, Vector2(7.0, 1.0), u([key, "glass"]) * 30.0))
	glass.name = "Glass"
	# a shutter half down
	var sh: float = lerpf(0.25, 0.6, u([key, "shutter"])) * (gh - 0.5)
	box_ab(root, "Shutter", Vector3(x0, gh - sh, -0.2), Vector3(x1, gh, -0.12), surface("shutter", 0.6, gh - sh, gh, 4.0))
	# fascia with letters
	box_ab(root, "FasciaBox", Vector3(x0 - 0.1, gh + 0.05, -0.2), Vector3(x1 + 0.1, h - 0.1, 0.25), surface("sign_box"))
	var lab := neon_text(text, col, (h - gh) * 0.62)
	lab.position = Vector3((x0 + x1) * 0.5, (gh + h) * 0.5 - 0.04, 0.27)
	root.add_child(lab)
	box_ab(root, "FasciaEdge", Vector3(x0 - 0.1, gh + 0.03, 0.25), Vector3(x1 + 0.1, gh + 0.07, 0.29), emit(col, def.sign_emit * 0.6), false)
	var hl := quad(root, "Halo", Vector3((x0 + x1) * 0.5, (gh + h) * 0.5, EPS * 3.0), Vector2(x1 - x0 + 2.5, 3.2), glow_mat(col, d("halo_k") * 0.7, 1))
	hl.name = "Halo"
	# the awning: a sloped slab
	var aw := box(root, "Awning", Vector3((x0 + x1) * 0.5, gh - 0.1, 0.65), Vector3(x1 - x0 + 0.2, 0.06, 1.4), surface("awning"))
	aw.rotation.x = deg_to_rad(16.0)
	var l := omni(root, "ShopLight", Vector3((x0 + x1) * 0.5, 1.4, 1.0), col, def.sign_emit * 0.3, 5.5)
	l.light_volumetric_fog_energy = 2.0
	return root


## Rain: `n` thin slanted streaks seeded over the box (x0..x1, y0..y1, z0..z1); they fall in the shader.
func rain(n: int, lo: Vector3, hi: Vector3) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2(d("rain_w_m"), d("rain_len_m"))
	mm.mesh = q
	mm.instance_count = n
	for i in n:
		var p := Vector3(lerpf(lo.x, hi.x, u(["rain", i, 0])), lerpf(lo.y, hi.y, u(["rain", i, 1])), lerpf(lo.z, hi.z, u(["rain", i, 2])))
		var t := Transform3D(Basis.from_euler(Vector3(0.0, 0.0, d("rain_slant"))), p)
		mm.set_instance_transform(i, t)
		mm.set_instance_custom_data(i, Color(u(["rain", i, 3]), u(["rain", i, 4]), 0.0, 0.0))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Rain"
	mi.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = RAIN
	m.set_shader_parameter(&"col", def.rain_color)
	m.set_shader_parameter(&"box_h", hi.y - lo.y)
	m.set_shader_parameter(&"y_bot", lo.y)
	m.set_shader_parameter(&"fall_mps", d("rain_fall_mps"))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## A backdrop of towers far behind the frontage (seeded widths, heights, window cells), from x0 to x1 at z `z`.
func skyline(x0: float, x1: float, z: float, h_lo: float, h_hi: float, layer: int) -> Node3D:
	var root := Node3D.new()
	root.name = "Skyline_%d" % layer
	var x: float = x0
	var i: int = 0
	var wc: Dictionary = def.window_cols.get("families", {})
	var warm: Color = wc.get("warm", Color(1, 0.7, 0.4))
	var cool: Color = wc.get("cool", Color(0.8, 0.9, 1.0))
	while x < x1:
		var w: float = lerpf(5.0, 12.0, u(["sky", layer, i, "w"]))
		var h: float = lerpf(h_lo, h_hi, pow(u(["sky", layer, i, "h"]), 1.6))
		var zz: float = z - u(["sky", layer, i, "z"]) * 6.0
		box_ab(root, "Tower", Vector3(x, -1.0, zz - 6.0), Vector3(x + w * 0.92, h, zz), surface("tower_dark"), false)
		quad(root, "Windows", Vector3(x + w * 0.46, h * 0.5, zz + EPS), Vector2(w * 0.92, h + 1.0),
			emit(warm, lerpf(0.6, 1.4, u(["sky", layer, i, "k"])), 6, cool, Vector2(floor(w / 1.6), floor(h / 1.4)),
			u(["sky", layer, i, "s"]) * 70.0))
		if u(["sky", layer, i, "crown"]) < 0.35:
			var cc: Color = def.sign_cols[int(u(["sky", layer, i, "cc"]) * 97.0) % def.sign_cols.size()]
			box_ab(root, "Crown", Vector3(x, h, zz - 0.2), Vector3(x + w * 0.92, h + 0.25, zz + 0.05), emit(cc, 3.0), false)
		x += w
		i += 1
	return root


# ------------------------------------------------------------------------------------------------- N3D2: turmoil

## Graffiti on a wall at (x, y) on the plane z: NO letters (spike 3 panel: words in UI-like type read as labels), a spray
## mark drawn as paint ribbons: a looping scrawl tag (a signature), a crowned zigzag or a circled cross / eye pictogram,
## with a drip or two; colour from the def's graffiti swatches, size `graffiti_m`, stroke `graffiti_w`; `key` seeds it.
func graffiti(parent: Node3D, x: float, y: float, z: float, key: String) -> void:
	var cols: PackedColorArray = def.dims.get("graffiti_cols", PackedColorArray([Color(1, 0.3, 0.65)]))
	var c: Color = cols[int(u([key, "c"]) * 97.0) % cols.size()]
	var sz: float = float(def.dims.get("graffiti_m", 1.3)) * lerpf(0.7, 1.15, u([key, "s"]))
	var w: float = float(def.dims.get("graffiti_w", 0.06))
	var strokes: Array[PackedVector2Array] = []
	var form: int = int(u([key, "f"]) * 3.0)
	if form == 0:
		# a scrawl tag: a run of loops along x, baseline wandering, one underline swash
		var pts := PackedVector2Array()
		var n: int = 5 + int(u([key, "n"]) * 4.0)
		for i in n * 10 + 1:
			var t: float = float(i) / 10.0
			var ph: float = t * TAU
			var amp: float = lerpf(0.25, 0.5, u([key, "a", int(t)]))
			pts.append(Vector2(t / float(n) * sz + sin(ph) * sz * 0.06, cos(ph) * sz * amp * 0.35 + sin(t * 0.9) * sz * 0.06))
		strokes.append(pts)
		var sw := PackedVector2Array()
		for i in 13:
			var t2: float = float(i) / 12.0
			sw.append(Vector2(lerpf(-0.05, 1.05, t2) * sz, -sz * 0.3 - sin(t2 * PI) * sz * 0.08))
		strokes.append(sw)
	elif form == 1:
		# a crown zigzag over a bar (a crew mark)
		var zz := PackedVector2Array()
		for i in 7:
			zz.append(Vector2(float(i) / 6.0 * sz * 0.8, (sz * 0.35 if i % 2 == 0 else sz * 0.05)))
		strokes.append(zz)
		strokes.append(PackedVector2Array([Vector2(-sz * 0.02, -sz * 0.08), Vector2(sz * 0.82, -sz * 0.05)]))
	else:
		# a circled cross, or an eye
		var ring := PackedVector2Array()
		for i in 33:
			var a: float = TAU * float(i) / 32.0
			ring.append(Vector2(cos(a) * sz * 0.4 + sz * 0.4, sin(a) * sz * (0.4 if u([key, "e"]) < 0.5 else 0.22)))
		strokes.append(ring)
		if u([key, "e"]) < 0.5:
			strokes.append(PackedVector2Array([Vector2(sz * 0.12, -sz * 0.28), Vector2(sz * 0.68, sz * 0.28)]))
			strokes.append(PackedVector2Array([Vector2(sz * 0.12, sz * 0.28), Vector2(sz * 0.68, -sz * 0.28)]))
		else:
			var dot := PackedVector2Array()
			for i in 13:
				var a2: float = TAU * float(i) / 12.0
				dot.append(Vector2(cos(a2) * sz * 0.08 + sz * 0.4, sin(a2) * sz * 0.08))
			strokes.append(dot)
	# drips from the lowest points
	for i in 1 + int(u([key, "dn"]) * 2.0):
		var dx: float = u([key, "dx", i]) * sz * 0.8
		strokes.append(PackedVector2Array([Vector2(dx, -sz * 0.12), Vector2(dx + w * 0.3, -sz * (0.25 + u([key, "dl", i]) * 0.35))]))
	var mi := MeshInstance3D.new()
	mi.name = "Graffiti_" + key
	mi.mesh = ribbons(strokes, w)
	mi.material_override = emit(c, float(def.dims.get("graffiti_k", 0.55)))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(x - sz * 0.4, y, z + EPS * 2.0)
	mi.rotation.z = lerpf(-0.12, 0.12, u([key, "r"]))
	parent.add_child(mi)


## Flat paint ribbons (width `w`) along each stroke of `strokes` (local x, y), facing +z. Pure mesh.
static func ribbons(strokes: Array[PackedVector2Array], w: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3(0, 0, 1))
	for pts: PackedVector2Array in strokes:
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var nrm: Vector2 = (b - a).orthogonal().normalized() * w * 0.5
			var q: Array[Vector2] = [a - nrm, a + nrm, b + nrm, b - nrm]
			for k: int in [0, 1, 2, 0, 2, 3, 0, 2, 1, 0, 3, 2]:  # both windings: seen whichever way the face culls
				st.add_vertex(Vector3(q[k].x, q[k].y, 0.0))
	return st.commit()


## A torn poster pasted on a wall (paper, lit), `key` seeds its colour and size.
func poster(parent: Node3D, x: float, y: float, z: float, key: String) -> void:
	var cols: PackedColorArray = def.dims.get("poster_cols", PackedColorArray([Color(0.9, 0.85, 0.7)]))
	var m: ShaderMaterial = surface("paper").duplicate() as ShaderMaterial
	var c: Color = cols[int(u([key, "c"]) * 97.0) % cols.size()]
	m.set_shader_parameter(&"albedo", Vector3(c.r, c.g, c.b))
	var w: float = lerpf(0.6, 1.0, u([key, "w"]))
	var q := quad(parent, "Poster_" + key, Vector3(x, y, z + EPS * 1.5), Vector2(w, w * 1.4), m)
	q.rotation.z = lerpf(-0.06, 0.06, u([key, "r"]))
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A barricade at the kerb from x0 to x1 at z: jersey blocks, crossed planks, a tyre and a cone (amber, never red).
func barricade(parent: Node3D, x0: float, x1: float, z: float, key: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Barricade_" + key
	parent.add_child(root)
	var conc: ShaderMaterial = surface("concrete", 0.7, 0.0, 1.0, 5.0)
	var wood: ShaderMaterial = surface("plank")
	var x: float = x0
	var i: int = 0
	while x < x1 - 1.0:
		var blk := box(root, "Jersey", Vector3(x + 0.9, 0.45, z), Vector3(1.8, 0.9, 0.6), conc)
		blk.rotation.y = lerpf(-0.12, 0.12, u([key, "j", i]))
		x += 2.0
		i += 1
	for k in 3:
		var pl := box(root, "Plank", Vector3(lerpf(x0, x1, 0.25 + 0.25 * float(k)), 1.05, z + 0.1), Vector3(2.4, 0.18, 0.06), wood)
		pl.rotation.z = (0.35 if k % 2 == 0 else -0.3) + lerpf(-0.1, 0.1, u([key, "p", k]))
	cyl(root, "Tyre", Vector3(x1 + 0.2, 0.3, z + 0.3), 0.36, 0.25, surface("rubber"), Vector3(0.3, 0.0, 1.3), 12)
	var cone_m := surface("cone_paint")
	var cm := CylinderMesh.new()
	cm.top_radius = 0.04
	cm.bottom_radius = 0.2
	cm.height = 0.6
	cm.radial_segments = 8
	var cn := MeshInstance3D.new()
	cn.name = "Cone"
	cn.mesh = cm
	cn.material_override = cone_m
	cn.position = Vector3(x0 - 0.5, 0.45, z + 0.4)
	root.add_child(cn)
	var tape: Color = def.dims.get("tape_col", Color(1.0, 0.8, 0.1))
	box_ab(root, "Tape", Vector3(x0 - 0.5, 0.95, z + 0.38), Vector3(x1 + 0.2, 1.0, z + 0.4), emit(tape, 1.2), false)
	return root


## A shuttered ground-floor front (x0..x1, 0..h) at the facade: a rolled-down metal shutter with grime and a patch,
## graffiti over it.
func shutter_front(parent: Node3D, x0: float, x1: float, h: float, key: String) -> void:
	box_ab(parent, "ShutterDown_" + key, Vector3(x0, 0.15, 0.02), Vector3(x1, h - 0.5, 0.1), surface("shutter", 0.75, 0.15, h, 6.0))
	box_ab(parent, "ShutterBox_" + key, Vector3(x0 - 0.1, h - 0.5, 0.0), Vector3(x1 + 0.1, h - 0.15, 0.3), surface("metal_dirty", 0.6))
	graffiti(parent, (x0 + x1) * 0.5 + lerpf(-0.8, 0.8, u([key, "gx"])), 1.4, 0.1, key + "g")


## A mismatched repair patch on a wall (a panel swatch, A-208 patch_panels).
func patch(parent: Node3D, x: float, y: float, w: float, h: float, z: float, key: String) -> void:
	var names: Array = ["panel", "metal_rust", "concrete", "plank"]
	box(parent, "Patch_" + key, Vector3(x, y, z + 0.03), Vector3(w, h, 0.05), surface(String(names[int(u([key, "m"]) * 97.0) % names.size()]), 0.5, y - h, y + h, 9.0))


## Neon spill: a coloured light washing a stretch of facade (the A-208 / HQ magenta and cyan), with a soft halo card.
func neon_spill(parent: Node3D, at: Vector3, col: Color, e: float, r: float) -> void:
	var l := omni(parent, "NeonSpill", at, col, e, r)
	l.light_specular = 0.6
	var q := quad(parent, "SpillHalo", Vector3(at.x, at.y, EPS * 4.0), Vector2(r * 1.2, r * 0.9), glow_mat(col, d("halo_k") * 0.35, 1))
	q.name = "SpillHalo"


# ------------------------------------------------------------------------------------------ N3D2: underground dressing

## Rubble scattered along y (a band from x0 to x1 just behind the cut zc): broken blocks and bricks in the fill.
func rubble(parent: Node3D, x0: float, x1: float, y0: float, y1: float, zc: float, n: int, key: String) -> void:
	var names: Array = ["concrete_cut", "brick", "stratum_rock", "concrete"]
	for i in n:
		var w: float = lerpf(0.45, 1.3, pow(u([key, i, "w"]), 1.5))  # spike 3: fewer, bigger stones (specks read as noise)
		var h: float = w * lerpf(0.4, 0.9, u([key, i, "h"]))
		var c := Vector3(lerpf(x0, x1, u([key, i, "x"])), lerpf(y0, y1, u([key, i, "y"])), zc + 0.02)
		var b := box(parent, "Rubble", c, Vector3(w, h, 0.12), surface(String(names[int(u([key, i, "m"]) * 97.0) % names.size()]), 0.3, y1, y0, float(i)), false)
		b.rotation.z = lerpf(-0.7, 0.7, u([key, i, "r"]))


## A cable run / conduit bundle along x at height y, proud of the cut face: `n` lines in the service colours, with clips.
func cable_run(parent: Node3D, x0: float, x1: float, y: float, zc: float, n: int, key: String) -> void:
	var cols: Array = ["cable", "pipe_gas", "conduit", "cable", "pipe_water"]
	for i in n:
		var r: float = lerpf(0.035, 0.09, u([key, i, "r"]))
		cyl(parent, "Conduit", Vector3((x0 + x1) * 0.5, y + 0.16 * float(i), zc + 0.08), r, x1 - x0, surface(String(cols[(i + int(u([key, "c"]) * 5.0)) % cols.size()])), Vector3(0, 0, PI * 0.5), 8)
	var cx: float = x0 + 0.8
	while cx < x1:
		box(parent, "Clip", Vector3(cx, y + 0.08 * float(n), zc + 0.1), Vector3(0.06, 0.16 * float(n) + 0.1, 0.08), surface("metal_dark"), false)
		cx += 1.7
	# spike 3 (panel: carry the A-208 purple-pink under grade): one live line in the bundle glows in a sign colour
	var gc: Color = def.sign_cols[int(u([key, "g"]) * 97.0) % def.sign_cols.size()]
	cyl(parent, "LiveLine", Vector3((x0 + x1) * 0.5, y + 0.16 * float(n) + 0.05, zc + 0.12), 0.025, x1 - x0, emit(gc, float(def.dims.get("cable_glow_k", 2.4))), Vector3(0, 0, PI * 0.5), 6)


## An old foundation under a building: a stepped footing and a stub of brick wall in the fill (x centre, top y).
func foundation(parent: Node3D, x: float, y_top: float, zc: float, key: String) -> void:
	var w: float = lerpf(1.6, 2.6, u([key, "w"]))
	box_ab(parent, "FootWall", Vector3(x - 0.3, y_top - 1.6, zc - 3.0), Vector3(x + 0.3, y_top, zc + 0.01), surface("brick", 0.8, y_top - 1.6, y_top, 3.0), false)
	box_ab(parent, "Footing", Vector3(x - w * 0.5, y_top - 2.1, zc - 3.0), Vector3(x + w * 0.5, y_top - 1.6, zc + 0.01), surface("concrete_cut", 0.6), false)
	box_ab(parent, "Footing2", Vector3(x - w * 0.7, y_top - 2.45, zc - 3.0), Vector3(x + w * 0.7, y_top - 2.1, zc + 0.01), surface("concrete_cut", 0.7), false)


## A utility box on a wall (a junction box, a meter, a valve wheel), with a status lamp.
func utility_box(parent: Node3D, at: Vector3, kind: int, key: String) -> void:
	var lamp: Color = def.dims.get("status_col", Color(0.3, 1.0, 0.6))
	match kind % 3:
		0:
			box(parent, "JunctionBox", at, Vector3(0.6, 0.8, 0.25), surface("metal_dirty", 0.5))
			box(parent, "Status", at + Vector3(0.18, 0.28, 0.13), Vector3(0.06, 0.06, 0.02), emit(lamp, 6.0), false)
		1:
			box(parent, "Meter", at, Vector3(0.45, 0.45, 0.2), surface("metal_dark"))
			cyl(parent, "Dial", at + Vector3(0, 0, 0.11), 0.14, 0.02, emit(Color(0.9, 0.85, 0.6), 1.0), Vector3(PI * 0.5, 0, 0), 12)
		_:
			cyl(parent, "ValveStem", at + Vector3(0, 0, 0.1), 0.05, 0.3, surface("metal_dark"), Vector3(PI * 0.5, 0, 0), 8)
			cyl(parent, "ValveWheel", at + Vector3(0, 0, 0.26), 0.22, 0.04, surface("pipe_gas"), Vector3(PI * 0.5, 0, 0), 10)


## Spike 5 (seed 7 clarity): the stair cut across the street where a leg crosses grade: a grated service trench from
## the shaft's hatch (`z0`) to the kerb (`z1`), railed both sides, a hazard edge and a post lamp, so the crossing reads
## as inside the stairwell's cut, not across the road.
func stair_cut(x0: float, x1: float, z0: float, z1: float) -> Node3D:
	var root := Node3D.new()
	root.name = "StairCut"
	box_ab(root, "Trench", Vector3(x0, -0.06, z0), Vector3(x1, 0.015, z1), surface("grating"), false)
	var hz: ShaderMaterial = surface("lane_paint")
	var rail: ShaderMaterial = surface("metal_rust")
	for x: float in [x0, x1]:
		box_ab(root, "HazardEdge", Vector3(x - 0.06, 0.0, z0), Vector3(x + 0.06, 0.03, z1), hz, false)
		box_ab(root, "TopRail", Vector3(x - 0.03, 1.0, z0), Vector3(x + 0.03, 1.06, z1), rail, false)
		box_ab(root, "MidRail", Vector3(x - 0.02, 0.55, z0), Vector3(x + 0.02, 0.59, z1), rail, false)
		var z: float = z0
		while z <= z1 + 0.01:
			box(root, "Post", Vector3(x, 0.52, z), Vector3(0.05, 1.04, 0.05), rail, false)
			z += 1.2
	var lc: Color = def.light_presets.get("shaft", {}).get("key", Color(1.0, 0.8, 0.5))
	box(root, "CutLamp", Vector3(x1, 1.25, z1 - 0.1), Vector3(0.14, 0.18, 0.14), emit(lc, 4.0), false)
	omni(root, "CutLight", Vector3((x0 + x1) * 0.5, 0.9, (z0 + z1) * 0.5), lc, 0.8 * def.room_light_k, 3.0)
	return root


## Spike 5 (turmoil): a boarded-over facade panel at (x, y) w x h: planks nailed across at a slant, one cross brace.
func boards(parent: Node3D, x: float, y: float, w: float, h: float, key: String) -> void:
	box(parent, "BoardBack_" + key, Vector3(x, y, 0.05), Vector3(w, h, 0.04), surface("metal_dark"), false)
	var n: int = maxi(2, int(h / 0.32))
	for i in n:
		var b := box(parent, "Board_" + key, Vector3(x + lerpf(-0.08, 0.08, u([key, i, "x"])), y - h * 0.5 + h * (float(i) + 0.5) / float(n), 0.09),
			Vector3(w * lerpf(0.95, 1.12, u([key, i, "w"])), h / float(n) * 0.82, 0.04), surface("plank", 0.6, y - h, y + h, float(i)), false)
		b.rotation.z = lerpf(-0.06, 0.06, u([key, i, "r"]))
	var br := box(parent, "Brace_" + key, Vector3(x, y, 0.13), Vector3(sqrt(w * w + h * h) * 0.95, 0.14, 0.04), surface("plank", 0.8), false)
	br.rotation.z = atan2(h, w) * (1.0 if u([key, "d"]) < 0.5 else -1.0)


## Spike 5 (turmoil): a puddle on the street at `at` (x, 0, z) w wide, with the neon of colour `col` in it (a soft
## emissive smear under the film, so it reads as a reflection at overview without SSR).
func street_puddle(parent: Node3D, at: Vector3, w: float, col: Color, key: String) -> void:
	puddle(parent, at + Vector3(0.0, 0.01, 0.0), w, key)
	var rf := box(parent, "PuddleNeon_" + key, at + Vector3(lerpf(-0.2, 0.2, u([key, "o"])), 0.012, 0.0), Vector3(w * 0.55, 0.004, w * 0.22), emit(col, 1.4), false)
	rf.rotation.y = lerpf(-0.3, 0.3, u([key, "r"]))


## Spike 5 (turmoil): cable mess at a seam between two buildings: sagging cables strung across the gap at height y, a
## junction box they all come out of, a loose coil hanging down.
func cable_mess(parent: Node3D, x: float, y: float, span: float, key: String) -> void:
	box(parent, "MessBox_" + key, Vector3(x, y, 0.2), Vector3(0.5, 0.65, 0.25), surface("metal_dirty", 0.7))
	var cols: Array = ["cable", "conduit", "cable", "pipe_gas"]
	for i in 5:
		var x1: float = x + lerpf(-span, span, u([key, i, "e"]))
		var sag: float = lerpf(0.25, 0.9, u([key, i, "s"]))
		var zz: float = 0.22 + 0.05 * float(i)
		var segs: int = 6
		for k in segs:
			var t0: float = float(k) / float(segs)
			var t1: float = float(k + 1) / float(segs)
			var p0 := Vector2(lerpf(x, x1, t0), y - sin(t0 * PI) * sag)
			var p1 := Vector2(lerpf(x, x1, t1), y - sin(t1 * PI) * sag)
			var c := cyl(parent, "MessCable_" + key, Vector3((p0.x + p1.x) * 0.5, (p0.y + p1.y) * 0.5, zz), 0.025, p0.distance_to(p1) + 0.02,
				surface(String(cols[i % cols.size()])), Vector3.ZERO, 5)
			c.rotation.z = atan2(p1.y - p0.y, p1.x - p0.x) - PI * 0.5
	var coil := cyl(parent, "MessCoil_" + key, Vector3(x + 0.2, y - 1.2, 0.3), 0.03, 1.4, surface("cable"), Vector3.ZERO, 5)
	coil.rotation.z = 0.12


## A puddle on a floor (x, y, z): a thin mirror-smooth film.
func puddle(parent: Node3D, at: Vector3, w: float, key: String) -> void:
	var p := box(parent, "Puddle_" + key, at + Vector3(0, 0.005, 0), Vector3(w, 0.01, w * lerpf(0.4, 0.8, u([key, "d"]))), surface("puddle"), false)
	p.rotation.y = lerpf(-0.3, 0.3, u([key, "r"]))


## A rim on a cut opening (L2's cheat): a thin lit line round rect `r` (x, y) on the cut plane zc.
func cut_rim(parent: Node3D, r: Rect2, zc: float, col: Color, k: float) -> void:
	var w: float = d("rim_m")
	var m: ShaderMaterial = emit(col, k)
	for b: Rect2 in [Rect2(r.position.x - w, r.end.y, r.size.x + 2.0 * w, w), Rect2(r.position.x - w, r.position.y - w, r.size.x + 2.0 * w, w),
			Rect2(r.position.x - w, r.position.y, w, r.size.y), Rect2(r.end.x, r.position.y, w, r.size.y)]:
		box_ab(parent, "CutRim", Vector3(b.position.x, b.position.y, zc + EPS), Vector3(b.end.x, b.end.y, zc + EPS * 3.0), m, false)


## Craft pass 2 (A-220 panel: the tunnel and subway openings read as pasted panels in hard pink frames): an opening in
## the cut seated as a structural cut. A concrete lip (dims.lip.w_m wide, proud of the cut face) round it, a dark reveal
## just inside, and broken rock along its outer edge (seeded blocks, so the outline is never a clean drawn rectangle).
## Unlit: the opening's own lamps light it.
func cut_lip(parent: Node3D, r: Rect2, zc: float, key: String) -> void:
	var lp: Dictionary = def.dims.get("lip", {})
	var w: float = float(lp.get("w_m", 0.3))
	var pr: float = float(lp.get("proud_m", 0.1))
	var conc: ShaderMaterial = surface(String(lp.get("mat", "concrete_cut")), 0.35, r.position.y, r.end.y, 1.7)
	var rock: ShaderMaterial = surface(String(lp.get("rock", "stratum_rock")), 0.0, 0.0, 10.0, 2.3)
	var dark: ShaderMaterial = surface("seam")
	var root := Node3D.new()
	root.name = "CutLip_" + key
	parent.add_child(root)
	var sides: Array[Rect2] = [Rect2(r.position.x - w, r.end.y, r.size.x + 2.0 * w, w), Rect2(r.position.x - w, r.position.y - w, r.size.x + 2.0 * w, w),
		Rect2(r.position.x - w, r.position.y, w, r.size.y), Rect2(r.end.x, r.position.y, w, r.size.y)]
	for b: Rect2 in sides:
		box_ab(root, "Lip_%d" % root.get_child_count(), Vector3(b.position.x, b.position.y, zc - 0.3), Vector3(b.end.x, b.end.y, zc + pr), conc, false)
	var rv: float = float(lp.get("reveal_m", 0.07))
	for b2: Rect2 in [Rect2(r.position.x, r.end.y - rv, r.size.x, rv), Rect2(r.position.x, r.position.y, r.size.x, rv),
			Rect2(r.position.x, r.position.y, rv, r.size.y), Rect2(r.end.x - rv, r.position.y, rv, r.size.y)]:
		box_ab(root, "Reveal_%d" % root.get_child_count(), Vector3(b2.position.x, b2.position.y, zc - 0.6), Vector3(b2.end.x, b2.end.y, zc - 0.02), dark, false)
	# the broken rock on the lip's outer edge: blocks every rock_m along each side, seeded size, never a straight line
	var every: float = float(lp.get("rock_m", 0.9))
	var outer := r.grow(w)
	var edges: Array = [[outer.position, Vector2(1, 0), outer.size.x, Vector2(0, -1)], [Vector2(outer.position.x, outer.end.y), Vector2(1, 0), outer.size.x, Vector2(0, 1)],
		[outer.position, Vector2(0, 1), outer.size.y, Vector2(-1, 0)], [Vector2(outer.end.x, outer.position.y), Vector2(0, 1), outer.size.y, Vector2(1, 0)]]
	for e in edges.size():
		var p0: Vector2 = edges[e][0]
		var dirv: Vector2 = edges[e][1]
		var ln: float = edges[e][2]
		var outv: Vector2 = edges[e][3]
		var n: int = maxi(1, int(ln / every))
		for i in n:
			var c: Vector2 = p0 + dirv * (ln * (float(i) + 0.5) / float(n))
			var along: float = lerpf(0.3, 0.8, u([key, "lipr", e, i, "a"])) * every
			var out_m: float = lerpf(0.05, 0.22, u([key, "lipr", e, i, "o"]))
			var hx: Vector2 = dirv * along * 0.5 + outv.abs() * out_m * 0.5
			var cc: Vector2 = c + outv * out_m * 0.5
			box_ab(root, "LipRock_%d" % root.get_child_count(), Vector3(cc.x - absf(hx.x), cc.y - absf(hx.y), zc - 0.2), Vector3(cc.x + absf(hx.x), cc.y + absf(hx.y), zc + pr * 0.6), rock, false)


## Craft pass 2 (A-220 panel: the violet atrium under the current room was a flat glow with no surface): the void under
## a raised room between its stairwells, cut open like the rooms. Its back wall, side walls and floor, a landing with a
## handrail at mid height, vertical cable runs and a riser on the back wall, and one caged lamp with its light inside
## (dims.atrium). (x0..x1, y0..y1), its front at `zf`, `depth` deep.
func atrium(x0: float, x1: float, y0: float, y1: float, zf: float, depth: float, key: String) -> Node3D:
	var at: Dictionary = def.dims.get("atrium", {})
	var root := Node3D.new()
	root.name = "Atrium_" + key
	var zb: float = zf - depth
	# craft pass 3 (v5 panel, s6: the atrium under YOU read as an unlit black box): the wall's grime is light (heavy
	# grime blacked out its lower half), and the atrium has its own floor lamp, a front fill and a lit service door
	var wall: ShaderMaterial = surface(String(at.get("wall", "concrete_wall")), float(at.get("grime", 0.15)), y0, y1, u([key, "wall"]) * 9.0)
	var conc: ShaderMaterial = surface("concrete_cut")
	box_ab(root, "Back", Vector3(x0, y0, zb - 0.25), Vector3(x1, y1, zb), wall)
	box_ab(root, "SideL", Vector3(x0 - 0.25, y0, zb - 0.25), Vector3(x0, y1, zf), conc)
	box_ab(root, "SideR", Vector3(x1, y0, zb - 0.25), Vector3(x1 + 0.25, y1, zf), conc)
	box_ab(root, "Floor", Vector3(x0, y0 - 0.2, zb), Vector3(x1, y0 + 0.02, zf), surface(String(at.get("floor", "grating"))))
	# a landing at mid height off the back wall, its handrail, a stanchion
	var ly: float = lerpf(y0, y1, float(at.get("landing_k", 0.5)))
	var ld: float = depth * float(at.get("landing_depth_k", 0.45))
	var grate: ShaderMaterial = surface("grating")
	var steel: ShaderMaterial = surface("metal_dark")
	box_ab(root, "Landing", Vector3(x0, ly - 0.14, zb), Vector3(x1, ly, zb + ld), grate)
	box_ab(root, "Handrail", Vector3(x0, ly + 0.95, zb + ld - 0.05), Vector3(x1, ly + 1.0, zb + ld), steel, false)
	box_ab(root, "MidRail", Vector3(x0, ly + 0.5, zb + ld - 0.05), Vector3(x1, ly + 0.54, zb + ld), steel, false)
	var sx: float = x0 + 0.6
	while sx < x1 - 0.3:
		box_ab(root, "Stanchion_%d" % root.get_child_count(), Vector3(sx - 0.03, ly, zb + ld - 0.05), Vector3(sx + 0.03, ly + 1.0, zb + ld), steel, false)
		sx += float(at.get("stanchion_m", 1.2))
	# cable runs and a riser on the back wall, floor to roof
	var cab: ShaderMaterial = surface("cable")
	var cx: float = lerpf(x0 + 0.4, x0 + (x1 - x0) * 0.3, u([key, "cab"]))
	for i in int(at.get("cables", 4)):
		box_ab(root, "CableRun_%d" % root.get_child_count(), Vector3(cx + 0.09 * float(i), y0, zb + 0.05), Vector3(cx + 0.09 * float(i) + 0.05, y1, zb + 0.12), cab, false)
	var rx: float = lerpf(x0 + (x1 - x0) * 0.6, x1 - 0.5, u([key, "riser"]))
	cyl(root, "Riser", Vector3(rx, (y0 + y1) * 0.5, zb + 0.25), 0.14, y1 - y0, surface("pipe_water"))
	box_ab(root, "Tray", Vector3(x0, y1 - 0.45, zb + 0.05), Vector3(x1, y1 - 0.38, zb + 0.5), steel, false)
	# the lamp: a caged fitting under the roof, its pool inside the atrium
	var lc: Color = at.get("lamp_col", Color(0.75, 0.6, 1.0))
	var lx: float = (x0 + x1) * 0.5
	box(root, "Lamp", Vector3(lx, y1 - 0.2, zb + depth * 0.5), Vector3(0.6, 0.08, 0.3), emit(lc, float(at.get("lamp_k", 3.0))), false)
	box(root, "Cage", Vector3(lx, y1 - 0.13, zb + depth * 0.5), Vector3(0.7, 0.06, 0.4), steel, false)
	omni(root, "AtriumLight", Vector3(lx, y1 - 0.8, zb + depth * 0.55), lc, float(at.get("light_e", 1.6)) * def.room_light_k, maxf(x1 - x0, y1 - y0) * float(at.get("reach_k", 0.9)))
	# the floor: a lit service door at the foot of the back wall (its frame glows, its light spills on the floor), a
	# work lamp under the landing, and a soft fill from the open front so the lower half is never a black hole
	var dc: Color = at.get("door_col", Color(1.0, 0.78, 0.5))
	var dw: float = float(at.get("door_w_m", 1.0))
	var dh: float = minf(float(at.get("door_h_m", 2.1)), (ly - 0.14 - y0) - 0.1)
	var dx: float = lerpf(x0 + dw, x1 - dw, u([key, "door"]))
	box_ab(root, "DoorFrame", Vector3(dx - dw * 0.5 - 0.08, y0, zb), Vector3(dx + dw * 0.5 + 0.08, y0 + dh + 0.08, zb + 0.06), steel, false)
	box_ab(root, "DoorGlow", Vector3(dx - dw * 0.5, y0 + 0.02, zb + 0.04), Vector3(dx + dw * 0.5, y0 + dh, zb + 0.08), emit(dc, float(at.get("door_k", 1.6))), false)
	omni(root, "DoorSpill", Vector3(dx, y0 + dh * 0.6, zb + 0.9), dc, float(at.get("door_e", 1.6)) * def.room_light_k, float(at.get("door_reach_m", 4.0)))
	var wx: float = lerpf(x0 + 0.5, x1 - 0.5, 1.0 - u([key, "door"]))
	box(root, "WorkLamp", Vector3(wx, ly - 0.24, zb + ld * 0.5), Vector3(0.5, 0.06, 0.2), emit(lc, float(at.get("lamp_k", 3.0)) * 0.8), false)
	omni(root, "AtriumFloorLight", Vector3(wx, ly - 0.6, zb + ld * 0.6), lc, float(at.get("floor_e", 2.0)) * def.room_light_k, maxf(x1 - x0, ly - y0) * float(at.get("reach_k", 0.9)))
	omni(root, "AtriumFill", Vector3(lx, lerpf(y0, y1, 0.35), zf - 0.6), lc.lerp(Color.WHITE, 0.4), float(at.get("fill_e", 1.0)) * def.room_light_k, maxf(x1 - x0, y1 - y0) * float(at.get("reach_k", 0.9)))
	return root


## A stable text digest of `n`'s subtree (names, transforms rounded to mm, mesh sizes, light colours / energies,
## instance window parameters): the module kit's determinism check.
static func digest(n: Node) -> String:
	var parts := PackedStringArray()
	_digest_into(n, parts)
	return str(hash("\n".join(parts))) + ":" + str(parts.size())


static func _digest_into(n: Node, parts: PackedStringArray) -> void:
	var s: String = String(n.name)
	if s.begins_with("@"):
		s = s.get_slice("@", 1)  # a sibling renamed by the tree carries a process-wide counter: keep its base name
	if n is Node3D:
		var t: Transform3D = (n as Node3D).transform
		s += " %.3f,%.3f,%.3f %.3f,%.3f,%.3f" % [t.origin.x, t.origin.y, t.origin.z, t.basis.x.x, t.basis.y.y, t.basis.z.z]
	if n is MeshInstance3D:
		var m: Mesh = (n as MeshInstance3D).mesh
		if m is BoxMesh:
			s += " box%s" % str((m as BoxMesh).size)
		elif m is QuadMesh:
			s += " quad%s" % str((m as QuadMesh).size)
		var lit: Variant = (n as MeshInstance3D).get_instance_shader_parameter(&"lit")
		if lit != null:
			s += " lit%.3f" % float(lit)
	if n is Light3D:
		s += " light%s %.3f" % [(n as Light3D).light_color.to_html(), (n as Light3D).light_energy]
	if n is MultiMeshInstance3D:
		var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh
		s += " mm%d %s" % [mm.instance_count, str(mm.get_instance_transform(0).origin) if mm.instance_count > 0 else ""]
	parts.append(s)
	for c in n.get_children():
		_digest_into(c, parts)
