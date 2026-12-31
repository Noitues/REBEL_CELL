extends GutTest
## RS1b (designer A-187 / A-188, 2026-11-17: "raid stops are far too far apart", the ends are off-map): a city-mode
## route's stop boards lie on a compact local graph (BCityMap.compact_lots, spaced by `raid_stop_spacing_lots`); compact
## off = the real doors bit for bit; the two off-map ends (route_ends) point toward the real HQs; a compact raid plays to
## its end with stations, falls and HQ damage as before. Numbers come from the config, never from the test.

const SEEDS: Array[int] = [1, 2, 3]

var _saved_rule: int = 0


func before_each() -> void:
	_saved_rule = TakeoverContent.shared().levers["routeRule"]
	TakeoverContent.shared().levers["routeRule"] = 1


func after_each() -> void:
	TakeoverContent.shared().levers["routeRule"] = _saved_rule


## A city-mode campaign with the sites of tiers 1 and 2 on our row claimed (target: tier 2, one operative stationed and
## one launch there), the config's compact lever set to `compact` (a private copy: the shipped resource is read-only).
func _city_raid(seed: int, compact: bool) -> BCampaignSession:
	var g: BCampaignSession = BCampaignSession.new_campaign(seed, null, null, BCitySource.maker())
	assert_true(g.city != null, "city mode on seed %d" % seed)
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
	return g


func _begin(g: BCampaignSession) -> void:
	g.raid.begin_raid(g.K.lv(g.cr.heat_mark_levers[0]))


func _cheb(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


func test_compact_off_keeps_the_real_doors() -> void:
	for seed in SEEDS:
		var g: BCampaignSession = _city_raid(seed, false)
		_begin(g)
		var stops: Array = g.c.rctx["stops"]
		assert_gt(stops.size(), 1, "seed %d: a routed raid" % seed)
		assert_true(g.city.compact_lots(stops, g.city.our_row).is_empty(), "no compact lots")
		assert_true(g.raid.route_ends().is_empty(), "no ends")
		for i in stops.size():
			var gs: Dictionary = g.raid._stop_gspecs[String(stops[i])] as Dictionary
			var rt: Dictionary = g.raid.site_route(g.c.rctx["thr"], {"id": String(stops[i]), "why": "route", "n": 0})
			var cut: Dictionary = g.city.raid_layout(rt, int(rt["lanes"]), g.RK.cfg.grid_w, g.RK.cfg.grid_h, g.RK.cfg)
			assert_eq(gs["city"], cut["city"], "seed %d stop %d: cut at the real door" % [seed, i])


func test_stops_lie_the_configured_steps_apart_on_the_real_walk() -> void:
	for seed in SEEDS:
		var g: BCampaignSession = _city_raid(seed, true)
		_begin(g)
		var stops: Array = g.c.rctx["stops"]
		var lots: Dictionary = g.city.compact_lots(stops, g.city.our_row)
		assert_eq(lots.size(), stops.size(), "seed %d: every stop has a lot" % seed)
		var sp: int = g.city.cfg.raid_stop_spacing_lots
		var tp: Dictionary = g.city.site_place(String(stops[0]))
		var home: Dictionary = g.city.place_at(0, g.city.our_row)
		var walk: Array[Vector2i] = g.city.walk(int(tp["key"]), int(home["key"]))
		assert_eq(lots[String(stops[0])], tp["door"], "the target stays at its real door")
		var steps: Array[int] = g.city.compact_steps(stops, walk)
		assert_eq(steps[0], 0)
		for i in stops.size():
			var l: Vector2i = lots[String(stops[i])]
			assert_eq(l, walk[steps[i]], "seed %d stop %d: step %d of the real street walk" % [seed, i, steps[i]])
			assert_true(g.city._is_street(l), "a real street lot")
			if i > 0:
				var gap: int = steps[i] - steps[i - 1]
				assert_true(gap <= sp, "consecutive stops at most the spacing apart")
				assert_true(gap >= 1 or steps[i] == walk.size() - 1, "in walk order, distinct unless the walk ends")
				assert_true(_cheb(lots[String(stops[i - 1])], l) <= sp, "and no farther apart on the plan")
		assert_eq(g.city.compact_lots(stops, g.city.our_row), lots, "deterministic: the same city gives the same lots")
		# each board is cut at its compact lot: the stop's lot lies inside its window
		for i in stops.size():
			var cty: Dictionary = (g.raid._stop_gspecs[String(stops[i])] as Dictionary)["city"]
			var o: Array = cty["origin"]
			var span: int = int(cty["cell_lots"])
			var l2: Vector2i = lots[String(stops[i])]
			assert_true(l2.x >= int(o[0]) and l2.x < int(o[0]) + g.RK.cfg.grid_w * span and l2.y >= int(o[1]) and l2.y < int(o[1]) + g.RK.cfg.grid_h * span, "stop %d's board is cut round its compact lot" % i)


func test_the_ends_point_toward_the_real_hqs() -> void:
	for seed in SEEDS:
		var g: BCampaignSession = _city_raid(seed, true)
		_begin(g)
		var stops: Array = g.c.rctx["stops"]
		var e: Dictionary = g.raid.route_ends()
		assert_false(e.is_empty(), "seed %d: ends exposed" % seed)
		var lots: Dictionary = g.city.compact_lots(stops, g.city.our_row)
		assert_eq(e["corp"]["lot"], lots[String(stops[0])], "the corp edge is the first stop's lot")
		assert_eq(e["home"]["lot"], lots[String(stops[-1])], "the home edge is the last stop's lot (the mini HQ)")
		var want_c: Vector2 = Vector2(g.city.corp_rect.position) + Vector2(g.city.corp_rect.size) * 0.5 - (Vector2(e["corp"]["lot"]) + Vector2(0.5, 0.5))
		var want_h: Vector2 = Vector2(g.city.home_rect.position) + Vector2(g.city.home_rect.size) * 0.5 - (Vector2(e["home"]["lot"]) + Vector2(0.5, 0.5))
		assert_true((e["corp"]["dir"] as Vector2).is_equal_approx(want_c.normalized()), "corp dir toward the real corp HQ")
		assert_true((e["home"]["dir"] as Vector2).is_equal_approx(want_h.normalized()), "home dir toward our real HQ")
		assert_gt((e["corp"]["dir"] as Vector2).dot(want_c.normalized()), 0.99)
		assert_eq(e, g.raid.route_ends(), "read-only: the same twice")


## Plays the raid to its end: stops fall, the route moves on, HQ damage is what the rules say (as test_raid_route).
func test_a_compact_raid_plays_to_the_end() -> void:
	for seed in SEEDS:
		var g: BCampaignSession = _city_raid(seed, true)
		_begin(g)
		var hq0: int = g.c.hq_hp
		assert_true(bool(g.move("evac:%d" % g.c.crew[0].id)["ok"]), "the target's operative evacuates")
		assert_eq(int(g.c.rctx["stopIdx"]), 1, "the raid moved on")
		var guard: int = 0
		while g.c.screen != BCampaignState.SCREEN_AFTER and guard < 12:
			guard += 1
			if g.c.screen == BCampaignState.SCREEN_BRIEF:
				assert_true(bool(g.move("deploy")["ok"]), "deploy")
			elif g.c.screen == BCampaignState.SCREEN_RAID:
				if g.c.rs != null and g.c.rs.d.get("result") == null:
					assert_true(bool(g.move("round")["ok"]), "round")
				else:
					assert_true(bool(g.move("continue")["ok"]), "continue")
			else:
				break
		assert_eq(g.c.screen, BCampaignState.SCREEN_AFTER, "seed %d: the raid ended" % seed)
		var rec: Dictionary = g.c.after
		assert_true((rec["fell"] as Array).size() >= 1, "the evacuated target fell")
		assert_eq(g.c.hq_hp, clampi(hq0 - int(rec["hqDmg"]), 0, g.c.hq_max), "HQ damage applied as the rules say")
		if not bool(rec["reached"]):
			assert_eq(int(rec["hqDmg"]), 0, "a route that ended at a site never touches HQ")


func test_the_compact_raid_replays_from_the_seed() -> void:
	var a: BCampaignSession = _city_raid(2, true)
	_begin(a)
	var b: BCampaignSession = _city_raid(2, true)
	_begin(b)
	for id in a.raid._stop_gspecs:
		assert_eq(JSON.stringify((a.raid._stop_gspecs[id] as Dictionary)["layout"]), JSON.stringify((b.raid._stop_gspecs[id] as Dictionary)["layout"]), "stop %s: same seed, same layout" % id)
		assert_eq((a.raid._stop_gspecs[id] as Dictionary)["city"], (b.raid._stop_gspecs[id] as Dictionary)["city"])
