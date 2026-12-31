extends GutTest
## PSA1 (CB20, CB30.7): SEND IT's playback (BFightPlay). Preview = result: every resolver trace entry is one beat, in trace order,
## and landing every beat on the fight before END TURN gives the real end state (board, guard, marks, statuses, runner health);
## a typical turn stays within the `psa1_budget` seconds; the view plays it with motion live and one press lands the end state;
## headless / reduce effects show the end state at once.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const VIEW := preload("res://scripts/ui/b/b_fight_view.gd")
const SEED := 7
const MAX_MOVES := 400
const TURNS := 6
const FIGHTS := 6


func after_each() -> void:
	Motion.force_live = false
	BView.free_buried()


func _fights() -> Array[TakeoverSession]:
	var gs := TakeoverCampaign.new_campaign(SEED)
	var out: Array[TakeoverSession] = []
	for n in MAX_MOVES:
		if gs.c.screen == BCampaignState.SCREEN_FIGHT and gs.c.fight.outcome == "":
			out.append(TakeoverSession.make(gs.c.fight.copy(), gs.K))
			if out.size() >= FIGHTS:
				break
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m)["ok"]):
			break
	return out


## Plays the first card that can be played (at its first legal wedge), so the turns carry blocks, statuses and gains.
func _play_one(fs: TakeoverSession) -> void:
	for hi in fs.s.deck.hand.size():
		var c: TakeoverCardState = fs.s.deck.hand[hi]
		if not fs.why_not(c).is_empty():
			continue
		var d: BCardData = fs.C.card(c.k)
		if d.target == TakeoverSession.T_DIR:
			if fs.play(hi, -1, 1):
				return
			continue
		if TakeoverSession.TARGETED.has(d.target):
			for i in fs.s.segs.size():
				if fs.can_target(c, i) and fs.play(hi, i):
					return
			continue
		if fs.play(hi):
			return


func _untraced(s: TakeoverState) -> Dictionary:
	var st: Array = []
	for g in s.segs:
		st.append(g.st)
	return {"guard": s.guard, "marks": s.marks, "sealed": s.sealed, "walls": s.walls, "pw": s.pw, "st": st, "rs": s.rs, "bonus_e": s.bonus_e}


func test_playback_lands_on_the_real_end_state() -> void:
	Motion.force_live = true
	var turns: int = 0
	var kinds: Dictionary = {}
	for fs in _fights():
		for t in TURNS:
			if fs.s.outcome != "":
				break
			_play_one(fs)
			var before: TakeoverState = fs.s.copy()
			var fc: Dictionary = TakeoverForecast.of(fs.s.copy(), fs.C)
			var trace: Array = fc["trace"]
			var beats: Array[Dictionary] = BFightPlay.beats_of(before, trace, fc["state"], fc["ev"], fs.C)
			var ks: Array[int] = []
			for b in beats:
				kinds[String(b["kind"])] = true
				if int(b["k"]) >= 0:
					ks.append(int(b["k"]))
			var want_k: Array[int] = []
			for k in trace.size():
				want_k.append(k)
			assert_eq(ks, want_k, "every trace entry is one beat, in resolver order")
			var total: float = BFightPlay.schedule(beats, BFightPlay.secs_now(), Motion.amplitude(&"psa1_overlap"), Motion.seconds_live(&"psa1_budget"))
			assert_lte(total, Motion.seconds_live(&"psa1_budget") + 0.001, "the turn's playback stays within its budget")
			var prev_t0: float = -1.0
			for b in beats:
				if BFightPlay.WHOLE.has(String(b["kind"])) or int(b["k"]) >= 0:
					assert_gte(float(b["t0"]), prev_t0, "traced steps and spins start in order")
					prev_t0 = float(b["t0"])
			var now: TakeoverState = before.copy()
			for b in beats:
				BFightPlay.land(now, b, trace)
			BFightPlay.settle(now, fc["state"])
			assert_true(fs.end_turn(), "END TURN applies")
			assert_eq(TakeoverForecast.board_of(now), TakeoverForecast.board_of(fs.s), "the played board is the real end board")
			assert_eq(_untraced(now), _untraced(fs.s), "guards, marks, seals, walls, statuses and gains end as the real state's")
			assert_eq(TakeoverState.wrap(now.rot + (0 if (now.jam or now.stall) else now.nudge)), TakeoverState.wrap(fs.s.rot), "the wheel stops where it really turned")
			turns += 1
	assert_gt(turns, 4, "the seeded fights give several turns")
	for k in [BFightPlay.K_ATTACK, BFightPlay.K_SPIN]:
		assert_true(kinds.has(k), "the seeded turns play a %s" % k)


func _view_at_fight() -> Array:
	var gs := TakeoverCampaign.new_campaign(SEED)
	for n in MAX_MOVES:
		if gs.c.screen == BCampaignState.SCREEN_FIGHT and gs.c.fight.outcome == "":
			break
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m)["ok"]):
			break
	var v: Control = add_child_autofree(VIEW.new())
	v.size = Vector2(1280, 686)
	v.call("refresh", gs)
	return [gs, v]


func _send(gs: BCampaignSession, v: Control) -> void:
	v.connect("intent", func(m: String) -> void:
		gs.move(m)
		v.call("refresh", gs))
	v.call("_commit_pressed")


func test_view_plays_and_one_press_lands_the_end_state() -> void:
	Motion.force_live = true
	var pair: Array = _view_at_fight()
	var gs: BCampaignSession = pair[0]
	var v: Control = pair[1]
	_send(gs, v)
	# FX5-1 (ART-FX1): SEND IT first peels and slaps its sticker (FxFamPressIn), then the playback starts
	await wait_until(func() -> bool: return v.get("play") != null, 3.0)
	var p: BFightPlay = v.get("play") as BFightPlay
	assert_not_null(p, "SEND IT plays with motion live")
	assert_eq(p.mouse_filter, Control.MOUSE_FILTER_STOP, "no input reaches the board mid-playback")
	v.set("_page_turn", -1)  # no page flip after it (the flip reads the viewport's pixels, which the headless renderer has not)
	var ev := InputEventKey.new()
	ev.pressed = true
	ev.keycode = KEY_X
	MotionSkip.handle(ev, p)
	assert_null(v.get("play"), "one press ends the playback")
	assert_null(v.get("replay"), "the replay is over")
	var fs: TakeoverSession = v.get("fs")
	assert_eq(v.call("shown_state"), fs.s, "the wheel shows the real state")
	assert_eq(float(v.get("spin_off")), 0.0, "the wheel is not turned")


func test_headless_shows_the_end_state_at_once() -> void:
	var pair: Array = _view_at_fight()
	_send(pair[0], pair[1])
	var v: Control = pair[1]
	assert_null(v.get("play"), "nothing plays headless")
	assert_null(v.get("replay"), "the end state at once")
