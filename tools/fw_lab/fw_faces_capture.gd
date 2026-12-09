extends Node
## FWB15 capture: every kit card face (the 85 game cards plus EXPOSED_V21, the art proposal for EXPOSED) as Godot draws it
## (FwCardView baked to a texture), tiled on one strip with the id under each face. Run through tools/run_windowed.py:
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/fw_lab/fw_faces_capture.tscn -- --capture-dir=D:/rc_tmp/captures/fwb_art

const COLS := 11
const PAD := 8.0
const LABEL_H := 22.0
const FONT_SIZE := 16
const PROPOSAL_ID := "EXPOSED_V21"


func _ready() -> void:
	var args: Dictionary = FwFightScreen.parse_args(OS.get_cmdline_user_args())
	var dir: String = String(args.get("capture-dir", "D:/rc_tmp/captures/fwb_art"))
	DirAccess.make_dir_recursive_absolute(dir)
	var ids: Array[String] = []
	for k in FwContent.shared().cards.keys():
		ids.append(String(k))
	ids.sort()
	ids.append(PROPOSAL_ID)
	var cell: float = FwKit.f(["cards", "size", "card_cell_px_1x"], 288.0)
	var rows: int = int(ceil(float(ids.size()) / COLS))
	var w: int = int(COLS * (cell + PAD) + PAD)
	var h: int = int(rows * (cell + LABEL_H + PAD) + PAD)
	var sv := SubViewport.new()
	sv.size = Vector2i(w, h)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var bg := ColorRect.new()
	bg.color = Palette.HC_BG.lerp(Palette.NO_TINT, 0.18)
	bg.size = Vector2(w, h)
	sv.add_child(bg)
	var missing: Array[String] = []
	for i in ids.size():
		var id: String = ids[i]
		var tex: Texture2D = await FwCardView.baked_texture(self, id)
		var pos := Vector2(PAD + (i % COLS) * (cell + PAD), PAD + (i / COLS) * (cell + LABEL_H + PAD))
		if tex == null:
			missing.append(id)
		else:
			var tr := TextureRect.new()
			tr.texture = tex
			tr.position = pos
			tr.size = Vector2(cell, cell)
			sv.add_child(tr)
		var lab := Label.new()
		lab.text = id + ("  (proposal)" if id == PROPOSAL_ID else "")
		lab.add_theme_font_size_override("font_size", FONT_SIZE)
		lab.position = pos + Vector2(0, cell)
		sv.add_child(lab)
	for i in 4:
		await get_tree().process_frame
	var img: Image = sv.get_texture().get_image()
	img.save_png(dir + "/faces.png")
	print("fw_faces_capture: wrote faces ", img.get_size(), " cards ", ids.size(), " missing ", missing)
	get_tree().quit(0)
