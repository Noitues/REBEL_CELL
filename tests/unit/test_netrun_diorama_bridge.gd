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
	assert_eq(String(by.get("1-2", "")), "walked")
	assert_eq(String(by.get("2-3", "")), "next")
	assert_eq(String(by.get("3-4", "")), "ahead", "the ahead path runs from the next room to the vault")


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
