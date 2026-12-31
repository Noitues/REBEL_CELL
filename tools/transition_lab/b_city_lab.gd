extends Control
## Films the joined game's round on the city: the first runs of a new campaign, as a player would press them. Of the rooms only the first is seen, its
## fight won at once; then the run is won by the rules' own end of a street.
##   bash tools/cloud/render.sh <out.avi> 20 res://tools/transition_lab/b_city_lab.tscn -- [rounds] [hq: the run at their HQ, with three of their powers out] [lost: a run that is lost, with credits]
##   [doors: HQ and MARKET] [choices: a level is given and a doctrine put on /root, by a hand]

const SEED := 2
const LOOK := 0.9
const LONGEST := 60.0

var game := BGame.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game.autosave = false
	game.session_log_on = false
	add_child(game)
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	game.gs = BCampaignSession.new_campaign(SEED, null, null, BCitySource.maker())
	game.gs.guided_first = false
	for i in game.gs.pick_n():
		game.gs.move("op:%s" % game.gs.c.cand[0].cls)
	game.apply_intent("start")
	var rounds := 2
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int():
			rounds = int(a)
	if "hq" in OS.get_cmdline_user_args():
		await _their_hq()
		rounds = 0
	if "lost" in OS.get_cmdline_user_args():
		await _lost()
		rounds = 0
	if "doors" in OS.get_cmdline_user_args():
		await _doors()
		rounds = 0
	if "choices" in OS.get_cmdline_user_args():
		await _choices()
		rounds = 0
	for i in rounds:
		await _round(i % 2 == 0)
	await _wait(LOOK * 2.0)
	get_tree().quit()


func _page() -> BCityPage:
	return game.view as BCityPage


func _round(moves_in: bool) -> void:
	await _wait(LOOK * 1.5)
	var view := _page().round.view
	view.pick_site(view.model.places()[0])
	await _wait(LOOK * 1.5)
	view.send_person(view.model.at_hand()[0])
	await _wait(LOOK * 1.5)
	view.go()
	await _until(func() -> bool: return _page() == null)
	await _wait(LOOK * 1.5)
	await _room()
	_win()
	await _until(func() -> bool: return game.view is BNetrunRewardView)  # the street is taken, then the loot lies over it
	await _wait(LOOK * 2.0)
	game.apply_intent("nr:skip")
	await _until(func() -> bool: return _page() != null and (_page().sign_of(&"back") != null or _page().sign_of(&"network") != null))
	await _wait(LOOK * 2.0)
	if _page().sign_of(&"back") != null:
		await _until(_page().asking)
		if moves_in:
			_page().sign_of(&"move_in").mouse_entered.emit()
			await _wait(LOOK * 2.0)
		var answer := _page().sign_of(&"move_in") if moves_in else _page().sign_of(&"back")
		answer.pressed.emit()
	await _wait(LOOK * 1.5)
	if _page() != null and not _page().facts.model.far.is_empty():
		var e := InputEventMouseMotion.new()
		e.position = _page().round.view.marks.px(_page().round.view.marks.far()[0])
		_page().round.view._point(e)
		await _wait(LOOK * 1.5)
	if _page() != null and _page().sign_of(&"raid") != null:
		game.gs.move("dev:calm")
		game.refresh()


## HQ and MARKET over the hand: pointed at, pressed, and shut again.
func _doors() -> void:
	game.gs.c.credits = 140
	game.refresh()
	for door: StringName in [&"hq", &"market"]:
		await _wait(LOOK * 1.5)
		_page().sign_of(door).mouse_entered.emit()
		await _wait(LOOK)
		_page().sign_of(door).pressed.emit()
		await _wait(LOOK * 3.0)
		WorldPanels.layer().toggle(&"hq")


## What a won run brings to be chosen: a level on CREW's page, a doctrine on /root.
func _choices() -> void:
	var g := game.gs
	g.levels.won()
	g.c.doc_runs = 5
	g.cell_step()
	game.refresh()
	var hand := LabHand.new(PanelLayer.LAYER + 5, Vector2(760, 560))
	hand.word = "CHOICES"
	add_child(hand)
	var view := _page().round.view
	await hand.wait(LOOK)
	await hand.go(view.signs._corner(0))
	hand.press("the level's sign on the photo")
	var panels := WorldPanels.layer()
	await _until(func() -> bool: return panels.page() is PanelRosterPage and panels.page().asks())
	await hand.wait(LOOK)
	var pick := (panels.page() as PanelRosterPage).book.get_node("TalentPickPanel") as TalentPickPanel
	pick.wheel.place_in_order()
	await hand.wait(LOOK * 0.5)
	pick.intent.emit(pick.move_text())
	await _until(func() -> bool: return not panels.standing())
	await hand.wait(LOOK)
	await hand.go(view.marks.get_global_transform() * view.marks.px(CityViewModel.HOME))
	hand.press("our HQ")
	await hand.wait(LOOK)
	var hq := game.overlay as HqTable
	await _until(func() -> bool: return hq.picked_place == HqTable.ROOT and not hq.moving())
	await hand.wait(LOOK)
	await hand.go(((hq.page as HqRootPage).pieces[1] as Control).get_global_rect().get_center())
	hand.press("a doctrine")
	await hand.wait(LOOK * 0.5)
	await hand.go(hq.wedge_middle(4))
	hand.press("its wedge")
	await _until(func() -> bool: return game.overlay == null)


## Somebody does not come back, and 30 of the credits are gone with them.
func _lost() -> void:
	var g := game.gs
	g.add_op(g.c.crew[0].cls, g.c.crew[0])
	g.c.credits = 40
	game.refresh()
	await _wait(LOOK * 1.5)
	var view := _page().round.view
	view.pick_site(view.model.places()[0])
	view.send_person(view.model.at_hand()[0])
	await _wait(LOOK)
	view.go()
	await _until(func() -> bool: return _page() == null)
	await _wait(LOOK)
	var o := g.c.op(g.c.street.op)  # as `StreetSession` does it
	g.c.lost_ops.append(o.cs)
	g.c.crew.erase(o)
	g.c.credits = 10
	g.to_city(true)
	game.refresh()
	await _until(func() -> bool: return _page() != null and _page().sign_of(&"network") != null)


func _their_hq() -> void:
	var g := game.gs
	for s in g.c.sites:
		if int(s["tier"]) < 3 or String(s["id"]) in ["A3", "B3", "D3"]:
			g.claim_site(s, StreetState.new())
	g.c.stn_at[g.c.crew[0].id] = "A3"
	g.c.screen = BCampaignState.SCREEN_MAP
	game.refresh()
	await _wait(LOOK * 2.0)
	var view := _page().round.view
	view.pick_site(CityViewModel.THEIRS)
	await _wait(LOOK * 1.5)
	view.send_person(0)
	await _wait(LOOK * 1.5)
	view.go()
	await _until(func() -> bool: return _page() == null)
	await _wait(LOOK * 1.5)
	await _room()


## The first room, its fight won at once: the camera ends where a run really ends, in a room.
func _room() -> void:
	BCampaignSession.dev_allowed = true
	if game.stage.run == null:
		return
	game.apply_intent("go:" + String(game.stage.run.options[0]))
	await _until(func() -> bool: return game.view is FwFightScreen and not game.stage.moving())
	await _wait(LOOK)
	game.apply_intent("dev:win")
	await _wait(LOOK * 1.5)
	game.apply_intent(FwStreetAdapter.MOVE_CONTINUE)
	await _until(func() -> bool: return game.view != null and not game.view is FwFightScreen and not game.stage.moving())
	await _wait(LOOK)


## The street is cleared, as `StreetSession` says it at its end; the page of its reward is passed.
func _win() -> void:
	var g := game.gs
	g.c.street.done = true
	g._after_street(StreetSession.OVER_CLEARED)
	game.refresh()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _until(there: Callable) -> void:
	var t := 0.0
	while not there.call() and t < LONGEST:
		t += get_process_delta_time()
		await get_tree().process_frame
