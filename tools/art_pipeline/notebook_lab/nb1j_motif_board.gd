extends SceneTree
## NB1j: renders every image type of the notebook cover categories (NbMotifCategory) at each size tier it claims into PNGs, headless:
## <out>/<category>__<type>__<tier>.png, plus <out>/skull_teeth.png (the hero skull). Dev tooling for the category boards of the
## review sheet and for the NB1k category slices.
##   godot --headless --path . -s tools/art_pipeline/notebook_lab/nb1j_motif_board.gd -- --out=D:/rc_tmp/critic/ui/nb1j/raw [--cat=<id>] [--scale=2]

const TIER_PX: Array[int] = [176, 64, 32]
const COL := NbPalette.H_FF3DA8
const COL2 := NbPalette.H_5CE1FF
const KEY := 11 * 977 + 1


func _init() -> void:
	var out := "user://nb1j"
	var only := ""
	var scale: int = 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--cat="):
			only = a.substr(6)
		elif a.begins_with("--scale="):
			scale = maxi(1, int(a.substr(8)))
	DirAccess.make_dir_recursive_absolute(out)
	var n: int = 0
	for id in NbMotifs.count():
		var cat: String = String(NbMotifs.category_of(id))
		if only != "" and cat != only:
			continue
		for ti in NbMotifCategory.TIERS.size():
			if NbMotifs.tiers_of(id) & NbMotifCategory.TIERS[ti]:
				var t0: int = Time.get_ticks_msec()
				var img: Image = NbMotifs.render(id, TIER_PX[ti] * scale, COL, COL2, KEY, ti == 0)
				img.save_png("%s/%s__%s__%s.png" % [out, cat, NbMotifs.name_of(id), NbMotifCategory.TIER_NAMES[ti]])
				print("NB1J_BOARD %s/%s %s %d ms" % [cat, NbMotifs.name_of(id), NbMotifCategory.TIER_NAMES[ti], Time.get_ticks_msec() - t0])
				n += 1
	var meta: Array = []
	for c: NbMotifCategory in NbMotifCategory.all():
		meta.append({"id": String(c.id), "name": c.display_name, "words": c.words})
	var fa := FileAccess.open("%s/categories.json" % out, FileAccess.WRITE)
	fa.store_string(JSON.stringify(meta))
	fa.close()
	print("NB1J_BOARD done %d" % n)
	quit(0)
