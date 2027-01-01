extends GutTest
## S8a view API on TakeoverSession (art A-119 / B-091): target_why is empty exactly where can_target holds and names
## the first failing check; preview_targets starts with the picked target and lists a selector's segments in the
## selector's order; both leave the fight untouched. Fights come from a seeded campaign played by the flow driver.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const SEED := 7
const MAX_MOVES := 400


func _fight_states() -> Array[TakeoverSession]:
	var gs := TakeoverCampaign.new_campaign(SEED)
	var out: Array[TakeoverSession] = []
	for n in MAX_MOVES:
		if gs.c.screen == BCampaignState.SCREEN_FIGHT and gs.c.fight.outcome == "":
			out.append(TakeoverSession.make(gs.c.fight.copy(), gs.K))
			if out.size() >= 12:
				break
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m)["ok"]):
			break
	return out


func test_target_why_matches_can_target_everywhere() -> void:
	var fights := _fight_states()
	assert_gt(fights.size(), 3, "the seeded campaign reaches fights")
	var checked: int = 0
	var codes: Dictionary = {}
	for fs in fights:
		var before: Dictionary = TakeoverForecast.board_of(fs.s)
		for card in fs.s.deck.hand:
			var d: BCardData = fs.C.card(card.k)
			for i in fs.s.segs.size():
				var w: Dictionary = fs.target_why(card, i)
				if TakeoverSession.TARGETED.has(d.target):
					assert_eq(w.is_empty(), fs.can_target(card, i), "%s at %d: %s" % [card.k, i, w])
					checked += 1
					if not w.is_empty():
						codes[w["code"]] = true
						# not_ours is silent by ruling (CO2-b6 / A-210 "no hand-holding": the slashed loop already says no).
						if String(w["code"]) != TakeoverSession.TW_NOT_OURS:
							assert_ne(BWords.why(w), "", "every code has words")
				else:
					assert_eq(String(w.get("code", "")), TakeoverSession.TW_UNTARGETED)
		assert_eq(TakeoverForecast.board_of(fs.s), before, "target_why leaves the fight untouched")
	assert_gt(checked, 50)
	assert_true(codes.has(TakeoverSession.TW_NOT_CORP) or codes.has(TakeoverSession.TW_NOT_OURS), "refusals seen: %s" % [codes])


func test_preview_targets_order_and_purity() -> void:
	var fights := _fight_states()
	var seen: int = 0
	for fs in fights:
		var before: Dictionary = TakeoverForecast.board_of(fs.s)
		for card in fs.s.deck.hand:
			var d: BCardData = fs.C.card(card.k)
			if not TakeoverSession.TARGETED.has(d.target):
				continue
			for i in fs.s.segs.size():
				var p: Array = fs.preview_targets(card, i)
				if not fs.can_target(card, i):
					assert_eq(p, [], "no preview where it cannot aim")
					continue
				seen += 1
				assert_false(p.is_empty())
				var uniq: Dictionary = {}
				for j in p:
					uniq[j] = true
				assert_eq(uniq.size(), p.size(), "no segment twice")
		assert_eq(TakeoverForecast.board_of(fs.s), before, "preview leaves the fight untouched")
	assert_gt(seen, 10)


func test_preview_of_worm_is_target_then_its_corp_neighbours() -> void:
	var fs: TakeoverSession = _fight_states()[0]
	var worm: String = ""
	var keys: Array = fs.C.cards.keys()
	IdSort.sort_ids(keys)
	for k in keys:
		for op in (fs.C.card(k).ops.get("base", []) as Array):
			if String(op.get("sel", "")) == "target_and_corp_nb":
				worm = k
				break
		if worm != "":
			break
	assert_ne(worm, "", "a card with the WORM selector exists")
	var card := TakeoverCardState.new()
	card.k = worm
	var x := TakeoverOpContext.make(fs.s, fs.C)
	var aimed: int = 0
	for i in fs.s.segs.size():
		if not fs.can_target(card, i):
			continue
		aimed += 1
		x.target = i
		var want: Array = TakeoverEffects.select({"sel": "target_and_corp_nb"}, x)
		assert_eq(fs.preview_targets(card, i), want, "segment %d" % i)
		assert_eq(want[0], i, "the picked target is number 1")
	assert_gt(aimed, 0)
