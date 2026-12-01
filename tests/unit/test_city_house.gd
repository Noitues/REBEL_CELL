extends GutTest
## City HOUSE 1 (art 2026-11-20): the city map and district poses follow HOUSE rules 1 and 4. The Cell district's ground
## carries no neon lane strokes and no red street beds (the beds take the A-208 asphalt with sodium pools); no roof wears a
## neon rim (corp roof outline, neon roof trim, stepped-roof lit edges); the authored glTF meshes stay untouched.

const CITY_CONFIG := preload("res://content/config/city_config.tres")
const LOOK_PATH := "res://assets/city/landmarks/landmark_look.tres"
const CELL_GLB := "res://assets/city/landmarks/rebel_cell/rebel_cell_district.glb"
const HALCYON_GLB := "res://assets/city/landmarks/halcyon/halcyon_hq.glb"


func _ground(root: Node) -> MeshInstance3D:
	return root.find_child(LandmarkMaterials.GROUND_NODE, true, false) as MeshInstance3D


## [stroke vertices, red vertices, sodium-lit vertices, bed area (BU^2, x-z)] of the lm_neon surfaces of `mesh`.
func _neon_stats(mesh: Mesh, look: LandmarkLook) -> Array:
	var strokes := 0
	var red := 0
	var lit := 0
	var area := 0.0
	for s in mesh.get_surface_count():
		var m := mesh.surface_get_material(s)
		if m == null or m.resource_name != LandmarkMaterials.NEON:
			continue
		var a := mesh.surface_get_arrays(s)
		var cols: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for c: Color in cols:
			if maxf(c.r, maxf(c.g, c.b)) > look.house_stroke_min:
				strokes += 1
			if c.r > 0.05 and c.r > 2.2 * c.g and c.r > 1.6 * c.b:
				red += 1
			if c.r > look.house_asphalt.r + look.house_sodium.r * 0.5:
				lit += 1
		for t in range(0, idx.size() - 2, 3):
			var p0 := Vector2(verts[idx[t]].x, verts[idx[t]].z)
			var p1 := Vector2(verts[idx[t + 1]].x, verts[idx[t + 1]].z)
			var p2 := Vector2(verts[idx[t + 2]].x, verts[idx[t + 2]].z)
			var cols3 := [cols[idx[t]], cols[idx[t + 1]], cols[idx[t + 2]]]
			var bed := true
			for c: Color in cols3:
				if maxf(c.r, maxf(c.g, c.b)) > look.house_stroke_min:
					bed = false
			if bed:
				area += absf((p1 - p0).cross(p2 - p0)) * 0.5
	return [strokes, red, lit, area]


func test_cell_district_ground_has_no_neon_lanes_and_no_red_beds() -> void:
	var look: LandmarkLook = load(LOOK_PATH)
	assert_true(look.house_ground_corps.has(&"rebel_cell"))
	var rc: Node3D = (load(CELL_GLB) as PackedScene).instantiate()
	var authored := _ground(rc).mesh
	var before := _neon_stats(authored, look)
	assert_gt(int(before[0]), 0, "the glTF bakes lane strokes (the violation this guards)")
	assert_gt(int(before[1]), 0, "and red beds")
	LandmarkMaterials.apply(rc, look, &"rebel_cell", false)
	var house := _ground(rc).mesh
	assert_eq(house.resource_name, LandmarkMaterials.HOUSE_GROUND)
	var after := _neon_stats(house, look)
	assert_eq(int(after[0]), 0, "no lane strokes (HOUSE rule 1)")
	assert_eq(int(after[1]), 0, "no red on the streets (HOUSE rule 4)")
	assert_gt(int(after[2]), 0, "sodium pools on the asphalt (A-208)")
	assert_almost_eq(float(after[3]), float(before[3]), float(before[3]) * 0.01, "the beds cover the same streets")
	# Every surface still gets a landmark material; the toon ground is the authored one.
	for s in house.get_surface_count():
		assert_true(_ground(rc).get_surface_override_material(s) is ShaderMaterial, "surface %d" % s)
	assert_eq(house.surface_get_arrays(0)[Mesh.ARRAY_VERTEX], authored.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	# The loaded resource is not modified (rule 3), and a second apply (day / night) does not rebuild.
	assert_eq(_neon_stats(authored, look)[0], before[0])
	LandmarkMaterials.apply(rc, look, &"rebel_cell", true)
	assert_same(_ground(rc).mesh, house)
	rc.free()


func test_cell_district_roof_rims_are_hidden() -> void:
	var look: LandmarkLook = load(LOOK_PATH)
	assert_true(look.house_roof_neon_off)
	var rc: Node3D = (load(CELL_GLB) as PackedScene).instantiate()
	var parts := rc.find_children("*" + LandmarkMaterials.NEON_PART, "MeshInstance3D", true, false)
	assert_eq(parts.size(), 1, "the district's one building neon part")
	LandmarkMaterials.apply(rc, look, &"rebel_cell", false)
	assert_false((parts[0] as Node3D).visible, "no neon roof rims")
	# The fist windows (the Cell's own read) stay.
	assert_true((rc.find_children("*__win_fist_home", "MeshInstance3D", true, false)[0] as Node3D).visible)
	rc.free()
	var hq: Node3D = (load(HALCYON_GLB) as PackedScene).instantiate()
	LandmarkMaterials.apply(hq, look, &"halcyon", false)
	for n: Node in hq.find_children("*" + LandmarkMaterials.NEON_PART, "MeshInstance3D", true, false):
		assert_true((n as Node3D).visible, "other landmarks keep their neon")
	hq.free()


func test_house_ground_is_deterministic() -> void:
	var look: LandmarkLook = load(LOOK_PATH)
	var rc: Node3D = (load(CELL_GLB) as PackedScene).instantiate()
	var a := LandmarkMaterials.house_ground(_ground(rc).mesh, look)
	var b := LandmarkMaterials.house_ground(_ground(rc).mesh, look)
	assert_eq(a.get_surface_count(), b.get_surface_count())
	for s in a.get_surface_count():
		assert_eq(a.surface_get_arrays(s)[Mesh.ARRAY_COLOR], b.surface_get_arrays(s)[Mesh.ARRAY_COLOR], "surface %d" % s)
	rc.free()


func test_other_landmark_grounds_stay_as_authored() -> void:
	var look: LandmarkLook = load(LOOK_PATH)
	assert_false(look.house_ground_corps.has(&"halcyon"))
	var n: Node3D = (load(HALCYON_GLB) as PackedScene).instantiate()
	var authored := _ground(n).mesh
	LandmarkMaterials.apply(n, look, &"halcyon", false)
	assert_same(_ground(n).mesh, authored)
	n.free()


func test_no_roof_rims_in_the_city_config() -> void:
	var cfg: CityConfig = CITY_CONFIG
	assert_eq(cfg.corp_neon_roof_share, 0.0, "no corp-colour roof outline")
	assert_eq(cfg.roof_trim_share, 0.08, "the plate look keeps a thin neon roof trim (WIP look1 e40d37720, designer 2026-11-23: cyan / pink only on roof trim; RF1 re-pin)")
	assert_eq(cfg.neon_edge_share, 0.0, "no lit stepped-roof edges")


func test_stepped_roofs_carry_no_lit_edge() -> void:
	var rp := PackedVector2Array([Vector2(0, 0), Vector2(6, 0), Vector2(6, 6), Vector2(0, 6)])
	var shape := {"kind": CityShapeKit.Kind.SETBACK, "roof": 0}
	var cfg: CityConfig = CITY_CONFIG
	for k in 40:
		assert_eq(CityNeonKit._roof_lights(cfg, rp, shape, 50 + k, 0.0, 30.0, 1.0, false).size(), 0, "key %d" % (50 + k))
	# The switch is the share: at 1 every stepped roof lights its tier edges again (G1 round 11).
	var on: CityConfig = CITY_CONFIG.duplicate()
	on.neon_edge_share = 1.0
	var lit := 0
	for k in 40:
		lit += CityNeonKit._roof_lights(on, rp, shape, 50 + k, 0.0, 30.0, 1.0, false).size()
	assert_gt(lit, 0)
