extends GutTest
## Art city kit 1 (A-213): bounds, colours and band widths of the exported roof props (a probe, not in the suite).
## Run: godot --headless --path . -s addons/gut/gut_cmdln.gd -gconfig= -gexit -glog=1 -gtest=res://tools/city_kit/roof_prop_probe.gd


func test_probe() -> void:
	for nm in CityRoofProps.names():
		var m := CityRoofProps.exported_of(nm)
		if m == null:
			print("RPPROBE %s missing" % nm)
			continue
		print("RPPROBE %s aabb=%s surfaces=%d" % [nm, str(m.get_aabb()), m.get_surface_count()])
		for si in m.get_surface_count():
			var arr := m.surface_get_arrays(si)
			var mat := m.surface_get_material(si)
			var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
			var seen := {}
			for c in cols:
				seen[c.to_html(false)] = true
			print("RPPROBE   s%d mat=%s verts=%d cols=%s" % [si, mat.resource_name if mat else "-", (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), str(seen.keys().slice(0, 6))])
		print("RPPROBE   bands=%s figure=%s" % [str(_bands(m, 12)), CityRoofPropShapes.figure_reason(m)])
	var kc := CityKitConfigData.shipped()
	for pair: Array in [["tank_new", CityRoofPropShapes.tank(kc)], ["antenna_new", CityRoofPropShapes.antenna(kc)]]:
		var m: Mesh = pair[1]
		print("RPPROBE %s aabb=%s bands=%s figure=%s" % [pair[0], str(m.get_aabb()), str(_bands(m, 12)), CityRoofPropShapes.figure_reason(m)])
	pass_test("probe")


func _bands(m: Mesh, n: int) -> Array:
	var ab := m.get_aabb()
	var out := []
	var lo := []
	var hi := []
	for b in n:
		lo.append(Vector2(INF, INF))
		hi.append(Vector2(-INF, -INF))
	for si in m.get_surface_count():
		for p: Vector3 in m.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
			var b := clampi(int((p.y - ab.position.y) / ab.size.y * n), 0, n - 1)
			lo[b] = (lo[b] as Vector2).min(Vector2(p.x, p.z))
			hi[b] = (hi[b] as Vector2).max(Vector2(p.x, p.z))
	for b in n:
		var e: Vector2 = (hi[b] as Vector2) - (lo[b] as Vector2)
		out.append(snappedf(maxf(e.x, e.y), 0.01) if (hi[b] as Vector2).x > -INF else 0.0)
	return out
