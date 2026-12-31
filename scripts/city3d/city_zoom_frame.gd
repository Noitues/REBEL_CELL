class_name CityZoomFrame
extends RefCounted
## ART zoom rules round 2 (docs ZOOM_RULES.md 5.1, DIRECTION_REVIEW "Zoom rules round 1 review" item 1): chooses the street frame from the real lots. Pure and view only: it reads the prism list and the
## street/plaza set, never the camera or any state. A frame is a frontage base point (lot coordinates, the along-look coordinate on a lot boundary), an axis-aligned look direction and the eye
## `d` BU behind it (the spec's ppb target). The plate is a ~100 m row of about 33 m mid-rises across a wide wet street with taller towers behind in fog, so the score rewards: an open camera
## cell, a clear wedge between the eye and the facade, a wide road (open run behind the frontage line), a frontage row of mid-rise heights without holes, and towers in the rows behind.
## Every weight and target is a CityConfig zr_frame_* value; ties break by score, then lot x, lot y, look index.

const LOOKS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0)]  # N S E W (lot y is world Z)
const LOOK_NAMES: Array[String] = ["N", "S", "E", "W"]


## PERF5f: occupancy() over the lots of window `win` only, from `grid` (CityPrismGrid of `prisms`), leaving out the prisms in `skip_a` and
## `skip_b` (prism index -> true): the same heights for those lots as occupancy() of the other prisms. plaza_lots reads only its own window.
static func occupancy_in(grid: CityPrismGrid, prisms: Array, win: Rect2i, skip_a: Dictionary, skip_b: Dictionary) -> Dictionary:
	var occ := {}
	for y in range(win.position.y, win.end.y):
		for x in range(win.position.x, win.end.x):
			var k := Vector2i(x, y)
			for n: int in grid.at_lot(k):
				if skip_a.has(n) or skip_b.has(n):
					continue
				var h := float((prisms[n] as Dictionary)["h"])
				if not occ.has(k) or float(occ[k]) < h:
					occ[k] = h
	return occ


## PERF5f: the half side (lots) of the window plaza_lots reads round its eye for a reach of `reach_lots`.
static func plaza_radius(cfg: CityConfig, reach_lots: float) -> int:
	return int(ceilf(reach_lots * (1.0 + tan(deg_to_rad(CityZoomRules.fov_h_of(cfg.zr_fov)) * 0.5)))) + 2


## The prism lots: lot cell -> tallest roof height over it (BU). Lots without a prism are absent.
static func occupancy(prisms: Array) -> Dictionary:
	var occ := {}
	for pr: Dictionary in prisms:
		var cell: Rect2i = pr["cell"]
		var h := float(pr["h"])
		for y in range(cell.position.y, cell.end.y):
			for x in range(cell.position.x, cell.end.x):
				var k := Vector2i(x, y)
				if not occ.has(k) or float(occ[k]) < h:
					occ[k] = h
	return occ


## The lot cell `s` lots along `look` past the frontage line through `front` and `a` lots sideways of it (s > 0 is beyond the facade, s < 0 on the camera's side).
static func cell_at(front: Vector2, look: Vector2i, s: float, a: float) -> Vector2i:
	var ax := Vector2(-look.y, look.x)
	var p := front + Vector2(look) * s + ax * a
	return Vector2i(floori(p.x), floori(p.y))


## The eye distance in lots for the street camera of `cfg`.
static func eye_lots(cfg: CityConfig) -> float:
	return CityZoomRules.dist_for(cfg.zr_fov, cfg.zr_ppb_target) / cfg.lot_bu


## The half frame width in lots at the facade (the horizontal field of view at the eye distance).
static func half_width_lots(cfg: CityConfig) -> float:
	return eye_lots(cfg) * tan(deg_to_rad(CityZoomRules.fov_h_of(cfg.zr_fov)) * 0.5)


## The score of the frame at `front` (lot coordinates; the coordinate along `look` on a lot boundary) looking `look`. `occ` is `occupancy()`, `road` the street/plaza set (lot -> true),
## `flat_d` the ground difference (BU) between the eye and the frontage. Returns {"score", "row", "open", "wide", "backdrop", "fill", "eye_ok", "mean_h", "tower_share", "wide_lots", "gated"}.
static func score(cfg: CityConfig, occ: Dictionary, road: Dictionary, front: Vector2, look: Vector2i, flat_d: float = 0.0, ground: Callable = Callable()) -> Dictionary:
	var d := eye_lots(cfg)
	var hw := half_width_lots(cfg)
	var n := int(ceilf(hw))
	var out := {"score": 0.0, "row": 0.0, "open": 0.0, "wide": 0.0, "backdrop": 0.0, "fill": 0.0, "eye_ok": false, "mean_h": 0.0, "tower_share": 0.0, "wide_lots": 0, "gated": true}
	# the eye cell and the wedge between it and the facade
	out["eye_ok"] = not occ.has(cell_at(front, look, -d, 0.0))
	# the wedge between the eye and the facade: every cell counts the same (a canyon wall is as tall at the far end as at the lens)
	var tot := 0.0
	var clear := 0.0
	var near_block := false
	var s := -d + 0.5
	while s < 0.0:
		var depth := d + s
		var half := depth * tan(deg_to_rad(CityZoomRules.fov_h_of(cfg.zr_fov)) * 0.5)
		var m := int(floorf(half))
		var wgt := 1.0
		for a in range(-m, m + 1):
			var c := cell_at(front, look, s, float(a))
			tot += wgt
			if occ.has(c):
				continue
			clear += wgt * (1.0 if road.has(c) else cfg.zr_frame_void_k)
		# the lens zone: any prism touching the frustum within zr_frame_near_lots of the eye (a wall that fills a third of the frame) rules the frame out
		if depth <= cfg.zr_frame_near_lots:
			var mm := int(ceilf(half + 0.5))
			for a in range(-mm, mm + 1):
				if occ.has(cell_at(front, look, s, float(a))):
					near_block = true
		s += 1.0
	out["open"] = clear / maxf(tot, 0.0001)
	# the road's width ACROSS the view: the open run of lots along the row just in front of the facade, either side of the frame centre (a plaza or a wide avenue crossing the view; an avenue
	# running along the view axis is a canyon, not a frontage, and scores 0 here)
	var left := 0
	while left < 16 and not occ.has(cell_at(front, look, -0.5, -float(left + 1))) and not occ.has(cell_at(front, look, -1.5, -float(left + 1))):
		left += 1
	var right := 0
	while right < 16 and not occ.has(cell_at(front, look, -0.5, float(right + 1))) and not occ.has(cell_at(front, look, -1.5, float(right + 1))):
		right += 1
	var run := left + right + 1
	out["wide_lots"] = run
	out["wide"] = clampf(float(run) / (float(2 * n + 1) + cfg.zr_frame_wide_extra), 0.0, 1.0)
	# the frontage row (the lots just beyond the line, across the frame) and the rows behind it
	var row_sum := 0.0
	var fill := 0
	var hsum := 0.0
	var cols := 0
	var towers := 0
	var bg := 0.0
	for a in range(-n, n + 1):
		cols += 1
		var c0 := cell_at(front, look, 0.5, float(a))
		if occ.has(c0):
			var h := float(occ[c0])
			fill += 1
			hsum += h
			var z := (h - cfg.zr_frame_h_bu) / cfg.zr_frame_h_spread_bu
			row_sum += exp(-z * z)
		var top := 0.0
		for k in range(1, cfg.zr_frame_back_rows + 1):
			var ck := cell_at(front, look, float(k) + 0.5, float(a))
			if occ.has(ck):
				top = maxf(top, float(occ[ck]))
		if top >= cfg.zr_frame_tower_bu:
			towers += 1
		bg += minf(top / cfg.zr_frame_tower_bu, 1.0)
	out["row"] = row_sum / float(cols)
	out["fill"] = float(fill) / float(cols)
	out["mean_h"] = hsum / float(maxi(fill, 1))
	var tshare := float(towers) / float(cols)
	out["tower_share"] = tshare
	var tt := cfg.zr_frame_tower_share
	out["backdrop"] = clampf(1.0 - absf(tshare - tt) / maxf(tt, 0.01), 0.0, 1.0) * 0.6 + 0.4 * bg / float(cols)
	var w := cfg.zr_frame_w
	var sc: float = w.x * float(out["row"]) * float(out["fill"]) + w.y * float(out["open"]) + w.z * float(out["wide"]) + w.w * float(out["backdrop"])
	# the ground under the frontage row and the wedge centre line must sit at the eye's level (a row on a slope loses its base below the frame and hides the road)
	var slope := 0.0
	if ground.is_valid():
		var g_eye: float = ground.call(front - Vector2(look) * d)
		for a in range(-n, n + 1):
			for sv: float in [-3.0, -0.5, 0.5]:
				var cc := cell_at(front, look, sv, float(a))
				if sv > 0.0 and not occ.has(cc):
					continue
				slope = maxf(slope, absf(float(ground.call(Vector2(cc) + Vector2(0.5, 0.5))) - g_eye))
	out["slope"] = slope
	var gated := slope > cfg.zr_frame_row_flat_bu or (not bool(out["eye_ok"])) or float(out["open"]) < cfg.zr_frame_min_open or near_block or float(out["fill"]) < cfg.zr_frame_min_fill or absf(flat_d) > cfg.zr_frame_flat_bu
	out["gated"] = gated
	out["score"] = 0.0 if gated else sc
	return out


## The best `count` frames in `area` (lot rect): every lot boundary along each look and every lateral lot centre; `ground(lot: Vector2) -> float` gates the slope (eye vs frontage). Returns
## [{"front": Vector2, "look": int (index into LOOKS), "name": String} + score parts] sorted by score (ties: lot x, lot y, look).
static func best(cfg: CityConfig, occ: Dictionary, road: Dictionary, area: Rect2i, ground: Callable, count: int = 12) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var d := eye_lots(cfg)
	for li in LOOKS.size():
		var look := LOOKS[li]
		for y in range(area.position.y, area.end.y + 1):
			for x in range(area.position.x, area.end.x + 1):
				# a frontage point: the along coordinate on the boundary, the lateral one on a lot centre
				var front := Vector2(float(x), float(y) + 0.5) if look.x != 0 else Vector2(float(x) + 0.5, float(y))
				var g0: float = ground.call(front)
				var g1: float = ground.call(front - Vector2(look) * d)
				var sc := score(cfg, occ, road, front, look, g1 - g0, ground)
				if bool(sc["gated"]):
					continue
				sc["front"] = front
				sc["look"] = li
				sc["name"] = LOOK_NAMES[li]
				rows.append(sc)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if not is_equal_approx(float(a["score"]), float(b["score"])):
			return float(a["score"]) > float(b["score"])
		var fa: Vector2 = a["front"]
		var fb: Vector2 = b["front"]
		if fa.x != fb.x:
			return fa.x < fb.x
		if fa.y != fb.y:
			return fa.y < fb.y
		return int(a["look"]) < int(b["look"]))
	return rows.slice(0, count)


## The plaza the street camera makes (view only): every lot in the wedge between the eye (lot point `eye_lot`) and `reach_lots` along `look` (unit, lot axes), widened by the frame's half angle plus
## zr_plaza_margin_lots, that no visible prism covers (`occ`). The wet forecourt asphalt covers these lots, so a park or lawn in front of the frontage reads as the wide wet street of the plate. Pure.
static func plaza_lots(cfg: CityConfig, eye_lot: Vector2, look: Vector2, occ: Dictionary, reach_lots: float) -> Dictionary:
	var out := {}
	var l := look.normalized()
	var ax := Vector2(-l.y, l.x)
	var t := tan(deg_to_rad(CityZoomRules.fov_h_of(cfg.zr_fov)) * 0.5)
	var r := plaza_radius(cfg, reach_lots)
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var c := Vector2i(floori(eye_lot.x) + dx, floori(eye_lot.y) + dy)
			var p := Vector2(c) + Vector2(0.5, 0.5) - eye_lot
			var s := p.dot(l)
			if s < -0.5 or s > reach_lots:
				continue
			if absf(p.dot(ax)) > maxf(s, 0.0) * t + cfg.zr_plaza_margin_lots:
				continue
			if occ.has(c):
				continue
			out[c] = true
	return out
