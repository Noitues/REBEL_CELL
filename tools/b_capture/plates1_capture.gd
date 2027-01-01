extends Node
## PLATES1 capture (designer 2026-12-12 "show me each plate"): plays a seeded Campaign B through the screens like the HUD1 pack and, with each
## screenshot, records where the plates / panels / chips / tags / notebook pieces are on screen (global rects by kit class), so a compositor
## can crop them in their real screens. Capture tool only: no game code changes. Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/plates1_capture.tscn -- --out=<dir> [--seed=N]`.
## Writes <out>/<shot>.png and <out>/plates.json ({shots: {name: {w, h, found: [{cls, x, y, w, h, path}]}}}).

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const MAX_STEPS := 2000
const SETTLE := 30
const MOTION_WAIT_CAP := 2400
const CITY_SETTLE := 90
const CITY_WAIT_CAP := 1800
## Frames let to pass after each flow move, so a built view (fight card bakes) settles before the next move replaces it.
const MOVE_PAUSE := 20
## Frames the shop book takes to slide up and open.
const MOTION_WAIT_FRAMES := 240
const HELD_CARRY_AT := Vector2(0.5, 0.64)
## The kit classes looked for (script global names). GlassPanel is a StyleBox and is found through a control's style override.
const CLASSES: Array[String] = ["HudBar", "TerminalChip", "SettingsIconChip", "KraftTag", "BuyButton", "HoldRing", "SegmentMark", "NudgeArrow",
	"TalentPickPanel", "ShopC2Roll", "ShopC2Strip", "HandPage", "StickerSheet", "DeckPocket", "ClosedNotebook", "NotebookCover", "NbTabDock", "DogEarTab"]
const GLASS_SLOTS: Array[String] = ["normal", "panel"]

var out_dir: String = "user://plates1"
var seed_n: int = 7
var game: BGame = null
var shots: Dictionary = {}
var report: Dictionary = {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--seed="):
			seed_n = int(a.substr(7))
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _global_name(n: Node) -> String:
	var s: Script = n.get_script() as Script
	while s != null:
		var g: String = s.get_global_name()
		if CLASSES.has(g):
			return g
		s = s.get_base_script()
	return ""


func _walk(n: Node, found: Array) -> void:
	if n is Control and (n as Control).is_visible_in_tree():
		var c: Control = n as Control
		var r: Rect2 = c.get_global_rect()
		if r.size.x >= 4.0 and r.size.y >= 4.0:
			var g: String = _global_name(n)
			if g != "":
				found.append({"cls": g, "x": r.position.x, "y": r.position.y, "w": r.size.x, "h": r.size.y, "path": str(n.get_path())})
			else:
				for slot in GLASS_SLOTS:
					if c.has_theme_stylebox_override(slot) and c.get_theme_stylebox(slot) is GlassPanel:
						found.append({"cls": "GlassPanel", "x": r.position.x, "y": r.position.y, "w": r.size.x, "h": r.size.y, "path": str(n.get_path())})
						break
	for ch in n.get_children():
		_walk(ch, found)


func _shot(name: String, settle: int = SETTLE) -> void:
	for i in MOTION_WAIT_CAP:
		if not (game.jacking or game.fx.motion_running() or game.jack.motion_running() or _room_settling()):
			break
		await get_tree().process_frame
	await _frames(settle)
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(name + ".png"))
	var found: Array = []
	_walk(game, found)
	report[name] = {"w": img.get_width(), "h": img.get_height(), "found": found}
	shots[name] = true
	_write_report()
	print("plates1: ", name, " found ", found.size())


func _room_settling() -> bool:
	if game.gs == null or not BGame.ROOM_SCREENS.has(game.gs.c.screen) or game.gs.c.street == null:
		return false
	if game.street_bg == null or game.view == null or game.view == game.street_bg:
		return true
	var mo: Object = game.street_bg.get("motion")
	if mo != null and bool(mo.call("motion_running")):
		return true
	return not game.view.visible


func _wait_city(ready: Callable) -> void:
	for i in CITY_WAIT_CAP:
		if ready.call():
			return
		await get_tree().process_frame
	print("plates1: city wait hit the cap")


func _map_city_built() -> bool:
	if game.view.has_method("city_built"):
		return bool(game.view.call("city_built"))
	var city: NeonCity = game.view.get_node_or_null("CityBackdrop") as NeonCity
	return city == null or (city.view3d != null and city.view3d.built())


func _write_report() -> void:
	var f := FileAccess.open(out_dir.path_join("plates.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"shots": report}, "\t"))
	f.close()


func _run() -> void:
	await _shot("01_title")
	BJumpDriver.enable()
	game.new_campaign(seed_n)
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
			await _hq_shots()
			await _menu_shot()
			continue
		elif sc == BCampaignState.SCREEN_NETRUN and not shots.has("04_street"):
			await _wait_city(func() -> bool: return game.view != null and game.view.has_method("next_ids") and bool(game.view.call("city_built")))
			var v: Control = game.view
			await _wait_city(func() -> bool: return bool(v.call("city_built")))
			await _shot("04_street", CITY_SETTLE)
		elif sc == BCampaignState.SCREEN_FIGHT and not shots.has("05_fight") and game.gs.ss != null and (game.gs.ss.fw != null or c.fight != null):
			await _frames(CITY_SETTLE)
			await _shot("05_fight", CITY_SETTLE)
		elif sc == BCampaignState.SCREEN_REWARD and not shots.has("08_reward") and c.offer.kind != StreetOfferState.K_LOST:
			await _shot("08_reward")
			await _stack_shot()
		elif sc == BCampaignState.SCREEN_SAFE and not shots.has("09_mainframe"):
			for i in MOTION_WAIT_CAP:
				if not (game.jacking or game.jack.motion_running() or game.fx.motion_running()):
					break
				await get_tree().process_frame
			game.refresh()
			await _shot("09_mainframe")
			await _shop_book_shots()
		elif sc == BCampaignState.SCREEN_EVENT and not shots.has("10_terminal"):
			await _shot("10_terminal")
		elif sc == BCampaignState.SCREEN_MAP and not game.gs.claimed_ids().is_empty() and not shots.has("11_map_claimed"):
			await _shot("11_map_claimed", SETTLE)
		elif sc == BCampaignState.SCREEN_BRIEF and not shots.has("13_brief_route"):
			await _wait_city(func() -> bool: return game.view.get("_city") == null or (game.view.get("_city") as CityView3D).built())
			await _shot("13_brief_route", CITY_SETTLE)
		elif sc == BCampaignState.SCREEN_RAID and not shots.has("14_raid_board"):
			await _wait_city(func() -> bool: return game.view.get("_city") == null or (game.view.get("_city") as CityView3D).built())
			await _shot("14_raid_board", CITY_SETTLE)
			break
		var m: String = Driver.next_move(game.gs)
		if sc == BCampaignState.SCREEN_FIGHT and game.gs.ss != null and game.gs.ss.fw != null and not game.gs.ss.fw.is_over():
			m = BJumpDriver.DEV_WIN  # the shot of the fight is taken; later fights are passed at once (a played fight is slow and not the subject)
		if m == "":
			break
		var r: Dictionary = game.apply_intent(m)
		if not bool(r["ok"]):
			print("plates1: refused ", m, " ", r)
			break
		await _frames(MOVE_PAUSE)
	await _talent_shot()
	_write_report()
	print("plates1: done ", shots.keys())
	get_tree().quit(0)


func _hq_shots() -> void:
	game.open_hq()
	await _shot("15_hq_disk_map", CITY_SETTLE)
	for tab in ["weapons", "dossier"]:
		game.open_workshop(tab)
		await _shot("16_hq_" + tab, SETTLE)
	game._close_overlay()


func _menu_shot() -> void:
	game.open_menu()
	await _shot("18_menu", SETTLE)
	game._close_overlay()


## The level-up talent pick opens in the HQ after a raid; staged here with a mid-game offer record (as the unit test does).
func _talent_shot() -> void:
	var C: BTalentWheelConfigData = TalentWheel2.cfg()
	var majors: Array = []
	var minors: Array = []
	for id in C.w2_talents:
		var r: Dictionary = C.w2_talents[id]
		if bool(r.get("fw_only", false)):
			continue
		if String(r.get("kind", "")) == TalentWheel2.KIND_MAJOR and not r.has("cross_of") and not bool(r.get("bench_major", false)):
			majors.append(String(id))
		elif String(r.get("kind", "")) == TalentWheel2.KIND_MINOR:
			minors.append(String(id))
	IdSort.sort_ids(majors)
	IdSort.sort_ids(minors)
	var rec: Dictionary = {"id": 1, "cs": "T-1", "cls": "GUNNER", "lv": 3, "xp": 0, "traits": [], "tal": [],
		"offers": [[{"k": majors[0], "m": [minors[0], minors[1]], "ring": 0}]], "wheel": TalentWheel2.empty()}
	game.open_hq()
	await _frames(SETTLE)
	var host: Control = game.overlay if game.overlay != null else game
	TalentPickPanel.open(host, RaidContent.shared(), rec, Callable(), 1, func(_m: String) -> void: pass)
	await _shot("19_talent_pick", SETTLE)


func _fight_shots() -> void:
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
		v.call("carry_to", (v as Control).size * HELD_CARRY_AT)
		for i in fs.s.segs.size():
			if fs.can_target(card, i):
				v.call("set_hover", i)
				break
		await _shot("06_fight_held")
		v.call("_drop")
		break


## The reward book's Slap Stack: the dog-ear tab turns the page to the deck's sticker sheet (what a player does to read the deck).
func _stack_shot() -> void:
	var v: Control = game.view
	if v == null or not v.has_method("open_stack"):
		return
	v.call("open_stack")
	await _frames(CITY_SETTLE)
	await _shot("08b_stack_sheet")
	v.call("close_stack")
	await _frames(SETTLE)


## The shop's SLAP STACK book (the notebook on the counter opens over the shelf): the sticker roll, then one sticker's action strip.
func _shop_book_shots() -> void:
	var v: Control = game.view
	if v == null or not v.has_method("_open_book"):
		return
	v.call("_open_book", true)
	await _frames(MOTION_WAIT_FRAMES)
	await _shot("09b_shop_book")
	var groups: Array = v.get("_groups")
	if not groups.is_empty():
		v.call("_select", String((groups[0] as Dictionary)["key"]))
		await _frames(SETTLE)
		await _shot("09c_shop_strip")
	v.call("_open_book", false)
	await _frames(SETTLE)
