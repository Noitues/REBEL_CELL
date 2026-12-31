extends GutTest
## FWB9 (B4) flow: one street run start to finish on either side of the netrun fight switch. ON: every non-boss street fight is a
## four-wedge fight (FwStreetAdapter), played with scripted moves (a greedy pick over FwPlay.moves, scored on a copy of the state)
## and handed back to the street (record, run health, reward); a save made mid-fight loads and replays to the same fight. OFF: the
## same run on Takeover, no four-wedge fight made. The scene hand-off: BGame opens scenes/fw/fw_fight.tscn for the fight, the
## screen's plays come back as campaign moves, CONTINUE returns to the street.

const SEED := 2
const MAX_MOVES := 2000
## Moves of a fight that are looked at.
const LOOKS := 40
const GAME_SCENE := "res://scenes/b/b_game.tscn"
const SAVE := "user://gut_fwb9.save"

var _dev: bool = false


func before_each() -> void:
	_dev = BCampaignSession.dev_allowed


func after_each() -> void:
	BCampaignSession.dev_allowed = _dev
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))


## A score of fight state `s` for the scripted player (higher is better).
static func _score(s: FwState) -> int:
	if s.outcome == "win":
		return 100000 - s.turn
	if s.outcome == "lose":
		return -100000
	var v: int = 100 * s.owned(FwFight.OWNER_PLAYER) - 100 * s.owned(FwFight.OWNER_CORP) + 40 * s.integrity + 20 * s.integrity_shields
	for w in s.wedges:
		v += w.hp if w.o == FwFight.OWNER_PLAYER else -w.hp
	return v


## The scripted player's next move on fight `a`: the hand play whose turn scores best when sent at once, else SEND IT.
static func greedy_move(a: FwStreetAdapter) -> String:
	var base: FwState = a.state.copy()
	FwResolver.end_turn(base, a.content)
	var best: int = _score(base)
	var pick: String = FwStreetAdapter.MOVE_SEND
	for mv in FwPlay.moves(a.state, a.content):
		var t: FwState = a.state.copy()
		if not FwPlay.play(t, a.content, int(mv["h"]), int(mv["i"])):
			continue
		if t.outcome == "":
			FwResolver.end_turn(t, a.content)
		var v: int = _score(t)
		if v > best:
			best = v
			pick = FwStreetAdapter.play_move(int(mv["h"]), int(mv["i"]))
	return pick


## The pilot's move, with four-wedge fights played by the scripted player.
static func next_move(d: BJumpDriver) -> String:
	var gs: BCampaignSession = d.gs
	if gs.c.screen == BCampaignState.SCREEN_FIGHT and gs.ss != null and gs.ss.fw != null:
		return FwStreetAdapter.MOVE_CONTINUE if gs.ss.fw.is_over() else greedy_move(gs.ss.fw)
	return d.next_move(BJumpDriver.HQ_READY)


## A new golden-mode campaign on `fight`, driven until its first street is over. {gs, moves, fw_fights, tk_fights, failure}.
## `stop_in_fw` > 0: stops inside the first four-wedge fight after that many fight moves (the save test).
func _run(fight: String, stop_in_fw: int = 0) -> Dictionary:
	BJumpDriver.enable()
	var d := BJumpDriver.new()
	d.gs = BCampaignSession.new_campaign(SEED)
	d.gs.netrun_fight = fight
	var gs: BCampaignSession = d.gs
	var saw_street: bool = false
	var fw_n: int = 0
	var tk_n: int = 0
	var in_fw: int = 0
	var n: int = 0
	var last_fight: Object = null
	while n < MAX_MOVES:
		if gs.c.street != null:
			saw_street = true
		elif saw_street or gs.c.screen == BCampaignState.SCREEN_END:
			break
		if gs.c.screen == BCampaignState.SCREEN_FIGHT:
			var cur: Object = gs.ss.fw if gs.ss.fw != null else gs.c.fight
			if cur != last_fight:
				last_fight = cur
				if gs.ss.fw != null:
					fw_n += 1
				else:
					tk_n += 1
			if gs.ss.fw != null and stop_in_fw > 0:
				in_fw += 1
				if in_fw > stop_in_fw:
					break
		var m: String = next_move(d)
		if m == "":
			return {"gs": gs, "failure": d.failure}
		var r: Dictionary = gs.move(m)
		if not bool(r["ok"]):
			return {"gs": gs, "failure": "move %s refused on %s: %s" % [m, gs.c.screen, r]}
		n += 1
	return {"gs": gs, "moves": n, "fw_fights": fw_n, "tk_fights": tk_n, "failure": "" if n < MAX_MOVES else "move limit"}


func test_switch_on_a_street_run_plays_start_to_finish_on_four_wedge() -> void:
	var r: Dictionary = _run(FwSeamConfigData.FIGHT_FOUR_WEDGE)
	assert_eq(r["failure"], "", str(r.get("failure")))
	var gs: BCampaignSession = r["gs"]
	assert_null(gs.c.street, "the street is over")
	assert_gt(int(r["fw_fights"]), 0, "the street's fights ran on four-wedge")
	var fw_recs: int = 0
	var won: int = 0
	for rec in gs.c.fights:
		if rec.has("fw"):
			fw_recs += 1
			won += 1 if rec["outcome"] == "won" else 0
			assert_true(["won", "lost"].has(String(rec["outcome"])), str(rec))
			assert_ne(rec["type"], StreetNodeState.T_BOSS, "a boss never runs on four-wedge")
	assert_eq(fw_recs, int(r["fw_fights"]), "each four-wedge fight left its street record")
	assert_gt(won, 0, "the scripted player wins a four-wedge fight and the street goes on to its reward")
	gut.p("FWB9 ON: %d moves, %d four-wedge fights (%d won), %d Takeover, end screen %s" % [r["moves"], r["fw_fights"], won, r["tk_fights"], gs.c.screen])


func test_switch_off_the_same_street_run_is_takeover_unchanged() -> void:
	var r: Dictionary = _run(FwSeamConfigData.FIGHT_TAKEOVER)
	assert_eq(r["failure"], "", str(r.get("failure")))
	var gs: BCampaignSession = r["gs"]
	assert_null(gs.c.street, "the street is over")
	assert_eq(int(r["fw_fights"]), 0, "no four-wedge fight with the switch off")
	assert_gt(int(r["tk_fights"]), 0)
	for rec in gs.c.fights:
		assert_false(rec.has("fw"), "a Takeover record carries no four-wedge fields")
	var fresh := BCampaignSession.new_campaign(SEED)
	assert_eq(fresh.netrun_fight, FwSeamConfigData.FIGHT_FOUR_WEDGE, "a new campaign takes the shipped switch: four-wedge (FWB32)")


func test_save_mid_four_wedge_fight_loads_and_replays_to_the_same_fight() -> void:
	var r: Dictionary = _run(FwSeamConfigData.FIGHT_FOUR_WEDGE, 3)
	assert_eq(r["failure"], "", str(r.get("failure")))
	var gs: BCampaignSession = r["gs"]
	assert_eq(gs.c.screen, BCampaignState.SCREEN_FIGHT)
	assert_not_null(gs.ss.fw, "stopped inside a four-wedge fight")
	var d: Dictionary = BCampaignSave.save(gs)
	assert_eq(d["netrunFight"], FwSeamConfigData.FIGHT_FOUR_WEDGE, "the save says the switch")
	var g2: Variant = BCampaignSave.load_save(BCampaignSave.from_text(BCampaignSave.to_text(d)))
	assert_true(g2 is BCampaignSession, str(g2))
	if not g2 is BCampaignSession:
		return
	var gl: BCampaignSession = g2
	assert_eq(gl.netrun_fight, FwSeamConfigData.FIGHT_FOUR_WEDGE)
	assert_not_null(gl.ss.fw, "the loaded campaign is in the same four-wedge fight")
	assert_eq(FwFight.digest(gl.ss.fw.state), FwFight.digest(gs.ss.fw.state), "same fight state after the replay")
	var m: String = greedy_move(gs.ss.fw)
	gs.move(m)
	gl.move(m)
	assert_eq(FwFight.digest(gl.ss.fw.state) if gl.ss.fw != null else [], FwFight.digest(gs.ss.fw.state) if gs.ss.fw != null else [], "and it plays on alike")
	var bad: Dictionary = d.duplicate(true)
	bad["netrunFight"] = "waves"
	var refused: Variant = BCampaignSave.load_save(bad)
	assert_true(refused is Dictionary and not bool((refused as Dictionary)["ok"]), "an unknown fight is refused cleanly")


func test_the_street_opens_the_four_wedge_scene_and_continue_returns_to_the_street() -> void:
	var r: Dictionary = _run(FwSeamConfigData.FIGHT_FOUR_WEDGE, 1)
	assert_eq(r["failure"], "", str(r.get("failure")))
	var game: BGame = add_child_autofree(load(GAME_SCENE).instantiate())
	game.save_path = SAVE
	game.gs = r["gs"]
	game.refresh()
	var screen: FwFightScreen = game.view as FwFightScreen
	assert_not_null(screen, "a four-wedge street fight shows scenes/fw/fw_fight.tscn")
	if screen == null:
		return
	assert_true(screen.bound)
	assert_eq(screen.controller.state, game.gs.ss.fw.state, "the screen shows the session's fight")
	var guard: int = 0
	while not game.gs.ss.fw.is_over() and guard < 200:
		guard += 1
		var m: String = greedy_move(game.gs.ss.fw)
		var n0: int = game.gs.inputs.size()
		if m == FwStreetAdapter.MOVE_SEND:
			screen.view.send_it_pressed.emit()
		else:
			var hs: PackedStringArray = m.substr(FwStreetAdapter.MOVE_PLAY.length()).split(FwStreetAdapter.SLOT_SEP)
			var h: int = int(hs[0])
			var slot: int = int(hs[1])
			screen.view.card_picked.emit(h)
			if slot >= 0:
				screen.view.wedge_clicked.emit(game.gs.ss.fw.state.pos(slot, game.gs.ss.fw.content.cfg))
			elif screen.controller.picked == h:
				screen.view.card_picked.emit(h)
		assert_eq(game.gs.inputs.size(), n0 + 1, "the screen's %s became one campaign move" % m)
		assert_eq(game.view, screen, "the same screen stays up through the fight")
	assert_true(game.gs.ss.fw.is_over())
	screen.view.new_fight_pressed.emit()  # the end panel's CONTINUE
	assert_null(game.gs.ss.fw if game.gs.ss != null else null, "the fight was handed back")
	assert_ne(game.gs.c.screen, BCampaignState.SCREEN_FIGHT)
	assert_false(game.view is FwFightScreen, "the street's next screen replaced the fight scene")


## A card and SEND IT skip what the campaign reads after every other move (`BCampaignSession.move`): reading it anyway finds nothing new.
func test_nothing_outside_the_fight_changes_while_it_is_fought() -> void:
	var d := BJumpDriver.new()
	BJumpDriver.enable()
	d.gs = BCampaignSession.new_campaign(SEED)
	var gs: BCampaignSession = d.gs
	var told := func() -> String:
		return var_to_str([gs.c.doc_fx, gs.c.doc_combos, gs.c.doc_ms, gs.c.root_dmg, gs.archive.to_dict(), gs.crew_book.people, gs.crew_book.won_by, gs.digest()])
	var looked := 0
	for i in MAX_MOVES:
		if gs.c.screen == BCampaignState.SCREEN_END or looked == LOOKS:
			break
		var m := next_move(d)
		if m == "":
			break
		gs.move(m)
		if FwStreetAdapter.is_move(m):
			var before: String = told.call()
			gs.cell_step()
			gs.archive.sweep(gs)
			gs.crew_book.sweep(gs)
			assert_eq(told.call(), before, "after %s, move %d" % [m, i])
			looked += 1
	assert_eq(looked, LOOKS)
