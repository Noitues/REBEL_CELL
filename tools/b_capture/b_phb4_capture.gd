extends "res://tools/b_capture/b_hud1_capture.gd"
## PHB4 capture: the index-tab dock on every screen. Parked shot on each screen; on the map, a fight and the HQ also the book sliding in
## (a few frames after the press) and open. Prints what the dock got per screen (edge, free band, reserve) as "phb4: <name> edge=.. top=..
## reserve=..". Windowed only: `python tools/run_windowed.py --log <file> -- res://tools/b_capture/b_phb4_capture.tscn -- --out=<dir> [--seed=N]`.

const SLIDE_FRAMES := 5


func _log_dock(name: String) -> void:
	var b: BHudBooks = game.books
	b._scan()
	print("phb4: ", name, " edge=", "left" if b.edge_left else "right", " top=", NbTabSlide.stack_top(b.size, b._mirror_all(b.avoid) if b.edge_left else b.avoid), " avoid=", b.avoid.size(), " reserve=", b.reserve)


func _states(name: String, roster: bool) -> void:
	await _frames(SETTLE)
	_log_dock(name)
	await _shot(name + "_a_parked", 2)
	var b: BHudBooks = game.books
	var ok: bool = b.open_roster() if roster else b.open_archive()
	if not ok:
		print("phb4: open refused ", name)
		return
	await _frames(SLIDE_FRAMES)
	await _shot(name + "_b_sliding", 0)
	for i in MOTION_WAIT_CAP:
		if b.stage != null and b.stage.state == NotebookStage.State.OPEN:
			break
		await get_tree().process_frame
	await _shot(name + "_c_open", 20)
	b.close_now()
	await _frames(SETTLE)


func _plain(name: String) -> void:
	await _wait_motion()
	await _frames(SETTLE)
	_log_dock(name)
	await _shot(name + "_a_parked", 2)


func _run() -> void:
	game.new_campaign(seed_n)
	for i in CITY_WAIT_CAP:
		if game.gs != null:
			break
		await get_tree().process_frame
	game.apply_intent(Driver.next_move(game.gs))
	for n in MAX_STEPS:
		var c: BCampaignState = game.gs.c
		var sc: String = c.screen
		if sc == BCampaignState.SCREEN_MAP and not shots.has("map_a_parked"):
			await _wait_city(_map_city_built)
			await _frames(CITY_SETTLE)
			await _states("map", true)
			game.open_hq()
			await _frames(CITY_SETTLE)
			await _states("hq", false)
			game._close_overlay()
		elif sc == BCampaignState.SCREEN_NETRUN and not shots.has("street_a_parked"):
			var v: Control = game.view
			await _wait_city(func() -> bool: return bool(v.call("city_built")))
			await _frames(CITY_SETTLE)
			await _plain("street")
		elif sc == BCampaignState.SCREEN_FIGHT and not shots.has("fight_a_parked") and c.fight.outcome == "":
			await _states("fight", false)
		elif sc == BCampaignState.SCREEN_REWARD and not shots.has("reward_a_parked") and c.offer.kind != StreetOfferState.K_LOST:
			await _plain("reward")
		elif sc == BCampaignState.SCREEN_SAFE and not shots.has("shop_a_parked"):
			await _wait_motion()
			game.refresh()
			await _plain("shop")
		elif sc == BCampaignState.SCREEN_BRIEF and not shots.has("brief_a_parked"):
			await _wait_city(func() -> bool: return game.view.get("_city") == null or (game.view.get("_city") as CityView3D).built())
			await _frames(CITY_SETTLE)
			await _plain("brief")
		elif sc == BCampaignState.SCREEN_RAID and not shots.has("raid_a_parked"):
			await _wait_city(func() -> bool: return game.view.get("_city") == null or (game.view.get("_city") as CityView3D).built())
			await _frames(CITY_SETTLE)
			await _plain("raid")
			break
		var m: String = Driver.next_move(game.gs)
		if m == "" or not bool(game.apply_intent(m)["ok"]):
			break
	print("phb4: done ", shots.keys())
	get_tree().quit(0)


func _wait_motion() -> void:
	for i in MOTION_WAIT_CAP:
		if not (game.jacking or game.fx.motion_running() or game.jack.motion_running() or _room_settling()):
			break
		await get_tree().process_frame
