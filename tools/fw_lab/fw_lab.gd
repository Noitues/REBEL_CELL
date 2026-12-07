class_name FwLab
extends Node
## FW1 lab root: builds the FORTIFY card and the four-wedge wheel from the PK1 kit, and (windowed) captures them to PNG at the
## reference sizes. Run through tools/run_windowed.py, never a bare windowed godot:
##   python tools/run_windowed.py --log <log> -- res://tools/fw_lab/fw_lab.tscn -- --capture-dir=D:/rc_tmp/captures/fw1/shots
## Optional: --still=<name> (one wheel still), --card=<ID>, --no-cards, --no-wheel. Without --capture-dir the lab just shows the
## first still. Fixed states only; the lab changes no game state.

const WHEEL_SIZE := Vector2i(1920, 1080)
const SETTLE_FRAMES := 4
const DEFAULT_CARD := "FORTIFY"


func _ready() -> void:
	var args: Dictionary = _parse_args(OS.get_cmdline_user_args())
	var out_dir: String = String(args.get("capture-dir", ""))
	if out_dir == "":
		var view := FwWheelView.new()
		add_child(view)
		view.build(String(args.get("still", FwKit.STILLS[0])))
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	await _capture_all(out_dir, args)
	get_tree().quit(0)


func _parse_args(raw: PackedStringArray) -> Dictionary:
	var out: Dictionary = {}
	for a in raw:
		if a.begins_with("--"):
			var kv: PackedStringArray = a.substr(2).split("=", true, 1)
			out[kv[0]] = kv[1] if kv.size() > 1 else "1"
	return out


func _capture_all(out_dir: String, args: Dictionary) -> void:
	if not args.has("no-cards"):
		for cid: String in String(args.get("card", DEFAULT_CARD)).split(",", false):   # FW8: --card=A,B,C bakes several cards in one run
			await capture_card(cid, "%s/card_%s.png" % [out_dir, cid])
	if not args.has("no-wheel"):
		var stills: Array[String] = FwKit.STILLS.duplicate()
		if args.has("still"):
			stills = [String(args["still"])]
		for s in stills:
			await capture_still(s, "%s/wheel_%s.png" % [out_dir, s], String(args.get("paint", "bake")))


## Bakes the card once to a texture (FwCardView.baked_texture) and saves that texture as PNG. Returns the saved path (empty on failure).
func capture_card(card_id: String, path: String) -> String:
	var tex: Texture2D = await FwCardView.baked_texture(self, card_id)
	if tex == null:
		push_error("fw_lab: unknown card %s" % card_id)
		return ""
	var img: Image = tex.get_image()
	if img.save_png(path) != OK:
		push_error("fw_lab: save failed %s" % path)
		return ""
	print("fw_lab: wrote ", path, " ", img.get_size())
	return path


## Renders one wheel still at the capture size (1920x1080, opaque) and saves it.
func capture_still(still: String, path: String, paint_source: String = "bake") -> String:
	var view := FwWheelView.new()
	view.paint_source = paint_source
	var sv := SubViewport.new()
	sv.size = WHEEL_SIZE
	sv.transparent_bg = false
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	sv.add_child(view)
	if not view.build(still):
		push_error("fw_lab: unknown still %s" % still)
		sv.queue_free()
		return ""
	return await _grab(sv, path)


func _grab(sv: SubViewport, path: String) -> String:
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	var img: Image = sv.get_texture().get_image()
	var err: int = img.save_png(path)
	sv.queue_free()
	if err != OK:
		push_error("fw_lab: save failed %s (%d)" % [path, err])
		return ""
	print("fw_lab: wrote ", path, " ", img.get_size())
	return path
