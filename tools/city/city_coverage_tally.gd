extends Node
## COV1 (designer 2026-11-23, coverage-first city): the per-lot empty-reason tally (CityA2Coverage) of the shipped city for each seed
## (headless). Prints one TALLY line per seed (every reason's count) and, for the unexplained lots, a breakdown by lot kind, open-lot
## type, corridor clearance and whether a Site / the street graph's block grid holds it, so the rule that left them empty shows.
## Run: godot --headless --path . res://tools/city/city_coverage_tally.tscn -- [--seeds=1,2,3,7] [--list=N]

const KIND_NAMES := ["ground", "street", "plaza", "building", "water", "park", "bare"]
## --png: pixels per lot and the colour of each reason (lots outside the ring stay black).
const PX := 6
const COLORS := {&"built": Color(0.55, 0.45, 0.7), &"hq": Color(1, 0.8, 0.2), &"solace_park": Color(0.2, 0.6, 0.25),
	&"street": Color(0.2, 0.2, 0.24), &"deck": Color(0.9, 0.5, 0.1), &"rail": Color(0.6, 0.3, 0.1), &"water": Color(0.1, 0.25, 0.5),
	&"site": Color(0, 1, 1), &"unexplained": Color(1, 0, 0)}


func _ready() -> void:
	var seeds: Array[int] = [1, 2, 3, 7]
	var list_n := 0
	var png_dir := ""
	var probe := false
	var foot := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seeds.clear()
			for s in a.trim_prefix("--seeds=").split(","):
				seeds.append(int(s))
		elif a.begins_with("--list="):
			list_n = int(a.trim_prefix("--list="))
		elif a == "--probe":
			probe = true
		elif a.begins_with("--png="):
			png_dir = a.trim_prefix("--png=")
		elif a == "--foot":
			foot = true
	var cfg := CityPlan.plan_config()
	var total := 0
	for s in seeds:
		CityA2Builder.forget()
		var plan := CityPlan.for_seed(s)
		var lots := CityA2Builder.lots_for(plan, cfg, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0 / CityView3D.CONFIG.height_px_bu)
		var t := CityA2Coverage.tally(lots, plan, NeonCity.HQ_LOTS)
		var parts: Array[String] = []
		for r: StringName in CityA2Coverage.REASONS:
			parts.append("%s=%d" % [r, int(t["counts"][r])])
		print("TALLY seed=%d %s" % [s, " ".join(parts)])
		var un: Array[Vector2i] = t["unexplained"]
		total += un.size()
		if png_dir != "":
			_png(lots, t, "%s/coverage_seed%d.png" % [png_dir, s])
			if foot:
				_foot_png(lots, t, "%s/foot_seed%d.png" % [png_dir, s])
		if un.is_empty():
			continue
		var R: Rect2i = lots["rect"]
		var kind: PackedByteArray = lots["kind"]
		var open: Dictionary = lots["open_lots"]
		var corr := CityA2Corridors.lot_set(plan, cfg, CityView3D.CONFIG, R)
		var cs := CityA2Builder.pg_streets_if_built(plan)
		var by := {}
		for l in un:
			var k := (l.y - R.position.y) * R.size.x + (l.x - R.position.x)
			var key := "kind=%s open=%s corr=%s block=%s front=%s cls=%d" % [KIND_NAMES[kind[k]] if kind[k] < KIND_NAMES.size() else str(kind[k]),
				open.get(l, "-"), corr.has(l), cs != null and cs.block_cell(l.x, l.y), (lots["front"] as Dictionary).has(k),
				cs.class_at(l.x, l.y) if cs != null else -1]
			by[key] = int(by.get(key, 0)) + 1
		var keys: Array = by.keys()
		IdSort.sort_ids(keys)
		for key: String in keys:
			print("  WHY seed=%d n=%d %s" % [s, by[key], key])
		for i in mini(list_n, un.size()):
			print("  LOT seed=%d %s" % [s, un[i]])
			if probe:
				var cov := CityA2Coverage.covered_lots(lots)
				for dj in range(-2, 3):
					var row := PackedStringArray()
					for di in range(-2, 3):
						var q := un[i] + Vector2i(di, dj)
						var kq := (q.y - R.position.y) * R.size.x + (q.x - R.position.x)
						row.append("%s/%3d/%s" % [KIND_NAMES[kind[kq]].substr(0, 3), cs.class_at(q.x, q.y), "B" if cov[kq] == 1 else "."])
					print("    " + "  ".join(row))
	print("COVERAGE_DONE unexplained_total=%d" % total)
	get_tree().quit(0)


## The reason map of one seed as a PNG (PX pixels per lot, row order, north up).
static func _png(lots: Dictionary, t: Dictionary, path: String) -> void:
	var R: Rect2i = lots["rect"]
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var img := Image.create(R.size.x * PX, R.size.y * PX, false, Image.FORMAT_RGB8)
	var reasons: Dictionary = t["reasons"]
	for l: Vector2i in reasons:
		img.fill_rect(Rect2i((l - R.position) * PX, Vector2i(PX, PX)), COLORS[reasons[l]])
	img.save_png(path)
	print("PNG %s" % path)


## --foot: the reason map at FOOT_PX pixels per lot, dimmed, with every building's base (lot space) filled light: where the ground
## between the drawn carves and the buildings stays empty.
const FOOT_PX := 16
static func _foot_png(lots: Dictionary, t: Dictionary, path: String) -> void:
	var R: Rect2i = lots["rect"]
	var img := Image.create(R.size.x * FOOT_PX, R.size.y * FOOT_PX, false, Image.FORMAT_RGB8)
	var reasons: Dictionary = t["reasons"]
	for l: Vector2i in reasons:
		img.fill_rect(Rect2i((l - R.position) * FOOT_PX, Vector2i(FOOT_PX, FOOT_PX)), (COLORS[reasons[l]] as Color).darkened(0.55))
	for rec: Dictionary in lots["cells"]:
		for e: Dictionary in rec.get("extrusions", []):
			var b: PackedVector2Array = e.get("base", PackedVector2Array())
			if b.is_empty():
				continue
			var lo := Vector2(INF, INF)
			var hi := Vector2(-INF, -INF)
			for p in b:
				lo = lo.min(p)
				hi = hi.max(p)
			var x0 := int((lo.x - R.position.x) * FOOT_PX)
			var y0 := int((lo.y - R.position.y) * FOOT_PX)
			var x1 := int((hi.x - R.position.x) * FOOT_PX)
			var y1 := int((hi.y - R.position.y) * FOOT_PX)
			for y in range(maxi(y0, 0), mini(y1, img.get_height())):
				for x in range(maxi(x0, 0), mini(x1, img.get_width())):
					var q := Vector2(R.position.x + (x + 0.5) / FOOT_PX, R.position.y + (y + 0.5) / FOOT_PX)
					if Geometry2D.is_point_in_polygon(q, b):
						img.set_pixel(x, y, Color(0.85, 0.85, 0.9))
	img.save_png(path)
	print("PNG %s" % path)
