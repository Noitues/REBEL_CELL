extends Control
## Plays the joined game by itself and takes one still of every part of it, as a player sees it: `--chapter=start|run|panels|raid|end`, each a game of its
## own, so that one that fails costs only its own pictures. Everything goes through `BGame` and the views' own functions; only the fights that are not on a
## picture are won by the dev move, and the campaign of a later chapter is brought there by the jump pilot. `whole_game.py` runs all of them and lays the sheets.
##   ... whole_game.tscn -- --chapter=raid --out=<dir> [--watch=0.5]      (--watch: a small picture every so many seconds, to choose a moment by)
## Prints "SHOT <name>" for every still, "NEVER <what>" when something did not come.

const GAME := preload("res://scenes/b/b_game.tscn")
const SAVE := "user://whole_game.save"
const PILOT := preload("res://tests/integration/test_fwb9_street_run.gd")
const SEED := 2
## Cards of the first turn before it is sent and the second one is shown, and the turn the fight is over by.
const PLAYED := 2
const TURNS := 40
## How long a page rests before its picture (s), and how long something may take (s of the clock on the wall: cities are built beside the picture).
const REST := 1.6
const LONGEST := 500.0
const QUALITY := 0.93
const WATCHED := 640
## Places won before the panels and the raid, and people in the crew then.
const SITES := 4
const CREW := 4
## What the campaign with the panels has: credits, talents of the first person, doctrines on these wedges; so many runs bring a doctrine.
const CREDITS := 64
const LEARNED := 2
const WEDGES: Array[int] = [1, 4]
const RUNS := 5
## Moments on the way: the camera has so little of the city's slant left and sees the street; so much of the way into a room is done and all of it is in
## sight; so long after a combo's name (s) all of it has happened.
const DIVE := 0.45
const ROOM := 0.5
const BURNS := 5.0

var game: BGame
var _pilot := BJumpDriver.new()
var _out := ""
var _watch := 0.0
var _clock := 0.0
var _next := 0.0
var _chapter := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	process_mode = PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("=")
		match q[0]:
			"chapter":
				_chapter = q[1]
			"out":
				_out = q[1]
			"watch":
				_watch = float(q[1])
	AudioDirector.muted = true
	RunWorld.forced = true
	BCityPage.forced = true
	BJumpDriver.enable()
	DirAccess.make_dir_recursive_absolute(_out)
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	await get_tree().process_frame
	game = GAME.instantiate()
	game.process_mode = PROCESS_MODE_PAUSABLE
	game.autosave = false
	game.session_log_on = false
	game.save_path = SAVE
	add_child(game)
	await call("_" + _chapter)
	print("CHAPTER DONE ", _chapter)
	get_tree().quit()


# --- From the title to the first reward -------------------------------------------------------

func _start() -> void:
	await _wait(REST * 2.0)
	await _shot("title")
	game.view.call("show_options")
	await _wait(REST)
	await _shot("options")
	game.view.call("close_options")
	await _wait(0.5)
	var title := game.view as BTitleView
	title.press_new()
	await _until("the page of a new campaign", func() -> bool: return title.page_name == BTitleView.NEW)
	await _wait(REST * 2.0)
	await _shot("new_campaign")
	title.start_campaign(SEED)
	await _until("the first operative", func() -> bool:
		return game.gs != null and game.gs.c.screen == BCampaignState.SCREEN_OPS and not game.loading() and RunBridge.under_way() == null)
	game.gs.guided_first = false  # the fight as it is from the second on: the first one is led by an arrow
	await _wait(0.5)
	game.apply_intent("op:" + game.gs.c.cand[0].cls)
	await _wait(REST)
	await _shot("first_operative")
	game.apply_intent("start")
	await _city()
	await _until("the end of the night", func() -> bool:
		var night := FirstNight.under_way(_page().round)
		return night == null or not night.motion_running())
	await _wait(REST * 2.0)
	await _shot("city_first_evening")
	var view := _page().round.view
	view.pick_site(view.model.places()[0])
	await _wait(REST)
	view.send_person(view.model.at_hand()[0])
	await _wait(REST)
	view.go()
	var world := World.of_session()
	await _until("the street in sight", func() -> bool: return world.shown().pitch < world.look.pitch_deg * DIVE)
	await _shot("jack_in")
	await _street()
	await _wait(REST)
	var street := game.stage.view
	var room := String(game.stage.run.options[0])
	street.select(room)
	await _wait(REST)
	await _shot("street")
	street.set_base_view(StreetRouteRules.View.OVERVIEW)
	await _wait(REST * 1.5)
	await _shot("street_overview")
	street.set_base_view(StreetRouteRules.View.DECISION)
	await _wait(REST)
	game.apply_intent("go:" + room)
	await _until("the room", func() -> bool: return not game.stage.moving() or street.passage_at() > ROOM)
	await _shot("room_before_the_fight")
	await _until("the fight", func() -> bool: return game.view is FwFightScreen and not game.stage.moving())
	await _wait(REST)
	await _fight(game.view as FwFightScreen)
	await _shot("fight")
	_win_fight()
	await _wait(REST * 1.5)
	await _shot("victory")
	game.apply_intent(FwStreetAdapter.MOVE_CONTINUE)
	await _until("the reward", func() -> bool: return game.view is BRewardScreen and not game.stage.moving())
	await _wait(REST * 2.0)
	await _shot("reward")


## The first turn is sent with part of the hand, for the plain player wins this fight in one; then a card lies, and the next one is in the hand.
func _fight(page: FwFightScreen) -> void:
	var fw := game.gs.ss.fw
	for i in PLAYED:
		game.gs.move(PILOT.greedy_move(fw))
	game.gs.move(FwStreetAdapter.MOVE_SEND)
	game.refresh()
	await _wait(REST)
	var c := page.controller
	var best: String = PILOT.greedy_move(fw)
	if best != FwStreetAdapter.MOVE_SEND:
		game.apply_intent(best)
	await _wait(REST)
	for h in c.state.hand.size():
		if c.playable(h) and c.needs_wedge(h):
			c.pick(h)
			break
	await _wait(REST * 0.5)


## The rest of the fight, played by its rules, so that the wheel under VICTORY is a won one.
func _win_fight() -> void:
	var fw := game.gs.ss.fw
	while not fw.is_over() and fw.state.turn < TURNS:
		game.gs.move(PILOT.greedy_move(fw))
	print("FIGHT %s in turn %d" % [fw.outcome(), fw.state.turn])
	if fw.outcome() != "won":
		print("NEVER a won fight")
	game.refresh()


# --- The rooms without a fight, the way out ---------------------------------------------------

func _run() -> void:
	for kind: Array in [[StreetNodeState.T_SHOP, "shop"], [StreetNodeState.T_EVENT, "stash"]]:
		await _show_campaign(_before(func(n: StreetNodeState) -> bool: return n.type == kind[0]))
		await _street()
		var room := _first_of(func(n: StreetNodeState) -> bool: return n.type == kind[0])
		game.apply_intent("go:%d" % room.id)
		await _until(kind[1], func() -> bool: return game.view != null and game.gs.c.screen != BCampaignState.SCREEN_NETRUN and not game.stage.moving())
		await _wait(REST * 2.0)
		await _shot(kind[1])
	await _show_campaign(_before(func(n: StreetNodeState) -> bool: return n.layer == _pilot.gs.c.street.layers.size() - 1))
	await _street()
	game.apply_intent(_pilot.next_move(BJumpDriver.NETRUN_BOSS))
	await _until("the last fight", func() -> bool: return game.view is FwFightScreen and not game.stage.moving())
	game.apply_intent("dev:win")
	while game.ending.stage == null:
		await _wait(0.8)
		await _until("the door", func() -> bool: return game.stage.opening == null or not game.stage.opening.playing)
		game.apply_intent(_pilot.next_move(BJumpDriver.NETRUN_BOSS))
	var end := game.ending.stage
	await end.rested  # before their papers slide over it
	await _shot("way_out")
	await _wait(REST * 2.0)
	if game.view is BNetrunRewardView:
		await _shot("run_reward")
		game.apply_intent("nr:skip")
	else:
		end.verb.pressed.emit()
	await _city()
	await _until("the news", func() -> bool: return not _page()._telling)
	await _wait(REST)
	await _shot("city_after_a_win")


## A campaign played until a room that `wanted` is one of the next.
func _before(wanted: Callable) -> BCampaignSession:
	_pilot.gs = BCampaignSession.new_campaign(SEED, null, null, BCitySource.maker())
	_pilot.gs.guided_first = false
	for i in BJumpDriver.MAX_MOVES:
		if _pilot.gs.c.screen == BCampaignState.SCREEN_NETRUN and _first_of(wanted) != null:
			break
		_pilot.gs.move(_pilot.next_move(BJumpDriver.NETRUN_BOSS))
	return _pilot.gs


func _first_of(wanted: Callable) -> StreetNodeState:
	for n in _pilot.gs.c.street.next_nodes():
		if wanted.call(n):
			return n
	return null


# --- What can be opened over the city ---------------------------------------------------------

func _panels() -> void:
	var g := _held()
	g.c.credits = CREDITS
	for i in LEARNED:
		g.c.levels = 1
		g.move("talent:%d@0" % g.c.crew[0].id)
	g.c.levels = 0
	for w: int in WEDGES:
		_doctrine_waits(g)
		g.move("doc:pick:0@%d" % w)
	g.levels.won()
	await _show_campaign(g)
	await _city()
	await _wait(REST * 2.0)
	var panels := WorldPanels.layer()
	panels.open(&"crew")
	await _until("CREW", func() -> bool: return panels.standing() and panels.page() is PanelRosterPage)
	await _wait(REST)
	await _shot("crew")
	(panels.page() as PanelRosterPage).book.open_op(g.c.crew[0].id)
	await _wait(REST)
	await _shot("talents")
	panels.close()
	await _until("CREW gone", func() -> bool: return not panels.standing())
	game.open_hq()
	await _until("HQ", func() -> bool: return game.overlay is HqTable)
	var hq := game.overlay as HqTable
	await _wait(REST * 2.0)
	await _shot("hq_table")
	game._close_overlay()
	_doctrine_waits(g)
	game.refresh()
	await _wait(REST)
	game.open_hq()
	hq = game.overlay as HqTable
	await _wait(REST * 2.0)
	if hq.picked_place < 0:
		hq.pick(HqTable.ROOT)
	await _until("/root", func() -> bool: return hq.picked_place == HqTable.ROOT and not hq.moving())
	await _wait(REST)
	await _shot("hq_root")
	game._close_overlay()
	await _wait(REST)
	panels.open(&"pause")
	await _wait(REST * 1.5)
	await _shot("pause")


func _doctrine_waits(g: BCampaignSession) -> void:
	g.c.doc_runs = RUNS
	g.cell_step()


## The campaign of the whole sheet, played by the bot from its first move: until `stop` says so, for the panels, the raid and the end alike. So the
## people of the roster are those of the case file.
func _played(stop: Callable) -> BCampaignSession:
	BCampaignBot.enable()
	var bot := BCampaignBot.new()
	bot.gs = BCampaignSession.new_campaign(SEED, null, null, BCitySource.maker(), true, bot.fight)
	for i in BCampaignBot.MAX_MOVES:
		if stop.call(bot.gs):
			break
		var move := bot.next_move("")
		if move == "" or not bool(bot.gs.move(move)["ok"]):
			print("NEVER the campaign goes on: '%s' on %s" % [move, bot.gs.c.screen])
			break
	bot.gs.guided_first = false
	print("CAMPAIGN on %s, %d places, crew %s" % [bot.gs.c.screen, _ours(bot.gs), bot.gs.c.crew.map(func(o: BOperativeState) -> String: return "%s %s" % [o.cls, o.cs])])
	return bot.gs


static func _ours(g: BCampaignSession) -> int:
	return g.c.sites.filter(func(s: Dictionary) -> bool: return s["state"] == "claimed").size()


## In the middle of it: on the map, with some places and a crew.
func _held() -> BCampaignSession:
	return _played(func(g: BCampaignSession) -> bool:
		return g.c.screen == BCampaignState.SCREEN_MAP and _ours(g) >= SITES and g.c.crew.size() >= CREW \
				and g.c.adv.is_empty() and g.c.doc_offer.is_empty() and g.c.raid_q.is_empty())


# --- A raid -----------------------------------------------------------------------------------

func _raid() -> void:
	var g := _held()
	g.c.raid_q.clear()
	for lever in g.cr.heat_mark_levers:  # up to the next mark
		if g.c.raid_q.is_empty() and g.K.lv(lever) > g.c.heat:
			g.heat_add(g.K.lv(lever) - g.c.heat)
	g.maybe_raid()
	await _show_campaign(g)
	await _city()
	var page := _page()
	await _until("DEFEND", func() -> bool: return page.sign_of(&"raid") != null)
	await _wait(REST)
	page.sign_of(&"raid").pressed.emit()
	await _until("the raid", func() -> bool: return page.raid.trip != null and page.raid.trip.coming != null)
	var trip := page.raid.trip
	await _until("their order", func() -> bool: return trip.coming.hand.verb.is_visible_in_tree())
	await _wait(REST * 2.0)
	await _shot("raid_announced")
	var there := [false]
	trip.at_the_posts.connect(func() -> void: there[0] = true)
	trip.coming.hand.verb.pressed.emit()
	await _until("the posts", func() -> bool: return there[0])
	await _wait(REST * 2.0)
	var live := trip.live
	var player := ComboPlayer.new()
	live.refused.connect(func(why: String) -> void: print("REFUSED ", why))
	var planned := false
	var struck := false
	while live.raid.state.phase != RaidBState.Phase.DONE:
		await _until("the board", func() -> bool: return not live.is_busy() and not live.is_running())
		var move := player.next(live)
		if move.is_empty():
			break
		if not planned and move["do"] == "step":
			planned = true
			trip.board.finish()
			await _wait(REST * 2.0)
			await _shot("raid_planning")
		var combos := live.raid.state.combos.size()
		if move["do"] != "step":
			print("DOES ", move)
		live.play(move)
		await _until("the answer", func() -> bool: return not live.is_busy())
		if live.raid.state.combos.size() > combos:
			print("COMBOS ", live.raid.state.combos.slice(combos).map(func(q: RaidBCombo) -> String: return q.kind))
		if not struck and move["do"] == "spring" and player.is_done():
			await _until("the event", func() -> bool: return trip.board.told() or not trip.board.at_event())
			struck = true
			await _wait(BURNS)
			await _shot("raid_combo")
		trip.board.finish()
	await _wait(REST * 6.0)
	trip.board.tell_now()
	await _wait(REST * 2.0)
	await _shot("raid_end")


# --- The end ----------------------------------------------------------------------------------

func _end() -> void:
	await _show_campaign(_played(func(g: BCampaignSession) -> bool: return g.c.screen == BCampaignState.SCREEN_END))
	await _until("the file", func() -> bool: return not game.view is BEndPage or (game.view as BEndPage).view.file != null)
	await _wait(REST * 3.0)
	await _shot("campaign_file")


# --- Small things -----------------------------------------------------------------------------

func _show_campaign(g: BCampaignSession) -> void:
	_pilot.gs = g
	game.gs = g
	game.refresh()
	await get_tree().process_frame


func _page() -> BCityPage:
	return game.view as BCityPage


func _city() -> void:
	await _until("the city", func() -> bool: return _page() != null and _page().facts != null)


func _street() -> void:
	await _until("the street", func() -> bool:
		return game.stage.view != null and game.stage.view.rig.is_prepared() and not game.stage.moving() and not (_page() != null and _page().holds()))


func _process(delta: float) -> void:
	_clock += delta
	if _watch > 0.0 and _clock >= _next:
		_next = _clock + _watch
		var im := get_viewport().get_texture().get_image()
		im.resize(WATCHED, WATCHED * im.get_height() / im.get_width())
		im.save_jpg(_out.path_join("watch_%s_%06.2f.jpg" % [_chapter, _clock]), 0.8)


func _shot(called: String) -> void:
	if DisplayServer.get_name() != "headless":  # headless: only the way there is tried
		await RenderingServer.frame_post_draw
		var picture := get_viewport().get_texture().get_image()
		picture.save_jpg(_out.path_join(called + ".jpg"), QUALITY)
		if "--scan" in OS.get_cmdline_user_args():
			FileAccess.open(_out.path_join(called + ".json"), FileAccess.WRITE).store_string(JSON.stringify(PageScan.rows(get_tree().root, picture), "\t"))
	print("SHOT %s at %.2f, %d s" % [called, _clock, Time.get_ticks_msec() / 1000])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _until(what: String, there: Callable) -> void:
	var since := Time.get_ticks_msec()
	while not there.call():
		if Time.get_ticks_msec() - since > LONGEST * 1000.0:
			print("NEVER ", what)
			get_tree().quit(1)
			await get_tree().create_timer(1e9).timeout
		await get_tree().process_frame
