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


## Spike 7 (A-217): every netrun room kind (the game's kinds and the light presets' room kinds) maps to an interior set
## on both hosts and every variant, and every prop a set names exists (ported from the cutaway kit or new) and builds.
func test_every_kind_maps_to_an_interior() -> void:
	var kit := NetrunModuleKit.new(def, 6)
	var it: Dictionary = def.dims.get("interior", {})
	var sets: Dictionary = it.get("sets", {})
	var kinds: Array = _generated_kinds()
	kinds.append_array(["cache", "terminal", "vault"])
	for k: String in kinds:
		for host: String in ["work", "corp"]:
			for v in 8:
				var sn: String = kit.interior_set_of(k, host, v)
				assert_true(sets.has(sn), "%s / %s / %d maps to a set (%s)" % [k, host, v, sn])
	for sn: String in sets.keys():
		var st: Dictionary = sets[sn]
		var names: Array = (st.get("wall", []) as Array) + (st.get("open", []) as Array) + (st.get("clutter", []) as Array)
		if String(st.get("hero", "")) != "":
			names.append(String(st["hero"]))
		for nm: String in names:
			assert_false(NetrunModuleKit.prop_cat(nm).is_empty(), "set %s: prop %s has a footprint" % [sn, nm])
			var c := NetrunCutawayCtx.new(it.get("pal", {}), 1.0)
			var built: bool = NetrunCutawayProps.build(c, nm) or NetrunInteriorProps.build(c, nm)
			assert_true(built and c.counts().x + c.counts().y > 0, "set %s: prop %s builds" % [sn, nm])


## Spike 7: a room's interior is deterministic (same seed, same nodes and mesh sizes), lands as merged lit and glowing
## meshes, and the plan stays inside the room.
func test_interiors_deterministic_and_inside() -> void:
	for kind: String in ["server_rack", "router", "cache", "vault", "terminal", "mainframe"]:
		var r: Dictionary = {"id": "t_" + kind, "kind": kind, "x0": 0.0, "x1": 4.5, "y0": -4.0, "y1": -1.0, "variant": 3}
		var a: Node3D = NetrunModuleKit.new(def, 6).room(r, 10.0, 6.0, true)
		var b: Node3D = NetrunModuleKit.new(def, 6).room(r, 10.0, 6.0, true)
		assert_eq(NetrunModuleKit.digest(a), NetrunModuleKit.digest(b), "%s: same seed, same interior" % kind)
		var props: Node = a.get_node("Props")
		assert_true(props.has_meta(&"interior"), "%s: a modeled interior" % kind)
		var meshes: int = 0
		for ch in props.get_children():
			if String(ch.name).begins_with("Interior_"):
				meshes += 1
				var aabb: AABB = (ch as MeshInstance3D).get_aabb()
				assert_true(aabb.position.x >= -0.3 and aabb.end.x <= 4.8, "%s: inside the room across (%s)" % [kind, str(aabb)])
				assert_true(aabb.end.y <= -1.0 + 0.05, "%s: under the ceiling (%s)" % [kind, str(aabb)])
		assert_gt(meshes, 0, "%s: merged interior meshes" % kind)
		a.free()
		b.free()


## Spike 7 (A-213): no interior set names a figure, and the port left the cutaway kit's mannequin out.
func test_interiors_have_no_figures() -> void:
	assert_false(NetrunCutawayProps.CAT.has("mannequin"), "the mannequin is not ported")
	for sn: String in (def.dims.get("interior", {}).get("sets", {}) as Dictionary).keys():
		var st: Dictionary = def.dims["interior"]["sets"][sn]
		for nm: Variant in (st.get("wall", []) as Array) + (st.get("open", []) as Array) + (st.get("clutter", []) as Array) + [st.get("hero", "")]:
			for bad: String in ["mannequin", "figure", "person", "body", "crew", "guard"]:
				assert_false(String(nm).contains(bad), "set %s: %s is not a figure" % [sn, nm])


## The sets a street can show (every kind's kind_sets, plus the corp sets).
func _street_sets() -> Array:
	var it: Dictionary = def.dims.get("interior", {})
	var out: Array = (it.get("corp_sets", []) as Array).duplicate()
	for k: String in (it.get("kind_sets", {}) as Dictionary).keys():
		for sn: Variant in it["kind_sets"][k]:
			if not out.has(sn):
				out.append(sn)
	return out


## Spike 8 (the diorama's finish): saturated colour only in small emitters, at most interior.emit_cap of the room's
## opening (camera-facing emitter area); every room of every street set, at two sizes and two variants.
func test_emitters_capped_per_room() -> void:
	var it: Dictionary = def.dims.get("interior", {})
	var cap: float = float(it.get("emit_cap", 1.0))
	assert_lt(cap, 0.1, "the cap is small (a share of the room's pixels)")
	var kit := NetrunModuleKit.new(def, 6)
	for sn: String in _street_sets():
		for dims: Vector3 in [Vector3(4.5, 3.0, 6.0), Vector3(7.0, 3.4, 6.0)]:
			for v in 2:
				var rid: String = "cap_%s_%d" % [sn, v]
				var ctx: NetrunCutawayCtx = kit.interior_ctx(rid, sn, Color(1.0, 0.8, 0.5), dims.x * dims.y)
				for p: Dictionary in kit.interior_plan(rid, sn, dims.x, dims.y, dims.z, v):
					var cat: Array = NetrunModuleKit.prop_cat(String(p["name"]))
					ctx.origin = Vector3(float(p["u"]), 0.0, float(p["v_back"]) + float(cat[1]))
					if not NetrunCutawayProps.build(ctx, String(p["name"])):
						NetrunInteriorProps.build(ctx, String(p["name"]))
				assert_true(ctx.emit_share() <= cap + 1e-6, "%s %s v%d: emitters %.4f of the room (cap %.3f)" % [sn, str(dims), v, ctx.emit_share(), cap])


## Spike 8: a prop body is a desaturated mid value whatever the kit drew (a pure red, green or blue box, or white).
func test_bodies_are_desaturated_mid_values() -> void:
	var kit := NetrunModuleKit.new(def, 6)
	var bd: Dictionary = def.dims["interior"]["body"]
	for sn: String in _street_sets():
		var ctx: NetrunCutawayCtx = kit.interior_ctx("b_" + sn, sn, Color(1.0, 0.6, 0.3), 12.0)
		for c: Color in [Color(1, 0, 0), Color(0, 1, 0), Color(0, 0, 1), Color(1, 1, 1), Color(0.6, 1.0, 0.27)]:
			var o: Color = ctx.body(c.srgb_to_linear()).linear_to_srgb()
			assert_lt(o.s, 0.55, "%s: %s is desaturated (s %.2f)" % [sn, str(c), o.s])
			var l: float = ctx.body(c.srgb_to_linear()).get_luminance()
			assert_true(l <= float(bd["val_hi"]) * 1.3 + 1e-4, "%s: %s stays a mid value (%.3f)" % [sn, str(c), l])


## Spike 8 (fewer, bigger silhouettes): a room shows its hero (when it fits) and 2-3 supporting props; the clutter is
## built apart, in a node only the close view shows.
func test_one_hero_and_few_supports() -> void:
	var it: Dictionary = def.dims.get("interior", {})
	var sn_n: Array = it.get("support_n", [2, 3])
	var kit := NetrunModuleKit.new(def, 6)
	var g: Vector3 = _game_room()
	for sn: String in _street_sets():
		var st: Dictionary = it["sets"][sn]
		for v in 3:
			var plan: Array[Dictionary] = kit.interior_plan("h_%s_%d" % [sn, v], sn, g.x, g.y, g.z, v)
			var main: Array = plan.filter(func(p: Dictionary) -> bool: return String(p["row"]) != "clutter")
			assert_true(main.size() >= 2 and main.size() <= int(sn_n[sn_n.size() - 1]) + 1, "%s v%d: %d props at overview" % [sn, v, main.size()])
			var hc: Array = NetrunModuleKit.prop_cat(String(st.get("hero", "")))
			if not hc.is_empty() and float(hc[2]) <= g.y - float(it.get("head_m", 0.3)):
				assert_eq(String(main[0]["name"]), String(st["hero"]), "%s v%d: the hero leads" % [sn, v])
	var r: Dictionary = {"id": "lod_t", "kind": "cache", "x0": 0.0, "x1": 6.0, "y0": -4.0, "y1": -0.6, "variant": 1}
	var room: Node3D = kit.room(r, 10.0, 6.0, true)
	var clutter: Node = room.get_node_or_null("Props/InteriorClutter")
	assert_not_null(clutter, "the clutter has its own node")
	if clutter != null:
		assert_true(clutter.is_in_group(NetrunModuleKit.LOD_CLOSE_GROUP), "and only the close view shows it")
	room.free()


## Spike 8: no single-set kind (a vault or shop next to another reads as a clone), and no street set uses the toy cone
## plants (the greenhouse is off the street; the lobby has the foliage pot).
func test_no_clones_no_toy_cones() -> void:
	var it: Dictionary = def.dims.get("interior", {})
	for k: String in (it.get("kind_sets", {}) as Dictionary).keys():
		var lst: Array = it["kind_sets"][k]
		var uniq: Dictionary = {}
		for sn: Variant in lst:
			uniq[sn] = true
		assert_gt(uniq.size(), 1, "kind %s has more than one set" % k)
	for sn: String in _street_sets():
		var st: Dictionary = it["sets"][sn]
		for nm: Variant in (st.get("wall", []) as Array) + (st.get("open", []) as Array) + (st.get("clutter", []) as Array) + [st.get("hero", "")]:
			assert_false(["seed_tree", "planter", "plant_tank", "planter_lobby", "potting_bench", "holo_table", "crate_display"].has(String(nm)), "set %s: %s is not a toy cone plant" % [sn, nm])


## A prop's vertices in its own frame as (u, v, z) (built at the origin, both merged meshes).
func _prop_points(nm: String) -> Array[Vector3]:
	var c := NetrunCutawayCtx.new(def.dims.get("interior", {}).get("pal", {}), 1.0)
	if not NetrunCutawayProps.build(c, nm):
		NetrunInteriorProps.build(c, nm)
	var holder := Node3D.new()
	c.commit(holder, null, null, "P_")
	var out: Array[Vector3] = []
	for ch in holder.get_children():
		var mesh: ArrayMesh = (ch as MeshInstance3D).mesh
		for s in mesh.get_surface_count():
			for p: Vector3 in mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				out.append(Vector3(p.x, -p.z, p.y))
	holder.free()
	return out


## Spike 8b (A-213): no prop reads as a seated or hunched figure. The panel saw one in the lobby: the old foliage pot's
## stacked leaf blobs behind the reception desk. The greenery is now a planter bed wider than it is tall, and no desk
## or counter on a street set has anything in front of its worktop taller than a stool (the ops desk's chair back,
## above the desk top, made the same read).
func test_no_seated_figure_silhouettes() -> void:
	var fp: Array[Vector3] = _prop_points("foliage_pot")
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for p: Vector3 in fp:
		lo = lo.min(p)
		hi = hi.max(p)
	assert_lte(hi.z, 1.0, "foliage_pot stays low (%.2f m)" % hi.z)
	assert_gte(hi.x - lo.x, 1.5 * hi.z, "foliage_pot is wider than tall (%.2f x %.2f m)" % [hi.x - lo.x, hi.z])
	assert_lte(float(NetrunModuleKit.prop_cat("foliage_pot")[2]), 1.0, "its footprint height says so")
	var desks: Array = ["op_desk", "desk", "reception", "counter", "checkout", "console", "workbench", "conveyor", "lathe"]
	# A-220 (A-213 strict): no prop of a generated kind's set is a column with a head on it (the old drill press: a cabinet,
	# a thin column, a box head at chest height); the check catches that shape (control), then every such prop passes
	assert_true(_figure_like_ctx(_old_drill_press()), "the column-with-head check catches the old drill press (control)")
	var seen_fig: Dictionary = {}
	for sn: String in _street_sets():
		if _stub_sets().has(sn):
			continue
		var stf: Dictionary = def.dims["interior"]["sets"][sn]
		for nm: Variant in (stf.get("wall", []) as Array) + (stf.get("open", []) as Array) + (stf.get("clutter", []) as Array) + [stf.get("hero", "")]:
			if String(nm) == "" or seen_fig.has(nm):
				continue
			seen_fig[nm] = true
			assert_false(_figure_like(String(nm)), "set %s: %s is no column with a head (A-213)" % [sn, nm])
	assert_true(seen_fig.has("drill_press"), "the drill press is checked")
	var seen: int = 0
	for sn: String in _street_sets():
		var st: Dictionary = def.dims["interior"]["sets"][sn]
		for nm: Variant in (st.get("wall", []) as Array) + (st.get("open", []) as Array) + [st.get("hero", "")]:
			if not desks.has(String(nm)):
				continue
			seen += 1
			var front_top: float = 0.0
			for p: Vector3 in _prop_points(String(nm)):
				if p.y < 0.14:
					front_top = maxf(front_top, p.z)
			assert_lte(front_top, 0.65, "set %s: nothing in front of %s's worktop rises past a stool (%.2f m)" % [sn, nm, front_top])
	assert_gt(seen, 0, "the street sets have desks to check")


## A-220: the room kinds the game generates, as the 3D diorama draws them: every node type's kit room kinds
## (CityConfig.zr_e_kit_c_rooms.kinds, the composer's choice list), each through the bridge's fallback (a kind with no
## light preset is drawn as dims.bridge.kind_fallback).
func _generated_kinds() -> Array:
	var cfg: CityConfig = load("res://content/config/city_config.tres")
	var fb: String = String((def.dims.get("bridge", {}) as Dictionary).get("kind_fallback", "terminal"))
	var out: Array = []
	for t: String in (cfg.zr_e_kit_c_rooms["kinds"] as Dictionary).keys():
		for k: String in cfg.zr_e_kit_c_rooms["kinds"][t]:
			var k3: String = k if def.light_presets.has(k) else fb
			if not out.has(k3):
				out.append(k3)
	out.sort()
	return out


## A-220 ("scale it up"): every generated kind but the stubs (events and the HQ vault keep their look, build scope) is
## drawn as itself (no fallback to another kind's look), on its own sets (no set another kind uses), at least two of
## them on every host, each led by its own hero.
func test_every_generated_kind_has_its_own_sets() -> void:
	var cfg: CityConfig = load("res://content/config/city_config.tres")
	var it: Dictionary = def.dims.get("interior", {})
	var stubs: Array = it.get("stub_kinds", [])
	assert_true(stubs.has("terminal") and stubs.has("vault"), "the event and HQ stubs are named")
	var kit := NetrunModuleKit.new(def, 6)
	var owner: Dictionary = {}
	var hero_owner: Dictionary = {}
	for t: String in (cfg.zr_e_kit_c_rooms["kinds"] as Dictionary).keys():
		for k: String in cfg.zr_e_kit_c_rooms["kinds"][t]:
			if stubs.has(k) or ["office", "basement_room"].has(k):  # the event kinds draw the terminal's stub
				continue
			assert_true(def.light_presets.has(k), "%s (%s) is drawn as itself, not the fallback" % [k, t])
	for k: String in _generated_kinds():
		if stubs.has(k):
			continue
		for host: String in ["work", "corp"]:
			var seen: Dictionary = {}
			for v in 8:
				var sn: String = kit.interior_set_of(k, host, v)
				assert_ne(sn, "", "%s / %s / %d has a set" % [k, host, v])
				assert_true((it.get("kind_sets", {}) as Dictionary).has(k), "%s has its own kind_sets entry (not the generic '_')" % k)
				seen[sn] = true
				if owner.has(sn):
					assert_eq(owner[sn], k, "set %s is %s's own, not shared with %s" % [sn, owner[sn], k])
				owner[sn] = k
				var hero: String = String((it["sets"][sn] as Dictionary).get("hero", ""))
				assert_ne(hero, "", "set %s has a hero" % sn)
				if hero_owner.has(hero):
					assert_eq(hero_owner[hero], k, "hero %s leads only %s's sets" % [hero, hero_owner[hero]])
				hero_owner[hero] = k
			assert_gte(seen.size(), 2, "%s on %s: at least two variants" % [k, host])


## A-220: no prop is a tree or a cone plant (the toy-cone ban): no prop of a generated kind's set has a thin trunk under a wide,
## deep crown; checked on the prop's own points as "the bottom 30 % is under 0.35 m across while the top 40 % is more
## than 1.6x wider and at least 0.6x as deep as it is wide" (a wall screen on its stand is a flat panel, not a crown).
func test_no_tree_like_props() -> void:
	var it: Dictionary = def.dims.get("interior", {})
	assert_true(_tree_like("seed_tree"), "the check catches the banned greenhouse tree (control)")
	# the stubs' sets (events, the HQ vault) keep their spike 8 look by build's scope; the event room's IV stand trips
	# this shape check and is left to the designer (DECISIONS, A-220)
	var stub_sets: Dictionary = {}
	for k: String in it.get("stub_kinds", []):
		for sn: Variant in (it.get("kind_sets", {}) as Dictionary).get(k, []):
			stub_sets[sn] = true
	for sn: Variant in it.get("corp_sets", []):
		stub_sets[sn] = true
	var checked: Dictionary = {}
	for sn: String in _street_sets():
		if stub_sets.has(sn):
			continue
		var st: Dictionary = it["sets"][sn]
		for nm: Variant in (st.get("wall", []) as Array) + (st.get("open", []) as Array) + [st.get("hero", "")]:
			if checked.has(nm) or String(nm) == "":
				continue
			checked[nm] = true
			assert_false(_tree_like(String(nm)), "%s is not tree-like" % nm)


## Whether prop `nm` reads as a tree: a thin trunk (the band at 20-35 % of its height under 0.35 m across) under a crown
## (the band at 60-90 %) more than 1.6x wider than the trunk and at least 0.6x as deep as it is wide, over 1.2 m tall.
## A band's extent is the union of the triangles that reach into it (a cylinder's sides have vertices only at its ends).
func _tree_like(nm: String) -> bool:
	var c := NetrunCutawayCtx.new(def.dims.get("interior", {}).get("pal", {}), 1.0)
	if not NetrunCutawayProps.build(c, nm):
		NetrunInteriorProps.build(c, nm)
	var holder := Node3D.new()
	c.commit(holder, null, null, "P_")
	var tris: Array[PackedVector3Array] = []
	var top: float = 0.0
	for ch in holder.get_children():
		var f: PackedVector3Array = ((ch as MeshInstance3D).mesh as ArrayMesh).get_faces()
		for k in range(0, f.size(), 3):
			var t := PackedVector3Array()
			for q in 3:
				var p: Vector3 = f[k + q]
				t.append(Vector3(p.x, -p.z, p.y))  # (u, v, z)
				top = maxf(top, p.y)
			tris.append(t)
	holder.free()
	var band := func(z0: float, z1: float) -> Rect2:
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for t: PackedVector3Array in tris:
			var tz0: float = minf(t[0].z, minf(t[1].z, t[2].z))
			var tz1: float = maxf(t[0].z, maxf(t[1].z, t[2].z))
			if tz1 < z0 or tz0 > z1:
				continue
			for p: Vector3 in t:
				lo = lo.min(Vector2(p.x, p.y))
				hi = hi.max(Vector2(p.x, p.y))
		return Rect2(lo, hi - lo) if lo.x < INF else Rect2()
	var trunk: Rect2 = band.call(top * 0.2, top * 0.35)
	var crown: Rect2 = band.call(top * 0.6, top * 0.9)
	return top > 1.2 and trunk.size.x < 0.35 and crown.size.x > 1.6 * trunk.size.x and crown.size.y >= 0.6 * crown.size.x


## A-220: the game's room as the 3D diorama builds it, (width, height, depth) in metres: one composer column by one
## storey (NetrunKitDef col_w / storey_h over px_per_m) and the diorama's room depth (dims.room_depth_m).
func _game_room() -> Vector3:
	var k: NetrunKitDef = load(NetrunKitDef.CONTENT_PATH)
	var ppm: float = maxf(k.px_per_m, 0.001)
	return Vector3(k.col_w / ppm, k.storey_h / ppm, float(def.dims.get("room_depth_m", 6.0)))


## The sets only the stubs show (the event kinds and the HQ vault, plus the corp sets the terminal takes).
func _stub_sets() -> Dictionary:
	var it: Dictionary = def.dims.get("interior", {})
	var out: Dictionary = {}
	for k: String in it.get("stub_kinds", []):
		for sn: Variant in (it.get("kind_sets", {}) as Dictionary).get(k, []):
			out[sn] = true
	for sn: Variant in it.get("corp_sets", []):
		out[sn] = true
	return out


## A-220 (coordinator: every set's hero must actually spawn): in a game-height room, above grade (room_depth_m) and
## under grade (ug_room_depth_m), on every variant, each generated kind's set is led by its hero; and no hero of those
## sets is taller than a game room under its head.
func test_every_hero_spawns_in_a_game_room() -> void:
	var it: Dictionary = def.dims.get("interior", {})
	var kit := NetrunModuleKit.new(def, 6)
	var g: Vector3 = _game_room()
	assert_almost_eq(g.y, 3.0, 0.5, "the game room is a storey (%.2f m)" % g.y)
	var stubs: Dictionary = _stub_sets()
	var n: int = 0
	for sn: String in _street_sets():
		if stubs.has(sn):
			continue
		var hero: String = String((it["sets"][sn] as Dictionary).get("hero", ""))
		var hc: Array = NetrunModuleKit.prop_cat(hero)
		assert_false(hc.is_empty(), "%s: hero %s has a footprint" % [sn, hero])
		if hc.is_empty():
			continue
		assert_lte(float(hc[2]), g.y - float(it.get("head_m", 0.3)), "%s: hero %s fits under a game room's head" % [sn, hero])
		for depth: float in [g.z, float(def.dims.get("ug_room_depth_m", 7.0))]:
			for v in 4:
				var plan: Array[Dictionary] = kit.interior_plan("hs_%s_%d" % [sn, v], sn, g.x, g.y, depth, v)
				assert_true(not plan.is_empty() and String(plan[0]["name"]) == hero,
					"%s v%d (depth %.1f m): the hero %s spawns first" % [sn, v, depth, hero])
		n += 1
	assert_gt(n, 10, "the generated kinds' sets were checked")


## The old drill press (spike A-220 first pass), built inline as the column-with-head control.
func _old_drill_press() -> NetrunCutawayCtx:
	var c := NetrunCutawayCtx.new(def.dims.get("interior", {}).get("pal", {}), 1.0)
	c.box(0.1, 0.25, 0.0, 0.8, 0.7, 0.95, "metal_d")
	c.box(0.2, 0.45, 0.95, 0.6, 0.45, 0.08, "metal_dd")
	c.box(0.42, 0.7, 1.03, 0.14, 0.14, 0.7, "metal")
	c.box(0.25, 0.4, 1.45, 0.5, 0.45, 0.3, "teal")
	return c


## Whether prop `nm` is a column with a head on it (see _figure_like_ctx).
func _figure_like(nm: String) -> bool:
	var c := NetrunCutawayCtx.new(def.dims.get("interior", {}).get("pal", {}), 1.0)
	if not NetrunCutawayProps.build(c, nm):
		NetrunInteriorProps.build(c, nm)
	return _figure_like_ctx(c)


## A column with a head (A-213: a figure's read): somewhere between 0.6 and 2.0 m the prop narrows to a neck under
## 0.3 m across (the union of the triangles crossing that 10 cm slice), and above the neck it widens again to a head
## at least 1.6x the neck but under 0.9 m across, the whole prop no taller than 2.3 m.
func _figure_like_ctx(c: NetrunCutawayCtx) -> bool:
	var holder := Node3D.new()
	c.commit(holder, null, null, "P_")
	var tris: Array[PackedVector3Array] = []
	var top: float = 0.0
	for ch in holder.get_children():
		var f: PackedVector3Array = ((ch as MeshInstance3D).mesh as ArrayMesh).get_faces()
		for k in range(0, f.size(), 3):
			var t := PackedVector3Array()
			for q in 3:
				var p: Vector3 = f[k + q]
				t.append(Vector3(p.x, -p.z, p.y))
				top = maxf(top, p.y)
			tris.append(t)
	holder.free()
	if top > 2.3 or tris.is_empty():
		return false
	var width_at := func(z0: float, z1: float) -> float:
		var lo: float = INF
		var hi: float = -INF
		for t: PackedVector3Array in tris:
			if maxf(t[0].z, maxf(t[1].z, t[2].z)) < z0 or minf(t[0].z, minf(t[1].z, t[2].z)) > z1:
				continue
			for p: Vector3 in t:
				lo = minf(lo, p.x)
				hi = maxf(hi, p.x)
		return hi - lo if hi > lo else 0.0
	var z: float = 0.6
	while z < minf(2.0, top - 0.2):
		var neck: float = width_at.call(z, z + 0.1)
		if neck > 0.0 and neck < 0.3:
			var head: float = width_at.call(z + 0.15, top)
			if head >= 1.6 * neck and head < 0.9:
				return true
		z += 0.1
	return false


## Craft pass (A-220 panel: the street lamp's cone read as a hard flat triangle): the cone is a grid whose u runs 0..1
## across its width at every height (the soft falloff reaches zero at both sides all the way down), not one quad.
func test_lamp_cone_is_soft_edged() -> void:
	var kit := NetrunModuleKit.new(def, 1)
	var lamp: Node3D = kit.lamp(0.0, 3.0)
	var cone: MeshInstance3D = lamp.get_node_or_null("LampCone") as MeshInstance3D
	assert_not_null(cone, "the lamp has its cone")
	if cone == null:
		lamp.free()
		return
	var arr: Array = cone.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	assert_gt(verts.size(), 6 * 4, "a grid, not one quad")
	var top_y: float = -INF
	for v: Vector3 in verts:
		top_y = maxf(top_y, v.y)
	var u_top: Array[float] = []
	for i in verts.size():
		if is_equal_approx(verts[i].y, top_y):
			u_top.append(uvs[i].x)
	assert_almost_eq(u_top.min(), 0.0, 0.001, "u reaches 0 at the lamp end")
	assert_almost_eq(u_top.max(), 1.0, 0.001, "u reaches 1 at the lamp end")
	lamp.free()
