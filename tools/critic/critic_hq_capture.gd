extends Node
## Critic loop (art, 2026-11-17), UI lane: the HQ workshop screens over the real map. The golden replays (b_sc1_capture)
## have no city (golden mode draws the 2D site grid), so the screens over the map are shot on a seeded city campaign
## (default seed 7) played through BGame by tests/helpers/b_flow_driver.gd to the map after its first netrun. The states
## play does not reach there are set on the shown session (a capture tool, never game code): a recruit pool, credits,
## no offer, a full crew at 0 credits (a paid hire it cannot afford), HQ damage. The talent pick waiting is an aftermath
## move, so that one shot replays golden seed 2 to its first aftermath with an offer (as b_sc1_capture). Shots:
##   recruit, recruit_no_offer, weapons, weapons_bought_sold, weapons_cant_afford, talents_dossier, defense,
##   defense_stage3, recruit_cant_afford (paid), talents_pick_waiting
## Windowed only, through the critic_hires wrapper:
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/critic/critic_hires.tscn -- \
##       --tool=res://tools/critic/critic_hq_capture.tscn --out=<dir> [--seed=7]

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const GOLDEN_FILE := "01_seed2_won.json"
## Frames before a shot: long enough for every grease-pencil word to write on (pencil_write_on is 0.4 s).
const SETTLE := 60
const MAX_STEPS := 4000
const CITY_WAIT_CAP := 1800
const MOTION_WAIT_CAP := 1200
## Credits set for the states that show an affordable buy.
const RICH := 40
## The HQ damage stage of the stage-3 DEFENSE shot.
const DAMAGE_STAGE := 3

var out_dir: String = "user://critic_hq_capture"
var campaign_seed: int = 7
var game: BGame = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--seed="):
			campaign_seed = int(a.substr(7))
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await _frames(SETTLE)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("critic_hq_capture: ", name)


## True when the map is shown, its city drawn and no street move / jack / room fx plays.
func _map_ready() -> bool:
	var v: Control = game.view
	if game.gs.c.screen != BCampaignState.SCREEN_MAP or v == null or game.street_bg != null or game.jacking:
		return false
	if game.fx != null and game.fx.playing():
		return false
	if game.jack != null and game.jack.has_method("playing") and bool(game.jack.call("playing")):
		return false
	return not v.has_method("city_built") or bool(v.call("city_built"))


func _wait(cond: Callable, cap: int) -> void:
	for i in cap:
		if cond.call():
			return
		await get_tree().process_frame
	print("critic_hq_capture: wait hit the cap")


func _settle_street() -> void:
	await _wait(func() -> bool:
		var v: Control = game.view
		return v == null or not v.has_method("city_built") or bool(v.call("city_built")), CITY_WAIT_CAP)
	var v2: Control = game.view
	var z: Variant = v2.get("zoom") if v2 != null and v2.has_method("can_dock") else null
	if z is CityZoomToRun and is_instance_valid(z) and (z as CityZoomToRun).playing:
		(z as CityZoomToRun).complete_motion()
	await _wait(func() -> bool:
		var host: Control = game.street_bg if game.street_bg != null else game.view
		var mo: Variant = host.get("motion") if host != null and host.has_method("can_dock") else null
		return (not (mo is BStreetMotion) or not (mo as BStreetMotion).playing()) and not (game.fx != null and game.fx.playing()), MOTION_WAIT_CAP)


## Plays the city campaign to the map after its first netrun (a site claimed or the street left).
func _to_map_after_netrun() -> bool:
	game.new_campaign(campaign_seed)
	var ran: bool = false
	for step in MAX_STEPS:
		var gs: BCampaignSession = game.gs
		var c: BCampaignState = gs.c
		if c.screen == BCampaignState.SCREEN_NETRUN:
			ran = true
			await _settle_street()
		elif ran and c.screen == BCampaignState.SCREEN_MAP and c.adv.is_empty():
			await _wait(_map_ready, MOTION_WAIT_CAP)
			await _frames(60)
			return true
		var m: String = Driver.next_move(gs)
		if m == "":
			print("critic_hq_capture: no move on ", c.screen)
			return false
		if not bool(game.apply_intent(m)["ok"]):
			print("critic_hq_capture: refused ", m)
			return false
		await _frames(2)
	return false


func _ws_refresh() -> void:
	if game.overlay is BWorkshopScreen:
		(game.overlay as BWorkshopScreen).refresh()
	elif game.overlay != null and game.overlay.has_method("refresh"):
		game.overlay.call("refresh")


func _run() -> void:
	if not await _to_map_after_netrun():
		get_tree().quit(1)
		return
	var gs: BCampaignSession = game.gs
	var c: BCampaignState = gs.c
	# Recruit: a fresh pool, credits to spend
	gs.refresh_rcand()
	c.credits = maxi(c.credits, RICH)
	game.refresh()
	game.open_workshop(BWorkshopScreen.TAB_RECRUIT)
	await _shot("recruit")
	var pool_on: bool = c.rcand_on
	c.rcand_on = false
	_ws_refresh()
	await _shot("recruit_no_offer")
	c.rcand_on = pool_on
	# Weapons: the STASH, a weapon bought (the sold card), then nothing to spend
	game.open_workshop(BWorkshopScreen.TAB_WEAPONS)
	await _shot("weapons")
	var ws := game.overlay as BWeaponsScreen
	var S: Dictionary = ws.shown_station()
	if not S.is_empty():
		var m: String = "arm:w:%s:%d@%d" % [String(S["id"]), ws.index, ws.buyer_op(S).id]
		var b: Variant = ws.buttons.get(m)
		if b is BaseButton and not (b as BaseButton).disabled:
			(b as BaseButton).pressed.emit()
			await _shot("weapons_bought_sold")
	c.credits = 0
	_ws_refresh()
	await _shot("weapons_cant_afford")
	c.credits = maxi(c.credits, RICH)
	# Talents on the map: the dossier
	game.open_workshop(BWorkshopScreen.TAB_TALENTS)
	await _shot("talents_dossier")
	# DEFENSE: the HQ upgrades, whole and at damage stage 3
	game.open_hq()
	await _shot("defense")
	var hp0: int = c.hq_hp
	c.hq_hp = _stage_hp(DAMAGE_STAGE, c.hq_max)
	game.refresh()
	game.open_hq()
	await _shot("defense_stage3")
	c.hq_hp = hp0
	game._close_overlay()
	# Recruit, paid: hire (free while short) up to the crew places, a fresh pool, 0 credits
	for i in gs.K.lv("crewPlaces"):
		if c.crew.size() >= gs.K.lv("crewPlaces") or not c.rcand_on or c.rcand.is_empty():
			break
		game.apply_intent("recruit:" + c.rcand[0].cls)
	gs.refresh_rcand()
	c.credits = 0
	game.refresh()
	game.open_workshop(BWorkshopScreen.TAB_RECRUIT)
	print("critic_hq_capture: crew %d pool %s cost %d" % [c.crew.size(), c.rcand_on, gs.recruit_cost()])
	await _shot("recruit_cant_afford")
	game._close_overlay()
	await _talents_pick()
	print("critic_hq_capture: done")
	get_tree().quit(0)


func _stage_hp(stage: int, hmax: int) -> int:
	var L := BHqDamageLook.shared()
	for hp in range(hmax, -1, -1):
		if L.stage_of(hp, hmax) == stage:
			return hp
	return 0


## The talent pick waiting: golden seed 2 replayed to its first aftermath with an offer (as b_sc1_capture).
func _talents_pick() -> void:
	for rec in Golden.raids_of(GOLDEN_FILE):
		if not (rec.get("after") is Dictionary) or not (rec["after"] as Dictionary).has("at"):
			continue
		var g2: BCampaignSession = Golden.replay(GOLDEN_FILE, [], int(rec["after"]["at"]) + 1)["session"]
		var who: BOperativeState = null
		for o in g2.c.crew:
			if not o.offers.is_empty():
				who = o
				break
		if who == null or g2.c.screen != BCampaignState.SCREEN_AFTER:
			continue
		game.gs = g2
		game.refresh()
		await _frames(30)
		game.open_workshop(BWorkshopScreen.TAB_TALENTS)
		(game.overlay as BTalentsScreen).select_move("talent:%d@1" % who.id)
		await _shot("talents_pick_waiting")
		return
	print("critic_hq_capture: no aftermath with a talent offer")
