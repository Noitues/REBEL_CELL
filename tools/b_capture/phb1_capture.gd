extends Node
## PHB1 capture pack: the HUD notebook dock on every screen (`dock_<screen>`), the three ARCHIVE sections opened from the dock
## (`archive_files`, `archive_cell`, `archive_reports`), the cover-open effect mid-flight (`open_<n>`), and a real right-click
## look-up on a fight sticker, before and after (`lookup_before`, `lookup_after`). Windowed only, through
##   python tools/run_windowed.py --log <log> --timeout 900 -- --resolution 1280x720 res://tools/b_capture/phb1_capture.tscn -- --out=<dir>

const SCENE := "res://scenes/b/b_game.tscn"
const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const GOLDEN := "res://tools/proto_web/export/golden_port/campaigns"
const SEED := 2
const SETTLE := 40
const MOVE_CAP := 3000
const GOLDEN_FILE := "02_seed3_won.json"

var out_dir: String = "user://phb1_capture"
var game: BGame = null
var _seen: Dictionary = {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String, settle: int = SETTLE) -> void:
	await _frames(settle)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("phb1_capture: ", name)


func _fresh() -> void:
	if game != null:
		remove_child(game)
		game.queue_free()
		await _frames(2)
	game = load(SCENE).instantiate()
	game.save_path = "user://phb1_capture.save"
	add_child(game)
	await _frames(10)


func _run() -> void:
	await _fresh()
	BJumpDriver.enable()
	var drv := BJumpDriver.new()
	game.gs = BCampaignSession.new_campaign(SEED, null, null, BCitySource.maker())
	drv.gs = game.gs
	game.refresh()
	await _frames(SETTLE)
	var fight_done: bool = false
	for n in MOVE_CAP:
		var c: BCampaignState = game.gs.c
		var key: String = c.screen
		if c.screen == BCampaignState.SCREEN_REWARD and c.offer != null:
			key = "%s_%s" % [c.screen, c.offer.kind]
		if c.screen == BCampaignState.SCREEN_OPS:
			key = ""  # the pilot's own picking; not a screen of the game proper
		if key != "" and not _seen.has(key):
			_seen[key] = true
			game.refresh()
			await _shot("dock_" + key, 60)
			if c.screen == BCampaignState.SCREEN_MAP and not _seen.has("hq"):
				_seen["hq"] = true
				game.open_hq()
				await _shot("dock_hq", 90)
				game._close_overlay()
				await _frames(10)
			if c.screen == BCampaignState.SCREEN_FIGHT and not fight_done:
				fight_done = true
				await _lookup_on_fight()
		if _seen.has("netrun") and _seen.has("fight") and _seen.has("reward_reward") and _seen.has("nreward") and _seen.has("hq"):
			break
		var m: String = drv.next_move(BJumpDriver.HQ_READY)
		if m == "" or not bool(game.gs.move(m)["ok"]):
			break
		game.refresh()
		await _frames(2)
	await _archive_and_open_strip()
	await _raid_shots()
	print("phb1_capture: done")
	get_tree().quit()


## A real right-click on a hand sticker of the fight, with the screen before and the ARCHIVE after.
func _lookup_on_fight() -> void:
	await _frames(30)
	var target: Control = null
	for n in game.view.find_children("*", "Button", true, false):
		if n.has_meta(ArchiveLookup.META) and (n as Control).is_visible_in_tree():
			target = n
			break
	await _shot("lookup_before", 10)
	if target == null:
		print("phb1_capture: no tagged sticker on the fight")
		return
	var at: Vector2 = target.get_global_rect().get_center()
	var mm := InputEventMouseMotion.new()
	mm.position = at
	mm.global_position = at
	Input.parse_input_event(mm)
	await _frames(3)
	var rc := InputEventMouseButton.new()
	rc.position = at
	rc.global_position = at
	rc.button_index = MOUSE_BUTTON_RIGHT
	rc.pressed = true
	Input.parse_input_event(rc)
	await _frames(90)
	await _shot("lookup_after", 60)
	WorldPanels.layer().close_now()
	await _frames(5)


## The three ARCHIVE sections from the dock, and the cover-open effect at four moments.
func _archive_and_open_strip() -> void:
	if game.gs.c.screen == BCampaignState.SCREEN_FIGHT:
		game.gs.move("dev:win")
	game.refresh()
	await _frames(SETTLE)
	if game.gs.archive.reports.is_empty():
		game.gs.archive.add_report("demo_site", "DEMO SITE")
	WorldPanels.layer().open(&"hq")
	var t0: int = Time.get_ticks_msec()
	var at: Array[float] = [0.05, 0.3, 0.6, 0.9]
	for i in at.size():
		while float(Time.get_ticks_msec() - t0) / 1000.0 < at[i]:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out_dir.path_join("open_%d.png" % i))
	await _shot("archive_files", 90)
	(WorldPanels.layer().page() as PanelArchivePage).book.show_section(BDossierScreen.SEC_CELL)
	await _shot("archive_cell", 30)
	(WorldPanels.layer().page() as PanelArchivePage).book.show_section(BDossierScreen.SEC_REPORTS)
	await _shot("archive_reports", 30)
	WorldPanels.layer().close_now()
	await _frames(90)
	await _shot("closed_again", 10)


func _raid_shots() -> void:
	await _fresh()
	var d := BJumpDriver.new()
	game.gs = d.run(BJumpDriver.RAID_INCOMING, BCitySource.maker())
	if game.gs == null:
		print("phb1_capture: no raid: ", d.failure)
		return
	game.refresh()
	await _shot("dock_brief", 90)
	for step in [["dock_raid_setup", 90], ["dock_raid_playback", 20]]:
		var v: BRaidView = game.view as BRaidView
		var b: Variant = v.buttons.get("Primary") if v != null else null
		if b is Button and not (b as Button).disabled:
			(b as Button).pressed.emit()
		print("phb1_capture: ", step[0], " screen=", game.gs.c.screen, " view=", game.view)
		await _shot(String(step[0]), int(step[1]))
	WorldPanels.layer().open(&"crew")
	await _frames(60)
	print("phb1_capture: raid view books_open = ", game.view.get("books_open"))
	await _shot("raid_roster_open", 60)
	WorldPanels.layer().close_now()
