extends Node
## PTH1 (HQ look) capture pack: the HQ whole (`hq`), a second frame of it 40 frames later (`hq_b`, the /root wheel's code
## rain moves), the DOSSIER on two tabs (`dossier_ops`, `dossier_weapons`). Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_pth1hq_capture.tscn -- --out=<dir>`.

const SETTLE := 60
const RAIN_GAP := 40
const QUIT_FRAMES := 5
const RICH := 60
const DAMAGE := 6

var out_dir: String = "user://b_pth1hq_capture"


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
	print("b_pth1hq_capture: ", name)


func _clear() -> void:
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()


func _session(hp: int) -> BCampaignSession:
	var g := BCampaignSession.new_campaign(5)
	g.move("op:" + g.cr.op_classes[0])
	g.move("op:" + g.cr.op_classes[1])
	g.move("start")
	g.c.hq_hp = mini(hp, g.c.hq_max)
	g.c.credits = RICH
	g.c.safety_net = true
	return g


func _run() -> void:
	var g := _session(1000)
	g.c.hq_hp = g.c.hq_max - DAMAGE
	var hq: Control = (load("res://scenes/b/b_hq.tscn") as PackedScene).instantiate()
	add_child(hq)
	hq.call("setup", g)
	await _shot("hq")
	await _shot("hq_b", RAIN_GAP)
	_clear()
	var d := BDossierScreen.new()
	add_child(d)
	d.setup(g)
	await _shot("dossier_ops")
	d.show_kind(BDossierScreen.KIND_WEAPONS)
	await _shot("dossier_weapons")
	print("b_pth1hq_capture: done")
	_clear()
	await _frames(QUIT_FRAMES)
	get_tree().quit(0)
