extends GutTest
## Netrun FASTPATH rev 2, R1 (golden): NetrunKitCompose on the E7 fixture (tests/fixtures/netrun/e7_street_input.json: the
## kit proof's inputs in the composer's input shape) places what the kit proof placed (tests/fixtures/netrun/
## proof_layout_e7.json, kit_proof.py --record): per band the same piece families at the same rects (within TOL px),
## nothing extra or missing, but for the seeded draws (signs, roof clutter: their counts; window lit share; metro
## platform figures: their count) and the known deviations listed in KNOWN. Pure core, headless. And the same inputs
## give the same placements.

const FIX_IN := "res://tests/fixtures/netrun/e7_street_input.json"
const FIX_PROOF := "res://tests/fixtures/netrun/proof_layout_e7.json"
const CONFIG_PATH := "res://content/config/city_config.tres"
const TOL := 2.0
## Bands whose draws are seeded (compared by count within COUNT_K of the proof's).
const LOOSE: Array[String] = ["sign", "clutter"]
const COUNT_K := 0.4
const LIT_SHARE_TOL := 0.1
## Known deviations from the proof, as "band family x y" of our extra entries: the proof leaves the raft out under the
## basement it added last (kit_proof.py's feature_basement_conc_w1_1 at xc(6)); the rule puts a raft under every
## basement. A crewed room's figure is its own prop (the game's rooms are the kit's figure-free twins; the proof's
## figured rooms bake it in): any prop_figure in band room is expected.
const KNOWN: Array[String] = ["feature feature_basement_raft_conc_w1 3030 1265"]

var cfg: CityConfig = null
var kit: NetrunKitDef = null
var inp: Dictionary = {}
var proof: Dictionary = {}


func before_all() -> void:
	# the proof's E7 moment: its shafts start at grade (a copy; the loaded config is never changed)
	cfg = (load(CONFIG_PATH) as CityConfig).duplicate() as CityConfig
	var lk: Dictionary = cfg.zr_e_kit_c_links.duplicate(true)
	lk["up_shaft"] = false
	cfg.zr_e_kit_c_links = lk
	var ft: Dictionary = cfg.zr_e_kit_c_frontage.duplicate(true)
	ft["typed"] = false
	ft["street_life"] = false
	cfg.zr_e_kit_c_frontage = ft
	kit = load(NetrunKitDef.CONTENT_PATH) as NetrunKitDef
	inp = JSON.parse_string(FileAccess.get_file_as_string(FIX_IN)) as Dictionary
	proof = JSON.parse_string(FileAccess.get_file_as_string(FIX_PROOF)) as Dictionary


func _compose() -> Dictionary:
	return NetrunKitCompose.make(inp, kit, cfg, int(inp.get("city_seed", 0)))


## The family of piece id `pid`: its variant suffixes, the figure-free mark and the window's lit state dropped.
static func fam(pid: String) -> String:
	var p: String = pid.replace("_nofig", "")
	var re := RegEx.create_from_string("(_\\d+)+$")
	p = re.sub(p, "")
	if p.begins_with("facade_window"):
		return "facade_window"
	return p


static func band_of(e: Dictionary) -> String:
	# the proof draws the valve chamber inside its metro block; it is a feature volume
	return "feature" if String(e["pid"]) == "feature_valve_chamber" else String(e["band"])


func _by_band(ents: Array, dy: int) -> Dictionary:
	var out: Dictionary = {}
	for e: Variant in ents:
		var d: Dictionary = e as Dictionary
		var b: String = band_of(d)
		if not out.has(b):
			out[b] = []
		(out[b] as Array).append({"fam": fam(String(d["pid"])), "pid": String(d["pid"]), "r": Rect2(float(d["x"]),
			float(d["y"]) + float(dy), float(d["w"]), float(d["h"]))})
	return out


func test_fixture_matches_the_proof_per_band() -> void:
	var res: Dictionary = _compose()
	assert_eq((res["missed"] as PackedStringArray).size(), 0, "every lookup finds a piece: %s" % str(res["missed"]))
	var sz: Vector2 = res["size"]
	var psz: Array = proof["size"]
	assert_eq(Vector2i(sz), Vector2i(int(psz[0]), int(psz[1])), "the frame is the proof's")
	var ours: Dictionary = _by_band(res["entries"], int(inp["proof_grade_y"]))
	var theirs: Dictionary = _by_band(proof["entries"], 0)
	var bands: Array = theirs.keys()
	for b: String in ours.keys():
		if not bands.has(b):
			bands.append(b)
	bands.sort()
	for b: String in bands:
		var pe: Array = theirs.get(b, [])
		var oe: Array = ours.get(b, [])
		if LOOSE.has(b):
			assert_between(float(oe.size()), float(pe.size()) * (1.0 - COUNT_K), float(pe.size()) * (1.0 + COUNT_K),
				"band %s: %d seeded draws vs the proof's %d" % [b, oe.size(), pe.size()])
			continue
		var used: Array[bool] = []
		used.resize(oe.size())
		used.fill(false)
		var missing: Array[String] = []
		for p: Dictionary in pe:
			var hit: int = -1
			for j in oe.size():
				var o: Dictionary = oe[j]
				if used[j] or String(o["fam"]) != String(p["fam"]):
					continue
				if b == "metro" and String(p["fam"]) == "prop_figure_platform":
					hit = j  # seeded spots on the platform: matched by count
					break
				var a: Rect2 = p["r"]
				var c: Rect2 = o["r"]
				if absf(a.position.x - c.position.x) <= TOL and absf(a.position.y - c.position.y) <= TOL \
						and absf(a.size.x - c.size.x) <= TOL and absf(a.size.y - c.size.y) <= TOL:
					hit = j
					break
			if hit < 0:
				missing.append("%s %s" % [String(p["pid"]), str(p["r"])])
			else:
				used[hit] = true
		var extra: Array[String] = []
		for j in oe.size():
			if used[j]:
				continue
			var o2: Dictionary = oe[j]
			var r2: Rect2 = o2["r"]
			var tag: String = "%s %s %d %d" % [b, String(o2["fam"]), int(r2.position.x), int(r2.position.y)]
			if KNOWN.has(tag) or (b == "room" and String(o2["fam"]) == "prop_figure"):
				continue
			extra.append(tag)
		assert_eq(missing.size(), 0, "band %s: proof entries we miss: %s" % [b, str(missing)])
		assert_eq(extra.size(), 0, "band %s: entries the proof has not: %s" % [b, str(extra)])


func test_window_lit_share_is_the_proofs() -> void:
	var res: Dictionary = _compose()
	var n := 0
	var lit := 0
	for e: Dictionary in res["entries"]:
		if String(e["pid"]).begins_with("facade_window"):
			n += 1
			if String(e["pid"]).begins_with("facade_window_lit"):
				lit += 1
	assert_gt(n, 0, "windows placed")
	assert_almost_eq(float(lit) / float(maxi(n, 1)), float(cfg.zr_e_kit_c_facade["lit_share"]), LIT_SHARE_TOL, "lit share")


func test_glow_and_tint_follow_the_route_state() -> void:
	var res: Dictionary = _compose()
	var cols: Dictionary = cfg.zr_e_kit_c_links["cols"]
	var cores: int = 0
	for e: Dictionary in res["entries"]:
		if String(e["band"]) == "stair" and String(e["pid"]).begins_with("stair_core"):
			cores += 1
			var t: Array = e["tint"]
			var ok: bool = false
			for k: String in cols:
				var c: Array = cols[k]
				if int(t[0]) == int(c[0]) and int(t[1]) == int(c[1]) and int(t[2]) == int(c[2]):
					ok = true
			assert_true(ok, "a stair core is tinted by a link state's colour")
	assert_gt(cores, 0, "stair cores placed")


func test_same_inputs_same_placements() -> void:
	assert_eq(NetrunKitCompose.digest(_compose()), NetrunKitCompose.digest(_compose()), "deterministic")
	var other: Dictionary = NetrunKitCompose.make(inp, kit, cfg, int(inp.get("city_seed", 0)) + 1)
	assert_ne(NetrunKitCompose.digest(other), NetrunKitCompose.digest(_compose()), "another city seed changes the seeded draws")


func test_every_node_type_has_its_own_kit_room() -> void:
	var idx := NetrunKitIndex.new(kit)
	var kinds: Dictionary = cfg.zr_e_kit_c_rooms["kinds"]
	for typ: String in [StreetNodeState.T_FIGHT, StreetNodeState.T_ELITE, StreetNodeState.T_EVENT, StreetNodeState.T_SHOP,
			StreetNodeState.T_RACK, StreetNodeState.T_BOSS]:
		assert_true(kinds.has(typ), "R2b: node type %s is mapped (no fallback)" % typ)
		for kd: Variant in kinds.get(typ, []):
			assert_false(idx.find({"kind": "room", "width": "w1", "room_kind": String(kd)}).is_empty(),
				"%s -> %s has kit rooms" % [typ, kd])
	assert_eq(String((kinds[StreetNodeState.T_BOSS] as Array)[0]), "vault", "the boss is the vault")


func test_no_two_neighbouring_rooms_are_the_same_room() -> void:
	# every room the same node type: the worst case for clones
	for typ: String in [StreetNodeState.T_FIGHT, StreetNodeState.T_EVENT, StreetNodeState.T_RACK]:
		var one: Dictionary = inp.duplicate(true)
		for r: Dictionary in one["rooms"]:
			r["type"] = typ
		var res: Dictionary = NetrunKitCompose.make(one, kit, cfg, int(one.get("city_seed", 0)))
		var at: Dictionary = {}
		for r: Dictionary in one["rooms"]:
			if bool(r.get("open", true)) and (res["picks"] as Dictionary).has(int(r["id"])):
				at["%s/%d/%d" % ["u" if bool(r["up"]) else "d", int(r["col"]), int(r["row"])]] = res["picks"][int(r["id"])]
		for k: String in at:
			var p: PackedStringArray = k.split("/")
			var c: int = int(p[1])
			var row: int = int(p[2])
			for nk: String in ["%s/%d/%d" % [p[0], c + 1, row], "%s/%d/%d" % [p[0], c, row + 1]]:
				if at.has(nk):
					assert_ne(String(at[k]), String(at[nk]), "%s: %s and %s differ" % [typ, k, nk])
