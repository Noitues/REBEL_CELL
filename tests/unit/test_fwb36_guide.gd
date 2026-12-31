extends GutTest
## FWB36 (engine v25): the guided first fight. Core: the forced steps (canPlay allows only the step's move, SEND IT is refused while a card is
## wanted), the fixed deck ignoring deck / perks / holster, preview == result on the forced sends, a seeded replay. Seam: a new campaign's first
## street opens with the guided fight (an extra fight, SKIP, no reward, the run untouched), a save made inside it replays equal, Takeover has none.
## The golden fights (test_fwb1_golden) replay the three `_guided` files step by step.

const SEED := 2
const MAX_MOVES := 400
const CSV := "res://assets/text/strings.csv"

var _c: FwContent = null
var _dev: bool = false


func before_all() -> void:
	_c = FwContent.shared()


func before_each() -> void:
	_dev = BCampaignSession.dev_allowed


func after_each() -> void:
	BCampaignSession.dev_allowed = _dev


func _fight(seed_value: int = 1, deck: PackedStringArray = PackedStringArray(), opt: Dictionary = {}) -> FwState:
	return FwFight.new_fight(_c, "training", seed_value, "virus", deck, "block", -1, opt)


## The hand index of the first card `k` in fight `s`.
func _h(s: FwState, k: String) -> int:
	return s.hand.find(k)


func test_the_guide_lines_are_the_data_and_are_in_strings_csv() -> void:
	var want: Array = []
	for st in _c.guide.steps:
		for p in st["pre"]:
			want.append(String(p["line"]))
		want.append(String(st["line"]))
	for a in _c.guide.after:
		want.append(String(a["line"]))
	var have: PackedStringArray = FwGuideOverlay.words()
	var keys: Dictionary = {}
	var f := FileAccess.open(CSV, FileAccess.READ)
	f.get_csv_line()
	while not f.eof_reached():
		var row: PackedStringArray = f.get_csv_line()
		if row.size() > 1:
			keys[row[0]] = row[1]
	var distinct: Dictionary = {}
	for line in want:
		distinct[line] = true
		assert_true(have.has(line), "the code lists the line '%s'" % line)
		assert_true(keys.has(line), "strings.csv has the line '%s'" % line)
	assert_eq(have.size(), distinct.size(), "no other line is listed")


func test_the_guided_fight_forces_its_first_four_moves() -> void:
	var s: FwState = _fight()
	assert_true(s.guide)
	assert_eq(s.gi, 0)
	# step 1: AMP on slot 3 and nothing else
	var amp: int = _h(s, "AMP")
	for h in range(s.hand.size()):
		for slot in range(-1, s.wedges.size()):
			assert_eq(FwPlay.can_play(s, _c, h, slot), h == amp and slot == 3, "step 1: card %d on %d" % [h, slot])
	assert_true(FwResolver.end_turn(s, _c).is_empty(), "SEND IT is refused while a card is wanted")
	assert_eq(s.gi, 0, "and changes nothing")
	assert_eq(s.turn, 1)
	assert_false(FwPlay.play(s, _c, _h(s, "RANGE"), 4), "a wrong play is refused")
	assert_true(FwPlay.play(s, _c, amp, 3))
	assert_eq(s.gi, 1)
	# step 2: SEND IT: no card is legal
	for h in range(s.hand.size()):
		for slot in range(-1, s.wedges.size()):
			assert_false(FwPlay.can_play(s, _c, h, slot), "step 2: no card")
	var turn: Dictionary = FwResolver.end_turn(s, _c)
	assert_false(turn.is_empty())
	assert_eq(s.gi, 2)
	assert_eq(s.turn, 2)
	# step 3: AMP on slot 3 again (now under a needle), step 4: SEND IT
	assert_true(FwPlay.play(s, _c, _h(s, "AMP"), 3))
	assert_eq(s.gi, 3)
	assert_false(FwResolver.end_turn(s, _c).is_empty())
	assert_eq(s.gi, 4, "the four steps are done")
	if s.outcome == "":
		assert_false(FwGuide.forced(s, _c))
		assert_false(FwPlay.moves(s, _c).is_empty(), "every move is free now")


func test_the_forced_sends_forecast_equals_the_result() -> void:
	var s: FwState = _fight()
	FwPlay.play(s, _c, _h(s, "AMP"), 3)
	var f: Dictionary = FwResolver.forecast(s, _c)
	var real: Dictionary = FwResolver.end_turn(s, _c)
	assert_eq(JSON.stringify(f["board"]), JSON.stringify(real["board"]), "send 1: board")
	assert_eq(JSON.stringify(f["events"]), JSON.stringify(real["events"]), "send 1: events")
	FwPlay.play(s, _c, _h(s, "AMP"), 3)
	f = FwResolver.forecast(s, _c)
	real = FwResolver.end_turn(s, _c)
	assert_eq(JSON.stringify(f["board"]), JSON.stringify(real["board"]), "send 2: board")
	assert_eq(JSON.stringify(f["events"]), JSON.stringify(real["events"]), "send 2: events")


func test_the_guided_fight_ignores_deck_perks_and_holster_and_replays_equal() -> void:
	var a: FwState = _fight(7)
	var other := PackedStringArray(["SPIKE", "SPIKE", "VIRUS"])
	var b: FwState = _fight(7, other, {"perks": ["W_RIG"], "holster": "SPIKE", "en_bonus": 3})
	assert_eq(FwFight.digest(a), FwFight.digest(b), "a fixed deck, no perks, no holster, no bonus energy")
	assert_eq(Array(a.hand), ["AMP", "RANGE", "SPIKE", "RANGE", "OVERCLOCK"], "the guide's order, no shuffle")
	assert_eq(a.energy, _c.cfg.energy)
	var c2: FwState = _fight(7)
	for s in [a, c2]:
		FwPlay.play(s, _c, 0, 3)
		FwResolver.end_turn(s, _c)
	assert_eq(FwFight.digest(a), FwFight.digest(c2), "a seeded replay matches")
	# not guided when asked not to (the engine's opt.guide = false): the deck is the one given
	var plain: FwState = _fight(7, other, {"guide": false})
	assert_false(plain.guide)
	assert_eq(plain.draw_pile.size() + plain.hand.size(), 3)


func test_a_state_from_its_digest_keeps_the_guided_steps_done() -> void:
	var s: FwState = _fight()
	FwPlay.play(s, _c, 0, 3)
	var d: Array = FwFight.digest(s)
	var back: FwState = FwFight.from_digest(_c, d, "training", "virus", 1, "block", -1)
	assert_eq(back.gi, 1)
	assert_true(back.guide)
	assert_eq(FwFight.digest(back)[24], 1)


# ---- the campaign seam -------------------------------------------------------------------------------------------------------

## A golden-mode campaign driven to the start of its first street (`guided` set before the first move); {gs, failure}.
func _first_street(guided: bool, fight: String = "") -> Dictionary:
	BJumpDriver.enable()
	var d := BJumpDriver.new()
	d.gs = BCampaignSession.new_campaign(SEED)
	if fight != "":
		d.gs.netrun_fight = fight
	d.gs.guided_first = guided
	for n in range(MAX_MOVES):
		if d.gs.c.street != null:
			return {"gs": d.gs, "failure": ""}
		var m: String = d.next_move(BJumpDriver.HQ_READY)
		if m == "":
			return {"gs": d.gs, "failure": d.failure}
		var r: Dictionary = d.gs.move(m)
		if not bool(r["ok"]):
			return {"gs": d.gs, "failure": "move %s refused: %s" % [m, r]}
	return {"gs": d.gs, "failure": "move limit"}


## The forced move of the guided fight now (a play on the step's card and wedge, or SEND IT).
func _forced_move(gs: BCampaignSession) -> String:
	var fw: FwStreetAdapter = gs.ss.fw
	var st: Dictionary = FwGuide.step(fw.state, fw.content)
	if String(st["do"]) == FwGuideData.STEP_SEND:
		return FwStreetAdapter.MOVE_SEND
	return FwStreetAdapter.play_move(fw.state.hand.find(String(st["k"])), int(st["i"]))


func test_the_first_street_opens_with_the_guided_fight_and_goes_on_to_free_play() -> void:
	var r: Dictionary = _first_street(true)
	assert_eq(r["failure"], "", str(r["failure"]))
	var gs: BCampaignSession = r["gs"]
	assert_eq(gs.c.screen, BCampaignState.SCREEN_FIGHT, "the guided fight is on screen before the first room")
	assert_true(gs.ss.guided)
	assert_eq(gs.ss.fw.enemy_id, "training")
	var street_hp: int = gs.c.street.hp
	var credits: int = gs.c.credits
	# a move that is not the step's is refused, nothing changes
	var bad: Dictionary = gs.move(FwStreetAdapter.play_move(gs.ss.fw.state.hand.find("RANGE"), 4))
	assert_false(bool(bad["ok"]))
	assert_eq(gs.ss.fw.state.gi, 0)
	for i in range(4):
		var m: String = _forced_move(gs)
		assert_true(bool(gs.move(m)["ok"]), "step %d: %s" % [i + 1, m])
		assert_eq(gs.ss.fw.state.gi, i + 1)
	assert_false(FwGuide.forced(gs.ss.fw.state, gs.ss.fw.content), "then free play")
	# free play to the end: any legal move, SEND IT when there is none
	var n: int = 0
	while not gs.ss.fw.is_over() and n < MAX_MOVES:
		var mv: Array = FwPlay.moves(gs.ss.fw.state, gs.ss.fw.content)
		var m2: String = FwStreetAdapter.MOVE_SEND if mv.is_empty() or n % 3 == 2 else FwStreetAdapter.play_move(int(mv[0]["h"]), int(mv[0]["i"]))
		assert_true(bool(gs.move(m2)["ok"]), m2)
		n += 1
	assert_true(gs.ss.fw.is_over(), "the guided fight ends")
	assert_true(bool(gs.move("continue")["ok"]))
	assert_eq(gs.c.screen, BCampaignState.SCREEN_NETRUN, "on to the first room")
	assert_false(gs.ss.guided)
	assert_eq(gs.c.fights.size(), 0, "the guided fight leaves no record")
	assert_eq(gs.c.credits, credits, "and pays nothing")
	assert_eq(gs.c.street.hp, street_hp, "and costs nothing")


func test_skip_lands_in_room_one_with_credits_integrity_and_deck_unchanged() -> void:
	var a: Dictionary = _first_street(true)
	var b: Dictionary = _first_street(false)
	assert_eq(a["failure"], "")
	assert_eq(b["failure"], "")
	var ga: BCampaignSession = a["gs"]
	var gb: BCampaignSession = b["gs"]
	assert_eq(gb.c.screen, BCampaignState.SCREEN_NETRUN, "without the guide the street opens at its first room")
	assert_true(bool(ga.move(StreetSession.MOVE_SKIP)["ok"]))
	assert_eq(ga.c.screen, BCampaignState.SCREEN_NETRUN)
	assert_null(ga.ss.fw)
	assert_eq(JSON.stringify(ga.ss.digest()), JSON.stringify(gb.ss.digest()), "credits, integrity, deck, crew, streams: the same as a street with no guide")
	assert_true(ga.guided_done)


func test_a_save_made_inside_the_guided_fight_replays_equal() -> void:
	var r: Dictionary = _first_street(true)
	var gs: BCampaignSession = r["gs"]
	assert_true(bool(gs.move(_forced_move(gs))["ok"]))
	assert_true(bool(gs.move(_forced_move(gs))["ok"]))
	var d: Dictionary = BCampaignSave.save(gs)
	assert_eq(int(d["guidedFirst"]), 1)
	var g2: Variant = BCampaignSave.load_save(BCampaignSave.from_text(BCampaignSave.to_text(d)))
	assert_true(g2 is BCampaignSession, str(g2))
	if not g2 is BCampaignSession:
		return
	var gl: BCampaignSession = g2
	assert_eq(gl.c.screen, BCampaignState.SCREEN_FIGHT)
	assert_true(gl.ss.guided)
	assert_eq(FwFight.digest(gl.ss.fw.state), FwFight.digest(gs.ss.fw.state), "Continue resumes inside it, on the same board")
	assert_eq(gl.ss.fw.state.gi, 2)
	# both go on the same way
	assert_true(bool(gs.move(_forced_move(gs))["ok"]))
	assert_true(bool(gl.move(_forced_move(gl))["ok"]))
	assert_eq(FwFight.digest(gl.ss.fw.state), FwFight.digest(gs.ss.fw.state))


func test_takeover_mode_has_no_guided_fight() -> void:
	var r: Dictionary = _first_street(true, FwSeamConfigData.FIGHT_TAKEOVER)
	assert_eq(r["failure"], "", str(r["failure"]))
	var gs: BCampaignSession = r["gs"]
	assert_eq(gs.c.screen, BCampaignState.SCREEN_NETRUN, "the street opens at its first room")
	assert_false(gs.ss.guided)
	assert_false(gs.guided_done)


func test_a_campaign_made_without_the_switch_has_none() -> void:
	var r: Dictionary = _first_street(false)
	assert_eq(r["failure"], "", str(r["failure"]))
	assert_eq(r["gs"].c.screen, BCampaignState.SCREEN_NETRUN)


# ---- the coach (view glue: one flow check) -----------------------------------------------------------------------------------

func test_the_lines_of_each_moment_come_in_reading_order() -> void:
	var s: FwState = _fight()
	var l: Array[Dictionary] = FwGuideModel.lines(s, _c)
	assert_eq(l.size(), 1)
	assert_eq(l[0]["at"], "card")
	FwPlay.play(s, _c, _h(s, "AMP"), 3)
	l = FwGuideModel.lines(s, _c)
	assert_eq([l[0]["at"], l[1]["at"]], ["forecast", "send"], "step 2: the forecast line, then SEND IT")
	FwResolver.end_turn(s, _c)
	l = FwGuideModel.lines(s, _c)
	assert_eq([l[0]["at"], l[1]["at"]], ["needle", "card"], "step 3: the needle line, then the card")
	FwPlay.play(s, _c, _h(s, "AMP"), 3)
	FwResolver.end_turn(s, _c)
	l = FwGuideModel.lines(s, _c)
	assert_eq(l.map(func(r: Dictionary) -> String: return String(r["at"])), ["taken", "corp", "defend", "wheel"], "turn 3: its lines, then the one that stays")


func test_the_guided_fight_screen_shows_the_sticker_pulses_on_a_refusal_and_a_plain_fight_shows_none() -> void:
	var scr: FwFightScreen = (load("res://scenes/fw/fw_fight.tscn") as PackedScene).instantiate()
	add_child_autofree(scr)
	await get_tree().process_frame
	scr.start(FwFightController.start("training", 1, "virus", "block"))
	assert_true(scr.guide.sticker.visible)
	assert_true(scr.guide.skip_button.visible)
	assert_eq(scr.guide.line, "Play AMP on your ATTACK wedge.")
	assert_false(scr.guide.pulsing)
	scr._on_send_it()
	assert_true(scr.guide.pulsing, "a refused SEND IT only pulses the arrow")
	assert_eq(scr.controller.state.turn, 1)
	scr.start(FwFightController.start("intake", 1, "virus", "block"))
	assert_false(scr.guide.sticker.visible, "a normal fight has no coach")
	assert_false(scr.guide.skip_button.visible)


func _guided_screen() -> FwFightScreen:
	var scr: FwFightScreen = (load("res://scenes/fw/fw_fight.tscn") as PackedScene).instantiate()
	add_child_autofree(scr)
	await get_tree().process_frame
	scr.start(FwFightController.start("training", 1, "virus", "block"))
	return scr


func test_next_hangs_on_the_note_while_another_line_follows_and_ours_and_theirs_are_said_once() -> void:
	var scr: FwFightScreen = await _guided_screen()
	var g := scr.guide
	assert_false(g.next.visible, "one line only")
	var ov := scr.view.overlay
	var st := FwGuide.step(scr.controller.state, scr.controller.content)
	assert_eq(g.tip, FwGuideModel.wedge_point(scr.controller.state.pos(int(st["i"]), scr.controller.content.cfg), ov.centre, (ov.r0 + ov.r1) * 0.5), "to the one wedge that is meant")
	assert_true(Array(g.shaft()).any(func(p: Vector2) -> bool: return p.distance_to(FwGuideModel.card_point(_h(scr.controller.state, "AMP"))) <= FwHandCard.CARD_PX), "over the card")
	assert_eq(g.sides.get_children().map(func(l: Label) -> String: return l.text), ["OURS", "THEIRS"])
	assert_ne((g.sides.get_child(0) as Label).get_theme_color("font_color"), (g.sides.get_child(1) as Label).get_theme_color("font_color"))
	assert_true(scr.controller.play(_h(scr.controller.state, "AMP"), 3))
	assert_null(g.sides, "once")
	assert_true(g.next.visible)
	assert_false(">>" in g.sticker.text)
	g.next.pressed.emit()
	assert_eq(g.line, "SEND IT.")
	assert_false(g.next.visible, "the last line has none")


func test_a_mouse_teaches_the_right_press_at_the_first_new_card_until_it_was_done() -> void:
	var scr: FwFightScreen = await _guided_screen()
	var c := scr.controller
	var g := scr.guide
	for i in 2:
		assert_false(g.mouse.visible, "not while a step is forced")
		if i == 1:
			var on := c.state.pos(int(FwGuide.step(c.state, c.content)["i"]), c.content.cfg)
			assert_true(on in c.content.cfg.needles)
			assert_eq(g.tip, FwGuideModel.wedge_point(on, scr.view.overlay.centre, scr.view.overlay.r1 + FwGuideModel.NEEDLE_R_PAD), "the needle over the wedge the next line speaks of")
		c.play(_h(c.state, "AMP"), 3)
		c.send_it()
	while FwGuideModel.new_card(c.state, c.content) < 0 and c.outcome() == "" and c.state.turn < 9:
		assert_false(g.mouse.visible)
		c.send_it()
	var h := FwGuideModel.new_card(c.state, c.content)
	assert_gte(h, 0, "one comes")
	while g.more:
		assert_false(g.mouse.visible, "one thing at a time: first the lines are read")
		g.next.pressed.emit()
	var hub := scr.view.overlay
	assert_gt(g.tip.distance_to(hub.centre), hub.r0, "the last line points at a wedge, not at the count")
	assert_true(g.mouse.visible)
	c.pick(h)
	assert_eq([g.sticker.visible, g.next.visible, g.mouse.visible, g._shaft.visible, g._head.visible], [false, false, false, false, false], "a card is held: the wheel speaks")
	assert_true(g.skip_button.visible)
	c.pick(-1)
	assert_true(g.sticker.visible)
	assert_true(g.mouse.visible)
	assert_true(g.mouse.is_at(FwGuideModel.card_point(h)))
	var card := scr.view.hand_box.get_child(h) as FwHandCard
	assert_eq(ArchiveLookup.find(card), PackedStringArray([ArchiveLookup.STICKERS, c.state.hand[h]]), "and it is looked up there")
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_RIGHT
	b.pressed = true
	b.position = g.get_global_transform_with_canvas() * FwGuideModel.card_point(h)
	g._input(b)
	assert_false(g.mouse.visible)
	scr.refresh()
	assert_false(g.mouse.visible, "it is known now")


## Dark = the turn, sent for real, ends as it would have ended without the card.
func test_a_wedge_is_dark_for_a_range_that_changes_nothing() -> void:
	var seen := {true: 0, false: 0}
	for enemy: String in ["intake", "purge"]:
		for few: int in [1, 2, 3, 12]:  # of theirs are left
			var c := FwFightController.start(enemy, few, "virus", "block", PackedStringArray(["RANGE", "RANGE", "RANGE", "RANGE", "RANGE", "RANGE"]))
			var left := 0
			for w: FwWedge in c.state.wedges:
				left += int(w.o == FwFight.OWNER_CORP)
				if w.o == FwFight.OWNER_CORP and left > few:
					w.o = FwFight.OWNER_PLAYER
			var before := FwFight.digest(c.state)
			var idle := c.idle_slots(0)
			assert_eq(FwFight.digest(c.state), before, "asking changes nothing")
			for i in c.legal_slots(0):
				var ends: Array = []
				for with_it: bool in [false, true]:
					var run := FwFightController.new()
					run.content = c.content
					run.state = c.state.copy()
					if with_it:
						assert_true(run.play(0, i))
					run.send_it()
					ends.append([FwFight.board_of(run.state), run.state.integrity, run.outcome()])
				assert_eq(idle.has(i), ends[0] == ends[1], "%s, %d left, wedge %d" % [enemy, few, i])
				seen[idle.has(i)] += 1
	assert_gt(seen[true], 0, "some are dark")
	assert_gt(seen[false], 0, "and some are not")
	gut.p("dark %d, lit %d" % [seen[true], seen[false]])
	var plain := FwFightController.start("intake", 1, "virus", "block")
	assert_eq(plain.idle_slots(plain.state.hand.find("AMP")), [] as Array[int], "only a RANGE is asked")
