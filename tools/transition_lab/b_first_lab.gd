extends Control
## Films the start of the joined game, with saves of its own and only what a player can press: from the title by START through the first night to the first
## run, and practice there and back.
##   bash tools/cloud/render.sh <out.avi> 20 res://tools/transition_lab/b_first_lab.tscn -- first [skip] [next] | later | practice | leave | dark
## `later`: another campaign is saved already, the night is short. `leave`: practice is left in the middle. `dark`: the lights of QUIT, without the end of the program.

const DIR := "user://first_lab"
const SEED := 2
const LOOK := 1.0
const LONGEST := 90.0
const TURNS := 12
const CARDS := 6

var game := BGame.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var at := ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(at)
	for f in DirAccess.get_files_at(at):
		DirAccess.remove_absolute(at.path_join(f))
	var args := OS.get_cmdline_user_args()
	game.slots = BSaveSlots.new(DIR)
	game.save_path = game.slots.path_of(1)
	game.session_log_on = false
	if "later" in args:
		BSaveFile.write_atomic(game.slots.path_of(1), BCampaignSave.to_text(BCampaignSave.save(BCampaignSession.new_campaign(SEED))))
	add_child(game)
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _wait(LOOK * 2.5)
	if "practice" in args or "leave" in args:
		await _practice("leave" in args)
	elif "dark" in args:
		LightsOut.start(_title(), _title().city.look.quit_seconds, _title().city.go_dark, func() -> void: pass)
		await _wait(_title().city.look.quit_seconds)
	else:
		await _first()
	await _wait(LOOK * 2.0)
	get_tree().quit()


func _title() -> BTitleView:
	return game.view as BTitleView


func _page() -> BCityPage:
	return game.view as BCityPage


func _first() -> void:
	(_title().verbs[BTitleView.VERB_OVERTHROW] as VerbSticker).pressed.emit()
	await _until(func() -> bool: return _title().page_name == BTitleView.NEW)
	await _wait(LOOK * 1.5)
	_title().choices.start.pressed.emit()
	await _until(func() -> bool: return game.gs != null and game.gs.c.screen == BCampaignState.SCREEN_OPS and RunBridge.under_way() == null)
	await _wait(LOOK * 1.5)
	for i in game.gs.pick_n():
		game.apply_intent("op:%s" % game.gs.c.cand[i].cls)
		await _wait(LOOK)
	game.apply_intent("start")
	await _until(func() -> bool: return _page() != null and _page().sign_of(&"network") != null)
	await _wait(LOOK * 2.5)
	var view := _page().round.view
	view.pick_site(view.model.places()[0])
	await _wait(LOOK * 1.5)
	view.send_person(view.model.at_hand()[0])
	await _wait(LOOK * 1.5)
	view.go()
	await _until(func() -> bool: return _page() == null)
	await _until(func() -> bool: return game.view is FwFightScreen and not game.stage.moving())
	await _wait(LOOK * 1.5)
	if "skip" in OS.get_cmdline_user_args():
		game.apply_intent(StreetSession.MOVE_SKIP)
	else:
		for i in TURNS:
			if game.gs.ss.fw.is_over():
				break
			await _turn(game.view as FwFightScreen, game.gs.ss.fw)
		await _wait(LOOK * 1.5)
		print("first fight: ", game.gs.ss.fw.outcome())
		game.apply_intent(FwStreetAdapter.MOVE_CONTINUE)
	await _until(func() -> bool: return game.view == null and not game.stage.moving())
	await _wait(LOOK * 2.0)
	var next: String = game.stage.run.options[0]
	game.stage.view.select(next)
	await _wait(LOOK)
	game.stage.view.confirm()
	await _until(func() -> bool: return game.view is FwFightScreen and not game.stage.moving())
	if "next" in OS.get_cmdline_user_args():  # and the first fight of the run's own
		for i in TURNS:
			if game.gs.ss.fw.is_over():
				break
			await _turn(game.view as FwFightScreen, game.gs.ss.fw)
		await _wait(LOOK * 1.5)
		print("next fight: ", game.gs.ss.fw.outcome())
		game.apply_intent(FwStreetAdapter.MOVE_CONTINUE)
		await _wait(LOOK * 3.0)


func _practice(leaves: bool) -> void:
	(_title().more_rows[&"practice"] as Button).pressed.emit()
	var page := _title().get_node(^"Practice") as BPracticePage
	await _until(func() -> bool: return page.screen != null)
	await _wait(LOOK * 1.5)
	for i in 1 if leaves else TURNS:
		if page.fight.is_over():
			break
		await _turn(page.screen, page.fight)
	await _wait(LOOK * 2.0)
	print("practice: ", page.fight.outcome(), " in turn ", page.fight.state.turn)
	page.screen.intent.emit(StreetSession.MOVE_SKIP if leaves else FwStreetAdapter.MOVE_CONTINUE)
	await _until(func() -> bool: return _title().page_name == BTitleView.MAIN)


## The turn as the guide wants it, else the first cards that can be played.
func _turn(screen: FwFightScreen, fight: FwStreetAdapter) -> void:
	var s := fight.state
	for i in CARDS:
		var step := FwGuide.step(s, fight.content)
		if not step.is_empty() and String(step["do"]) == FwGuideData.STEP_SEND:
			break
		var m := _any(screen) if step.is_empty() else FwStreetAdapter.play_move(s.hand.find(String(step["k"])), int(step["i"]))
		if m == "":
			break
		screen.intent.emit(m)
		await _wait(LOOK * 0.7)
	screen.view.send_it_pressed.emit()
	await get_tree().process_frame
	await _until(func() -> bool: return not screen.view.is_playing())
	await _wait(LOOK * 0.7)


func _any(screen: FwFightScreen) -> String:
	var ctl := screen.controller
	for h in ctl.state.hand.size():
		if not ctl.playable(h):
			continue
		if not ctl.needs_wedge(h):
			return FwStreetAdapter.play_move(h, FwFightController.NO_SLOT)
		for slot: int in ctl.legal_slots(h):
			return FwStreetAdapter.play_move(h, slot)
	return ""


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _until(there: Callable) -> void:
	var t := 0.0
	while not there.call() and t < LONGEST:
		t += get_process_delta_time()
		await get_tree().process_frame
