extends GutTest
## N3D spike 3: NetrunDioramaBridge turns a composed street into the layered diorama's slice: every composed room maps
## (rect in metres, state, pick number, vault flag), a leg that runs under grade gets a shaft in its gap (R2c: grade is
## crossed only inside a shaft), route legs carry their states (walked, next, the ahead path to the vault), the same input
## gives the same slice (determinism), no graffiti is a word (spike 3 restraint), and the layered diorama builds from it
## headless (every layer, no route or tag geometry, A-214). The input is a small hand-made street in the composer's form.

var def: NetrunKit3dDef = null
var kit: NetrunKitDef = null


func before_all() -> void:
	def = (load(NetrunKit3dDef.CONTENT_PATH) as NetrunKit3dDef).duplicate(true) as NetrunKit3dDef
	def.dims = def.dims.duplicate(true)
	for k: String in (def.dims.get("game", {}) as Dictionary).keys():
		def.dims[k] = def.dims["game"][k]
	kit = load(NetrunKitDef.CONTENT_PATH) as NetrunKitDef


## Four rooms: 1 walked (col 0, up), 2 current (col 1, up), 3 next (col 2, under), 4 the vault (col 3, under).
func _street() -> Array:
	var rooms: Dictionary = {1: Rect2(150, -346, 360, 240), 2: Rect2(630, -346, 360, 240), 3: Rect2(1110, 100, 360, 240),
		4: Rect2(1590, 100, 360, 240)}
	var res: Dictionary = {"rooms": rooms, "picks": {1: "terminal/a", 2: "router/b", 3: "server_rack/a", 4: "vault/a"},
		"size": Vector2(2100, 1375 + 920), "origin": Vector2(0, -920)}
	var inp: Dictionary = {"street_id": "st_test", "rooms": [
		{"id": 1, "up": true, "state": "walked", "name": "Terminal"},
		{"id": 2, "up": true, "state": "current", "name": "Router"},
		{"id": 3, "up": false, "state": "next", "name": "Server rack"},
		{"id": 4, "up": false, "state": "ahead", "name": "Vault"}],
		"links": [[1, 2], [2, 3], [3, 4]], "bands": ["fill", "water_table", "rock"],
		"buildings": [{"bid": "a", "x0": 0.0, "x1": 1050.0, "storeys": 3.0, "type": "walkup", "age": 0.3},
			{"bid": "b", "x0": 1050.0, "x1": 2100.0, "storeys": 5.0, "type": "corp_tower", "age": 0.8}], "under": []}
	return [res, inp]


func _slice() -> Dictionary:
	var st: Array = _street()
	return NetrunDioramaBridge.slice_from(st[0], st[1], kit, def, {3: 1}, 4, 6)


func test_rooms_map_with_states_numbers_and_vault() -> void:
	var s: Dictionary = _slice()
	assert_eq((s["rooms"] as Array).size(), 4, "every composed room maps")
	for r: Dictionary in s["rooms"]:
		match int(r["id"]):
			2:
				assert_eq(String(r["state"]), "current")
				assert_true(bool(r["up"]) and float(r["y0"]) > 0.0, "an above-grade room stands over grade")
			3:
				assert_eq(int(r["n"]), 1, "the next room carries its pick number")
				assert_true(float(r["y1"]) < 0.0, "an under-grade room is under grade")
			4:
				assert_true(bool(r["vault"]), "the vault room is flagged")


func test_grade_crossed_only_in_a_shaft() -> void:
	var s: Dictionary = _slice()
	assert_gt((s["shafts"] as Array).size(), 0, "a leg under grade gets a shaft")
	for leg: Dictionary in s["route"]:
		var pts: Array = leg["pts"]
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			if (a.y > 0.0) != (b.y > 0.0) or (a.y < 0.0 and b.y < 0.0 and absf(a.y - b.y) > 0.05):
				var inside: bool = false
				for sh: Dictionary in s["shafts"]:
					if a.x >= float(sh["x0"]) - 0.01 and a.x <= float(sh["x1"]) + 0.01:
						inside = true
				assert_true(inside or (a.y >= 0.0 and b.y >= 0.0), "a vertical leg under grade runs inside a shaft")


func test_route_states() -> void:
	var s: Dictionary = _slice()
	var by: Dictionary = {}
	for leg: Dictionary in s["route"]:
		by["%d-%d" % [int(leg["a"]), int(leg["b"])]] = String(leg["state"])
	assert_eq(String(by.get("1-2", "")), "past", "PTN1 NR19: behind us is gray")
	assert_eq(String(by.get("2-3", "")), "next")
	assert_eq(String(by.get("3-4", "")), "ahead", "every link is drawn: the future reachable ones white")
	assert_eq(by.size(), 3, "all paths, none twice")


func test_same_input_same_slice() -> void:
	assert_eq(var_to_str(_slice()).hash(), var_to_str(_slice()).hash(), "deterministic")


func test_layers_build_and_no_words_on_walls() -> void:
	var d2: NetrunKit3dDef = def.duplicate(true) as NetrunKit3dDef
	d2.dims = def.dims.duplicate(true)
	d2.slice = _slice()
	for layer: String in NetrunDiorama.LAYERS:
		var dio := NetrunDiorama.new()
		add_child_autofree(dio)
		dio.build(d2, layer)
		var todo: Array[Node] = [dio]
		while not todo.is_empty():
			var n: Node = todo.pop_back()
			todo.append_array(n.get_children())
			var nm: String = String(n.name)
			assert_false(nm.begins_with("Route") or nm.begins_with("Tag"), "no route or tag geometry (A-214): %s" % nm)
			if nm.begins_with("Graffiti"):
				assert_false(n is Label3D, "graffiti is a mark, never a word (spike 3)")


## Spike 4: every PG8a volume the bridge lands (galleries, sewers) is built in the under layer.
func test_under_volumes_all_built() -> void:
	var d2: NetrunKit3dDef = def.duplicate(true) as NetrunKit3dDef
	d2.dims = def.dims.duplicate(true)
	var st: Array = _street()
	st[1]["under"] = [{"id": "v_gal", "form": "pipe_gallery", "kind": "gallery", "x0": 1000.0, "x1": 2000.0, "y0": 420.0, "y1": 560.0},
		{"id": "v_sew", "form": "sewer_section", "kind": "sewer", "x0": 100.0, "x1": 500.0, "y0": 400.0, "y1": 480.0}]
	d2.slice = NetrunDioramaBridge.slice_from(st[0], st[1], kit, def, {3: 1}, 4, 6)
	var want_g: int = (d2.slice.get("galleries", []) as Array).size()
	var want_s: int = (d2.slice.get("sewers", []) as Array).size()
	assert_gt(want_g, 0, "the street lands its gallery")
	assert_gt(want_s, 0, "the street lands its sewer")
	var dio := NetrunDiorama.new()
	add_child_autofree(dio)
	dio.build(d2, "under")
	var got_g: int = 0
	var got_s: int = 0
	var todo: Array[Node] = [dio]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		todo.append_array(n.get_children())
		var nn: String = String(n.name)
		if n.get_parent() != null and String(n.get_parent().name).begins_with("Layer_") and (nn.begins_with("PipeGallery")
				or nn.begins_with("Gallery_") or nn.begins_with("RailTunnel")):
			got_g += 1
		elif String(n.name).begins_with("SewerMain"):
			got_s += 1
	assert_eq(got_g, want_g, "every gallery is built")
	assert_eq(got_s, want_s, "every sewer is built")


## Spike 4 (spatial truth): every leg runs along floors, through shafts and stairwells or along the street, never through
## a solid facade, roof or ground; and the check catches a leg whose stairwell is missing.
func test_route_never_crosses_solid() -> void:
	var s: Dictionary = _slice()
	assert_eq(NetrunDioramaBridge.leg_violations(s).size(), 0, "no leg crosses a solid facade or the ground: %s" % str(NetrunDioramaBridge.leg_violations(s)))
	var bad: Dictionary = s.duplicate(true)
	bad["up_shafts"] = []
	bad["shafts"] = []
	assert_gt(NetrunDioramaBridge.leg_violations(bad).size(), 0, "a leg with no stairwell or shaft is caught")


## Spike 4 (room variety): every room has a look (host, variant, temperature), and no two neighbouring rooms of one kind
## share a variant.
func test_rooms_vary() -> void:
	var s: Dictionary = _slice()
	for r: Dictionary in s["rooms"]:
		assert_true(r.has("variant") and r.has("host") and r.has("temp"), "room %d has a look" % int(r["id"]))
	var st: Array = _street()
	var res: Dictionary = st[0]
	var inp: Dictionary = st[1]
	# eight rooms of one kind in a row: neighbours differ
	var rooms: Dictionary = {}
	var rin: Array = []
	for i in 8:
		rooms[100 + i] = Rect2(150 + 480 * i, 100, 360, 240)
		rin.append({"id": 100 + i, "up": false, "state": "ahead", "name": "Router", "col": i, "row": 0})
	res["rooms"] = rooms
	res["picks"] = {}
	inp["rooms"] = rin
	inp["links"] = []
	var s2: Dictionary = NetrunDioramaBridge.slice_from(res, inp, kit, def, {}, -1, 6)
	var by: Dictionary = {}
	for r2: Dictionary in s2["rooms"]:
		by[int(r2["id"])] = int(r2["variant"])
	for i in 7:
		assert_ne(int(by[100 + i]), int(by[101 + i]), "neighbours %d and %d differ" % [100 + i, 101 + i])


## Spike 5 (rooms at overview, the 25 % thumbnail rule): two rows of eight rooms of one kind under grade: no two adjacent
## rooms (left / right / above / below) share a value pattern (back wall, key side, darkness: they differ in two of three).
func test_adjacent_rooms_differ_in_value() -> void:
	var st: Array = _street()
	var res: Dictionary = st[0]
	var inp: Dictionary = st[1]
	var rooms: Dictionary = {}
	var rin: Array = []
	for row in 2:
		for i in 8:
			var id: int = 100 + row * 10 + i
			rooms[id] = Rect2(150 + 480 * i, 100 + 300 * row, 360, 240)
			rin.append({"id": id, "up": false, "state": "ahead", "name": "Router", "col": i, "row": row})
	res["rooms"] = rooms
	res["picks"] = {}
	inp["rooms"] = rin
	inp["links"] = []
	var s: Dictionary = NetrunDioramaBridge.slice_from(res, inp, kit, def, {}, -1, 6)
	var fr: Dictionary = {}
	for r: Dictionary in s["rooms"]:
		assert_true(r.has("back") and r.has("key_side") and r.has("dim"), "room %d has a frame" % int(r["id"]))
		fr[int(r["id"])] = int(r["back"]) * 9 + int(r["key_side"]) * 3 + int(r["dim"])
	for row in 2:
		for i in 8:
			var id: int = 100 + row * 10 + i
			if i < 7:
				assert_false(NetrunDioramaBridge.same_value_pattern(fr[id], fr[id + 1]), "rooms %d and %d differ in value" % [id, id + 1])
			if row == 0:
				assert_false(NetrunDioramaBridge.same_value_pattern(fr[id], fr[id + 10]), "rooms %d and %d differ in value" % [id, id + 10])


## Spike 7 (A-217 interiors, spike 6's variety rule): two rows of eight cache rooms (a kind with three sets): no two
## adjacent rooms (left / right / above / below) get the same modeled interior set.
func test_adjacent_rooms_differ_in_interior_set() -> void:
	var st: Array = _street()
	var res: Dictionary = st[0]
	var inp: Dictionary = st[1]
	var rooms: Dictionary = {}
	var rin: Array = []
	for row in 2:
		for i in 8:
			var id: int = 100 + row * 10 + i
			rooms[id] = Rect2(150 + 480 * i, 100 + 300 * row, 360, 240)
			rin.append({"id": id, "up": false, "state": "ahead", "name": "Cache", "kind": "cache", "col": i, "row": row})
	res["rooms"] = rooms
	res["picks"] = {}
	inp["rooms"] = rin
	inp["links"] = []
	var s: Dictionary = NetrunDioramaBridge.slice_from(res, inp, kit, def, {}, -1, 6)
	var sets: Dictionary = {}
	for r: Dictionary in s["rooms"]:
		assert_ne(String(r.get("interior", "")), "", "room %d has an interior set" % int(r["id"]))
		sets[int(r["id"])] = String(r.get("interior", ""))
	for row in 2:
		for i in 8:
			var id: int = 100 + row * 10 + i
			if i < 7:
				assert_ne(sets[id], sets[id + 1], "rooms %d and %d differ in interior" % [id, id + 1])
			if row == 0:
				assert_ne(sets[id], sets[id + 10], "rooms %d and %d differ in interior" % [id, id + 10])


## Spike 5 (seed 7 clarity): the street band is walked along only; a climb across grade outside a shaft or stairwell is
## a violation.
func test_climb_across_street_needs_a_stairwell() -> void:
	var s: Dictionary = {"rooms": [], "shafts": [], "up_shafts": [],
		"route": [{"pts": [Vector3(5.0, 0.0, 0.0), Vector3(9.0, 0.0, 0.0)]}]}
	assert_eq(NetrunDioramaBridge.leg_violations(s).size(), 0, "walking along the street is fine")
	s["route"] = [{"pts": [Vector3(5.0, -0.3, 0.0), Vector3(5.0, 0.3, 0.0)]}]
	assert_gt(NetrunDioramaBridge.leg_violations(s).size(), 0, "a climb across the street band outside a shaft is caught")
	s["shafts"] = [{"x0": 4.5, "x1": 5.5, "y_bot": -2.0}]
	assert_eq(NetrunDioramaBridge.leg_violations(s).size(), 0, "the same climb inside a shaft is fine")


## Spike 5 (bottom third): the metro volume becomes a modeled rail tunnel (ribs, rails, lamps) with no train and no figure
## (A-213); galleries get spaced lamps, not one long strip.
func test_rail_tunnel_is_modeled_and_empty() -> void:
	var d2: NetrunKit3dDef = def.duplicate(true) as NetrunKit3dDef
	d2.dims = def.dims.duplicate(true)
	var st: Array = _street()
	st[1]["under"] = [{"id": "v_metro", "form": "box", "kind": "metro", "x0": 100.0, "x1": 2000.0, "y0": 600.0, "y1": 820.0}]
	d2.slice = NetrunDioramaBridge.slice_from(st[0], st[1], kit, def, {3: 1}, 4, 6)
	var dio := NetrunDiorama.new()
	add_child_autofree(dio)
	dio.build(d2, "under")
	var tunnels: Array[Node] = []
	var todo: Array[Node] = [dio]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		todo.append_array(n.get_children())
		if String(n.name).begins_with("RailTunnel"):
			tunnels.append(n)
		var low: String = String(n.name).to_lower()
		assert_false(low.contains("train") or low.contains("person") or low.contains("figure") or low.contains("crew"), "no train or figure: %s" % n.name)
	assert_eq(tunnels.size(), 1, "the metro is a rail tunnel")
	if tunnels.is_empty():
		return
	var ribs: int = 0
	var lights: int = 0
	for c: Node in tunnels[0].get_children():
		if c is MeshInstance3D and String(c.name).contains("Rib") and not String(c.name).contains("Crown"):
			ribs += 1
		elif c is OmniLight3D:
			lights += 1
	assert_gt(ribs, 4, "the tunnel has ribs")
	assert_gt(lights, 2, "lamps along it")
	assert_not_null(tunnels[0].get_node_or_null("Rail"), "a track")


## Spike 5 (turmoil): wear accents land on the working buildings only (the corp tower stays clean), a cable mess sits
## at the corp / working seam, at least one shutter, puddles on the street; the same input gives the same wear.
func test_street_wear_on_working_buildings_only() -> void:
	var st: Array = _street()
	st[1]["buildings"] = [{"bid": "a", "x0": 0.0, "x1": 1050.0, "storeys": 3.0, "type": "walkup", "age": 0.3},
		{"bid": "b", "x0": 1050.0, "x1": 1500.0, "storeys": 5.0, "type": "corp_tower", "age": 0.8},
		{"bid": "c", "x0": 1500.0, "x1": 2100.0, "storeys": 3.0, "type": "walkup", "age": 0.6}]
	var s: Dictionary = NetrunDioramaBridge.slice_from(st[0], st[1], kit, def, {3: 1}, 4, 6)
	var tm: Dictionary = s["turmoil"]
	for b: Dictionary in tm.get("boards", []):
		var x: float = float(b["x"]) * kit.px_per_m
		assert_true(x < 1050.0 or x > 1500.0, "boards only on the walk-ups, never the corp tower")
	assert_gt((tm.get("cable_mess", []) as Array).size(), 0, "a cable mess at the corp / working seam")
	assert_gt((tm.get("shutters", []) as Array).size(), 0, "at least one shutter")
	assert_gt((tm.get("puddles", []) as Array).size(), 0, "puddles on the street")
	assert_eq(str(NetrunDioramaBridge.slice_from(st[0], st[1], kit, def, {3: 1}, 4, 6)["turmoil"]), str(tm), "same input, same wear")


## A-220 (full coverage): a street of every generated kind, laid in same-kind pairs on two rows so a room often has a
## neighbour of its own kind: every room is drawn as its own kind on its own set, and no two adjacent rooms (left /
## right / above / below) show the same set.
func test_adjacent_rooms_differ_across_every_kind() -> void:
	var st: Array = _street()
	var res: Dictionary = st[0]
	var inp: Dictionary = st[1]
	var rows_k: Array = [["router", "router", "courier_hall", "courier_hall", "workshop", "workshop", "tunnel_room", "tunnel_room"],
		["lab", "lab", "mainframe", "mainframe", "server_rack", "server_rack", "router", "courier_hall"]]
	var rooms: Dictionary = {}
	var rin: Array = []
	var kind_of: Dictionary = {}
	for row in 2:
		for i in 8:
			var id: int = 200 + row * 10 + i
			rooms[id] = Rect2(150 + 480 * i, 100 + 300 * row, 360, 240)
			kind_of[id] = rows_k[row][i]
			rin.append({"id": id, "up": false, "state": "ahead", "name": "Room", "kind": rows_k[row][i], "col": i, "row": row})
	res["rooms"] = rooms
	res["picks"] = {}
	inp["rooms"] = rin
	inp["links"] = []
	var s: Dictionary = NetrunDioramaBridge.slice_from(res, inp, kit, def, {}, -1, 6)
	var sets: Dictionary = {}
	for r: Dictionary in s["rooms"]:
		var id: int = int(r["id"])
		assert_eq(String(r["kind"]), String(kind_of[id]), "room %d is drawn as %s" % [id, kind_of[id]])
		sets[id] = String(r.get("interior", ""))
		assert_ne(sets[id], "", "room %d has an interior set" % id)
	for row in 2:
		for i in 8:
			var id: int = 200 + row * 10 + i
			if i < 7:
				assert_ne(sets[id], sets[id + 1], "rooms %d and %d differ in interior" % [id, id + 1])
			if row == 0:
				assert_ne(sets[id], sets[id + 10], "rooms %d and %d differ in interior" % [id, id + 10])


## Craft pass (A-220 panel: the lower rows read as cloned blue server rooms): down a row the light rig family turns over,
## so no row has more than interior.rig.run_max rooms in sequence on the same rig family, on rows that are all routers
## and all server racks (the kinds the composer deals most), on several seeds; and an all-router row shows 3+ families.
func test_no_long_runs_of_one_rig_in_a_row() -> void:
	var it: Dictionary = def.dims.get("interior", {})
	var run_max: int = int((it.get("rig", {}) as Dictionary).get("run_max", 2))
	assert_gt(run_max, 0, "the kit names a run cap")
	var rows_k: Array = [["router", "router", "router", "router", "router", "router", "router", "router"],
		["server_rack", "router", "server_rack", "router", "mainframe", "router", "router", "server_rack"],
		["router", "terminal", "router", "router", "router", "mainframe", "router", "router"]]
	for sd: int in [6, 7, 11, 52]:
		var st: Array = _street()
		var res: Dictionary = st[0]
		var inp: Dictionary = st[1]
		var rooms: Dictionary = {}
		var rin: Array = []
		for row in rows_k.size():
			for i in 8:
				var id: int = 300 + row * 10 + i
				rooms[id] = Rect2(150 + 480 * i, 100 + 300 * row, 360, 240)
				rin.append({"id": id, "up": false, "state": "ahead", "name": "Room", "kind": rows_k[row][i], "col": i, "row": row})
		res["rooms"] = rooms
		res["picks"] = {}
		inp["rooms"] = rin
		inp["links"] = []
		var s: Dictionary = NetrunDioramaBridge.slice_from(res, inp, kit, def, {}, -1, sd)
		var key_of: Dictionary = {}
		for r: Dictionary in s["rooms"]:
			key_of[int(r["id"])] = String(r.get("rig_key", ""))
		for row in rows_k.size():
			var run: int = 0
			var last: String = ""
			var seen: Dictionary = {}
			for i in 8:
				var k: String = String(key_of.get(300 + row * 10 + i, ""))
				assert_ne(k, "", "seed %d room %d has a rig family" % [sd, 300 + row * 10 + i])
				run = run + 1 if k == last else 1
				last = k
				seen[k] = true
				assert_lte(run, run_max, "seed %d row %d: at most %d rooms in sequence light as %s" % [sd, row, run_max, k])
			if row == 0:
				assert_gte(seen.size(), 3, "seed %d: an all-router row shows 3+ rig families, got %s" % [sd, str(seen.keys())])


## Craft pass (A-220 panel: flat pale slabs and black voids where the sky showed between buildings): the frontage has no
## gap; a gap holding cut-open rooms gets an infill tall enough to hold them; a sliver is closed by its left neighbour.
func test_frontage_has_no_gaps() -> void:
	var st: Array = _street()
	st[1]["buildings"] = [{"bid": "a", "x0": 0.0, "x1": 480.0, "storeys": 6.0, "type": "res_tower", "age": 0.3},
		{"bid": "b", "x0": 1100.0, "x1": 1500.0, "storeys": 4.0, "type": "office_tower", "age": 0.8},
		{"bid": "c", "x0": 1560.0, "x1": 2100.0, "storeys": 5.0, "type": "walkup", "age": 0.6}]
	var s: Dictionary = NetrunDioramaBridge.slice_from(st[0], st[1], kit, def, {3: 1}, 4, 6)
	var bl: Array = (s["buildings"] as Array).duplicate()
	bl.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return float(p["x0"]) < float(q["x0"]))
	var x: float = float(s["x0"])
	for b: Dictionary in bl:
		assert_almost_eq(float(b["x0"]), x, 0.01, "no gap before %s" % String(b["id"]))
		x = maxf(x, float(b["x1"]))
	assert_almost_eq(x, float(s["x1"]), 0.01, "the frontage runs to the slice's end")
	var gf: float = float(def.dims.get("ground_floor_m", 3.8))
	var sm: float = float(def.dims.get("storey_m", 3.2))
	for b2: Dictionary in s["buildings"]:
		if not String(b2["id"]).begins_with("infill:"):
			continue
		var top: float = gf + sm * float(int(b2["storeys"]) - 1)
		for r: Dictionary in s["rooms"]:
			if bool(r["up"]) and float(r["x1"]) > float(b2["x0"]) and float(r["x0"]) < float(b2["x1"]):
				assert_gt(top, float(r["y1"]), "infill %s holds room %s" % [String(b2["id"]), str(r["id"])])
	var again: Dictionary = NetrunDioramaBridge.slice_from(st[0], st[1], kit, def, {3: 1}, 4, 6)
	assert_eq(str(again["buildings"]), str(s["buildings"]), "the same street gives the same frontage")


## Craft pass (A-220 panel: the under-street band read as empty filler): a long deep corridor is shown as runs of
## different works with pillars between, the free strata band gets works (at most feat_max), none of them meets a room,
## shaft or another volume, and the same street gives the same works.
func test_strata_get_varied_works() -> void:
	var sd: Dictionary = (def.dims.get("bridge", {}) as Dictionary).get("strata_dress", {})
	assert_false(sd.is_empty(), "the kit names the strata works")
	var st: Array = _street()
	st[1]["under"] = [{"id": "deep/u1", "form": "deep", "kind": "service_corridor", "x0": 40.0, "x1": 4000.0, "y0": 940.0, "y1": 1160.0}]
	st[0]["size"] = Vector2(4100, 1375 + 920)
	var s: Dictionary = NetrunDioramaBridge.slice_from(st[0], st[1], kit, def, {3: 1}, 4, 6)
	var deep: Array = []
	var feats: int = 0
	for g: Dictionary in s["galleries"]:
		if String(g["id"]).begins_with("deep/u1/"):
			deep.append(g)
		elif String(g.get("form", "")) == "strata":
			feats += 1
	assert_gt(deep.size(), 1, "the long corridor is shown as several runs")
	var kinds: Dictionary = {}
	for g2: Dictionary in deep:
		kinds[String(g2["kind"]) + "/" + String(g2.get("style", ""))] = true
	assert_gt(kinds.size(), 1, "of different works: %s" % str(kinds.keys()))
	for sw: Dictionary in s["sewers"]:
		feats += 1
	var cab: int = 0
	for c: Dictionary in s["under_dress"]["cables"]:
		if String(c["id"]).begins_with("sf"):
			cab += 1
	assert_gt(feats + cab, 0, "the strata band gets works")
	assert_lte(feats + cab, int(sd.get("feat_max", 5)), "at most feat_max")
	var vols: Array[Rect2] = []
	for g3: Dictionary in s["galleries"]:
		vols.append(Rect2(float(g3["x0"]), float(g3["y0"]), float(g3["x1"]) - float(g3["x0"]), float(g3["y1"]) - float(g3["y0"])))
	for sw2: Dictionary in s["sewers"]:
		vols.append(Rect2(float(sw2["x"]) - float(sw2["hw"]), float(sw2["y"]) - float(sw2["hw"]), float(sw2["hw"]) * 2.0, float(sw2["hw"]) * 2.0))
	for i in vols.size():
		for r: Dictionary in s["rooms"]:
			var rr := Rect2(float(r["x0"]), float(r["y0"]), float(r["x1"]) - float(r["x0"]), float(r["y1"]) - float(r["y0"]))
			assert_false(vols[i].intersects(rr), "volume %d clear of room %s" % [i, str(r["id"])])
		for j in range(i + 1, vols.size()):
			assert_false(vols[i].intersects(vols[j]), "volumes %d and %d apart" % [i, j])
	var again: Dictionary = NetrunDioramaBridge.slice_from(st[0], st[1], kit, def, {3: 1}, 4, 6)
	assert_eq(str(again["galleries"]) + str(again["sewers"]), str(s["galleries"]) + str(s["sewers"]), "the same street gives the same works")


## Craft pass 2 (A-220 panel: tunnel insets in hard pink frames, a smeared rail band): every gallery and sewer opening is
## seated by a concrete lip with broken rock (no emissive rim round it), and the rail tunnel is flat faces mapped 1:1
## (no tube lining) on a faced track bed: ballast, a row of sleepers, two rails with lit edges.
func test_under_openings_are_structural_cuts_and_the_track_has_a_bed() -> void:
	var d2: NetrunKit3dDef = def.duplicate(true) as NetrunKit3dDef
	d2.dims = def.dims.duplicate(true)
	var st: Array = _street()
	st[1]["under"] = [{"id": "v_metro", "form": "box", "kind": "metro", "x0": 100.0, "x1": 2000.0, "y0": 600.0, "y1": 820.0},
		{"id": "v_sew", "form": "sewer_section", "kind": "sewer", "x0": 100.0, "x1": 500.0, "y0": 400.0, "y1": 480.0}]
	d2.slice = NetrunDioramaBridge.slice_from(st[0], st[1], kit, def, {3: 1}, 4, 6)
	var dio := NetrunDiorama.new()
	add_child_autofree(dio)
	dio.build(d2, "under")
	var n_vol: int = (d2.slice.get("galleries", []) as Array).size() + (d2.slice.get("sewers", []) as Array).size()
	var lips: int = 0
	var counts: Dictionary = {}
	var todo: Array[Node] = [dio]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		todo.append_array(n.get_children())
		var nm: String = String(n.name)
		if nm.contains("CutLip"):
			lips += 1
			var rocks: int = 0
			for c: Node in n.get_children():
				if String(c.name).contains("LipRock"):
					rocks += 1
			assert_gte(rocks, 4, "a lip has a broken rock edge (blocks on every side)")
		if n.get_parent() != null and String(n.get_parent().name).contains("RailTunnel"):
			for k: String in ["Sleeper", "Ballast", "RailEdge", "Lining"]:
				if nm.contains(k):
					counts[k] = int(counts.get(k, 0)) + 1
			if n is MeshInstance3D:
				assert_false((n as MeshInstance3D).mesh is CylinderMesh and nm.contains("Lining"), "no tube lining (it smeared)")
	assert_eq(lips, n_vol, "every gallery and sewer opening has its lip")
	assert_gt(int(counts.get("Sleeper", 0)), 10, "a row of sleepers")
	assert_eq(int(counts.get("RailEdge", 0)), 2, "two rails with lit edges")
	assert_gt(int(counts.get("Ballast", 0)), 0, "a ballast bed")


## Craft pass 2 (A-220 panel: the violet atrium under the current room was a flat glow): a room raised above
## bridge.atrium_min_m gets an atrium under it, holed in the facade; it has a back wall, a landing with its rail, cable
## runs and one lamp with its light inside; no atrium under a room with a room below it.
func test_raised_room_gets_a_built_atrium() -> void:
	var st: Array = _street()
	var res: Dictionary = st[0]
	res["rooms"][2] = Rect2(630, -586, 360, 240)  # raised a storey: 3 m above grade
	var s: Dictionary = NetrunDioramaBridge.slice_from(res, st[1], kit, def, {3: 1}, 4, 6)
	var at: Array = s.get("atria", [])
	assert_eq(at.size(), 1, "the raised room gets an atrium")
	if at.is_empty():
		return
	var r2: Dictionary = {}
	for r: Dictionary in s["rooms"]:
		if int(r["id"]) == 2:
			r2 = r
	assert_almost_eq(float(at[0]["x0"]), float(r2["x0"]), 0.01, "under the room")
	assert_lt(float(at[0]["y1"]), float(r2["y0"]), "under its slab")
	var d2: NetrunKit3dDef = def.duplicate(true) as NetrunKit3dDef
	d2.dims = def.dims.duplicate(true)
	d2.slice = s
	var dio := NetrunDiorama.new()
	add_child_autofree(dio)
	dio.build(d2, "rooms")
	var parts: Dictionary = {}
	var todo: Array[Node] = [dio]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		todo.append_array(n.get_children())
		if n.get_parent() != null and String(n.get_parent().name).begins_with("Atrium_"):
			for k: String in ["Back", "Landing", "Handrail", "CableRun", "Lamp", "AtriumLight"]:
				if String(n.name).contains(k):
					parts[k] = true
	for k2: String in ["Back", "Landing", "Handrail", "CableRun", "Lamp", "AtriumLight"]:
		assert_true(parts.has(k2), "the atrium has its %s" % k2)
