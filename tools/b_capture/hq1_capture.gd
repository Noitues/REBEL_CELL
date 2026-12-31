extends Node
## HQ1 capture pack: the /root wheel with stickers and the REPAIR pick (hq_doctrine), a BENCH talent (roster_bench). Same script before and after. Windowed only, through
## stickers, the LEAK combo, a cracked wedge (its sticker OFF) and REPAIR aimed at it (`hq_doctrine`), a BENCH talent on the ROSTER
## spread (`roster_bench`), the ARCHIVE OUR CELL cell-wide section (`archive_cell`). The doctrine shots set the stickers and the damage
## on the state directly (a capture, not a rule path; the rules are in test_pcw1_cell_doctrine). Windowed only, through
##   python tools/run_windowed.py --log <log> --timeout 900 -- --resolution 1280x720 res://tools/b_capture/hq1_capture.tscn -- --out=<dir>

const SCENE := "res://scenes/b/b_game.tscn"
const SEED := 2
const SETTLE := 40
const MOVE_CAP := 600

var out_dir: String = "user://hq1_capture"
var game: BGame = null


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
	print("hq1_capture: ", name)


func _run() -> void:
	game = load(SCENE).instantiate()
	game.save_path = "user://hq1_capture.save"
	add_child(game)
	await _frames(10)
	BJumpDriver.enable()
	var drv := BJumpDriver.new()
	game.gs = BCampaignSession.new_campaign(SEED, null, null, BCitySource.maker())
	drv.gs = game.gs
	var met: bool = false
	for n in MOVE_CAP:
		var c: BCampaignState = game.gs.c
		if not c.doc_offer.is_empty():
			met = true
		if met and c.screen == BCampaignState.SCREEN_MAP:
			break
		var m: String = drv.next_move(BJumpDriver.HQ_READY)
		if m == "" or not bool(game.gs.move(m)["ok"]):
			break
	var gs: BCampaignSession = game.gs
	print("hq1_capture: screen=", gs.c.screen, " milestones=", gs.c.doc_ms, " offer=", gs.c.doc_offer)
	game.refresh()
	await _frames(SETTLE)
	game.open_hq()
	var hq: Variant = game.overlay
	if hq is BHqScreen:
		(hq as BHqScreen).doc_sel = 1
		(hq as BHqScreen).refresh()
	await _shot("hq_pick", 90)
	game._close_overlay()
	await _frames(10)
	_demo_state(gs)
	game.refresh()
	await _frames(SETTLE)
	game.open_hq()
	hq = game.overlay
	if hq is BHqScreen:
		(hq as BHqScreen).repair_aim = 10
		(hq as BHqScreen).refresh()
	await _shot("hq_doctrine", 90)
	if hq is BHqScreen:
		# HQ2: REPAIR chosen, another cracked wedge aimed (no sticker, no line: the wedge highlight only)
		(hq as BHqScreen).repair_aim = 4
		(hq as BHqScreen).refresh()
	await _shot("hq_repair", 60)
	game._close_overlay()
	await _frames(10)
	var bo: BOperativeState = gs.c.crew[gs.c.crew.size() - 1]
	WorldPanels.layer().open(&"crew")
	await _frames(60)
	if WorldPanels.layer().page() is PanelRosterPage:
		(WorldPanels.layer().page() as PanelRosterPage).book.open_op(bo.id)
	await _shot("roster_bench", 90)
	WorldPanels.layer().close_now()
	await _frames(10)
	WorldPanels.layer().open(&"hq")
	await _frames(60)
	(WorldPanels.layer().page() as PanelArchivePage).book.show_section(BDossierScreen.SEC_CELL)
	await _shot("archive_cell", 60)
	WorldPanels.layer().close_now()
	print("hq1_capture: done")
	get_tree().quit()


## The demo /root: GHOST PROTOCOL and OPEN SOURCE touching (LEAK), HARDLINE, SCORCHED EARTH on a cracked wedge, CELL DISCIPLINE;
## three cracked wedges; a benched operative holding FAST LEARNER (its BENCH tag).
func _demo_state(gs: BCampaignSession) -> void:
	var c: BCampaignState = gs.c
	c.doc_offer = PackedStringArray()
	c.doc_q = 0
	c.doc = {0: "b_cell_doctrine_ghost", 1: "b_cell_doctrine_open_source", 6: "b_cell_doctrine_hardline", 10: "b_cell_doctrine_scorched",
		14: "b_cell_doctrine_discipline"}
	for m in gs.cell.cfg.milestones.slice(0, 5):
		if not c.doc_ms.has(m):
			c.doc_ms.append(m)
	c.root_dmg = [4, 10, 17] as Array[int]
	c.hq_hp = c.hq_max - 3
	while c.crew.size() < 3:
		var k: String = String(gs.cr.op_classes[c.crew.size() % gs.cr.op_classes.size()])
		gs.add_op(k, gs.roll_set(PackedStringArray([k]))[0])
	var bo: BOperativeState = c.crew[c.crew.size() - 1]
	if not bo.tal.has("LEARN"):
		bo.tal.append("LEARN")
	if not c.bench.has(bo.id):
		c.bench.append(bo.id)
	gs.cell.refresh()
