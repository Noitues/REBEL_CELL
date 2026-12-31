extends GutTest
## Deface v3 look of the Takeover fight (TAKEOVER_PORT_SPEC; art-pass): the look config loads; wedge states map to
## their material; your statuses map to stickers with pencil values (stacks, turns, none); the WORM picks are
## numbered in the session's preview order; every target-refusal code shows its rule's words; the forecast marks,
## hover steps and the COMMIT replay draw exactly what TakeoverForecast returns; the fight view lays its pencil and
## stickers through the seams (Wheel, StickerLayer, PencilLayer) and the win stamp / OURS NOW / CONTINUE.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const VIEW := preload("res://scripts/ui/b/b_fight_view.gd")
const SEED := 7
const MAX_MOVES := 400
const SHAPES: Array[String] = ["burst", "shield", "bomb", "wriggle", "spin", "tag"]


## Frees the nodes the screens buried on refresh (BView.bury; BGame frees them before a move, these tests have no BGame).
func after_each() -> void:
	BView.free_buried()


func _campaign_at_fight() -> BCampaignSession:
	var gs := TakeoverCampaign.new_campaign(SEED)
	for n in MAX_MOVES:
		if gs.c.screen == BCampaignState.SCREEN_FIGHT and gs.c.fight.outcome == "":
			return gs
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m)["ok"]):
			break
	return null


func _fights() -> Array[TakeoverSession]:
	var gs := TakeoverCampaign.new_campaign(SEED)
	var out: Array[TakeoverSession] = []
	for n in MAX_MOVES:
		if gs.c.screen == BCampaignState.SCREEN_FIGHT and gs.c.fight.outcome == "":
			out.append(TakeoverSession.make(gs.c.fight.copy(), gs.K))
			if out.size() >= 8:
				break
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m)["ok"]):
			break
	return out


func test_look_config_loads() -> void:
	var look: DefaceLook = DefaceLook.shared()
	assert_not_null(look, "content/config/deface_look.tres loads as DefaceLook")
	assert_almost_eq(look.die_cut_share, 0.14, 0.001, "bible 2.9 die-cut share")
	assert_almost_eq(look.die_cut_for(200.0), look.die_cut_max, 0.001, "the die-cut is capped")
	assert_eq(look.slap_squash, Vector2(1.13, 0.86), "bible 3.18.5 squash")
	assert_almost_eq(look.disabled_alpha, 0.8, 0.001, "can't use: greyscale vinyl at 80 %")
	for k in look.kind_shapes:
		assert_true(SHAPES.has(String(look.kind_shapes[k])), "kind %s has a known silhouette" % k)
	for sh in SHAPES:
		assert_gte(DefaceDraw.silhouette(sh, Vector2(120, 80)).size(), 3, "silhouette %s is a polygon" % sh)
	assert_eq(look.value_mode("TRACED", "used"), DefaceMarks.MODE_NONE, "TRACED has no count")


func test_wedge_states_map_to_materials() -> void:
	assert_eq(DefaceMarks.wedge_kind(true, false), DefaceMarks.WEDGE_OURS)
	assert_eq(DefaceMarks.wedge_kind(true, true), DefaceMarks.WEDGE_OURS, "your sealed wedge stays vinyl (the seal is a sticker)")
	assert_eq(DefaceMarks.wedge_kind(false, false), DefaceMarks.WEDGE_CORP)
	assert_eq(DefaceMarks.wedge_kind(false, true), DefaceMarks.WEDGE_SEALED, "a corp seal is the enamel lid")


func test_statuses_map_to_stickers_with_pencil_values() -> void:
	var fs: TakeoverSession = _fights()[0]
	var look: DefaceLook = DefaceLook.shared()
	var s: TakeoverState = fs.s.copy()
	var i: int = 3
	s.segs[i].virus = 2
	s.guard[i] = 3
	s.marks[i] = 1
	s.charges.append({"i": i, "left": 2, "dmg": 6, "sp": 0, "k": "bomb"})
	s.segs[i].st[TakeoverHit.ST_SEALED] = 1
	s.segs[i].st[TakeoverHit.ST_STUNCD] = 1
	var got: Array[Dictionary] = DefaceMarks.status_stickers(s, i, fs.C, look)
	var ids: Array = []
	var vals: Dictionary = {}
	for st in got:
		ids.append(st["id"])
		vals[st["id"]] = st["value"]
	assert_eq(ids, ["VIRUS", "BLOCK", "MARK", "BOMB", "SEALED"], "sticker order; an internal counter draws nothing")
	assert_eq(vals["VIRUS"], "x2")
	assert_eq(vals["BLOCK"], "x3")
	assert_eq(vals["MARK"], "", "a mark has no value")
	assert_eq(vals["BOMB"], "2 turns, then -6", "the bomb's countdown in pencil")
	assert_eq(vals["SEALED"], "1 turn")
	for st in got:
		assert_false(String(st["word"]).contains(String(st["value"])) and st["value"] != "", "the value is never printed on the sticker")
	s.rs["TRACED"] = 1
	s.rs["SHROUD"] = 1
	var run: Dictionary = {}
	for st in DefaceMarks.runner_stickers(s, fs.C, look):
		run[st["id"]] = st["value"]
	assert_eq(run.get("TRACED", "?"), "", "TRACED gets no pencil")
	assert_eq(run.get("SHROUD", "?"), "x1")
	assert_eq(DefaceMarks.wall_text(), "1 turn")


func test_aim_picks_are_numbered_in_the_session_order() -> void:
	var seen: int = 0
	var refused: int = 0
	for fs in _fights():
		for c in fs.s.deck.hand:
			if not TakeoverSession.TARGETED.has(fs.C.card(c.k).target):
				continue
			for i in fs.s.segs.size():
				var a: Dictionary = DefaceMarks.aim(fs, c, i)
				assert_eq((a["legal"] as Array).has(i), fs.can_target(c, i))
				if fs.can_target(c, i):
					var want: Array = fs.preview_targets(c, i)
					var segs: Array = []
					var ns: Array = []
					for p in a["picks"]:
						segs.append(p["seg"])
						ns.append(p["n"])
					assert_eq(segs, want, "picks follow preview_targets")
					assert_eq(ns, range(1, want.size() + 1), "numbered 1..n, 1 = the picked target")
					assert_eq(int(segs[0]), i)
					seen += 1
				else:
					assert_eq((a["picks"] as Array).size(), 0)
					assert_eq(a["why"], fs.target_why(c, i))
					assert_eq(a["reason"], BWords.why(fs.target_why(c, i)), "the reason is the rule's words")
					refused += 1
	assert_gt(seen, 10)
	assert_gt(refused, 10)


func test_every_target_code_shows_its_reason() -> void:
	var codes: Array[String] = [TakeoverSession.TW_NOT_CORP, TakeoverSession.TW_NOT_OURS, TakeoverSession.TW_SEALED,
		TakeoverSession.TW_NOT_ADJ, TakeoverSession.TW_NO_VIRUS, TakeoverSession.TW_UNTARGETED]
	for code in codes:
		var r: String = DefaceMarks.reason({"code": code, "text": ""})
		assert_eq(r, BWords.code_word(code), code)
		assert_ne(r, BWords.code_word("?"), "%s has its own words" % code)
	assert_string_contains(DefaceMarks.reason({"code": TakeoverSession.TW_HP_CAP, "text": "", "cap": 4, "hp": 7}), "4")
	assert_eq(DefaceMarks.reason({"code": TakeoverSession.TW_RULE, "text": "Only on a NODE."}), "Only on a NODE.")
	assert_eq(DefaceMarks.reason({}), "", "a legal wedge has no reason")


func test_forecast_marks_and_hover_steps_are_the_forecast() -> void:
	var checked: int = 0
	for fs in _fights():
		var fc: Dictionary = TakeoverForecast.of(fs.s.copy(), fs.C)
		var t: TakeoverState = fc["state"]
		var marks: Dictionary = {}
		var taken: int = 0
		for m in DefaceMarks.forecast_marks(fs.s, t):
			marks[int(m["seg"])] = m
			assert_false(bool(m["arrow"]), "CO2 batch 2 (A-210): a forecast mark has no pointing arrow")
			if m["kind"] == DefaceMarks.MARK_TAKEN:
				taken += 1
		assert_eq(taken, int(fc["taken"]), "TAKEN marks = the forecast's taken")
		for i in fs.s.segs.size():
			var changed: bool = fs.s.segs[i].owner != t.segs[i].owner or fs.s.segs[i].hp != t.segs[i].hp
			assert_eq(marks.has(i), changed, "wedge %d carries a mark exactly when COMMIT changes it" % i)
			if marks.has(i) and marks[i]["kind"] == DefaceMarks.MARK_HP:
				assert_eq(marks[i]["text"], str(t.segs[i].hp), "the pencilled number is the integrity after COMMIT")
			var want: Array = []
			for e in fc["trace"]:
				if int(e["target"]) == i:
					want.append(String(e["n"]))
			var got: Array = []
			for st in DefaceMarks.hover_steps(fc["trace"], fs.s, i):
				got.append(st["n"])
			assert_eq(got, want, "hover steps of wedge %d in resolution order" % i)
			checked += 1
	assert_gt(checked, 0)


func test_replay_plays_the_forecast_trace() -> void:
	var played: int = 0
	for fs in _fights():
		var fc: Dictionary = TakeoverForecast.of(fs.s.copy(), fs.C)
		var r := DefaceReplay.make(fs.s, fc["trace"])
		assert_true(r.hub().is_empty(), "nothing on the hub before the first step")
		while r.advance():
			var e: Dictionary = r.current()
			assert_eq(String(r.hub()["n"]), String(e["n"]), "the hub reads the step being played")
			var lab: Dictionary = r.temp_label()
			var retake: bool = String(e["kind"]) == TakeoverForecast.KIND_FLIP and int(e["amount"]) != 1
			assert_eq(not lab.is_empty(), retake, "RETAKEN shows exactly on a flip to the corp")
			played += 1
		var end: Dictionary = r.board()
		var want: Dictionary = TakeoverForecast.board_of(fc["state"])
		assert_eq(end["owners"], want["owners"], "the replay ends on the forecast board")
		assert_eq(end["hp"], want["hp"])
		assert_eq(r.played().size(), (fc["trace"] as Array).size())
		assert_eq(TakeoverForecast.board_of(r.before), TakeoverForecast.board_of(fs.s), "the replay never changes the fight")
	assert_gt(played, 0)


func test_fight_view_lays_the_look_through_its_seams() -> void:
	var gs: BCampaignSession = _campaign_at_fight()
	assert_not_null(gs, "the seeded campaign reaches a fight")
	var v: Control = add_child_autofree(VIEW.new())
	v.size = Vector2(1280, 720)
	v.call("refresh", gs)
	v.call("flush_pencil")  # the view lays its pencil once per frame; the test lays it now
	var fs: TakeoverSession = gs.ss.fs
	var before: Dictionary = TakeoverForecast.board_of(fs.s)
	for n in ["Wheel", "StickerLayer", "PencilLayer", "FxLayer"]:
		assert_not_null(v.get_node_or_null(n), n)
	var commit := v.get_node("Commit") as SendItSticker
	assert_not_null(commit, "COMMIT is the SEND IT sticker")
	assert_eq(commit.system_word, "", "CO2-b7: SEND IT shows its own word alone (no ghost COMMIT, no END TURN line)")
	var pen := v.get_node("PencilLayer").get_node("Pencil") as PencilSet
	assert_not_null(pen)
	var fc: Dictionary = v.get("fc")
	for m in DefaceMarks.forecast_marks(fs.s, fc["state"]):
		assert_null(pen.word_of("fm_%d" % int(m["seg"])), "PTS1 CB13: no idle helper mark outside wedge %d" % int(m["seg"]))
	assert_null(pen.word_of("turn"), "PTK1 CB31: no grease-pen Turn above SEND IT (the turn is the hub number)")
	for hi in fs.s.deck.hand.size():
		var c: TakeoverCardState = fs.s.deck.hand[hi]
		if not TakeoverSession.TARGETED.has(fs.C.card(c.k).target) or not fs.why_not(c).is_empty():
			continue
		v.call("set_hover", -1)
		v.call("press_card", hi)
		pen = v.get_node("PencilLayer").get_node("Pencil") as PencilSet
		for i in fs.s.segs.size():
			v.call("set_hover", i)
			v.call("flush_pencil")
			if fs.can_target(c, i):
				var want: Array = fs.preview_targets(c, i)
				for k in want.size():
					assert_not_null(pen.mark("pick_%d" % int(want[k])), "pick %d circled (PTH1 CB12)" % k)
					assert_null(pen.word_of("pick_n_%d" % int(want[k])), "PTH1 CB12: no circled number")
				assert_null(pen.mark("aim"), "PTH1 CB12: no aim arrow")
			else:
				assert_null(pen.word_of("slash_w"), "PTS1 CB3: no circle-and-slash words on a refused wedge")
				assert_null(pen.mark("slash_c"), "PTS1 CB3: no black circle")
		break
	assert_eq(TakeoverForecast.board_of(fs.s), before, "the view never changes the fight")
	fs.s.outcome = "won"
	v.set("held", -1)
	v.call("refresh", gs)
	v.call("flush_pencil")
	pen = v.get_node("PencilLayer").get_node("Pencil") as PencilSet
	assert_null(pen.word_of("win_word"), "CO2 batch 1 (A-210): WHEEL TAKEN is the one statement, no OURS NOW beside it")
	assert_null(pen.mark("win_ring"), "PCN2 CB27: no grease pen circle round the wheel on the win (the TAKEN sticker says it)")
	assert_not_null(v.find_child("Move_continue", true, false), "CONTINUE sticker")
	assert_null(v.find_child("Loaded", true, false), "the hand is not shown on the win")
	assert_null(v.get_node_or_null("Commit"), "no COMMIT on the win")


## Orphans (B-102 follow-up): rebuilds keep the pencil layer and SEND IT in the tree (the same nodes, never re-entered),
## and the pencil is laid once per frame however many rebuilds or hovers came before it.
func test_rebuilds_keep_the_pencil_and_send_it_and_lay_the_pencil_once() -> void:
	var gs: BCampaignSession = _campaign_at_fight()
	assert_not_null(gs, "the seeded campaign reaches a fight")
	var v: Control = add_child_autofree(VIEW.new())
	v.size = Vector2(1280, 720)
	v.call("refresh", gs)
	v.call("flush_pencil")
	var layer: Node = v.get_node("PencilLayer")
	var commit: Node = v.get_node("Commit")
	var exits: Array[int] = [0]
	layer.tree_exiting.connect(func() -> void: exits[0] += 1)
	commit.tree_exiting.connect(func() -> void: exits[0] += 1)
	var pen := layer.get_node("Pencil") as PencilSet
	var laid: Array[int] = [0]
	pen.child_entered_tree.connect(func(_n: Node) -> void: laid[0] += 1)
	for k in 5:
		v.call("refresh", gs)
		v.call("set_hover", k)
	assert_eq(v.get_node("PencilLayer"), layer, "one pencil layer for the view's life")
	assert_eq(v.get_node("Commit"), commit, "one SEND IT for the view's life")
	assert_eq(exits[0], 0, "neither leaves the tree on a rebuild")
	assert_eq(laid[0], 0, "no pencil laid before the frame")
	assert_eq(v.get_child(v.get_child_count() - 1).name, &"FxLayer", "the FX layer stays on top")
	v.call("flush_pencil")
	assert_true(bool(v.get("_pencil_dirty")) == false, "flushed")
