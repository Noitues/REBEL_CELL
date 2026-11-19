extends GutTest
## N3D spike: NetrunModuleKit (the lit 3D netrun diorama's module builder) is deterministic: the same def, seed and
## parameters build the same nodes (NetrunModuleKit.digest), another seed builds different ones; the shipped kit content
## validates; and A-213 (no people anywhere): no module builds a figure. Headless: the meshes are built, never drawn.

var def: NetrunKit3dDef = null


func before_all() -> void:
	def = load(NetrunKit3dDef.CONTENT_PATH) as NetrunKit3dDef


func test_content_validates() -> void:
	assert_not_null(def, "the kit content loads")
	assert_eq(def.validate().size(), 0, "netrun_3d_kit.tres validates: %s" % str(def.validate()))


## Every module, built for `seed` (the spike slice's own numbers).
func _build_all(seed: int) -> Node3D:
	var kit := NetrunModuleKit.new(def, seed)
	var root := Node3D.new()
	var s: Dictionary = def.slice
	for b: Dictionary in s.get("buildings", []):
		root.add_child(kit.facade(b, [Rect2(float(b["x0"]) + 1.0, 0.15, 4.0, 3.3)]))
	for r: Dictionary in s.get("rooms", []):
		root.add_child(kit.room(r, 0.0, 6.0, true))
	root.add_child(kit.strata(s.get("strata", []), -20.0, 20.0, 10.0, 20.0, [Rect2(0, -9, 4, 8)]))
	root.add_child(kit.stair_shaft(0.6, 4.3, -10.0, 1.0, 10.0, 4.0))
	root.add_child(kit.sewer(-12.0, -5.0, 1.5, 2.1, 10.0, 12.0))
	root.add_child(kit.gallery(-9.0, -2.0, -4.4, -1.9, 10.0, 4.5))
	root.add_child(kit.street(-20.0, 20.0, 10.0, [Rect2(0.6, 1.0, 3.7, 3.0)]))
	root.add_child(kit.lamp(-12.0, 3.6))
	root.add_child(kit.blade_sign(-10.0, 4.8, 4.2, Color(0.3, 0.85, 1.0), "b", -35.0, "TEA"))
	root.add_child(kit.shop_front(-1.0, 5.0, 3.8, Color(1.0, 0.3, 0.65), "s", "NOODLES"))
	root.add_child(kit.skyline(-40.0, 40.0, -40.0, 14.0, 34.0, 0))
	kit.vehicle(root, 10.0, 6.0, "c")
	kit.drone(root, Vector3(8.0, 7.0, 6.0), Color(0.3, 0.85, 1.0), "d")
	kit.steam(root, Vector3(-6.0, 0.0, 7.0), "v", 3.0)
	root.add_child(kit.rain(64, Vector3(-10, -1, 0), Vector3(10, 10, 10)))
	kit.graffiti(root, -5.0, 1.5, 0.0, "g")
	kit.barricade(root, 2.0, 6.0, 3.2, "b")
	kit.rubble(root, -10.0, 10.0, -1.0, -3.0, 10.0, 12, "r")
	kit.cable_run(root, -10.0, 10.0, -1.5, 10.0, 3, "c")
	kit.foundation(root, 0.0, -0.7, 10.0, "f")
	return root


func test_same_seed_same_modules() -> void:
	var a := _build_all(1)
	var b := _build_all(1)
	assert_eq(NetrunModuleKit.digest(a), NetrunModuleKit.digest(b), "seed 1 twice: the same modules")
	a.free()
	b.free()


func test_other_seed_other_modules() -> void:
	var a := _build_all(1)
	var c := _build_all(2)
	assert_ne(NetrunModuleKit.digest(a), NetrunModuleKit.digest(c), "seed 2 draws other windows, clutter, rain")
	a.free()
	c.free()


func test_shaft_path_walks_down_every_flight() -> void:
	var kit := NetrunModuleKit.new(def, 1)
	var pts: Array = kit.shaft_path(0.6, 4.3, -10.0, 1.0, 10.0, 0.25)
	assert_gt(pts.size(), 3)
	assert_almost_eq((pts[0] as Vector3).y, 0.25, 0.001, "starts at grade")
	assert_almost_eq((pts[pts.size() - 1] as Vector3).y, -9.75, 0.001, "ends at the shaft's floor")
	for i in pts.size() - 1:
		assert_true((pts[i + 1] as Vector3).y <= (pts[i] as Vector3).y + 0.0001, "never climbs")


func test_no_people_a213() -> void:
	var a := _build_all(1)
	var names: Array[String] = []
	_names(a, names)
	for n: String in names:
		var low: String = n.to_lower()
		assert_false(low.contains("figure") or low == "head" or low.contains("person"),
			"A-213: no people (%s)" % n)
	assert_false(def.materials.has("skin"), "A-213: no skin swatch")
	assert_false(def.slice.has("figures"), "A-213: the slice places no figures")
	a.free()


func _names(n: Node, out: Array[String]) -> void:
	out.append(String(n.name))
	for c in n.get_children():
		_names(c, out)


func test_no_route_or_tag_geometry_a214() -> void:
	var kit := NetrunModuleKit.new(def, 1)
	assert_false(kit.has_method("route"), "A-214: routes are the overlay's pencil, never 3D geometry")
	assert_false(kit.has_method("tag"), "A-214: tags are the overlay's stickers, never 3D geometry")
	for layer: String in NetrunDiorama.LAYERS:
		assert_true(def.layers.has(layer), "the kit has a look for layer %s" % layer)


## Spike 6 (no flat wall at overview): for every building type, with no openings and with a cut room, on several seeds,
## the facade's plain share stays under facade_fill.max_flat_share, and the cells that are not windows or openings get
## structure on the kit stream (same seed, same plan).
func test_facade_flat_share_under_knob() -> void:
	var mx: float = float((def.dims.get("facade_fill", {}) as Dictionary).get("max_flat_share", -1.0))
	assert_gt(mx, 0.0, "the knob is in the .tres")
	for seed in [1, 6, 7, 11]:
		var kit := NetrunModuleKit.new(def, seed)
		for t: String in ["walkup", "rowhouse", "corp_tower", "office_slab"]:
			var b: Dictionary = {"id": "t_%s" % t, "x0": 0.0, "x1": 26.0, "storeys": 4, "type": t, "wealth": 0.5, "age": 0.5}
			for open: Array[Rect2] in [[] as Array[Rect2], [Rect2(6.0, 4.6, 4.5, 3.0)] as Array[Rect2]]:
				var fs: float = kit.flat_share(b, open)
				assert_true(fs <= mx + 0.001, "%s seed %d: flat share %.2f <= %.2f" % [t, seed, fs, mx])
			assert_eq(str(kit.cell_plan(b)), str(NetrunModuleKit.new(def, seed).cell_plan(b)), "same seed, same plan")
		var root: Node3D = kit.facade({"id": "tw", "x0": 0.0, "x1": 26.0, "storeys": 4, "type": "walkup", "wealth": 0.3, "age": 0.6})
		var dressed: int = 0
		for c in root.get_children():
			if String(c.name).begins_with("Bay") or String(c.name).begins_with("Bricked") or String(c.name).begins_with("Sign") or String(c.name).begins_with("Cell"):
				dressed += 1
		assert_gt(dressed, 0, "the ground floor gets structure (seed %d)" % seed)
		root.free()
