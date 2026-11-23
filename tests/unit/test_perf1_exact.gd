extends GutTest
## PERF1 (tier full): the optimization pass's rewrites give what the code they replaced gave. Wall clash by grid = by every
## segment (seed-7 walls and rails); the packed-array neon and zoom-plan meshes = the SurfaceTool meshes; a pencil mark's strokes
## added at once = added one by one; the memoised wax layout = a fresh one and a caller's edits never reach the memo; the kit plan
## names a building (or the street, -1) for every quad.

const CITY_CONFIG := preload("res://content/config/city_config.tres")
const SEED := 7
const UVS: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]

var _m: CityModel


func before_all() -> void:
	_m = CityModel.build(CITY_CONFIG, SEED)


## The pre-PERF1 wall clash: every building against every segment.
func _clash_every(cfg: CityConfig, segments: Array[Dictionary], prisms: Array[Dictionary], margin: float, half_override: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	if segments.is_empty():
		return out
	var half := (cfg.a2_wall_half_bu if half_override < 0.0 else half_override) + margin
	for n in prisms.size():
		var poly: PackedVector2Array = prisms[n]["poly"]
		var lo := Vector2(INF, INF)
		var hi := -lo
		for p in poly:
			lo = lo.min(p)
			hi = hi.max(p)
		var hit := false
		for sg in segments:
			var a: Vector2 = sg["a"]
			var b: Vector2 = sg["b"]
			if maxf(a.x, b.x) < lo.x - half or minf(a.x, b.x) > hi.x + half or maxf(a.y, b.y) < lo.y - half or minf(a.y, b.y) > hi.y + half:
				continue
			var steps := maxi(int(a.distance_to(b) / 0.75), 1)
			for i in steps + 1:
				var q := a.lerp(b, float(i) / float(steps))
				if q.x > lo.x - half and q.x < hi.x + half and q.y > lo.y - half and q.y < hi.y + half:
					hit = true
					break
			if hit:
				break
		if hit:
			out.append(n)
	return out


func test_wall_clash_by_grid_is_wall_clash_by_every_segment() -> void:
	var m := _m
	var plan := CityPlan.for_seed(SEED)
	var walls := CityA2Features.wall_segments(CITY_CONFIG, plan)
	var rails := CityA2Features.rail_segments(CITY_CONFIG, plan)
	assert_gt(walls.size() + rails.size(), 0, "seed 7 has walls or rails to test")
	assert_eq(CityA2Features.wall_clash(CITY_CONFIG, walls, m.prisms), _clash_every(CITY_CONFIG, walls, m.prisms, 0.4, -1.0), "walls")
	var half := CITY_CONFIG.a2_rail_under_half_bu + 2.5
	assert_eq(CityA2Features.wall_clash(CITY_CONFIG, rails, m.prisms, 1.0, half), _clash_every(CITY_CONFIG, rails, m.prisms, 1.0, half), "rails")


func _quad(x: float, mode: int, cls: int, a: float) -> Dictionary:
	var c := Color(0.2 + x * 0.1, 0.5, 0.9, a)
	return {"pts": [Vector3(x, 0, 0), Vector3(x + 1, 0, 0), Vector3(x + 1, 2, 0.5), Vector3(x, 2, 0.5)], "cols": [c, c, c.darkened(0.3), c],
		"mode": mode, "cls": cls, "fl": 0.25 * x, "phase": 0.1 * x, "cat": "screen" if mode == 1 else "store"}


func _arrays(m: ArrayMesh) -> Array:
	return [] if m == null else m.surface_get_arrays(0)


func test_zoom_plan_mesh_is_the_surface_tool_mesh() -> void:
	var quads: Array[Dictionary] = [_quad(0, 0, 0, 1.0), _quad(2, 2, 1, 0.6), _quad(4, 2, 2, 0.4), _quad(6, 1, 0, 1.0)]
	for glow_cls: int in [-1, 1, 2]:
		var glow := glow_cls >= 0
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var any := false
		for q: Dictionary in quads:
			if (int(q["mode"]) == 2) != glow or (glow and int(q["cls"]) != glow_cls):
				continue
			any = true
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(q["cols"][i])
				st.set_uv(UVS[i])
				st.set_uv2(Vector2(float(q["cls"]), float(q.get("fl", 0.0))))
				st.set_normal(Vector3.UP)
				st.add_vertex(q["pts"][i])
		var want: Array = _arrays(st.commit()) if any else []
		assert_eq(_arrays(CityZoomPlan.mesh(quads, glow, glow_cls)), want, "glow class %d" % glow_cls)


func test_neon_mesh_is_the_surface_tool_mesh() -> void:
	var quads: Array[Dictionary] = [_quad(0, 0, 0, 1.0), _quad(2, 1, 0, 1.0), _quad(4, 2, 0, 0.5), _quad(6, 3, 0, 0.7)]
	quads[1]["sid"] = 17
	for haze: bool in [false, true]:
		for dither: bool in [false, true]:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var any := false
			for q: Dictionary in quads:
				var qm := int(q["mode"])
				if ((qm == 2 and not dither) or qm >= 3) != haze:
					continue
				any = true
				var sid_q := CityNeonKit.flicker_id(q, qm)
				for i: int in [0, 1, 2, 0, 2, 3]:
					var cl: Color = q["cols"][i]
					if qm == 2 and not dither:
						cl = Color(cl.r * cl.a, cl.g * cl.a, cl.b * cl.a, 1.0)
					st.set_color(cl)
					st.set_uv(UVS[i])
					st.set_uv2(Vector2(float(q["phase"]), float(q["mode"]) + (8.0 * float(sid_q + 1) if sid_q >= 0 else 0.0)))
					st.set_normal(Vector3.UP)
					st.add_vertex(q["pts"][i])
			var want: Array = _arrays(st.commit()) if any else []
			assert_eq(_arrays(CityNeonKit.mesh(quads, haze, dither)), want, "haze %s dither %s" % [haze, dither])


func _lines_of(m: GreasePencilMark) -> Array:
	var out: Array = []
	for l: Line2D in m.wax_lines() + m.shadow_lines():
		var curve: Array = []
		if l.width_curve != null:
			for k in l.width_curve.point_count:
				curve.append(l.width_curve.get_point_position(k))
		out.append([l.points, l.width, curve, l.position, l.visible])
	return out


func test_strokes_added_at_once_lay_as_one_by_one() -> void:
	var strokes: Array[PackedVector2Array] = [PackedVector2Array([Vector2(0, 0), Vector2(40, 8), Vector2(80, 0)]),
		PackedVector2Array([Vector2(10, 30), Vector2(10, 90)]), PackedVector2Array([Vector2(0, 50), Vector2(60, 52), Vector2(90, 70)])]
	var one: GreasePencilMark = add_child_autofree(GreasePencilMark.new())
	var all: GreasePencilMark = add_child_autofree(GreasePencilMark.new())
	for m: GreasePencilMark in [one, all]:
		m.auto_write = false
		m.seed = 5
		m.progress = 0.6
	for s in strokes:
		one.add_stroke(s)
	all.add_strokes(strokes)
	assert_eq(_lines_of(all), _lines_of(one))


func test_memoised_wax_layout_is_a_fresh_layout() -> void:
	var look := GreasePencilMark.LOOK
	var a := RcWaxFont.layout("TAKEN 16", 22.0, 99, look)
	var fresh := RcWaxFont._layout("TAKEN 16", 22.0, 99, look)
	assert_eq(str(a), str(fresh), "first call")
	(a["strokes"] as Array).clear()
	var b := RcWaxFont.layout("TAKEN 16", 22.0, 99, look)
	assert_eq(str(b), str(fresh), "a caller's edit never reaches the memo")


func test_kit_plan_names_a_building_for_every_quad() -> void:
	var m := _m
	var kc := CityKitConfigData.shipped()
	var q := CityKit208.plan(CITY_CONFIG, kc, m.prisms, m.fields, m.streets, func(l: Vector2) -> float: return m.ground_at(l), SEED)
	var own := CityKit208.last_owner
	assert_eq(own.size(), q.size(), "one owner a quad")
	var bad := 0
	for o in own:
		if o < -1 or o >= m.prisms.size():
			bad += 1
	assert_eq(bad, 0, "owners are a prism index or -1")
