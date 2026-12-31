extends Node
## PNC1 capture pack: the ROSTER notebook's open motion on the map as five frames (`open_0` .. `open_4`, the cover slides up, parks, the
## book opens) and open (`roster_open`), the archive's sticker / implant / operative pages (`archive_stickers`, `archive_implants`,
## `archive_ops`), the netrun-complete stolen documents (`reward`), the HQ (`hq`). Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_pnc1_capture.tscn -- --out=<dir>`.
## (The pen links on the street are b_ptn1_capture's `street`.)

const SCENE := "res://scenes/b/b_game.tscn"
const SEED := 7
const SETTLE := 60
const MAX_STEPS := 1500
const RICH := 70
## The open motion's frames: seconds after the press.
const STRIP_AT: Array[float] = [0.02, 0.2, 0.42, 0.62, 1.2]

var out_dir: String = "user://b_pnc1_capture"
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
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("b_pnc1_capture: ", name)


func _until_screen(screen: String) -> void:
	for i in 3600:
		if game.gs != null and game.gs.c.screen == screen:
			return
		await get_tree().process_frame


func _fresh() -> void:
	if game != null:
		remove_child(game)
		game.queue_free()
		await _frames(2)
	game = load(SCENE).instantiate()
	game.save_path = "user://b_pnc1_capture.save"
	add_child(game)
	await _frames(10)


func _clear_extra() -> void:
	for ch in get_children():
		if ch != game:
			remove_child(ch)
			ch.queue_free()


func _run() -> void:
	await _fresh()
	var title: Control = game.view
	title.call("press_new")
	(title.get("seed_edit") as LineEdit).text = str(SEED)
	title.call("confirm_new")
	await _until_screen(BCampaignState.SCREEN_OPS)
	game.gs.move("op:" + game.gs.c.cand[0].cls)
	game.gs.move("op:" + game.gs.c.cand[1].cls)
	game.gs.move("start")
	game.gs.c.credits = RICH
	game.refresh()
	await _frames(SETTLE)
	var mv: Node = game.view
	if mv.has_method("open_roster"):
		mv.call("open_roster")
		var t0: int = Time.get_ticks_msec()
		for i in STRIP_AT.size():
			while float(Time.get_ticks_msec() - t0) / 1000.0 < STRIP_AT[i]:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out_dir.path_join("open_%d.png" % i))
			print("b_pnc1_capture: open_%d" % i)
		await _shot("roster_open", 20)
		mv.call("close_roster")
		await _frames(5)
	# the archive's pages
	var desk := ColorRect.new()
	desk.color = Color(0.16, 0.17, 0.19)
	desk.size = Vector2(1280, 720)
	desk.z_index = 100
	add_child(desk)
	var d := BDossierScreen.new()
	desk.add_child(d)
	d.setup(game.gs)
	d.show_kind(BDossierScreen.KIND_STICKERS)
	await _shot("archive_stickers", 30)
	d.show_kind(BDossierScreen.KIND_IMPLANTS)
	await _shot("archive_implants", 30)
	d.show_kind(BDossierScreen.KIND_OPERATIVES)
	await _shot("archive_ops", 30)
	var rb := BRosterBook.new().setup(game.gs)
	desk.add_child(rb)
	rb.size = Vector2(1280, 720)
	rb.open_op(game.gs.c.crew[0].id)
	await _shot("roster_op", 30)
	_clear_extra()
	# the netrun-complete reward page, then the HQ
	BJumpDriver.enable()
	var drv := BJumpDriver.new()
	drv.gs = game.gs
	for n in MAX_STEPS:
		if game.gs.c.screen == BCampaignState.SCREEN_NRWARD:
			break
		var m: String = drv.next_move(BJumpDriver.HQ_READY)
		if m == "":
			break
		game.gs.move(m)
	game.gs.c.credits = RICH
	game.refresh()
	await _shot("reward")
	game.gs.move("nr:skip")
	if not game.gs.c.adv.is_empty():
		game.gs.move("advance:no")
	game.refresh()
	await _frames(20)
	game.open_hq()
	await _shot("hq", 120)
	print("b_pnc1_capture: done")
	get_tree().quit()
