extends Node
## IMP1 capture pack: the DOSSIER's WEAPONS page (the NF34-38 sticker scaled down and taped, the post-it for the note: `dossier_weapons`, `dossier_weapons_2`,
## one weapon picked) and TALENTS page (the kit's family fill with drips: `dossier_talents`). Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_imp1_capture.tscn -- --out=<dir>`.

const SCENE := "res://scenes/b/b_game.tscn"
const SEED := 7
const SETTLE := 60
const QUIT_FRAMES := 5
const WAIT_FRAMES := 3000

var out_dir: String = "user://b_imp1_capture"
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
	print("b_imp1_capture: ", name)


func _run() -> void:
	game = (load(SCENE) as PackedScene).instantiate() as BGame
	game.save_path = "user://b_imp1_capture.save"
	add_child(game)
	await _frames(5)
	game.new_campaign(SEED)
	for i in WAIT_FRAMES:
		if game.gs != null:
			break
		await get_tree().process_frame
	if game.gs == null:
		print("b_imp1_capture: no session")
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
		ds.show_kind(BDossierScreen.KIND_IMPLANTS)
		for r in ds.rows(BDossierScreen.KIND_IMPLANTS):
			game.gs.archive.mark("implants", String(r["id"]), BArchiveLog.OWNED)
		ds.show_kind(BDossierScreen.KIND_IMPLANTS)
		await _shot("dossier")
		ds.turn_to(1)
		await _shot("dossier_2")
		ds.turn_to(2)
		await _shot("dossier_3")
		# the notebook implant chip: a sheet of NotebookPieces.implant over every page of 8 implants
		var ids: Array = []
		for r in ds.rows(BDossierScreen.KIND_IMPLANTS):
			ids.append(String(r["id"]))
		var sheet := ColorRect.new()
		sheet.color = Color(0.93, 0.9, 0.82)
		sheet.size = get_viewport().get_visible_rect().size
		game.add_child(sheet)
		for i in mini(ids.size(), 24):
			var m: BImplantData = game.gs.K.implants.get(ids[i]) as BImplantData
			if m == null:
				continue
			var ch: Control = NotebookPieces.implant(m, 62.0, i)
			ch.position = Vector2(20.0 + (i % 4) * 300.0, 20.0 + (i / 4) * 110.0)
			sheet.add_child(ch)
		await _shot("notebook")
	print("b_imp1_capture: done")
	await _frames(QUIT_FRAMES)
	get_tree().quit(0)
