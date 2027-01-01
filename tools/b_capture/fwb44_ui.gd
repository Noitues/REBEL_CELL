extends Node
## FWB44 capture: the talent wheel's tray / drag / highlight at the kit's reference size (1 local px = 1 png px) on the kit's two golden mid-drag
## frames (ui/golden/frame_major.png: AP stencil cut held over r0_0, r0_0 + r0_2 lit; frame_minor.png: W_RELAY sticker held over r2_0,
## r2_0 + r1_2 lit), plus a tray sample. Windowed only:
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/fwb44_ui.tscn -- --out=<dir>`.
## Writes major.png, minor.png (1216 x 1362, as the golden) and tray.png (the tray strip with a MAJOR and two MINORs, nothing held).

const W := 1216
const H := 1362
const SIDE := 1156
const DY := 14.0
const LIT_MINOR: Array[int] = [6, 5]  # cells of r2_0 and r1_2 (the golden marks two of the three free minor slots)


func _ready() -> void:
	var out_dir: String = "user://fwb44"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred(out_dir)


func _shot(entry: Dictionary, held_j: int, target: String, force_lit: Array[int], path: String) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var paper := TextureRect.new()
	paper.texture = TalentWheelLook.paper_texture()
	paper.stretch_mode = TextureRect.STRETCH_SCALE
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.position = Vector2(0.0, -DY)
	paper.size = Vector2(TalentWheelLook.CANVAS, TalentWheelLook.CANVAS)
	vp.add_child(paper)
	var layout: Dictionary = TalentWheelLook.data()["layouts"]["golden_half_empty"]
	var w: Dictionary = TalentWheel2.empty()
	var seg: Array = []
	for i in 9:
		seg.append(String(layout.get("r%d_%d" % [i / 3, i % 3], "")))
	w["core"] = String(layout.get("core", ""))
	w["seg"] = seg
	var rec: Dictionary = {"id": 1, "cs": "T-1", "cls": "GUNNER", "lv": 3, "xp": 0, "traits": [], "tal": [], "offers": [[entry]], "wheel": w}
	var v := TalentWheelView.new()
	v.size = Vector2(SIDE, SIDE + TalentWheelView.TRAY_H)
	v.position = Vector2(float(W - SIDE) * 0.5, float(W - SIDE) * 0.5 - DY)
	vp.add_child(v)
	v.setup(RaidContent.shared(), rec, TalentWheelView.Mode.PLACE)
	v.begin_place(entry)
	for i in 4:
		await get_tree().process_frame
	if held_j >= 0:
		v.held = TalentWheelHit.TRAY + held_j
		v._mouse = v._c + TalentWheelHighlight.centroid_ref(target) * v._k
	v.queue_redraw()
	for i in 6:
		await get_tree().process_frame
	if not force_lit.is_empty():  # the golden marks two of the three free minor slots; the rules mark all three
		v._hl_cells = force_lit
		v._hl_node.queue_redraw()
		for i in 3:
			await get_tree().process_frame
	vp.get_texture().get_image().save_png(path)
	vp.queue_free()


func _run(out_dir: String) -> void:
	await _shot({"k": "AP", "m": ["SKEET", "W_TILL"], "ring": 0}, 0, "r0_0", [], out_dir.path_join("major.png"))
	await _shot({"k": "BANK", "m": ["W_RELAY", "W_TILL"], "ring": 0}, 1, "r2_0", LIT_MINOR, out_dir.path_join("minor.png"))
	await _shot({"k": "COMBO", "m": ["SKEET", "W_TILL"], "ring": 0}, -1, "r0_0", [], out_dir.path_join("tray.png"))
	print("fwb44: done")
	get_tree().quit(0)
