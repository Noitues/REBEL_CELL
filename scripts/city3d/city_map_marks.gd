class_name CityMapMarks
extends Node3D
## Art lane B (B-106, the integrated city map): the campaign map's marks as 3D light in the map's own CityView3D instead of
## RC1b's 2D overlays: each station's real building outlined on the ground in its state's colour;
## the links between stations as ribbons along the real streets (ours lime and solid, the rest dashed); while a raid is
## called (the review of the incoming raid, screens_b107 raid_a), its route as a bold dotted line of lit dots from the source
## along the real streets, with the TARGET ring (corp red, crosshair), the THEN ring (white, dashed) and END at our HQ (pink).
## View only: it reads the session to place its marks and never changes state; the labels, stickers and the input stay the
## map view's (build's). Every size and alpha is CityConfig zr_mm_*; every colour a Palette token.

## The street's link line (lane A's shader, used as is).
const LINK_SHADER := preload("res://shaders/city/street_link.gdshader")
const R_TARGET := "target"
const R_THEN := "then"
const R_END := "end"
## Mesh name prefixes (tests and captures read them).
const P_FOOT := "MarkFoot_"
const P_LINK := "MarkLink_"
const P_ROUTE := "MarkRoute"
const P_RING := "MarkRing_"

var cfg: CityConfig = null
var _mat_depth: ShaderMaterial = null
var _mat_over: ShaderMaterial = null
## CY11: the link lines' own material (a lower gain and a smaller white core than the footprints').
var _mat_link: ShaderMaterial = null
## The called raid's route as world points at the stops' float (`zr_mm_stop_float_bu`), source first: with
## `zr_mm_route_screen` the map draws it in screen space over the marks (its 2D red line) instead of as 3D dots.
var route_world: PackedVector3Array = PackedVector3Array()
## The called raid's stop rings as world polylines, [{role, parts: Array[PackedVector3Array]}] (the ring, the TARGET's hairs,
## the THEN ring's dashes): with `zr_mm_stops_screen` the map draws them in screen space instead of as 3D rings.
var stop_rings: Array[Dictionary] = []
## The raid route's own material: a lower gain, so the post keeps it corp red instead of burning it white.
var _mat_route: ShaderMaterial = null
var _parts: PackedStringArray = PackedStringArray()
## kind -> {v, c, i, over}: the parts merged per kind before they are laid.
var _groups: Dictionary = {}


func _init(p_cfg: CityConfig = null) -> void:
	name = "MapMarks"
	cfg = p_cfg if p_cfg != null else CityView3D.CONFIG
	_mat_depth = _material(false, cfg.zr_mm_gain)
	_mat_over = _material(true, cfg.zr_mm_gain)
	_mat_route = _material(true, cfg.zr_mm_route_gain)
	_mat_link = _material(false, cfg.zr_cy11_link_gain)
	_mat_link.set_shader_parameter(&"core_white", cfg.zr_cy11_link_core)


static func _material(over: bool, gain: float) -> ShaderMaterial:
	# the street's link line (opaque and unshaded, so the city's post grades and glows it like the street's own links)
	var m := ShaderMaterial.new()
	m.shader = LINK_SHADER
	m.set_shader_parameter(&"gain", gain)
	m.render_priority = 1 if over else 0
	return m


## The marks the map shows now, from the session (view only): {"sites": [{id, cell, state}], "home": Rect2i, "links":
## [{lots, ours, open}] (critic r1 C3: `open` = a link from ours or our HQ to a site open now), "route": lot polyline, "stops": [{id, cell, role}]}. `places` is the map's site id -> BCityMap place
## ("_home" our HQ), `route` the called raid's route (lot centres, source first; empty when none is called).
static func marks_for(gs: BCampaignSession, places: Dictionary, route: PackedVector2Array) -> Dictionary:
	var c: BCampaignState = gs.c
	var m: BCityMap = gs.city
	var sites: Array[Dictionary] = []
	var ids: Array = places.keys()
	IdSort.sort_ids(ids)
	for id in ids:
		if String(id) == "_home":
			continue
		var s: Dictionary = c.site(String(id))
		sites.append({"id": String(id), "cell": places[id]["cell"], "state": gs.site_state(s) if not s.is_empty() else ""})
	var links: Array[Dictionary] = []
	for s in c.sites:
		var a := [int(s["col"]), int(s["row"])]
		var mine: bool = gs.site_state(s) == "claimed"
		for nid in gs.nbr_ids(String(s["id"])):
			var o: Dictionary = c.site(String(nid))
			if not o.is_empty() and String(nid) > String(s["id"]):
				var so: String = gs.site_state(o)
				var st: String = gs.site_state(s)
				var opn: bool = (mine and so == "open") or (st == "open" and so == "claimed")
				links.append({"lots": m.route_polyline([a, [int(o["col"]), int(o["row"])]]), "ours": mine and so == "claimed", "open": opn})
		if int(s["col"]) == 1:
			var home_path: Array = [a, [0, int(s["row"])]]
			if int(s["row"]) != m.our_row:
				home_path.append([0, m.our_row])
			links.append({"lots": m.route_polyline(home_path), "ours": mine, "open": gs.site_state(s) == "open"})
	var stops: Array[Dictionary] = []
	var rt: Variant = c.rctx.get("route")
	if rt is Dictionary:
		for x in (rt as Dictionary).get("sites", []):
			if bool(x.get("source", false)) or not places.has(String(x["id"])):
				continue
			stops.append({"id": String(x["id"]), "cell": places[String(x["id"])]["cell"], "role": R_TARGET if stops.is_empty() else R_THEN})
		if places.has("_home"):
			stops.append({"id": "_home", "cell": places["_home"]["cell"], "role": R_END})
		# a site raid (RC4) has no road path: its route is the walk TARGET > THEN > our HQ along the real streets
		if route.size() < 2 and stops.size() > 1:
			var path: Array = []
			for st: Dictionary in stops:
				var ss: Dictionary = c.site(String(st["id"]))
				path.append([int(ss["col"]), int(ss["row"])] if not ss.is_empty() else [0, m.our_row])
			route = m.route_polyline(path)
	return {"sites": sites, "home": places["_home"]["cell"] if places.has("_home") else Rect2i(), "links": links, "route": route,
		"stops": stops}


## Lays marks `m` (marks_for) on the city; `ground` (lot -> height, may be invalid) seats them on the real ground; `bpp` is the
## map camera's BU per screen px, so the marks keep their px widths (zr_mm_*_px) at any framing. Critic r1 C3: `m["inks"]`
## (optional, the map view's look tokens) recolours the outlines by state ("claimed", "open", "taken", "locked", "home")
## and the links ("link_ours", "link_open", "link_locked"); an open link is solid, a locked one dashed.
func show_marks(m: Dictionary, ground: Callable, bpp: float = 1.0) -> void:
	clear()
	var lift: float = cfg.zr_mm_lift_bu + cfg.zr_mm_float_bu  # floating over the roofs, as the plates draw the map's grid
	var inks: Dictionary = m.get("inks", {})
	for s: Dictionary in m.get("sites", []):
		var col: Color = inks.get(String(s["state"]) if String(s["state"]) in ["claimed", "open", "taken"] else "locked", state_colour(String(s["state"])))
		var cell: Rect2i = s["cell"]
		_add_data(P_FOOT + String(s["id"]), _ribbon_data(_cell_loop(cell, ground, lift), cfg.zr_mm_foot_w_px * bpp, Color(col, cfg.zr_mm_foot_alpha)), false)
	var home: Rect2i = m.get("home", Rect2i())
	if home.has_area():
		_add_data(P_FOOT + "_home", _ribbon_data(_cell_loop(home, ground, lift), cfg.zr_mm_foot_w_px * bpp, Color(inks.get("home", Palette.CELL_PINK), cfg.zr_mm_foot_alpha)), false)
	var k: int = 0
	for l: Dictionary in m.get("links", []):
		var pts: PackedVector3Array = _lift(l["lots"], ground, lift)
		var ours: bool = bool(l["ours"])
		var opn: bool = bool(l.get("open", false)) and inks.has("link_open")
		var lc: Color = inks.get("link_ours", Palette.CELL_ACID) if ours else (inks["link_open"] if opn else inks.get("link_locked", Palette.CRT_AMBER))
		var col2: Color = Color(lc, cfg.zr_mm_link_alpha)
		var parts: Array[PackedVector3Array] = dashed(pts, cfg.zr_mm_dash_px * bpp, cfg.zr_mm_gap_px * bpp)
		if ours or opn:
			parts.clear()
			parts.append(pts)
		for p in parts:
			_add_data(P_LINK + str(k), _ribbon_data(p, cfg.zr_cy11_link_w_px * bpp, col2), false)
			k += 1
	var route: PackedVector2Array = m.get("route", PackedVector2Array())
	var stop_lift: float = cfg.zr_mm_lift_bu + cfg.zr_mm_stop_float_bu + cfg.zr_mm_over_lift_bu
	route_world = _lift(route, ground, stop_lift) if route.size() > 1 else PackedVector3Array()
	if route.size() > 1 and not cfg.zr_mm_route_screen:
		var rp: PackedVector3Array = _lift(route, ground, lift + cfg.zr_mm_over_lift_bu)
		var under := PackedVector3Array()
		for p in rp:
			under.append(p - Vector3.UP * cfg.zr_mm_lift_bu)  # under the dots, not in them
		_add_data(P_ROUTE + "_line", _ribbon_data(under, cfg.zr_mm_route_w_px * bpp, Palette.PENCIL_THREAT), true)  # the raid's line under its dots
		_add(P_ROUTE, dots_mesh(dots_along(rp, cfg.zr_mm_route_step_px * bpp), cfg.zr_mm_dot_px * bpp, Palette.TEXT_HI, rp[0], Palette.PENCIL_THREAT), true)
	for st: Dictionary in m.get("stops", []):
		var cell2: Rect2i = st["cell"]
		var c0: Vector3 = _cell_centre(cell2, ground, stop_lift)  # lower than the stations: clear of the map's labels and stickers
		var r: float = ring_r(cell2, bpp)
		var role: String = String(st["role"])
		var ring: PackedVector3Array = ring_points(c0, r, cfg.zr_mm_ring_n)
		stop_rings.append({"role": role, "parts": stop_parts(role, c0, r, ring, bpp)})
		if cfg.zr_mm_stops_screen:
			continue
		match role:
			R_TARGET:
				_add_data(P_RING + role, _ribbon_data(ring, cfg.zr_mm_ring_w_px * bpp, Palette.PENCIL_THREAT), true)
				for q in 4:
					var d: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * float(q) / 4.0)
					_add_data(P_RING + role + "_hair%d" % q, _ribbon_data(PackedVector3Array([c0 + d * r * cfg.zr_mm_hair_in_k, c0 + d * r * cfg.zr_mm_hair_out_k]),
						cfg.zr_mm_ring_w_px * bpp, Palette.PENCIL_THREAT), true)
			R_THEN:
				var dk: int = 0
				for p2 in dashed(ring, cfg.zr_mm_dash_px * bpp, cfg.zr_mm_gap_px * bpp):
					_add_data(P_RING + role + "_%d" % dk, _ribbon_data(p2, cfg.zr_mm_ring_w_px * bpp, Palette.TEXT_HI), true)
					dk += 1
			R_END:
				_add_data(P_RING + role, _ribbon_data(ring, cfg.zr_mm_ring_w_px * bpp, Palette.CELL_PINK), true)
	_flush()


## Takes every mark off.
func clear() -> void:
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()
	_parts = PackedStringArray()
	_groups = {}
	route_world = PackedVector3Array()
	stop_rings = []


## The marks laid, one name per part (tests, captures); they draw as one mesh per kind (GROUPS).
func mark_names() -> PackedStringArray:
	return _parts


## A station's colour by its state: ours lime, open teal (Solace's), taken corp red, else the plate's dim violet.
static func state_colour(state: String) -> Color:
	match state:
		"claimed":
			return Palette.CELL_ACID
		"open":
			return Palette.CORP_SOLACE
		"taken":
			return Palette.PENCIL_THREAT
	return Palette.NEON_VIOLET


## Adds part `nm` to its kind's mesh (the name's prefix up to its first "_"; `over`: drawn over the buildings).
func _add(nm: String, mesh: ArrayMesh, over: bool) -> void:
	if mesh == null:
		return
	_parts.append(nm)
	var key: String = nm.get_slice("_", 0)
	if not _groups.has(key):
		_groups[key] = {"v": PackedVector3Array(), "c": PackedColorArray(), "i": PackedInt32Array(), "over": over}
	var g: Dictionary = _groups[key]
	var arr: Array = mesh.surface_get_arrays(0)
	var v: PackedVector3Array = g["v"]
	var c: PackedColorArray = g["c"]
	var ii: PackedInt32Array = g["i"]
	var base: int = v.size()
	v.append_array(arr[Mesh.ARRAY_VERTEX])
	c.append_array(arr[Mesh.ARRAY_COLOR])
	var src: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var at: int = ii.size()
	ii.resize(at + src.size())  # PERF5f: sized once, not grown an index at a time
	for k in src.size():
		ii[at + k] = base + src[k]
	g["v"] = v
	g["c"] = c
	g["i"] = ii


## PERF5f: _add for a ribbon's [v, c, i] data (no mesh made and read back).
func _add_data(nm: String, d: Array, over: bool) -> void:
	if d.is_empty():
		return
	_parts.append(nm)
	var key: String = nm.get_slice("_", 0)
	if not _groups.has(key):
		_groups[key] = {"v": PackedVector3Array(), "c": PackedColorArray(), "i": PackedInt32Array(), "over": over}
	var g: Dictionary = _groups[key]
	var v: PackedVector3Array = g["v"]
	var c: PackedColorArray = g["c"]
	var ii: PackedInt32Array = g["i"]
	var base: int = v.size()
	v.append_array(d[0])
	c.append_array(d[1])
	var src: PackedInt32Array = d[2]
	var at: int = ii.size()
	ii.resize(at + src.size())
	for k in src.size():
		ii[at + k] = base + src[k]
	g["v"] = v
	g["c"] = c
	g["i"] = ii


## One mesh instance per kind of mark (named by the kind: MarkFoot, MarkLink, MarkRoute, ...).
func _flush() -> void:
	var keys: Array = _groups.keys()
	IdSort.sort_ids(keys)
	for key: String in keys:
		var g: Dictionary = _groups[key]
		var mi := MeshInstance3D.new()
		mi.name = key
		mi.mesh = _mesh(g["v"], g["c"], g["i"])
		mi.material_override = _mat_route if key == P_ROUTE else (_mat_link if key == P_LINK.get_slice("_", 0) else (_mat_over if bool(g["over"]) else _mat_depth))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


func _lift(lots: PackedVector2Array, ground: Callable, lift: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for lp in lots:
		out.append(CityIsoCamera.lot_to_world(cfg, lp, _g(ground, lp) + lift))
	return out


func _cell_loop(cell: Rect2i, ground: Callable, lift: float) -> PackedVector3Array:
	var y: float = _g(ground, Vector2(cell.get_center())) + lift
	var out := PackedVector3Array()
	for corner in [Vector2(cell.position), Vector2(cell.end.x, cell.position.y), Vector2(cell.end), Vector2(cell.position.x, cell.end.y),
			Vector2(cell.position)]:
		out.append(CityIsoCamera.lot_to_world(cfg, corner, y))
	return out


func _cell_centre(cell: Rect2i, ground: Callable, lift: float) -> Vector3:
	var c := Vector2(cell.position) + Vector2(cell.size) * 0.5
	return CityIsoCamera.lot_to_world(cfg, c, _g(ground, c) + lift)


## A stop ring's polylines (world): the ring, plus the TARGET's crosshair hairs; the THEN ring cut into dashes.
func stop_parts(role: String, c0: Vector3, r: float, ring: PackedVector3Array, bpp: float) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	if role == R_THEN:
		out.append_array(dashed(ring, cfg.zr_mm_dash_px * bpp, cfg.zr_mm_gap_px * bpp))
		return out
	out.append(ring)
	if role == R_TARGET:
		for q in 4:
			var d: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * float(q) / 4.0)
			out.append(PackedVector3Array([c0 + d * r * cfg.zr_mm_hair_in_k, c0 + d * r * cfg.zr_mm_hair_out_k]))
	return out


## The ink of a stop ring's role: TARGET corp red, THEN white, END our pink.
static func stop_colour(role: String) -> Color:
	match role:
		R_TARGET:
			return Palette.PENCIL_THREAT
		R_THEN:
			return Palette.TEXT_HI
	return Palette.CELL_PINK


## A stop ring's radius (BU) on `cell`: `zr_mm_ring_r_k` of the cell's half diagonal, never under `zr_mm_ring_min_px` screen
## px at the map's framing (`bpp` BU per px), so a one-lot site's ring reads as a ring, not a dot.
func ring_r(cell: Rect2i, bpp: float) -> float:
	return maxf(Vector2(cell.size).length() * 0.5 * cfg.lot_bu * cfg.zr_mm_ring_r_k, cfg.zr_mm_ring_min_px * bpp)


static func _g(ground: Callable, lot: Vector2) -> float:
	return float(ground.call(lot)) if ground.is_valid() else 0.0


# ---------------------------------------------------------------- geometry (pure)

## A flat ribbon `w` wide along `pts` (in the XZ plane at each point's height); null for fewer than two points.
static func ribbon_mesh(pts: PackedVector3Array, w: float, col: Color) -> ArrayMesh:
	var d: Array = _ribbon_data(pts, w, col)
	return null if d.is_empty() else _mesh(d[0], d[1], d[2])


## PERF5f: the ribbon's vertices, colors and indices ([v, c, i]; [] under two points): show_marks merges these without making a mesh of each.
static func _ribbon_data(pts: PackedVector3Array, w: float, col: Color) -> Array:
	if pts.size() < 2:
		return []
	var v := PackedVector3Array()
	var cs := PackedColorArray()
	var idx := PackedInt32Array()
	for i in pts.size():
		var a: Vector3 = pts[maxi(i - 1, 0)]
		var b: Vector3 = pts[mini(i + 1, pts.size() - 1)]
		var d := Vector2(b.x - a.x, b.z - a.z)
		var n: Vector2 = d.normalized().orthogonal() * w * 0.5 if d.length() > 0.0 else Vector2.ZERO
		v.append(pts[i] + Vector3(n.x, 0.0, n.y))
		v.append(pts[i] - Vector3(n.x, 0.0, n.y))
		cs.append(col)
		cs.append(col)
		if i > 0:
			var k: int = i * 2
			idx.append_array(PackedInt32Array([k - 2, k - 1, k, k - 1, k + 1, k]))
	return [v, cs, idx]


## A dotted line: a flat square dot `size` wide at each point of `dots`; the dot nearest `head` in `head_col`.
static func dots_mesh(dots: PackedVector3Array, size: float, col: Color, head: Vector3, head_col: Color) -> ArrayMesh:
	if dots.is_empty():
		return null
	var v := PackedVector3Array()
	var cs := PackedColorArray()
	var idx := PackedInt32Array()
	var h: float = size * 0.5
	for i in dots.size():
		var p: Vector3 = dots[i]
		var c: Color = head_col if p.is_equal_approx(head) else col
		var k: int = v.size()
		for o in [Vector3(-h, 0, -h), Vector3(h, 0, -h), Vector3(h, 0, h), Vector3(-h, 0, h)]:
			v.append(p + o)
			cs.append(c)
		idx.append_array(PackedInt32Array([k, k + 1, k + 2, k, k + 2, k + 3]))
	return _mesh(v, cs, idx)


## Points every `step` along polyline `pts` (the first point included).
static func dots_along(pts: PackedVector3Array, step: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	if pts.is_empty() or step <= 0.0:
		return out
	out.append(pts[0])
	var carry: float = 0.0
	for i in range(1, pts.size()):
		var a: Vector3 = pts[i - 1]
		var seg: float = a.distance_to(pts[i])
		var s: float = step - carry
		while s <= seg:
			out.append(a.lerp(pts[i], s / seg))
			s += step
		carry = seg - (s - step)
	return out


## Polyline `pts` cut into dashes `dash` long with `gap` between them.
static func dashed(pts: PackedVector3Array, dash: float, gap: float) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	if pts.size() < 2 or dash <= 0.0:
		return out
	var cur := PackedVector3Array([pts[0]])
	var on: bool = true
	var left: float = dash
	for i in range(1, pts.size()):
		var a: Vector3 = pts[i - 1]
		var b: Vector3 = pts[i]
		var seg: float = a.distance_to(b)
		var at: float = 0.0
		while seg - at > left:
			at += left
			var p: Vector3 = a.lerp(b, at / seg)
			if on:
				cur.append(p)
				out.append(cur)
				cur = PackedVector3Array()
			else:
				cur = PackedVector3Array([p])
			on = not on
			left = dash if on else gap
		left -= seg - at
		if on:
			cur.append(b)
	if on and cur.size() > 1:
		out.append(cur)
	return out


## A closed circle of `n` segments, radius `r`, round `c` in the XZ plane.
static func ring_points(c: Vector3, r: float, n: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in n + 1:
		out.append(c + Vector3.RIGHT.rotated(Vector3.UP, TAU * float(i) / float(n)) * r)
	return out


static func _mesh(v: PackedVector3Array, cs: PackedColorArray, idx: PackedInt32Array) -> ArrayMesh:
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = cs
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh
