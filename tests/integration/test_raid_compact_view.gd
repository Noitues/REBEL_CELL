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


func test_the_hq_ends_run_out_to_the_window_edge() -> void:
	var v: BRaidView = _open(true)
	var sk: RaidLookSkin = v.look_skin()
	var look: RaidLook = RaidLook.shared()
	var inner: Rect2 = v.free_rect().grow(-look.edge_end_inset_px)
	var ends: Array[Dictionary] = sk.stop_layer.ends
	var on: int = 0
	for s in sk.stop_layer.stops:
		on += 1 if bool(s["on"]) and (int(s["i"]) == 0 or bool(s["hq"])) else 0
	assert_eq(ends.size(), on, "an end per end stop on the board")
	var seam: CityStopSeam = v.city_stops()
	var want: Dictionary = v.gs.raid.route_ends()
	for e in ends:
		var to: Vector2 = e["to"]
		var on_edge: bool = absf(to.x - inner.position.x) < 1.0 or absf(to.x - inner.end.x) < 1.0 \
			or absf(to.y - inner.position.y) < 1.0 or absf(to.y - inner.end.y) < 1.0
		assert_true(on_edge, "the %s glyph is parked on the window's inset edge (%s in %s)" % [e["kind"], to, inner])
		var lot: Vector2 = Vector2(want[e["kind"]]["lot"])
		var q: PackedVector2Array = seam.route(PackedVector2Array([lot, lot + Vector2(want[e["kind"]]["dir"]) * look.edge_end_probe_lots]))
		var d: Vector2 = (to - Vector2(e["from"])).normalized()
		assert_gt(d.dot((q[1] - q[0]).normalized()), 0.99, "the %s path leaves toward the real HQ" % e["kind"])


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
