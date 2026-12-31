extends Node
## FWB31 (art NF13) dev capture: the talent wheel (wheel2, VIEW) holding the 15 v24 talent stickers by their perks_v24 ids, and the
## implant notebook strip: the five implants already in content (DEADMAN, FILTER, PLATED, ETCHING, SNAPNUDGE) and the nine v24 ones
## (stand-in BImplantData keyed `b_implant_<id>`), each through NotebookPieces.implant. Drawing only.
##   python tools/run_windowed.py --log <log> -- --resolution 1600x1000 res://tools/fw_lab/perks_capture.tscn -- --out=D:/rc_tmp/fwb31/perks.png

const TALENTS: Array[String] = ["AFTER", "BADW", "CHAINB", "WARM", "TRANSF", "REFIT", "FRESH", "FAR", "REDLINE", "STEADY", "DEEP", "RETOOL", "SHORTF", "NECRO", "HANDOFF"]
const IMPLANTS_IN_CONTENT: Array[String] = ["deadman", "filter", "plated", "etching", "snapnudge"]
const IMPLANTS_V24: Array[String] = ["ballast", "bloodbank", "lastline", "leech", "quickchange", "reclaim", "remote", "spareparts", "stray"]
const SIZE := Vector2i(1600, 1000)
const WHEEL_RECT := Rect2(20, 20, 640, 960)
const DIE := 62.0


func _ready() -> void:
	var out: String = "D:/rc_tmp/fwb31/perks.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var back := ColorRect.new()
	back.color = Color("#ddd3bd")
	back.size = Vector2(SIZE)
	vp.add_child(back)
	var rec: Dictionary = {"id": 1, "cs": "T-1", "cls": "GUNNER", "lv": 3, "xp": 0, "traits": [], "tal": [], "offers": [], "wheel": TalentWheel2.empty()}
	var seg: Array = (rec["wheel"] as Dictionary)["seg"]
	for i in seg.size():
		seg[i] = TALENTS[i % TALENTS.size()]
	var wv := TalentWheelView.new()
	wv.position = WHEEL_RECT.position
	wv.size = WHEEL_RECT.size
	vp.add_child(wv)
	wv.setup(RaidContent.shared(), rec, TalentWheelView.Mode.VIEW)
	var y: float = 40.0
	var all: Array = []
	for n: String in IMPLANTS_IN_CONTENT:
		var d: BImplantData = load("res://content/b/implant/b_implant_%s.tres" % n) as BImplantData
		all.append(d)
	for n: String in IMPLANTS_V24:
		var d := BImplantData.new()
		d.id = StringName("b_implant_" + n)
		d.display_name = n.to_upper()
		d.rarity = "uncommon"
		d.text = "Placeholder v24 implant."
		all.append(d)
	for i in all.size():
		var c: Control = NotebookPieces.implant(all[i] as BImplantData, DIE, i)
		c.position = Vector2(700.0 + (i % 2) * 440.0, y + (i / 2) * 120.0)
		vp.add_child(c)
	for i in 10:
		await get_tree().process_frame
	var img: Image = vp.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	img.save_png(out)
	print("perks_capture: wrote ", out)
	get_tree().quit(0)
