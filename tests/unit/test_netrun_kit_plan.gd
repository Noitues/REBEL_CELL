extends GutTest
## Netrun E13 (the 2D E7 kit, KIT_SPEC "Procgen compatibility" 3): NetrunKitPlan is a pure, reproducible placement stage.
## Its determinism digest (the same city seed and run give the same placements; another seed changes the seeded choices
## only), its invariants (every open room placed once as a room piece; no two placements of one layer overlap within
## the section's feature layers; every feature inside the section, under grade) and its tie-break (placements sorted by
## layer, then piece id, then entity).

const SEED := 1
var C: TakeoverContent = null
var cfg: CityConfig = null
var kit: NetrunKitDef = null


func before_all() -> void:
	C = TakeoverContent.shared()
	cfg = CityView3D.CONFIG
	kit = load(NetrunKitDef.CONTENT_PATH)


## `rail`: 0 the run's PG8a plan as it is; -1 its metro boxes as the utility gallery a street without rail has
## (metro_lots 0); 1 its carriageway utility galleries as a metro line (a rail street, metro_lots > 0).
func _case(city_seed: int, k: NetrunKitDef = null, rail: int = 0) -> Array:
	var st: BCampaignState = BCampaignSession.new_campaign(SEED).c
	var m: BCityMap = BCitySource.map_for(st, CampaignRules.city_seed_for(SEED), BCampaignSession.TIERS)
	var s: StreetState = StreetGenerator.generate(7, 2, StreetGenerator.options(0, false), C)
	s.site_id = "A1"
	var recs: Dictionary = {}
	var kinds: Dictionary = {}
	var types: Dictionary = {}
	for n in s.nodes():
		recs[n.id] = m.room_lot("A1", s, n.id)
		kinds[n.id] = BStreetRooms.kit_kind(n.type)
		types[n.id] = n.type
	var first: StreetNodeState = s.layers[0][0]
	var forks: Array = first.links.duplicate()
	var lay: Dictionary = NetrunSectionLayout.lay(cfg, s, recs, first.id, forks, kinds)
	var open_ids: Array[int] = BStreetStage.e_cut_set(s)
	var links: Array = []
	for n in s.nodes():
		if open_ids.has(n.id):
			var outs: Array = n.links.duplicate()
			IdSort.sort_ids(outs)
			for l in outs:
				if open_ids.has(int(l)):
					links.append([n.id, int(l)])
	NetrunSectionLayout.shape(cfg, lay, links, kinds)
	var ug: Underground = m.underground_of("A1", s)
	var run: Dictionary = m.street_run("A1", s)
	var plan: Dictionary = ug.to_dict() if ug != null else {}
	if rail != 0:
		plan = plan.duplicate(true)
		var from_k: String = String(Underground.K_METRO if rail < 0 else Underground.K_UTILITY)
		for st2: Dictionary in plan.get("strata", []):
			if String(st2.get("kind", "")) == from_k and (rail < 0 or String(st2.get("form", "")) == "gallery"):
				st2["kind"] = String(Underground.K_UTILITY if rail < 0 else Underground.K_METRO)
				st2["form"] = "gallery" if rail < 0 else "line"
				st2["material"] = "concrete" if rail < 0 else "tunnel_lining"
	var ctx := {"site_id": "A1", "street_id": "test", "open_ids": open_ids, "links": links, "plan": plan,
		"buildings": NetrunKitBuildings.of_run(cfg, run, city_seed), "light": {}, "kinds": kinds, "types": types}
	return [NetrunKitPlan.make(lay, ctx, k if k != null else kit, cfg, city_seed), open_ids, lay]


func test_kit_content_validates() -> void:
	assert_not_null(kit)
	assert_eq(kit.validate().size(), 0, "the kit content validates")


func test_digest_is_reproducible() -> void:
	var a: Array[Dictionary] = _case(11)[0]
	var b: Array[Dictionary] = _case(11)[0]
	assert_gt(a.size(), 0)
	assert_eq(NetrunKitPlan.digest(a), NetrunKitPlan.digest(b), "the same seed and run give the same placements")


func test_every_open_room_placed_once() -> void:
	var c: Array = _case(11)
	var pl: Array[Dictionary] = c[0]
	var open_ids: Array[int] = c[1]
	var lay: Dictionary = c[2]
	for id in open_ids:
		if not (lay["boxes"] as Dictionary).has(id):
			continue
		var n: int = 0
		for p in pl:
			if String(p["group"]) == NetrunKitPlan.G_ROOM and String(p["ent"]) == "node/%d" % id:
				n += 1
		assert_eq(n, 1, "open room %d placed once" % id)


func test_features_inside_the_section_without_overlap() -> void:
	var pl: Array[Dictionary] = _case(11)[0]
	var feats: Array[Rect2] = []
	for p in pl:
		if String(p["group"]) != NetrunKitPlan.G_FEATURE:
			continue
		var r := Rect2(float(p["x"]), float(p["y"]), float(p["w"]), float(p["h"]))
		assert_gte(r.position.y, -0.01, "%s under grade" % p["ent"])
		feats.append(r)
	for i in feats.size():
		for j in range(i + 1, feats.size()):
			var o: Rect2 = feats[i].intersection(feats[j])
			assert_true(o.size.x <= 0.01 or o.size.y <= 0.01, "features %d and %d do not overlap" % [i, j])


func test_sorted_by_layer_order_piece_then_entity() -> void:
	var pl: Array[Dictionary] = _case(11)[0]
	for i in range(1, pl.size()):
		assert_false(NetrunKitPlan.less(pl[i], pl[i - 1]), "placement %d not before %d" % [i, i - 1])


func test_choices_follow_the_city_seed_only() -> void:
	var a: Array[Dictionary] = _case(11)[0]
	var b: Array[Dictionary] = _case(12)[0]
	var rooms_a: Array = a.filter(func(p: Dictionary) -> bool: return String(p["group"]) == NetrunKitPlan.G_ROOM).map(
		func(p: Dictionary) -> Array: return [p["ent"], p["x"], p["y"], p["w"], p["h"]])
	var rooms_b: Array = b.filter(func(p: Dictionary) -> bool: return String(p["group"]) == NetrunKitPlan.G_ROOM).map(
		func(p: Dictionary) -> Array: return [p["ent"], p["x"], p["y"], p["w"], p["h"]])
	assert_eq(rooms_a, rooms_b, "the rooms stand where the layout puts them, whatever the art seed")


func test_pieces_picked_by_fields_not_ids() -> void:
	# the kit lane's ids are canonical but never hard-coded: every piece renamed (its fields kept) gives the same picture
	var k2: NetrunKitDef = kit.duplicate(true)
	for p in k2.pieces:
		p.piece_id = "renamed_" + p.piece_id
	var a: Array[Dictionary] = _case(11)[0]
	var b: Array[Dictionary] = _case(11, k2)[0]
	assert_eq(a.size(), b.size(), "the same number of placements")
	var ga: Array = a.map(func(p: Dictionary) -> Array: return [p["group"], p["ent"], p["x"], p["y"], p["w"], p["h"]])
	var gb: Array = b.map(func(p: Dictionary) -> Array: return [p["group"], p["ent"], p["x"], p["y"], p["w"], p["h"]])
	ga.sort()
	gb.sort()
	assert_eq(ga, gb, "the same placements under renamed ids")


func test_index_queries_by_tags() -> void:
	var idx := NetrunKitIndex.new(kit)
	for kind: String in ["sewer", "utility", "metro"]:
		assert_gt(idx.find({"kind": "feature", "pg8a_kind": kind}).size(), 0, "the kit has %s features" % kind)
	for p in idx.find({"kind": "facade", "stem": cfg.zr_e_kit_elements["wall"], "age": 0.1}):
		assert_true(idx.age_ok(p, 0.1), "%s's age range holds 0.1" % p.piece_id)
	assert_eq(idx.find({"kind": "feature", "view": "cross_section"}).filter(
		func(p: NetrunKitPiece) -> bool: return idx.tag(p, "view") != "cross_section").size(), 0, "a tag query matches the tag")


## Whether placement `p`'s piece is a metro one (tags.pg8a_kind metro, or a room hosted in the metro).
func _is_metro(p: Dictionary) -> bool:
	var pc: NetrunKitPiece = kit.piece(String(p["piece_id"]))
	return pc != null and (pc.tags.has("pg8a_kind=metro") or pc.tags.has("host=metro"))


## Build note (S8): a metro box, platform or metro-hosted room only where the run's PG8a plan has a metro volume (the
## street's metro_lots > 0); with none, nothing metro is drawn, and the rooms that drew a metro variant take another.
func test_no_metro_without_a_rail_line() -> void:
	var with_rail: Array[Dictionary] = _case(11, null, 1)[0]
	var none: Array[Dictionary] = _case(11, null, -1)[0]
	assert_gt(none.size(), 0)
	var metro_here := 0
	for p in with_rail:
		metro_here += 1 if _is_metro(p) else 0
	var invented := PackedStringArray()
	for p in none:
		if _is_metro(p):
			invented.append("%s %s" % [p["piece_id"], p["ent"]])
	assert_eq(invented.size(), 0, "no metro piece without a metro volume: %s" % ", ".join(invented))
	var rooms_a := 0
	var rooms_b := 0
	for p in with_rail:
		rooms_a += 1 if String(p["group"]) == NetrunKitPlan.G_ROOM and not String(p["ent"]).ends_with("/figure") else 0
	for p in none:
		rooms_b += 1 if String(p["group"]) == NetrunKitPlan.G_ROOM and not String(p["ent"]).ends_with("/figure") else 0
	assert_gt(metro_here, 0, "a rail street draws its metro")
	assert_eq(rooms_b, rooms_a, "every room is still drawn without the metro")
	gut.p("metro placements with the rail line: %d, without: 0" % metro_here)
