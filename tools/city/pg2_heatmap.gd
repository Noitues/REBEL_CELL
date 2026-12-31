extends Node
## PG2 debug heatmap (a tool, not a view feature): land use, campus, FAR and height per block for city seeds, written as PNGs
## (headless, no window). Run (never windowed):
##   godot --headless --path . res://tools/city/pg2_heatmap.tscn -- --out=D:/rc_tmp/port_b/pg2 --seeds=1,2,3
## Writes <out>/pg2_<seed>_landuse.png, _far.png and _height.png (one pixel block per city block, `SCALE` px each).

const SCALE := 4
const DEFAULT_OUT := "D:/rc_tmp/port_b/pg2"
## Debug colors per land use (tool-only, not game art), in CityZonesConfigData.LAND_USES order.
const USE_COLORS: Array[Color] = [
	Color(0.05, 0.1, 0.25), Color(0.15, 0.5, 0.2), Color(0.9, 0.85, 0.3), Color(0.9, 0.5, 0.15), Color(0.8, 0.35, 0.55),
	Color(0.45, 0.6, 0.85), Color(0.7, 0.8, 0.95), Color(0.6, 0.4, 0.25), Color(0.5, 0.5, 0.5), Color(0.3, 0.3, 0.45),
	Color(0.95, 0.95, 0.95), Color(0.2, 0.7, 0.7),
]
const CAMPUS_COLOR := Color(1.0, 0.1, 0.8)
const FAR_MAX := 15.0
const HEIGHT_MAX_M := 400.0


func _ready() -> void:
	var out := DEFAULT_OUT
	var seeds: Array[int] = [1, 2, 3]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--seeds="):
			seeds.clear()
			for s in a.substr(8).split(","):
				seeds.append(int(s))
	DirAccess.make_dir_recursive_absolute(out)
	for s in seeds:
		var d := CityA2Builder.pg_data(CityPlan.for_seed(s), NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY)
		if d.is_empty():
			print("pg2_heatmap: seed %d has no A2 plan" % s)
			continue
		_write(d["zones"], d["density"], s, out)
		print("pg2_heatmap: seed %d zones %s density %s" % [s, (d["zones"] as CityZoneMap).digest().substr(0, 12), (d["density"] as CityDensityField).digest().substr(0, 12)])
	get_tree().quit()


func _write(z: CityZoneMap, f: CityDensityField, s: int, out: String) -> void:
	var w := z.rect.size.x
	var h := z.rect.size.y
	var img_use := Image.create(w * SCALE, h * SCALE, false, Image.FORMAT_RGB8)
	var img_far := Image.create(w * SCALE, h * SCALE, false, Image.FORMAT_RGB8)
	var img_h := Image.create(w * SCALE, h * SCALE, false, Image.FORMAT_RGB8)
	for k in w * h:
		var cu: Color = CAMPUS_COLOR if z.campus[k] > 0 and not z.in_hq_rect(k) else USE_COLORS[int(z.land_use[k])]
		if z.in_hq_rect(k):
			cu = Color.WHITE
		var t := clampf(f.far[k] / FAR_MAX, 0.0, 1.0)
		var cf := Color(t, t * 0.6, 1.0 - t) if f.far[k] > 0.0 else Color.BLACK
		var th := sqrt(clampf(f.max_h_m[k] / HEIGHT_MAX_M, 0.0, 1.0))
		var ch := Color(th, th, th)
		var x0 := (k % w) * SCALE
		var y0 := (k / w) * SCALE
		for dy in SCALE:
			for dx in SCALE:
				img_use.set_pixel(x0 + dx, y0 + dy, cu)
				img_far.set_pixel(x0 + dx, y0 + dy, cf)
				img_h.set_pixel(x0 + dx, y0 + dy, ch)
	img_use.save_png("%s/pg2_%d_landuse.png" % [out, s])
	img_far.save_png("%s/pg2_%d_far.png" % [out, s])
	img_h.save_png("%s/pg2_%d_height.png" % [out, s])
