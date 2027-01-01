extends Node
## KVG5: capture of the level-up talent pick on the NF32 tray stickers (taped paper card, offer tiles; chosen = lift + shadow).
##   python tools/run_windowed.py --log <log> -- res://tools/art_pipeline/kvg5_capture.tscn -- --out=D:/rc_tmp/kvg5/cap
## Dev tooling: nothing here is game text.

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var out: String = "D:/rc_tmp/kvg5/cap"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	get_window().size = Vector2i(1280, 780)
	var bg := ColorRect.new()
	bg.color = Color("#262A31")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var K: RaidContent = RaidContent.shared()
	var C: BTalentWheelConfigData = TalentWheel2.cfg()
	var majors: Array = []
	var minors: Array = []
	for id in C.w2_talents:
		var r: Dictionary = C.w2_talents[id]
		if bool(r.get("fw_only", false)):
			continue
		if String(r.get("kind", "")) == TalentWheel2.KIND_MAJOR and not r.has("cross_of") and not bool(r.get("bench_major", false)):
			majors.append(String(id))
		elif String(r.get("kind", "")) == TalentWheel2.KIND_MINOR:
			minors.append(String(id))
	IdSort.sort_ids(majors)
	IdSort.sort_ids(minors)
	var offer: Array = []
	for i in 3:
		offer.append({"k": majors[i], "m": [minors[i * 2], minors[i * 2 + 1]], "ring": 0})
	var rec: Dictionary = {"id": 1, "cs": "T-1", "cls": "GUNNER", "lv": 3, "xp": 0, "traits": [], "tal": [], "offers": [offer], "wheel": TalentWheel2.empty()}
	var p: TalentPickPanel = TalentPickPanel.new().setup(K, rec, Callable(), 1)
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(p)
	for pick in [0, 1]:
		p.select(pick)
		for f in 6:
			await get_tree().process_frame
		for n in p.find_children("*", "VinylSticker", true, false):  # land the scheduled gloss sweep (a transient frame, not part of the layout)
			(n as VinylSticker).complete_motion()
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/talent_pick_sel%d.png" % [out, pick])
	get_tree().quit()
