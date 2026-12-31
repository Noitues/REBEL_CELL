extends Node
## KVG6 capture pack: the DOSSIER's WEAPONS page (the NF34-38 sticker scaled down and taped, the post-it for the note: `dossier_weapons`, `dossier_weapons_2`,
## one weapon picked) and TALENTS page (the kit's family fill with drips: `dossier_talents`). Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_kvg6_capture.tscn -- --out=<dir>`.

const SCENE := "res://scenes/b/b_game.tscn"
const SEED := 7
const SETTLE := 60
const QUIT_FRAMES := 5
const WAIT_FRAMES := 3000

var out_dir: String = "user://b_kvg6_capture"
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
	print("b_kvg6_capture: ", name)


func _run() -> void:
	game = (load(SCENE) as PackedScene).instantiate() as BGame
	game.save_path = "user://b_kvg6_capture.save"
	add_child(game)
	await _frames(5)
	game.new_campaign(SEED)
	for i in WAIT_FRAMES:
		if game.gs != null:
			break
		await get_tree().process_frame
	if game.gs == null:
		print("b_kvg6_capture: no session")
		get_tree().quit(1)
		return
	game.open_hq()
	await _frames(10)
	game.open_workshop(BWorkshopScreen.TAB_DOSSIER)
	var ds := game.overlay as BDossierScreen
	if ds != null:
		for k in [["weapons", BDossierScreen.KIND_WEAPONS], ["talents", BDossierScreen.KIND_TALENTS]]:
			for r in ds.rows(String(k[1])):
				game.gs.archive.mark(String(k[0]), String(r["id"]), BArchiveLog.OWNED)
		ds.show_kind(BDossierScreen.KIND_WEAPONS)
		await _shot("dossier_weapons")
		ds.pick(2)
		await _shot("dossier_weapons_pick")
		ds.picked = -1
		ds.turn_to(1)
		await _shot("dossier_weapons_2")
		ds.picked = -1
		ds.show_kind(BDossierScreen.KIND_TALENTS)
		await _shot("dossier_talents")
	print("b_kvg6_capture: done")
	await _frames(QUIT_FRAMES)
	get_tree().quit(0)
