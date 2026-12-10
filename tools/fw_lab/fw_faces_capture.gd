extends Node
## FWB15 capture: every kit card face (the 85 game cards) as Godot draws it
## (FwCardView baked to a texture), tiled on one strip with the id under each face. Run through tools/run_windowed.py:
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/fw_lab/fw_faces_capture.tscn -- --capture-dir=D:/rc_tmp/captures/fwb_art
## FWB20: `--old-dir=<folder of <ID>.png>` also writes crops.png: the art reference of the previous kit (left) beside the Godot bake (right).

const COLS := 11
const PAD := 8.0
const LABEL_H := 22.0
const FONT_SIZE := 16
const CROP_IDS: Array[String] = ["BREACH", "FOCUS", "BELT", "CARRIER", "LIFELINE", "FEEDBACK", "EXPOSED", "CORRODE", "THORNS"]   ## FWB21: 6 power cards of six families (FOLLOW-UP, AIM, HOT, VIRUS, DRAIN, HAYWIRE) + EXPOSED, CORRODE, THORNS


func _ready() -> void:
	var args: Dictionary = FwFightScreen.parse_args(OS.get_cmdline_user_args())
	var dir: String = String(args.get("capture-dir", "D:/rc_tmp/captures/fwb_art"))
	DirAccess.make_dir_recursive_absolute(dir)
	var ids: Array[String] = []
	for k in FwContent.shared().cards.keys():
		ids.append(String(k))
	IdSort.sort_ids(ids)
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
		lab.text = id
		lab.add_theme_font_size_override("font_size", FONT_SIZE)
		lab.position = pos + Vector2(0, cell)
		sv.add_child(lab)
	for i in 4:
		await get_tree().process_frame
	var img: Image = sv.get_texture().get_image()
	img.save_png(dir + "/faces.png")
	print("fw_faces_capture: wrote faces ", img.get_size(), " cards ", ids.size(), " missing ", missing)
	if args.has("stickers"):
		await _stickers(dir + "/wheel_stickers.png")
	var old_dir: String = String(args.get("old-dir", ""))
	if old_dir != "":
		await _crops(dir + "/crops.png", old_dir)
	get_tree().quit(0)


func _crops(path: String, old_dir: String) -> void:
	var cell: float = FwKit.f(["cards", "size", "card_cell_px_1x"], 288.0)
	var w: int = int(CROP_IDS.size() * (2.0 * cell + 3.0 * PAD) + PAD)
	var h: int = int(cell + LABEL_H + 2.0 * PAD)
	var sv := SubViewport.new()
	sv.size = Vector2i(w, h)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var bg := ColorRect.new()
	bg.color = Palette.HC_BG.lerp(Palette.NO_TINT, 0.18)
	bg.size = Vector2(w, h)
	sv.add_child(bg)
	for i in CROP_IDS.size():
		var id: String = CROP_IDS[i]
		var x: float = PAD + i * (2.0 * cell + 3.0 * PAD)
		var old_img := Image.load_from_file("%s/%s.png" % [old_dir, id])
		var pair: Array = [ImageTexture.create_from_image(old_img) if old_img != null else null, await FwCardView.baked_texture(self, id)]
		for j in 2:
			var tr := TextureRect.new()
			tr.texture = pair[j] as Texture2D
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.position = Vector2(x + j * (cell + PAD), PAD)
			tr.size = Vector2(cell, cell)
			sv.add_child(tr)
		var lab := Label.new()
		lab.text = id + "  kit ref | Godot"
		lab.add_theme_font_size_override("font_size", FONT_SIZE)
		lab.position = Vector2(x, PAD + cell)
		sv.add_child(lab)
	for i in 4:
		await get_tree().process_frame
	sv.get_texture().get_image().save_png(path)
	print("fw_faces_capture: wrote crops ", path)


const STICKER_SPOTS: Array = [   ## wedge index -> [owner side, statuses {kind: count}, charged]
	[0, {"CORRODE": 2, "WEAKENED": 2}, false], [1, {"TOXIN": 1, "EXPOSED": 1}, false], [2, {"THORNS": 1}, true],
	[3, {"CORRODE": 1, "TOXIN": 3, "EXPOSED": 2}, false], [4, {"WEAKENED": 1}, false], [5, {"THORNS": 2}, true]]


## FWB21: the live golden-01 wheel with all six NF8 / NF9 stickers (CORRODE, WEAKENED, TOXIN, EXPOSED, THORNS, CHARGED) set on wedges
## of both sides (a drawing model only: no game state is touched).
func _stickers(path: String) -> void:
	var c: FwContent = FwContent.shared()
	var golden: String = "res://tools/proto_web/export_fourwedge/golden/"
	var names: PackedStringArray = DirAccess.get_files_at(golden)
	IdSort.sort_ids(names)
	var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(golden + names[0]))
	var deck := PackedStringArray()
	for k in f["deck"]:
		deck.append(String(k))
	var s: FwState = FwFight.new_fight(c, String(f["enemy"]), int(f["seed"]), String(f["family"]), deck, String(f["mode"]))
	var m: Dictionary = FwWheelModel.from_board(s, c)
	for sp: Array in STICKER_SPOTS:
		var w: Dictionary = m["wedges"][int(sp[0])]
		for k: String in (sp[1] as Dictionary).keys():
			(w["statuses"] as Dictionary)[k] = int(sp[1][k])
		w["charged"] = bool(sp[2])
	var view := FwWheelView.new()
	var sv := SubViewport.new()
	sv.size = FwLab.WHEEL_SIZE
	sv.transparent_bg = false
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	sv.add_child(view)
	view.build_model(m, "live")
	for i in 6:
		await get_tree().process_frame
	sv.get_texture().get_image().save_png(path)
	print("fw_faces_capture: wrote stickers ", path)
