extends Node
## FWB46 capture: the NF41 boss document at 1280x720 for the parity sheet. Two golden states (the kit's golden/ panel states handed straight to the
## document: AUTOCLAVE phase 1 all on, AUTOCLAVE phase 2 with LONG SEALS off) and two real fights (autoclave_p1: no site held; held_site: a campaign-held
## site, A3, switches SECOND BARRIER off; phase 2 forced by handing wedges over).
## Run through tools/run_windowed.py, never a bare windowed godot (muted):
##   python tools/run_windowed.py --log <log> -- --resolution 1280x720 res://tools/fw_lab/fw_boss_doc_capture.tscn -- --capture-dir=D:/rc_tmp/fwb46

const SCENE := "res://scenes/fw/fw_fight.tscn"
const SETTLE_FRAMES := 8
const PLAN: Array = [[12, 5], [10, 3], [8, 1]]

var _screen: FwFightScreen = null


func _ready() -> void:
	var args: Dictionary = FwFightScreen.parse_args(OS.get_cmdline_user_args())
	var dir: String = String(args.get("capture-dir", "D:/rc_tmp/fwb46"))
	DirAccess.make_dir_recursive_absolute(dir)
	await _open({"held": [], "bench": []})
	_screen.view.boss_panel.show_panel(_golden(1, 2, 0, []), "AUTOCLAVE")
	await _shot(dir, "parity_p1")
	_screen.view.boss_panel.show_panel(_golden(2, 2, 2, ["LONG"]), "AUTOCLAVE")
	await _shot(dir, "parity_p2")
	await _open({"held": [], "bench": []})
	await _shot(dir, "autoclave_p1")
	await _open({"held": ["A3"], "bench": []})
	await _shot(dir, "held_site")
	var s: FwState = _screen.controller.state
	for w in s.wedges:
		if s.owned("C") > 6 and w.o == "C":
			w.o = "P"
	FwBoss.boss_turn(s, _screen.controller.content)
	_screen.refresh()
	await _shot(dir, "held_site_p2")
	print("fw_boss_doc_capture: done")
	get_tree().quit(0)


## The panel dictionary of a golden state (bars 3 and 9, the kit's plan rows).
func _golden(ph: int, life: int, mend: int, off: Array) -> Dictionary:
	var abil: Array[Dictionary] = []
	for id in FwBossModel.ABILITIES:
		abil.append({"id": id, "name": FwBossModel.ability_name(id), "on": not off.has(id), "line": FwBossModel.ability_line(id), "site": ""})
	return {"title": "", "lines": [], "plan": "", "abilities": abil, "phase": ph, "bars": [3, 9], "life": life, "mend": mend, "plan_rows": PLAN}


func _open(opt: Dictionary) -> void:
	if _screen != null:
		_screen.queue_free()
		await get_tree().process_frame
	_screen = (load(SCENE) as PackedScene).instantiate()
	_screen.bound = false
	add_child(_screen)
	await get_tree().process_frame
	_screen.start(FwFightController.start("autoclave", 3, "virus", "block", PackedStringArray(), null, opt))


func _shot(dir: String, name_: String) -> void:
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name_])
	print("fw_boss_doc_capture: wrote ", name_)
