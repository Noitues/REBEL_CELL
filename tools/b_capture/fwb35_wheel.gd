extends Node
## FWB35 capture: the talent wheel (wheel2) with the perk-art fills, two layouts of the art sheet, variant B (the config default) and A
## under them. Windowed only: `python tools/run_windowed.py --log <log> -- res://tools/b_capture/fwb35_wheel.tscn -- --out=<dir>`.
## Writes talent_wheel.png (B, two layouts) and talent_wheel_a.png (A, the first layout).

const LAYOUTS: Array = [
	{"core": "", "seg": ["AFTER", "BADW", "CHAINB", "WARM", "TRANSF", "REFIT", "FRESH", "FAR", "REDLINE"]},
	{"core": "", "seg": ["CHAINB", "BADW", "AFTER", "HANDOFF", "NECRO", "SHORTF", "RETOOL", "DEEP", "STEADY"]},
]
const W := Vector2(560.0, 600.0)


func _ready() -> void:
	var out_dir: String = "user://fwb35"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred(out_dir)


func _shot(variant: String, layouts: Array, path: String) -> void:
	TalentWheel2.cfg().talent_fill_variant = variant
	var vp := SubViewport.new()
	vp.size = Vector2i(int(W.x) * layouts.size(), int(W.y))
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var bg := ColorRect.new()
	bg.color = Palette.PAPER
	bg.size = Vector2(vp.size)
	vp.add_child(bg)
	for i in layouts.size():
		var w: Dictionary = TalentWheel2.empty()
		w["core"] = String(layouts[i]["core"])
		w["seg"] = (layouts[i]["seg"] as Array).duplicate()
		var rec: Dictionary = {"id": 1, "cs": "T-1", "cls": "GUNNER", "lv": 3, "xp": 0, "traits": [], "tal": [], "offers": [], "wheel": w}
		var v := TalentWheelView.new()
		v.size = W
		v.position = Vector2(W.x * float(i), 0.0)
		vp.add_child(v)
		v.setup(RaidContent.shared(), rec, TalentWheelView.Mode.VIEW)
	for i in 6:
		await get_tree().process_frame
	vp.get_texture().get_image().save_png(path)
	vp.queue_free()


func _run(out_dir: String) -> void:
	var keep: String = TalentWheel2.cfg().talent_fill_variant
	await _shot("fit_b", LAYOUTS, out_dir.path_join("talent_wheel.png"))
	await _shot("fit", [LAYOUTS[0]], out_dir.path_join("talent_wheel_a.png"))
	TalentWheel2.cfg().talent_fill_variant = keep
	print("fwb35: done")
	get_tree().quit(0)
