extends Node
## S8a capture pack: plays a seeded Campaign B through the screens (the flow driver's moves, fed to the session via
## the game root) and saves one PNG per screen state for the contact sheet. Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_capture.tscn -- --out=<dir> [--seed=N]`.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const MAX_STEPS := 2000
const SETTLE := 6
const CITY_SETTLE := 90
## Cap (frames) on the wait for a 3D city to be built before its shot (the first map shot was taken before it appeared).
const CITY_WAIT_CAP := 1800

var out_dir: String = "user://b_capture"
var seed_n: int = 7
var game: BGame = null
var shots: Dictionary = {}
## `--until=reward`: stop after the first reward screen (the PTS1 sheet: fight, street, reward).
var until_reward: bool = false
## `--settle=N`: frames to wait before a non-city shot (the screen transitions and the reward flight need ~200 on a real display).
var settle_n: int = SETTLE
## JUMPFIX: fights are passed with dev:win once the fight shot is taken, and Heat is added across the first raid mark once a site
## is claimed, so the pack reaches the raid brief and board (the greedy fight policy loses the first street of seed 2).
## `--play-fights` plays the fights with the flow driver instead (and may end the run before any raid).
var play_fights: bool = false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--settle="):
			settle_n = int(a.substr(9))
		elif a == "--play-fights":
			play_fights = true
		elif a == "--until=reward":
			until_reward = true
		elif a.begins_with("--seed="):
			seed_n = int(a.substr(7))
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String, settle: int = -1) -> void:
	await _frames(settle if settle >= 0 else settle_n)
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(name + ".png"))
	shots[name] = true
	print("b_capture: ", name)


## Waits (capped) until `ready` returns true: the 3D city of the shown view is built.
func _wait_city(ready: Callable) -> void:
	for i in CITY_WAIT_CAP:
		if ready.call():
			return
		await get_tree().process_frame
	print("b_capture: city wait hit the cap")


func _map_city_built() -> bool:
	if game.view.has_method("city_built"):
		return bool(game.view.call("city_built"))  # RC1b: the map's own CityView3D on the campaign's city
	var city: NeonCity = game.view.get_node_or_null("CityBackdrop") as NeonCity
	return city == null or (city.view3d != null and city.view3d.built())


func _run() -> void:
	await _shot("01_title")
	game.new_campaign(seed_n)
	# the windowed game makes the session on a worker behind the loading veil: wait (capped) for it
	for i in CITY_WAIT_CAP:
		if game.gs != null:
			break
		await get_tree().process_frame
	game.apply_intent(Driver.next_move(game.gs))
	await _shot("02_class_pick")
	for n in MAX_STEPS:
		var c: BCampaignState = game.gs.c
		var sc: String = c.screen
		if sc == BCampaignState.SCREEN_MAP and not shots.has("03_map"):
			await _wait_city(_map_city_built)
			await _shot("03_map", CITY_SETTLE)
		elif sc == BCampaignState.SCREEN_NETRUN and not shots.has("04_street"):
			await _wait_city(func() -> bool: return game.view != null and game.view.has_method("next_ids") and bool(game.view.call("city_built")))  # art T1: the map view can still be up while the jack-in plays
			var v: Control = game.view
			await _wait_city(func() -> bool: return bool(v.call("city_built")))
			await _shot("04_street", CITY_SETTLE)
			var nx: Array = v.call("next_ids") if v.has_method("next_ids") else []
			v.call("set_hover", nx[0] if not nx.is_empty() else -1)
			await _shot("04b_street_hover")
		elif sc == BCampaignState.SCREEN_NETRUN and c.street.path.size() >= 3 and not shots.has("04c_street_mid"):
			var vm: Control = game.view
			await _wait_city(func() -> bool: return bool(vm.call("city_built")))
			await _shot("04c_street_mid", CITY_SETTLE)
		elif sc == BCampaignState.SCREEN_FIGHT and not shots.has("05_fight") and (_fw_on() or c.fight.outcome == ""):
			await _fight_shots()
		elif sc == BCampaignState.SCREEN_REWARD and not shots.has("08_reward") and c.offer.kind != StreetOfferState.K_LOST:
			await _shot("08_reward")
			if until_reward:
				break
		elif sc == BCampaignState.SCREEN_SAFE and not shots.has("09_mainframe"):
			await _shot("09_mainframe")
		elif sc == BCampaignState.SCREEN_EVENT and not shots.has("10_terminal"):
			await _shot("10_terminal")
		elif sc == BCampaignState.SCREEN_MAP and not game.gs.claimed_ids().is_empty() and not shots.has("11_map_claimed"):
			await _shot("11_map_claimed", SETTLE)
			game.toggle_log()
			await _shot("12_log_panel")
			game.toggle_log()
		elif sc == BCampaignState.SCREEN_BRIEF and not shots.has("13_brief_route"):
			# RC1b: the briefing with the raid's whole route on the real city.
			await _wait_city(func() -> bool: return game.view.get("_city") == null or (game.view.get("_city") as CityView3D).built())
			await _shot("13_brief_route", CITY_SETTLE)
		elif sc == BCampaignState.SCREEN_RAID and not shots.has("14_raid_board"):
			await _wait_city(func() -> bool: return game.view.get("_city") == null or (game.view.get("_city") as CityView3D).built())
			await _shot("14_raid_board", CITY_SETTLE)
			break
		# TOOLS1: a move waits for the jack-in to land (a lost street fight answered before the dive ended rebuilt the street view
		# over a session with no street: Nil `runner`); a player never moves that fast
		for i in BGame.JACK_WAIT_FRAMES:
			if not game.jacking:
				break
			await get_tree().process_frame
		var m: String = Driver.next_move(game.gs)  # FWB32: plays four-wedge fights too (the shipped street fight)
		if not play_fights:
			m = _dev_move(m)
		if m == "":
			print("b_capture: driver has no move on screen ", c.screen)
			break
		var r: Dictionary = game.apply_intent(m)
		if not bool(r["ok"]):
			print("b_capture: refused ", m, " ", r)
			break
		if c.screen == BCampaignState.SCREEN_FIGHT and not _fw_on() and c.fight.outcome != "" and not shots.has("07_fight_end"):
			await _shot("07_fight_end")
	print("b_capture: done ", shots.keys(), " screen ", game.gs.c.screen, " moves ", game.gs.inputs.size())
	get_tree().quit(0)


## JUMPFIX: the pack's dev moves (BJumpDriver's vocabulary): a fight after its shot is won, a claimed map announces the raid.
func _dev_move(m: String) -> String:
	var c: BCampaignState = game.gs.c
	BJumpDriver.enable()
	if c.screen == BCampaignState.SCREEN_FIGHT and shots.has("05_fight"):
		var fw_over: bool = game.gs.ss != null and game.gs.ss.fw != null and game.gs.ss.fw.is_over()
		var tk_over: bool = c.fight != null and c.fight.outcome != ""
		return BJumpDriver.MOVE_CONTINUE if fw_over or tk_over else BJumpDriver.DEV_WIN
	if c.screen == BCampaignState.SCREEN_MAP and shots.has("11_map_claimed") and c.adv.is_empty() and c.raid_q.is_empty():
		var d := BJumpDriver.new()
		d.gs = game.gs
		return "dev:heat:%d" % d._heat_to_next_mark()
	return m


## FWB32: the street fight on screen is four-wedge (the shipped default; `c.fight` is Nil then).
func _fw_on() -> bool:
	return game.gs != null and game.gs.ss != null and game.gs.ss.fw != null


func _fight_shots() -> void:
	if _fw_on():
		await _frames(CITY_SETTLE)  # the four-wedge scene mounts on the loader; one shot of the shipped fight
		await _shot("05_fight")
		return
	var v: Control = game.view
	var fc: Dictionary = v.get("fc")
	var hit: int = int((fc["trace"] as Array)[0]["target"]) if not (fc["trace"] as Array).is_empty() else 0
	v.call("set_hover", hit)
	await _shot("05_fight")
	var fs: TakeoverSession = game.gs.ss.fs
	for hi in fs.s.deck.hand.size():
		var card: TakeoverCardState = fs.s.deck.hand[hi]
		if not TakeoverSession.TARGETED.has(fs.C.card(card.k).target) or not fs.why_not(card).is_empty():
			continue
		v.call("set_hover", -1)
		v.call("press_card", hi)
		v = game.view
		for i in fs.s.segs.size():
			if fs.can_target(card, i):
				v.call("set_hover", i)
				break
		await _shot("06_fight_held")
		for i in fs.s.segs.size():
			if not fs.can_target(card, i):
				v.call("set_hover", i)
				v.call("click_wedge", i)
				break
		await _shot("06b_fight_cannot_stick")
		v.call("_drop")
		break
