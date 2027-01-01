extends Node
## FWB39 capture: the talent wheel kit look at the kit's reference size (view 1156 px square = 2.24 px per reference unit), the two golden
## layouts of the kit (all filled, half empty) on the notebook page. Windowed only:
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/fwb39_wheel.tscn -- --out=<dir>`.
## FWB43: and wheel_nine_new.png. Writes wheel_all_filled.png and wheel_half_empty.png (1156 px: the golden's 1216 px minus a 30 px margin; see fwb39_parity.py).

const SIDE := 1156


func _ready() -> void:
	var out_dir: String = "user://fwb39"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred(out_dir)


func _shot(layout: Dictionary, path: String) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(SIDE, SIDE)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var paper := TextureRect.new()
	paper.texture = TalentWheelLook.paper_texture()
	paper.stretch_mode = TextureRect.STRETCH_SCALE
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.position = Vector2((SIDE - TalentWheelLook.CANVAS) * 0.5, (SIDE - TalentWheelLook.CANVAS) * 0.5)
	paper.size = Vector2(TalentWheelLook.CANVAS, TalentWheelLook.CANVAS)
	vp.add_child(paper)
	var w: Dictionary = TalentWheel2.empty()
	var seg: Array = []
	for i in 9:
		seg.append(String(layout.get("r%d_%d" % [i / 3, i % 3], "")))
	w["core"] = String(layout.get("core", ""))
	w["seg"] = seg
	var rec: Dictionary = {"id": 1, "cs": "T-1", "cls": "GUNNER", "lv": 3, "xp": 0, "traits": [], "tal": [], "offers": [], "wheel": w}
	var v := TalentWheelView.new()
	v.size = Vector2(SIDE, SIDE)
	vp.add_child(v)
	v.setup(RaidContent.shared(), rec, TalentWheelView.Mode.VIEW)
	for i in 6:
		await get_tree().process_frame
	vp.get_texture().get_image().save_png(path)
	vp.queue_free()


func _run(out_dir: String) -> void:
	var layouts: Dictionary = TalentWheelLook.data()["layouts"]
	await _shot(layouts["golden_all_filled"], out_dir.path_join("wheel_all_filled.png"))
	await _shot(layouts["golden_half_empty"], out_dir.path_join("wheel_half_empty.png"))
	await _shot(layouts["golden_nine_new"], out_dir.path_join("wheel_nine_new.png"))
	print("fwb39: done")
	get_tree().quit(0)
