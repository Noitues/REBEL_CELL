extends Node
## RAIDCHK (designer 3A, measure only): resolves the first raid of a campaign with four placement cases and prints one
## "RC {json}" line per run plus "RCH {json}" (what the player holds). Env: RC_SEED (int, or "jump" for the raid_incoming jump
## start), RC_CASE (a = nothing placed, b = the dealt pieces on the first legal cell, c = the sensible rule, d = the searched best).
## Tool only: it changes no rule, content or config (the jump start flips the shipped fight seam to takeover in this process
## because BJumpDriver's dev:win cannot pass a four-wedge fight, see the report).
const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const MAX_MOVES := 8000
const BUY_KEEP_PCT := 40  # rule c keeps this share of the credits unspent for later stops

var gs: BCampaignSession = null
var K: RaidContent = null


func _ready() -> void:
	var sd: String = OS.get_environment("RC_SEED") if OS.get_environment("RC_SEED") != "" else "1"
	var cs: String = OS.get_environment("RC_CASE") if OS.get_environment("RC_CASE") != "" else "a"
	if OS.get_environment("RC_FIGHT") == "takeover":
		FwSeamConfigData.shipped().netrun_fight = FwSeamConfigData.FIGHT_TAKEOVER
	if sd.begins_with("jump"):
		# the jump pilot (dev:win fights, Heat added across the first raid mark) on seed N ("jump" = the shipped seed 2)
		FwSeamConfigData.shipped().netrun_fight = FwSeamConfigData.FIGHT_TAKEOVER
		var jseed: int = int(sd.substr(4)) if sd.length() > 4 else int(BJumpDriver.SEEDS[BJumpDriver.RAID_INCOMING])
		var d := BJumpDriver.new()
		BJumpDriver.enable()
		d.gs = BCampaignSession.new_campaign(jseed, null, null, BCitySource.maker())
		var jn := 0
		while jn < BJumpDriver.MAX_MOVES and not d.is_state(BJumpDriver.RAID_INCOMING):
			var jm: String = d.next_move(BJumpDriver.RAID_INCOMING)
			if jm == "" or not bool(d.gs.move(jm)["ok"]):
				break
			jn += 1
		gs = d.gs
	else:
		gs = BCampaignSession.new_campaign(int(sd), null, null, BCitySource.maker())
		var n := 0
		while n < MAX_MOVES and not _at_brief() and gs.c.screen != BCampaignState.SCREEN_END:
			var m: String = Driver.next_move(gs)
			if m == "" or not bool(gs.move(m)["ok"]):
				break
			n += 1
	K = gs.RK
	var c: BCampaignState = gs.c
	if not _at_brief():
		print("RC ", JSON.stringify({"seed": sd, "case": cs, "err": "no raid reached", "screen": c.screen, "heat": c.heat, "result": c.result}))
		get_tree().quit()
		return
	var hq0: int = c.hq_hp
	var holds: Dictionary = {}
	var stops: Array = []
	var guard := 0
	while (c.screen == BCampaignState.SCREEN_BRIEF or c.screen == BCampaignState.SCREEN_RAID) and guard < 200:
		guard += 1
		if c.screen == BCampaignState.SCREEN_BRIEF:
			var brief: Dictionary = _brief(sd) if holds.is_empty() else {}
			var r: Dictionary = gs.move("deploy")
			if not bool(r["ok"]):
				stops.append({"err": "deploy refused", "r": r})
				break
			if holds.is_empty():
				holds = brief
				_holds(holds)
				print("RCH ", JSON.stringify(holds))
			continue
		var s: BRaidState = c.rs
		if s.d.get("result") != null:
			stops.append(_stop_line(s))
			gs.move("continue")
			continue
		gs.move("undo")  # sets the campaign levers on the raid state (no-op: nothing to undo)
		_plan(cs, s)
		if OS.get_environment("RC_DEBUG") != "":
			print("RCD plan core ", s.d["core"], " credits ", s.d["credits"], " wpns ", (s.d["wpns"] as Array).map(func(w: Dictionary) -> Array: return [w["k"], w.get("hold"), w.get("sock")]), " dev ", (s.d["dev"] as Array).map(func(d: Dictionary) -> Array: return [d["k"], d.get("cell")]))
		var rr: Dictionary = gs.move("round")
		if OS.get_environment("RC_DEBUG") != "" and c.rev != null:
			print("RCD ev kills ", c.rev.get("kills"), " breaches ", c.rev.get("breaches"), " coreTo ", c.rev.get("coreTo"), " devs ", str(c.rev.get("devs")).substr(0, 200))
		if not bool(rr["ok"]):
			stops.append({"err": "round refused", "r": rr})
			break
	var out: Dictionary = {"seed": sd, "case": cs, "hq_before": hq0, "hq_after": c.hq_hp, "screen": c.screen, "result": c.result, "end_kind": c.end_kind, "stops": stops}
	if c.screen == BCampaignState.SCREEN_AFTER:
		var a: Dictionary = c.after
		out["aftermath"] = {"dist": a.get("dist"), "grade": a.get("grade"), "hqDmg": a.get("hqDmg"), "dh": a.get("dh"), "taken": a.get("taken"), "sitesLost": a.get("sitesLost"), "hqAfter": a.get("hqAfter"), "reached": a.get("reached"), "killed": a.get("killed"), "leaked": a.get("leaked")}
		out["hq_after_report"] = c.hq_hp
		gs.move("relic:skip")
		var rc: Dictionary = gs.move("continue")
		out["continue_ok"] = bool(rc["ok"])
		out["screen2"] = c.screen
		out["result2"] = c.result
		out["end_kind2"] = c.end_kind
		out["hq2"] = c.hq_hp
	out["holds"] = holds
	print("RC ", JSON.stringify(out))
	get_tree().quit()


func _at_brief() -> bool:
	return gs.c.screen == BCampaignState.SCREEN_BRIEF and not gs.c.rctx.is_empty()


func _stop_line(s: BRaidState) -> Dictionary:
	var r: Dictionary = s.d["result"]
	return {"outcome": r.get("outcome"), "units": r.get("units"), "killed": r.get("killed"), "leaked": r.get("leaked"), "core": r.get("core"), "coreMax": r.get("coreMax"), "rounds": r.get("rounds"), "fight": r.get("fight")}


func _brief(sd: String) -> Dictionary:
	var c: BCampaignState = gs.c
	return {"seed": sd, "heat": c.heat, "credits": c.credits, "hq": c.hq_hp, "raid": c.rctx.get("name"), "stops": c.rctx.get("stops"), "slots": c.rctx.get("slots"), "claimed": gs.claimed_ids(), "crew": c.crew.map(func(o: BOperativeState) -> Array: return [o.id, o.cls, o.lv, c.station_of(o.id)])}


## What the raid on screen holds right after the first deploy (into `h`).
func _holds(h: Dictionary) -> void:
	var s: BRaidState = gs.c.rs
	h["core"] = s.d["core"]
	h["raid_credits"] = s.d["credits"]
	h["ops"] = (s.d["ops"] as Array).map(func(o: Dictionary) -> Array: return [o["cs"], o["cls"], o.get("spot"), o.get("bot", false), RaidActs.make(s, K).slots(o)])
	h["wpns"] = (s.d["wpns"] as Array).map(func(w: Dictionary) -> Array: return [w["k"], w["st"], w.get("hold")])
	h["dinv"] = (s.d["dinv"] as Array).map(func(d: Dictionary) -> String: return String(d["k"]))
	h["shop"] = (s.d["shop"] as Array).map(func(k: Variant) -> Array: return [k, RaidRolls.weapon_cost(s, K, String(k)) if k != null else 0])
	h["dshop"] = (s.d["dshop"] as Array).map(func(k: Variant) -> Array: return [k, RaidRolls.device_cost(s, K, String(k)) if k != null else 0])
	h["waves"] = (s.d["waves"] as Array).map(func(w: Array) -> int: return w.size())
	h["wave_kinds"] = _kinds(s)
	h["turrets"] = s.d.get("turrets")
	h["lanes"] = s.d.get("lanes")
	h["why"] = s.d.get("why")
	h["hp_pct"] = s.d.get("hpPct")
	h["fight"] = s.d.get("fight")
	h["doctrine"] = s.d.get("doctrine")
	h["grid_cells"] = s.grid.cells.size()
	h["paths"] = s.grid.paths.size()
	h["dock_on"] = RaidDock.on(s)
	h["dock_radius"] = s.lv.dock_radius
	h["slot_rule"] = s.lv.slot_rule
	h["dock_max"] = s.lv.dock_max
	h["armory"] = s.lv.armory


func _kinds(s: BRaidState) -> Dictionary:
	var t: Dictionary = {}
	for w in s.d["waves"]:
		for u in w:
			t[String(u["k"])] = int(t.get(String(u["k"]), 0)) + 1
	return t


# ---------------------------------------------------------------- the placement cases (each plans one round of state s)

func _plan(cs: String, s: BRaidState) -> void:
	_take_offers(s)
	match cs:
		"a":
			pass
		"b":
			_place_first_legal(s)
		"c":
			_rule_c(s)
		"d":
			_rule_c(s)
			_search_d(s)


## A level-up talent offer blocks every other move: take the first sticker offered (skip when the move is refused).
func _take_offers(s: BRaidState) -> void:
	for o in s.d["ops"]:
		var g := 0
		while not (o.get("offers", []) as Array).is_empty() and g < 6:
			g += 1
			if not _mv(s, "talent", "%d@0" % int(o["id"])):
				_mv(s, "talent", "%d@skip" % int(o["id"]))


func _mv(s: BRaidState, a: String, b: String) -> bool:
	return bool(gs.move("%s:%s" % [a, b])["ok"])


func _fielded(s: BRaidState) -> Array:
	var o: Array = RaidActs.make(s, K).fielded()
	o.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["id"]) < int(y["id"]))
	return o


## b: every held weapon on its first legal socket, every device in hand on the first legal cell (ascending ids, no thought).
func _place_first_legal(s: BRaidState) -> void:
	for o in _fielded(s):
		for w in RaidActs.make(s, K).in_hand(o):
			if w.get("sock") != null:
				continue
			for c in RaidDock.sockets_of(s, o):
				if RaidDock.why_dock(s, K, int(w["id"]), int(c)).is_empty():
					_mv(s, "dock", "%d@%d" % [int(w["id"]), int(c)])
					break
	for d in (s.d["dinv"] as Array).duplicate():
		for cl in s.grid.cells:
			if RaidPlacement.why_dev(s, K, int(d["id"]), cl.id) == null:
				_mv(s, "dplace", "%d@%d" % [int(d["id"]), cl.id])
				break


## The busy-ness of a road cell: how many paths pass it; ties toward the corp's side of the street (a low index).
func _paths_n(cl: RaidGrid.Cell) -> int:
	return cl.paths.size()


## c (a careful first-time player with what they hold): rule text in the report.
##  1 buy: a free weapon slot takes the dearest shop weapon that leaves BUY_KEEP_PCT of the credits, a full one is traded up to a dearer shop weapon; every attack / slow / block
##    device on offer is bought while credits stay above that floor;
##  2 dock every held weapon on the busiest socket (most paths through it) of its operative, nearest the beacon first;
##  3 put every device in hand on the busiest legal road cell nearest the safehouse (road devices) or on the legal cell beside
##    the road nearest the docked weapons (support devices).
func _rule_c(s: BRaidState) -> void:
	var floor_c: int = int(s.d["credits"]) * BUY_KEEP_PCT / 100
	var A := RaidActs.make(s, K)
	for o in _fielded(s):
		while A.held(o).size() < A.slots(o):
			var best: int = -1
			var best_cost: int = -1
			for i in (s.d["shop"] as Array).size():
				var k: Variant = s.d["shop"][i]
				if k == null:
					continue
				var cost: int = RaidRolls.weapon_cost(s, K, String(k))
				if int(s.d["credits"]) - cost >= floor_c and cost > best_cost and RaidPlan.why_buy(s, K, i).is_empty():
					best = i
					best_cost = cost
			if best < 0:
				break
			var before: int = (s.d["wpns"] as Array).size()
			_mv(s, "buy", str(best))
			var wid: int = int((s.d["wpns"] as Array)[-1]["id"])
			_mv(s, "equip", "%d:%d" % [wid, int(o["id"])])
			if A.held(o).size() >= A.slots(o) or before == (s.d["wpns"] as Array).size():
				break
	# a held weapon is traded up: the dearest shop weapon that costs more than the dearest weapon the operative holds
	for o in _fielded(s):
		var held_cost: int = 0
		for w in A.held(o):
			held_cost = maxi(held_cost, RaidRolls.weapon_cost(s, K, String(w["k"])))
		var bi: int = -1
		var bc: int = held_cost
		for i in (s.d["shop"] as Array).size():
			var sk: Variant = s.d["shop"][i]
			if sk == null or not RaidPlan.why_buy(s, K, i).is_empty():
				continue
			var cst: int = RaidRolls.weapon_cost(s, K, String(sk))
			if cst > bc and int(s.d["credits"]) - cst >= floor_c:
				bi = i
				bc = cst
		if bi >= 0 and held_cost > 0:
			_mv(s, "buy", str(bi))
			_mv(s, "equip", "%d:%d" % [int((s.d["wpns"] as Array)[-1]["id"]), int(o["id"])])
	for i in (s.d["dshop"] as Array).size():
		var dk: Variant = s.d["dshop"][i]
		if dk == null:
			continue
		var roles: PackedStringArray = (K.devices[String(dk)] as BDeviceData).roles
		var useful: bool = roles.has("BOMBARD") or roles.has("SLOW") or roles.has("BLOCK") or roles.has("SNIPE")
		if useful and int(s.d["credits"]) - RaidRolls.device_cost(s, K, String(dk)) >= floor_c:
			_mv(s, "dbuy", str(i))
	_dock_busiest(s)
	_devices_rule(s)


func _dock_busiest(s: BRaidState) -> void:
	var A := RaidActs.make(s, K)
	for o in _fielded(s):
		for w in A.in_hand(o):
			if w.get("sock") != null:
				continue
			var cand: Array = []
			for c in RaidDock.sockets_of(s, o):
				if RaidDock.why_dock(s, K, int(w["id"]), int(c)).is_empty():
					cand.append(int(c))
			cand.sort_custom(func(a: int, b: int) -> bool:
				var pa: int = _paths_n(s.grid.cells[a])
				var pb: int = _paths_n(s.grid.cells[b])
				if pa != pb:
					return pa > pb
				var da: int = s.grid.cheb(a, int(o["spot"]))
				var db: int = s.grid.cheb(b, int(o["spot"]))
				return da < db or (da == db and a < b))
			if not cand.is_empty():
				_mv(s, "dock", "%d@%d" % [int(w["id"]), int(cand[0])])


func _devices_rule(s: BRaidState) -> void:
	var docked: Array = []
	for w in s.d["wpns"]:
		if w.get("sock") != null:
			docked.append(int(w["sock"]))
	var hq: int = s.grid.hq
	for d in (s.d["dinv"] as Array).duplicate():
		var on_road: bool = K.device_on_road(String(d["k"]))
		var cand: Array = []
		for cl in s.grid.cells:
			if RaidPlacement.why_dev(s, K, int(d["id"]), cl.id) == null:
				cand.append(cl.id)
		cand.sort_custom(func(a: int, b: int) -> bool:
			if on_road:
				var pa: int = _paths_n(s.grid.cells[a])
				var pb: int = _paths_n(s.grid.cells[b])
				if pa != pb:
					return pa > pb
				var da: int = s.grid.cheb(a, hq)
				var db: int = s.grid.cheb(b, hq)
				return da < db or (da == db and a < b)
			var ma: int = _near(s, a, docked)
			var mb: int = _near(s, b, docked)
			return ma < mb or (ma == mb and a < b))
		if not cand.is_empty():
			_mv(s, "dplace", "%d@%d" % [int(d["id"]), int(cand[0])])


func _near(s: BRaidState, c: int, cells: Array) -> int:
	var m: int = 99
	for x in cells:
		m = mini(m, s.grid.cheb(c, int(x)))
	return m


# ---------------------------------------------------------------- d: a small search around the rule

## Objective of the planned state on a copy: play this stop out with the rule re-applied each round; fewer leaked, then more kills.
func _value(s: BRaidState) -> int:
	var t: BRaidState = s.clone()
	var guard := 0
	while t.d.get("result") == null and guard < 40:
		guard += 1
		if guard > 1:
			_rule_on(t)
		if RaidRoundResolver.resolve(t, K) == null:
			break
	var r: Variant = t.d.get("result")
	if r == null:
		return -1000000
	return -int(r["leaked"]) * 1000 + int(r["killed"]) * 10 + int(r["core"])


func _rule_on(t: BRaidState) -> void:
	# the rule's docking on a copy (no purchases): used for the later rounds of a simulated stop
	var A := RaidActs.make(t, K)
	for o in A.fielded():
		for w in A.in_hand(o):
			if w.get("sock") != null:
				continue
			var cand: Array = []
			for c in RaidDock.sockets_of(t, o):
				if RaidDock.why_dock(t, K, int(w["id"]), int(c)).is_empty():
					cand.append(int(c))
			if not cand.is_empty():
				IdSort.sort_ids(cand)
				RaidDock.dock(t, K, int(w["id"]), int(cand[0]))


## The best cell (or socket) for a piece just bought on copy `t`: tries every legal one; returns [value, cell] ([-big, -1] = none).
func _best_cell(t: BRaidState, kind: String, id: int) -> Array:
	var cells: Array = []
	if kind == "dock":
		var w: Dictionary = RaidDock._w(t, id)
		var o: Variant = RaidDock._o(t, w.get("hold"))
		cells = RaidDock.sockets_of(t, o) if o != null else []
	else:
		for cl in t.grid.cells:
			cells.append(cl.id)
	var bv: int = -1000000000
	var bc: int = -1
	for c in cells:
		var u: BRaidState = t.clone()
		var ok: bool = false
		if kind == "dock":
			ok = RaidDock.why_dock(u, K, id, int(c)).is_empty() and bool(RaidDock.dock(u, K, id, int(c)).get("ok", false))
		else:
			ok = RaidPlacement.why_dev(u, K, id, int(c)) == null and RaidPlacement.place_dev(u, K, id, int(c))
		if ok:
			var v: int = _value(u)
			if v > bv:
				bv = v
				bc = int(c)
	return [bv, bc]


## d, buys: each shop weapon swapped into each fielded operative (docked on its best socket) and each device on offer (on its
## best cell), one at a time while the stop's value improves.
func _search_buys(s: BRaidState, best: int) -> int:
	var rounds_n := 0
	while rounds_n < 6:
		rounds_n += 1
		var pick: Dictionary = {}
		var pv: int = best
		for i in (s.d["shop"] as Array).size():
			if s.d["shop"][i] == null or not RaidPlan.why_buy(s, K, i).is_empty():
				continue
			for o in _fielded(s):
				var t: BRaidState = s.clone()
				if not bool(RaidPlan.buy(t, K, i).get("ok", false)):
					continue
				var wid: int = int((t.d["wpns"] as Array)[-1]["id"])
				if not bool(RaidPlan.equip(t, K, wid, int(o["id"])).get("ok", false)):
					continue
				var bc: Array = _best_cell(t, "dock", wid)
				if int(bc[0]) > pv:
					pv = int(bc[0])
					pick = {"k": "w", "i": i, "o": int(o["id"]), "c": int(bc[1])}
		for i in (s.d["dshop"] as Array).size():
			if s.d["dshop"][i] == null or not RaidPlan.why_dbuy(s, K, i).is_empty():
				continue
			var t2: BRaidState = s.clone()
			if not bool(RaidPlan.buy_dev(t2, K, i).get("ok", false)):
				continue
			var did: int = int((t2.d["dinv"] as Array)[-1]["id"])
			var bc2: Array = _best_cell(t2, "dplace", did)
			if int(bc2[0]) > pv:
				pv = int(bc2[0])
				pick = {"k": "d", "i": i, "c": int(bc2[1])}
		if pick.is_empty():
			break
		if String(pick["k"]) == "w":
			_mv(s, "buy", str(pick["i"]))
			var wid2: int = int((s.d["wpns"] as Array)[-1]["id"])
			_mv(s, "equip", "%d:%d" % [wid2, int(pick["o"])])
			_mv(s, "dock", "%d@%d" % [wid2, int(pick["c"])])
		else:
			_mv(s, "dbuy", str(pick["i"]))
			var did2: int = int((s.d["dinv"] as Array)[-1]["id"])
			_mv(s, "dplace", "%d@%d" % [did2, int(pick["c"])])
		best = pv
	return best


func _search_d(s: BRaidState) -> void:
	var best: int = _value(s)
	best = _search_buys(s, best)
	var pass_n := 0
	while pass_n < 3:
		pass_n += 1
		var improved := false
		var pieces: Array = []
		for w in s.d["wpns"]:
			if w.get("sock") != null:
				pieces.append(["dock", int(w["id"])])
		for d in s.d["dev"]:
			pieces.append(["dplace", int(d["id"])])
		for p in pieces:
			var cur_best: int = best
			var pick: int = -1
			var cells: Array = []
			if p[0] == "dock":
				var w: Dictionary = RaidDock._w(s, int(p[1]))
				var o: Variant = RaidDock._o(s, w.get("hold"))
				cells = RaidDock.sockets_of(s, o)
			else:
				for cl in s.grid.cells:
					cells.append(cl.id)
			for c in cells:
				var t: BRaidState = s.clone()
				var ok: bool = false
				if p[0] == "dock":
					ok = RaidDock.why_dock(t, K, int(p[1]), int(c)).is_empty() and bool(RaidDock.dock(t, K, int(p[1]), int(c)).get("ok", false))
				else:
					ok = RaidPlacement.why_dev(t, K, int(p[1]), int(c)) == null and RaidPlacement.place_dev(t, K, int(p[1]), int(c))
				if not ok:
					continue
				var v: int = _value(t)
				if v > cur_best:
					cur_best = v
					pick = int(c)
			if pick >= 0:
				_mv(s, str(p[0]), "%d@%d" % [int(p[1]), pick])
				best = cur_best
				improved = true
		if not improved:
			break
