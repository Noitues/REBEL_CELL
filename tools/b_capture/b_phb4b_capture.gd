extends "res://tools/b_capture/b_phb4_capture.gd"
## PHB4b capture: the index tabs on the raid board and the raid playback (PHB4 never reached them). Without `--raid` it is the PHB4
## sheet (HQ, shop, brief, ...). With `--raid` the bot plays on to the first raid, then: brief, board (parked + book open), playback
## (parked + book open). Windowed only:
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_phb4b_capture.tscn -- --out=<dir> [--raid]`.


func _view_ready() -> bool:
	return game.view is BRaidView and (game.view as BRaidView).city_built()


func _press_primary() -> void:
	var b: Variant = (game.view as BRaidView).buttons.get("Primary")
	if b is Button:
		(b as Button).pressed.emit()


func _run() -> void:
	if not OS.get_cmdline_user_args().has("--raid"):
		await super._run()
		return
	game.new_campaign(seed_n)
	for i in CITY_WAIT_CAP:
		if game.gs != null:
			break
		await get_tree().process_frame
	game.apply_intent(Driver.next_move(game.gs))
	for n in MAX_STEPS:
		var sc: String = game.gs.c.screen
		if sc == BCampaignState.SCREEN_BRIEF or sc == BCampaignState.SCREEN_RAID:
			break
		await _wait_motion()
		if game.gs.c.screen == BCampaignState.SCREEN_NETRUN:
			var sv: Control = game.view
			await _wait_city(func() -> bool: return bool(sv.call("city_built")))
		var m: String = Driver.next_move(game.gs)
		if m == "" or not bool(game.apply_intent(m)["ok"]):
			break
	for i in CITY_WAIT_CAP:
		if _view_ready():
			break
		await get_tree().process_frame
	await _frames(CITY_SETTLE)
	print("phb4b: screen ", game.gs.c.screen)
	if game.gs.c.screen == BCampaignState.SCREEN_BRIEF:
		await _plain("raid_brief")
		_press_primary()
		await _frames(CITY_SETTLE)
	await _plain("raid_board")
	await _states("raid_board_open", true)
	_press_primary()
	await _frames(CITY_SETTLE)
	var v: BRaidView = game.view as BRaidView
	if v != null and v.step() == BRaidView.STEP_PLAYBACK:
		v.set_tick(v.gs.c.rev["frames"].size() / 2)
		await _frames(CITY_SETTLE)
		await _plain("raid_playback")
		await _states("raid_playback_open", true)
	print("phb4: done ", shots.keys())
	get_tree().quit(0)
