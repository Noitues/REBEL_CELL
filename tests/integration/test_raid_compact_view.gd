extends GutTest
## RS1b art (designer A-188, "a tighter grid; handwave the ends"): the raid view draws a compact raid on its compact
## local graph. Each stop's ring sits on its compact lot (BCityMap.compact_lots), each leg walks the compact graph's
## street walk, and the two off-map ends (BCampaignRaid.route_ends) are paths from the end stops out to the free
## window's edge, with the HQ glyphs parked there. With compact off, the stops keep their real places and there are no
## ends. The setup is test_raid_compact's city raid (the rs1b_compact_raid fixture's route), in the real game scene.

const SCENE := "res://scenes/b/b_game.tscn"
const SEED := 2

var game: BGame = null
var _saved_rule: int = 0


func before_each() -> void:
	_saved_rule = TakeoverContent.shared().levers["routeRule"]
	TakeoverContent.shared().levers["routeRule"] = 1
	game = add_child_autofree(load(SCENE).instantiate())


func after_each() -> void:
	TakeoverContent.shared().levers["routeRule"] = _saved_rule
	BView.free_buried()


## test_raid_compact's city raid: tiers 1 and 2 on our row claimed, one operative stationed at tier 2, the raid begun;
## `compact` set on a private copy of the city config (the shipped resource is read-only).
func _city_raid(compact: bool) -> BCampaignSession:
	var g: BCampaignSession = BCampaignSession.new_campaign(SEED, null, null, BCitySource.maker())
	g.city.cfg = g.city.cfg.duplicate()
	g.city.cfg.raid_compact = compact
	g.move("op:%s" % g.cr.op_classes[0])
	g.move("op:%s" % g.cr.op_classes[1])
	g.move("start")
	var t2: Dictionary = {}
	for x in g.c.sites:
		if int(x["row"]) == g.c.our_row and (int(x["col"]) == 1 or int(x["col"]) == 2):
			x["state"] = "claimed"
			g.c.claim_seq += 1
			x["claimedAt"] = g.c.claim_seq
			x["assets"] = {}
			if int(x["col"]) == 2:
				t2 = x
	g.stn()
	g.c.stn_at[g.c.crew[0].id] = String(t2["id"])
	g.c.stn_launches[String(t2["id"])] = 1
	g.raid.begin_raid(g.K.lv(g.cr.heat_mark_levers[0]))
	return g


func _open(compact: bool) -> BRaidView:
	game.gs = _city_raid(compact)
	game.refresh()
	assert_true(game.view is BRaidView, "the raid view")
	return game.view as BRaidView


func test_the_stops_and_legs_lie_on_the_compact_graph() -> void:
	var v: BRaidView = _open(true)
	var sk: RaidLookSkin = v.look_skin()
	var stops: Array = v.gs.c.rctx["stops"]
	var lots: Dictionary = v.gs.city.compact_lots(stops, v.gs.city.our_row)
	assert_eq(lots.size(), stops.size(), "a compact raid")
	assert_eq(sk.compact_route()["lots"], lots, "the view reads the core's compact lots")
	assert_eq(sk.compact_route()["ends"], v.gs.raid.route_ends(), "and its off-map ends")
	var b: Dictionary = v.gs.raid.route_banner()
	var cells: Array[Rect2i] = []
	for s in sk.stop_layer.stops:
		var cell: Rect2i = sk.stop_cell(String(s["id"]), int(s["i"]) == int(b.get("stop", 1)) - 1)
		cells.append(cell)
		assert_true(cell.has_point(Vector2i(lots[String(s["id"])])), "stop %s's ring is on its compact lot" % s["id"])
	var w: Array = sk.compact_route()["walk"]
	var st: Array[Dictionary] = sk.stop_layer.stops
	for li in st.size() - 1:
		var leg: PackedVector2Array = sk._leg_lots(String(st[li]["id"]), String(st[li + 1]["id"]), cells[li], cells[li + 1])
		assert_gt(leg.size(), 1, "leg %d walks" % li)
		assert_lte(leg.size(), v.gs.city.cfg.raid_stop_spacing_lots + 1, "leg %d is at most the spacing cap long" % li)
		for p in leg:
			assert_true(w.has(Vector2i((p - Vector2(0.5, 0.5)).round())), "leg %d keeps to the compact walk" % li)


func test_the_hq_ends_park_on_the_window_edge_clear_of_the_reserved_rects() -> void:
	var v: BRaidView = _open(true)
	var sk: RaidLookSkin = v.look_skin()
	var ly: RaidStopMarksLayer = sk.stop_layer
	var look: RaidLook = RaidLook.shared()
	var inner: Rect2 = ly.board.grow(-look.edge_end_inset_px)
	var on: int = 0
	for s in ly.stops:
		on += 1 if bool(s["on"]) and (int(s["i"]) == 0 or bool(s["hq"])) else 0
	assert_eq(ly.ends.size(), on, "an end per end stop on the board")
	assert_gt(ly.reserved.size(), 0, "the reserved rects are laid (banner, crew stickers ...)")
	var chips: Array[Vector2] = ly.label_centres()
	var spots: Array[Dictionary] = ly.end_spots(chips)
	assert_eq(spots.size(), ly.ends.size(), "every end parks")
	for e in spots:
		var to: Vector2 = e["to"]
		var on_edge: bool = absf(to.x - inner.position.x) < 1.0 or absf(to.x - inner.end.x) < 1.0 \
			or absf(to.y - inner.position.y) < 1.0 or absf(to.y - inner.end.y) < 1.0
		assert_true(on_edge, "the %s glyph is parked on the window's inset edge (%s in %s)" % [e["kind"], to, inner])
		assert_true(ly.board.encloses(e["chip"]), "the %s chip is inside the window" % e["kind"])
		for r in ly.reserved:
			assert_false(r.intersects(e["chip"]), "the %s chip keeps clear of reserved %s" % [e["kind"], r])


func test_the_rings_keep_their_gap_and_the_chips_their_place() -> void:
	var v: BRaidView = _open(true)
	var ly: RaidStopMarksLayer = v.look_skin().stop_layer
	var look: RaidLook = RaidLook.shared()
	assert_true(ly.compact_rings, "a compact raid's rings")
	var rings: Array[Dictionary] = ly.pencil_rings()
	for i in rings.size():
		for j in range(i + 1, rings.size()):
			var d: Vector2 = Vector2(rings[j]["c"]) - Vector2(rings[i]["c"])
			if d.length() < 1.0:
				continue
			var u: Vector2 = d.normalized()
			var gap: float = d.length() - RaidStopMarksLayer.radial(rings[i], u) - RaidStopMarksLayer.radial(rings[j], -u)
			var at_min: bool = minf(Vector2(rings[j]["a"]).length(), Vector2(rings[j]["b"]).length()) <= look.stop_ring_min_px * 0.5 + 0.5 \
				or minf(Vector2(rings[i]["a"]).length(), Vector2(rings[i]["b"]).length()) <= look.stop_ring_min_px * 0.5 + 0.5
			assert_true(gap >= look.stop_ring_gap_px - 1.0 or at_min, "%s and %s keep the gap (%.1f px)" % [rings[i]["key"], rings[j]["key"], gap])
	var chips: Array[Vector2] = ly.label_centres()
	var rects: Array[Rect2] = []
	for i in ly.stops.size():
		var sz: Vector2 = ly.label_size(ly.stops[i])
		rects.append(Rect2(chips[i] - sz * 0.5, sz))
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			assert_false(rects[i].intersects(rects[j]), "stop chips %d and %d do not overlap" % [i, j])


## RS1b pass 3 (coordinator, after3 shot 02: "the hero ring is far too big"): at the plan step the stop fought's ring
## hugs its placement board (centred on the slot diamonds' box, holding it with the pad), keeps clear of the reserved
## rects, and the other stops' chips sit outside it.
func test_the_hero_ring_hugs_its_board_clear_of_the_reserved_rects() -> void:
	_open(true)
	game.gs.move("deploy")
	game.refresh()
	assert_true(game.view is BRaidView, "the raid view at the plan")
	var ly: RaidStopMarksLayer = (game.view as BRaidView).look_skin().stop_layer
	var look: RaidLook = RaidLook.shared()
	assert_true(ly.ring_clear.has_area(), "the board's slot box is laid")
	var hero: Dictionary = {}
	for rg in ly.pencil_rings():
		if bool(rg["cur"]):
			hero = rg
	assert_false(hero.is_empty(), "the stop fought has a ring")
	if hero.is_empty():
		return
	var c: Vector2 = hero["c"]
	assert_lt(c.distance_to(ly.ring_clear.get_center()), 1.0, "the ring is centred on the board")
	var edge_pad: float = GreasePencilMark.stroke_width(look.pencil_ring_hero) * 0.5 + look.pencil_ring_halo_px
	assert_false(RaidStopMarksLayer.ellipse_hits(c, hero["a"], hero["b"], edge_pad, ly.reserved), "the ring keeps clear of the reserved rects")
	var box: Rect2 = ly.ring_boxes()[String(hero["key"])]
	var cap: Rect2 = ly.ring_clear.grow(look.hero_ring_pad_px + edge_pad)
	assert_lt(box.get_area(), cap.get_area() * 4.0, "the ring hugs the board (%s round %s)" % [box, ly.ring_clear])
	var chips: Array[Vector2] = ly.label_centres()
	for i in ly.stops.size():
		var s: Dictionary = ly.stops[i]
		if String(s["state"]) == RaidStopMarks.CUR or not bool(s["on"]):
			continue
		var sz: Vector2 = ly.label_size(s)
		assert_false(Rect2(chips[i] - sz * 0.5, sz).intersects(box), "the %s chip sits outside the hero ring" % String(s["id"]))
	for e in ly.end_spots(chips):
		assert_false(Rect2(e["chip"]).intersects(box), "the %s end's chip sits outside the hero ring" % String(e["kind"]))


## RS1b pass 4 (coordinator, after4 shot 03: "at stop 2 the marks stay on the fallen C2"): the view's raided lot
## follows the stop being fought (BRaidView.target_lot was cached per raid, not per stop), so at stop 2 the board
## (its corp routes and entry badges, drawn at board.centers) and the stop fought's ring sit on stop 2's place.
func test_at_stop_2_the_board_and_hero_ring_sit_on_stop_2() -> void:
	_open(true)
	var g: BCampaignSession = game.gs
	var first_lot: Vector2 = (game.view as BRaidView).target_lot()
	for guard in 24:
		if g.c.screen == BCampaignState.SCREEN_BRIEF:
			g.move("deploy")
		elif g.c.screen == BCampaignState.SCREEN_RAID:
			var fresh: bool = g.c.rs != null and g.c.rs.d.get("result") == null
			if fresh and int(g.raid.route_banner().get("stop", 0)) == 2:
				break
			g.move("round" if fresh else "continue")
		else:
			break
	assert_eq(int(g.raid.route_banner().get("stop", 0)), 2, "the raid is at stop 2, its plan")
	game.refresh()
	var v: BRaidView = game.view as BRaidView
	var want: Vector2 = BRaidStage.target_lot(CityView3D.CONFIG, null, g.c, v.board.rs.grid)
	assert_eq(v.target_lot(), want, "the view's raided lot is stop 2's grid")
	assert_ne(v.target_lot(), first_lot, "not stop 1's")
	var ly: RaidStopMarksLayer = v.look_skin().stop_layer
	var cur: Dictionary = {}
	var fallen: Dictionary = {}
	for s in ly.stops:
		if String(s["state"]) == RaidStopMarks.CUR:
			cur = s
		elif int(s["i"]) == 0:
			fallen = s
	assert_false(cur.is_empty(), "stop 2 is the stop fought")
	if cur.is_empty() or fallen.is_empty():
		return
	assert_eq(int(cur["i"]), 1, "the stop fought is the second")
	var mid := Vector2.ZERO
	for p in v.board.centers:
		mid += p
	mid = v.board.position + mid / float(maxi(1, v.board.centers.size()))
	var at2: Vector2 = cur["anchor"]
	var at1: Vector2 = fallen["anchor"]
	assert_lt(mid.distance_to(at2), mid.distance_to(at1), "the board (routes, entry badges) sits at stop 2, not the fallen stop 1 (%s; %s vs %s)" % [mid, at2, at1])
	var hero: Dictionary = {}
	for rg in ly.pencil_rings():
		if bool(rg["cur"]):
			hero = rg
	assert_false(hero.is_empty(), "stop 2 has the hero ring")
	if not hero.is_empty():
		assert_lt(Vector2(hero["c"]).distance_to(at2), Vector2(hero["c"]).distance_to(at1), "the hero ring is on stop 2's board")


func test_compact_off_keeps_the_real_places_and_draws_no_ends() -> void:
	var v: BRaidView = _open(false)
	var sk: RaidLookSkin = v.look_skin()
	assert_true(sk.compact_route().is_empty(), "no compact graph")
	assert_eq(sk.stop_layer.ends.size(), 0, "no off-map ends")
	var b: Dictionary = v.gs.raid.route_banner()
	for s in sk.stop_layer.stops:
		var id: String = String(s["id"])
		var p: Dictionary = v.gs.city.place_at(0, v.gs.city.our_row) if id == RaidRoute.HQ else v.gs.city.site_place(id)
		assert_eq(sk.stop_cell(id, int(s["i"]) == int(b.get("stop", 1)) - 1), p["cell"] as Rect2i, "stop %s at its real place" % id)


func test_ray_to_edge() -> void:
	var r := Rect2(0.0, 0.0, 100.0, 50.0)
	assert_eq(RaidStopMarksLayer.ray_to_edge(Vector2(50.0, 25.0), Vector2.RIGHT, r), Vector2(100.0, 25.0))
	assert_eq(RaidStopMarksLayer.ray_to_edge(Vector2(50.0, 25.0), Vector2.UP, r), Vector2(50.0, 0.0))
	assert_true(RaidStopMarksLayer.ray_to_edge(Vector2(90.0, 25.0), Vector2(1.0, 1.0).normalized(), r).is_equal_approx(Vector2(100.0, 35.0)))
	assert_eq(RaidStopMarksLayer.ray_to_edge(Vector2(10.0, 10.0), Vector2.ZERO, r), Vector2(10.0, 10.0))
