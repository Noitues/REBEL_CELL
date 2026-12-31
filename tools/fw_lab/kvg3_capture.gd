extends Node
## KVG3 capture: the live fight (golden fight 01) at turn 1 and after two plays (forecast pen), with the cell's spray stencil on
## (default) or off (`--no-spray`, the "before"). Run through tools/run_windowed.py (muted), one run per mode:
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/fw_lab/kvg3_capture.tscn -- --capture-dir=D:/rc_tmp/kvg3/cap/after
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/fw_lab/kvg3_capture.tscn -- --capture-dir=D:/rc_tmp/kvg3/cap/before --no-spray

const GOLDEN_DIR := "res://tools/proto_web/export_fourwedge/golden/"
const SCENE := "res://scenes/fw/fw_fight.tscn"
const SETTLE_FRAMES := 24
const FACE_IDS: Array[String] = ["AMP", "RANGE", "VIRUS", "FORTIFY", "AIM", "BLOCK"]


func _ready() -> void:
	var args: Dictionary = FwFightScreen.parse_args(OS.get_cmdline_user_args())
	var dir: String = String(args.get("capture-dir", "D:/rc_tmp/kvg3/cap/after"))
	DirAccess.make_dir_recursive_absolute(dir)
	FwSprayStage.enabled = not OS.get_cmdline_user_args().has("--no-spray")
	var screen: FwFightScreen = (load(SCENE) as PackedScene).instantiate()
	add_child(screen)
	await get_tree().process_frame
	var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN_DIR + _golden_first()))
	var deck := PackedStringArray()
	for k in f["deck"]:
		deck.append(String(k))
	screen.start(FwFightController.start(String(f["enemy"]), int(f["seed"]), String(f["family"]), String(f["mode"]), deck))
	var ctl: FwFightController = screen.controller
	await _shot(dir, "turn1")
	var first: Dictionary = f["steps"][0]
	ctl.play(int(first["play"][0]), int(first["play"][1]))
	var moves: Array = FwPlay.moves(ctl.state, ctl.content)
	if not moves.is_empty():
		ctl.play(int(moves[0]["h"]), int(moves[0]["i"]))
	await _shot(dir, "two_plays")
	await _faces(dir)
	print("kvg3_capture: done spray=", FwSprayStage.enabled)
	get_tree().quit(0)


## The baked card faces at their native 288 px, side by side (the hand shows them at 136 px).
func _faces(dir: String) -> void:
	var cell: int = 288
	var sv := SubViewport.new()
	sv.size = Vector2i(cell * FACE_IDS.size(), cell)
	sv.transparent_bg = false
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	for i in FACE_IDS.size():
		var tex: Texture2D = await FwCardView.baked_texture(self, FACE_IDS[i])
		if tex == null:
			continue
		var tr := TextureRect.new()
		tr.texture = tex
		tr.position = Vector2(i * cell, 0)
		sv.add_child(tr)
	for i in 4:
		await get_tree().process_frame
	sv.get_texture().get_image().save_png(dir + "/cards.png")


func _shot(dir: String, name_: String) -> void:
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name_])


func _golden_first() -> String:
	var names: PackedStringArray = DirAccess.get_files_at(GOLDEN_DIR)
	IdSort.sort_ids(names)
	return names[0]
