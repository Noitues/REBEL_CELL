extends "res://tools/b_capture/b_hud1_capture.gd"
## PHB4 capture: the index-tab dock on every screen. Parked shot on each screen; on the map, a fight and the HQ also the book sliding in
## (a few frames after the press) and open. Prints what the dock got per screen (edge, free band, reserve) as "phb4: <name> edge=.. top=..
## reserve=..". Windowed only: `python tools/run_windowed.py --log <file> -- res://tools/b_capture/b_phb4_capture.tscn -- --out=<dir> [--seed=N]`.

## The dock progress held for the mid-drop shot (the book falling, still turned) and the mid-turn shot (upright, the cover flipping).
const DROP_T := 0.3
const TURN_T := 0.62

var _books: BHudBooks = null


## The game has no dock any more (PAUSE, HQ and CREW hang in the bar, WorldPanels): this one is ours.
func _dock() -> BHudBooks:
	if _books == null:
		_books = BHudBooks.new()
		game.add_child(_books)
	_books.set_session(game.gs)
	return _books


func _log_dock(name: String) -> void:
	var b: BHudBooks = _dock()
	print("phb5: ", name, " dock_rect=", NbTabSlide.dock_rect(b.size), " size=", b.size)


func _states(name: String, roster: bool) -> void:
	await _frames(SETTLE)
	_log_dock(name)
	await _shot(name + "_a_parked", 2)
	var b: BHudBooks = _dock()
	var ok: bool = b.open_roster() if roster else b.open_archive()
	if not ok:
		print("phb4: open refused ", name)
		return
	# PHB6: the dock is held at fixed progress for the mid-drop and mid-turn shots (frozen, then released to land open)
	await _frames(2)
	b.drop_dir = 0
	b._drive(DROP_T)
	await _frames(2)
	await _shot(name + "_b_dropping", 0)
	b._drive(TURN_T)
	await _frames(2)
	await _shot(name + "_c_turning", 0)
	b.drop_dir = 1
	for i in MOTION_WAIT_CAP:
		if b.drop_dir == 0 and b.drop_t >= 1.0:
			break
		await get_tree().process_frame
	await _frames(2)
	await _shot(name + "_d_open", 20)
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
