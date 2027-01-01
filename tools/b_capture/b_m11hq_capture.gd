extends Node
## M11HQ capture pack: the netrun-complete reward page (`nreward_recruit`, where recruiting now lives), the HQ crew panel with no RECRUIT
## door (`hq`), and the DOSSIER's talents page in the wheel kit's look (`dossier_talents`, `dossier_talents_2`). Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_m11hq_capture.tscn -- --out=<dir>`.

const SCENE := "res://scenes/b/b_game.tscn"
const SEED := 7
const MAX_STEPS := 1500
const SETTLE := 60
const QUIT_FRAMES := 5
const WAIT_FRAMES := 3000

var out_dir: String = "user://b_m11hq_capture"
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


func _shot(name: String) -> void:
	await _frames(SETTLE)
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("b_m11hq_capture: ", name)


func _run() -> void:
	game = (load(SCENE) as PackedScene).instantiate() as BGame
	game.save_path = "user://b_m11hq_capture.save"
	add_child(game)
	await _frames(5)
	game.new_campaign(SEED)
	for i in WAIT_FRAMES:  # windowed, the city builds first and the session lands after it
		if game.gs != null:
			break
		await get_tree().process_frame
	if game.gs == null:
		print("b_m11hq_capture: no session")
		get_tree().quit(1)
		return
	BJumpDriver.enable()
	var d := BJumpDriver.new()
	d.gs = game.gs
	for n in MAX_STEPS:
		if game.gs.c.screen == BCampaignState.SCREEN_NRWARD:
			break
		var m: String = d.next_move(BJumpDriver.HQ_READY)
		if m == "":
			print("b_m11hq_capture: the pilot stops on ", game.gs.c.screen, " after ", n, " moves")
			break
		game.view.emit_signal("intent", m)
	print("b_m11hq_capture: reached ", game.gs.c.screen)
	if game.gs.c.screen == BCampaignState.SCREEN_NRWARD:
		game.gs.c.credits = maxi(game.gs.c.credits, 300)
		game.view.call("refresh", game.gs)
		await _shot("nreward_recruit")
		game.view.emit_signal("intent", "nr:skip")
	await _frames(10)
	game.open_hq()
	await _shot("hq")
	game.open_workshop(BWorkshopScreen.TAB_DOSSIER)
	var ds := game.overlay as BDossierScreen
	if ds != null:
		for r in ds.rows(BDossierScreen.KIND_TALENTS):
			game.gs.archive.mark("talents", String(r["id"]), BArchiveLog.OWNED)
		ds.show_kind(BDossierScreen.KIND_TALENTS)
		await _shot("dossier_talents")
		ds.picked = -1
		ds.turn_to(1)
		await _shot("dossier_talents_2")
	print("b_m11hq_capture: done")
	await _frames(QUIT_FRAMES)
	get_tree().quit(0)
