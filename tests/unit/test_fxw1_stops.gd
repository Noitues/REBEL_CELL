extends GutTest
## FXW1: the resolver's no-number moments (TakeoverEvent.stops): a hit a seal / BULWARK stopped, a FIREWALL's cut, a charge counting
## down, a status expiring, a wedge's second firing. They are recorded beside the trace and never read by the rules: the trace and the
## end board are exactly as before (preview = result, seeded replays equal), and BFightPlay turns them into beats that land nothing.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const SEED := 7
const MAX_MOVES := 400
const KINDS: Array[String] = [TakeoverEvent.STOP_SEAL, TakeoverEvent.STOP_BULWARK, TakeoverEvent.STOP_FIREWALL, TakeoverEvent.STOP_TICK,
	TakeoverEvent.STOP_EXPIRE, TakeoverEvent.STOP_DOUBLE]


func _fight() -> TakeoverSession:
	var gs := TakeoverCampaign.new_campaign(SEED)
	for n in MAX_MOVES:
		if gs.c.screen == BCampaignState.SCREEN_FIGHT and gs.c.fight.outcome == "":
			return TakeoverSession.make(gs.c.fight.copy(), gs.K)
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m)["ok"]):
			break
	return null


func _ours(s: TakeoverState) -> int:
	for i in s.segs.size():
		if s.segs[i].is_ours():
			return i
	return -1


func _corp(s: TakeoverState) -> int:
	for i in s.segs.size():
		if not s.segs[i].is_ours():
			return i
	return -1


func _ctx(s: TakeoverState, C: TakeoverContent, ev: TakeoverEvent) -> TakeoverOpContext:
	var x := TakeoverOpContext.make(s, C)
	x.ev = ev
	return x


func test_a_hit_on_a_sealed_corp_wedge_records_a_seal_stop() -> void:
	var fs := _fight()
	assert_not_null(fs)
	var s: TakeoverState = fs.s.copy()
	var i: int = _corp(s)
	s.sealed.append(i)
	var ev := TakeoverEvent.new()
	assert_eq(TakeoverHit.hit0(s, i, 3, _ctx(s, fs.C, ev), ""), 0)
	assert_eq(ev.stops.size(), 1)
	assert_eq(ev.stops[0]["kind"], TakeoverEvent.STOP_SEAL)
	assert_eq(int(ev.stops[0]["seg"]), i)
	assert_eq(int(ev.stops[0]["at"]), 0, "no trace entry came before it")


func test_a_bulwark_that_eats_the_hit_records_a_bulwark_stop() -> void:
	var fs := _fight()
	var s: TakeoverState = fs.s.copy()
	var i: int = _ours(s)
	s.bulwark = 9
	var ev := TakeoverEvent.new()
	var hp: int = s.segs[i].hp
	TakeoverHit.hit0(s, i, 2, _ctx(s, fs.C, ev), TakeoverHit.SRC_PRO)
	assert_eq(s.segs[i].hp, hp, "the wedge took nothing")
	var kinds: Array = []
	for st in ev.stops:
		kinds.append(st["kind"])
	assert_true(kinds.has(TakeoverEvent.STOP_BULWARK), "the stop is recorded: %s" % [kinds])


func test_a_charge_counting_down_records_a_tick_and_a_status_expiring_an_expire() -> void:
	var fs := _fight()
	var s: TakeoverState = fs.s.copy()
	var i: int = _corp(s)
	s.charges.append({"i": i, "left": 5, "dmg": 1, "sp": 0, "k": TakeoverEffects.CHARGE_BOMB})
	var decay: String = ""
	var keys: Array = fs.C.statuses.keys()
	IdSort.sort_ids(keys)
	for k in keys:
		if (fs.C.statuses[k] as BStatusData).duration_rule == "decay":
			decay = String(k)
			break
	assert_ne(decay, "", "the content has a decaying status")
	var j: int = _ours(s)
	s.segs[j].st[decay] = 1
	var ev: TakeoverEvent = TakeoverResolver.resolve(s, fs.C)
	var tick: Dictionary = {}
	var expire: Dictionary = {}
	for st in ev.stops:
		if st["kind"] == TakeoverEvent.STOP_TICK:
			tick = st
		if st["kind"] == TakeoverEvent.STOP_EXPIRE and st["id"] == decay:
			expire = st
	assert_false(tick.is_empty(), "the bomb's tick is recorded")
	assert_eq(int(tick.get("amount", -1)), 4, "with the turns it has left")
	assert_eq(int(tick.get("seg", -1)), i)
	assert_false(expire.is_empty(), "the expiry is recorded")
	assert_eq(int(expire.get("seg", -1)), j)


func test_stops_leave_the_results_alone_and_replay() -> void:
	# the same fight resolved twice (a copy each) gives the same trace, stops and end board: stops are only recorded
	var fs := _fight()
	var turns: int = 0
	for t in 5:
		if fs.s.outcome != "":
			break
		var a: TakeoverState = fs.s.copy()
		var b: TakeoverState = fs.s.copy()
		var ea: TakeoverEvent = TakeoverResolver.resolve(a, fs.C)
		var eb: TakeoverEvent = TakeoverResolver.resolve(b, fs.C)
		assert_eq(ea.stops, eb.stops, "seeded: the same stops")
		assert_eq(ea.trace, eb.trace)
		assert_eq(TakeoverForecast.board_of(a), TakeoverForecast.board_of(b))
		for st in ea.stops:
			assert_true(KINDS.has(String(st["kind"])), "a known kind")
			assert_true(int(st["at"]) >= 0 and int(st["at"]) <= ea.trace.size(), "its place in the trace is inside it")
			assert_lt(int(st["seg"]), fs.s.segs.size())
		var fc: Dictionary = TakeoverForecast.of(fs.s.copy(), fs.C)
		assert_eq((fc["ev"] as TakeoverEvent).stops, ea.stops, "the forecast (preview) carries the same stops as the real END TURN")
		assert_true(fs.end_turn())
		turns += 1
	assert_gt(turns, 2)


func test_beats_carry_the_stops_and_land_nothing() -> void:
	var fs := _fight()
	var s: TakeoverState = fs.s.copy()
	var ev := TakeoverEvent.new()
	ev.stops.append({"at": 0, "step": 0, "kind": TakeoverEvent.STOP_SEAL, "seg": 1, "amount": 2, "id": ""})
	ev.stops.append({"at": 0, "step": 6, "kind": TakeoverEvent.STOP_TICK, "seg": 2, "amount": 3, "id": "bomb"})
	ev.stops.append({"at": 0, "step": 0, "kind": TakeoverEvent.STOP_DOUBLE, "seg": 3, "amount": 2, "id": ""})
	var beats: Array[Dictionary] = BFightPlay.beats_of(s, [], s.copy(), ev, fs.C)
	var kinds: Array = []
	for b in beats:
		kinds.append(b["kind"])
		assert_eq(int(b["k"]), -1, "a stop is not a traced entry")
		assert_false(b.has("at"), "its place is spent")
	assert_true(kinds.has(BFightPlay.K_STOP) and kinds.has(BFightPlay.K_TICK), "%s" % [kinds])
	var now: TakeoverState = s.copy()
	for b in beats:
		BFightPlay.land(now, b, [])
	assert_eq(TakeoverForecast.board_of(now), TakeoverForecast.board_of(s), "landing the stops changes nothing")
