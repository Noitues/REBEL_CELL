class_name CityZoomStage
extends RefCounted
## ART zoom rules round 3 (DIRECTION_REVIEW ART CALL 48, "staged netrun street"): in the street-level netrun view only, the road in front of the frontage is widened to plate proportions
## (zr_stage_rows lots across, 3 x a one-lot street) as a VIEW rule. The widening takes the lots in front of the frontage line (kerb margins, lawn, the buildings standing there are hidden like any
## occluder); the frontage row itself keeps its real height and position (nothing is lowered). Netrun nodes and markers sit only on floors the frame shows. Pure: a function of the camera,
## the config and the prisms; deterministic (cells in lot order). Gate: `active` (zoom rules on, perspective camera at the Street band, `zr_stage_on`).

## True when the staging applies (`rules_on` is the view's zoom-rules switch): a perspective camera, the street band fully in (the melt amount is 1), the switch on.
static func active(cfg: CityConfig, cam: CityIsoCamera, rules_on: bool) -> bool:
	return rules_on and cfg.zr_stage_on and cam != null and cam.perspective() and CityZoomOcclude.amount(cfg, CityZoomLayers.focus_ppb(cam)) >= 1.0


## The axis look direction of the camera on the lot grid (a unit lot vector, the dominant horizontal axis of its forward).
static func look_of(cam: CityIsoCamera) -> Vector2i:
	var f := cam.forward()
	if absf(f.x) >= absf(f.z):
		return Vector2i(1 if f.x > 0.0 else -1, 0)
	return Vector2i(0, 1 if f.z > 0.0 else -1)


## The widened road: {lot cell -> {"axis", "off", "w", "cross"}} (the road shader's lot data) for the `zr_stage_rows` rows of lots in front of the frontage line, across the frame plus
## `zr_stage_margin_lots` either side. `eye_lot` is the eye in lot coordinates, `look` the axis look, `d_lots` the eye distance to the frontage in lots. The axis of the road is across the view.
static func cells(cfg: CityConfig, eye_lot: Vector2, look: Vector2i, d_lots: float) -> Dictionary:
	var out := {}
	var rows := maxi(cfg.zr_stage_rows, 1)
	var sgn := look.x + look.y  # +1 or -1
	var x_look := look.x != 0
	var eye_u := (eye_lot.x if x_look else eye_lot.y) * float(sgn)  # the signed coordinate along the look
	var eye_lat := eye_lot.y if x_look else eye_lot.x
	var line := roundf(eye_u + d_lots)  # the frontage line on a lot boundary (signed along coordinate)
	var half := d_lots * tan(deg_to_rad(CityZoomRules.fov_h_of(cfg.zr_fov)) * 0.5) + cfg.zr_stage_margin_lots
	for k in rows:
		# the row k lots in front of the line: signed span [line - 1 - k, line - k) -> the cell index on the look axis
		var idx := int(line) - 1 - k if sgn > 0 else k - int(line)
		for j in range(int(floorf(-half)), int(ceilf(half)) + 1):
			var lat := floori(eye_lat) + j
			var c := Vector2i(idx, lat) if x_look else Vector2i(lat, idx)
			# the road runs ACROSS the view: along Z when looking along X (axis 1), along X when looking along Z (axis 0); `off` = the row index by increasing world coordinate
			out[c] = {"axis": 1 if x_look else 0, "off": (rows - 1 - k) if sgn > 0 else k, "w": rows, "cross": 0}
	return out


## The prisms (indices) whose footprint touches a widened-road cell: the buildings the staging hides (the same dissolve as an occluder). `cells` from `cells()`. Ordered by index.
## PERF5f: `grid` (CityPrismGrid of `prisms`; null: every prism is tested) answers from the lots' own prisms: the same list.
static func hidden_prisms(prisms: Array, cells_: Dictionary, grid: CityPrismGrid = null) -> Array[int]:
	if grid != null:
		return grid.covering(cells_)
	var out: Array[int] = []
	for n in prisms.size():
		var cell: Rect2i = prisms[n]["cell"]
		var hit := false
		for y in range(cell.position.y, cell.end.y):
			for x in range(cell.position.x, cell.end.x):
				if cells_.has(Vector2i(x, y)):
					hit = true
		if hit:
			out.append(n)
	return out


## The highest height (BU over the ground) the frame shows at depth `depth_bu` in front of the camera: the frame top over the eye (the horizon sits at zr_horizon of the frame height from the top).
static func frame_top_bu(cfg: CityConfig, depth_bu: float) -> float:
	return cfg.zr_eye_bu + cfg.zr_horizon * 2.0 * tan(deg_to_rad(cfg.zr_fov) * 0.5) * depth_bu


## The floor (index, 0 = ground) a netrun node or marker of a building `bld_h_bu` tall at depth `depth_bu` may use: the one the frame shows, never above the crop (`zr_node_floor_margin_bu` under the
## frame top). `pref` is the floor the route logic wanted; the result is the highest visible floor not above it (floors are zr_floor_bu tall).
static func node_floor(cfg: CityConfig, pref: int, bld_h_bu: float, depth_bu: float) -> int:
	var top := minf(bld_h_bu, frame_top_bu(cfg, depth_bu) - cfg.zr_node_floor_margin_bu)
	var max_floor := maxi(int(floorf(top / cfg.zr_floor_bu)) - 1, 0)
	return clampi(pref, 0, max_floor)


## The widened road for `cam` when the staging is active, else {} (the single entry point of the view nodes).
static func for_cam(cfg: CityConfig, cam: CityIsoCamera, rules_on: bool) -> Dictionary:
	if not active(cfg, cam, rules_on):
		return {}
	return cells(cfg, CityIsoCamera.world_to_lot(cfg, cam.eye()), look_of(cam), cam.eye_distance() / cfg.lot_bu)


## The staged lamp row (view only): street lamps along the frontage-side kerb of the widened road, across the frame, every zr_lamp_every_bu BU (a hash jitter), 7 m poles, a lit head at the plate's
## gain and a light pool on the asphalt (zr_pool_*). Real size with the minimum-pixel rule at `ppb`. Quads in the CityZoomPlan format (class PROPS). Deterministic: the lamp index is its id.
static func lamps(cfg: CityConfig, cam: CityIsoCamera, ppb: float, ground: Callable) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not active(cfg, cam, true):
		return out
	var look := look_of(cam)
	var l3 := Vector3(float(look.x), 0.0, float(look.y))
	var ax := Vector3(-l3.z, 0.0, l3.x)
	var e := cam.eye()
	var d := cam.eye_distance()
	var half := d * tan(deg_to_rad(CityZoomRules.fov_h_of(cfg.zr_fov)) * 0.5) * (1.0 + (cfg.zr_stage_margin_lots * cfg.lot_bu) / maxf(d, 1.0)) + cfg.zr_lamp_every_bu
	var n := int(floorf(half / cfg.zr_lamp_every_bu))
	var steel := Color(0.12, 0.11, 0.18)
	var pw := CityZoomRules.min_px_size(0.2, cfg.zr_stage_pole_px, ppb)
	var hs := CityZoomRules.min_px_size(cfg.zr_lamp_head_bu.x, cfg.zr_min_px.x, ppb)
	var ht := CityZoomRules.min_px_size(cfg.zr_lamp_head_bu.y, cfg.zr_min_px.x, ppb)
	var hh := cfg.zr_lamp_h_bu
	for k in range(-n, n + 1):
		var jit := (CityMeshKit.hash01(k + 1000, 9870, 0) - 0.5) * 0.4 * cfg.zr_lamp_every_bu
		var p := e + l3 * (d - cfg.zr_stage_kerb_bu) + ax * (float(k) * cfg.zr_lamp_every_bu + jit)
		p.y = float(ground.call(CityIsoCamera.world_to_lot(cfg, p))) + 0.05
		var lamp_out := CityMeshKit.hash01(k + 1000, 9871, 0) < cfg.zr_lamp_outage
		for dir: Vector3 in [ax, l3]:
			CityZoomPlan._rect(out, p - dir * pw * 0.5, dir, Vector3.UP, 0.0, pw, 0.0, hh, steel, steel, CityZoomPlan.Cls.PROPS, 0)
		var hc := Color(0.04, 0.035, 0.05) if lamp_out else Color(cfg.zr_lamp_head_color.r * 3.6, cfg.zr_lamp_head_color.g * 3.6, cfg.zr_lamp_head_color.b * 3.6, 1.0)
		for dir: Vector3 in [ax, l3]:
			CityZoomPlan._rect(out, p - dir * hs * 0.5, dir, Vector3.UP, 0.0, hs, hh - ht, hh, hc, hc, CityZoomPlan.Cls.PROPS, 0)
		if not lamp_out:
			out.append_array(CityZoomPlan._pool(p + Vector3.UP * 0.03, cfg.zr_pool_r_bu * 1.6, Color(cfg.zr_lamp_head_color.r, cfg.zr_lamp_head_color.g, cfg.zr_lamp_head_color.b) * cfg.zr_pool_gain, CityZoomPlan.Cls.PROPS, 0))
	return out


## The route markers of the staged street (view only): zr_marker_count quiet discs on the middle row of the widened road, joined by a flat ribbon, the selected one (index by a hash of `seed`) a larger
## pole-less glow with a soft vertical column and no pole; no toy diamonds. Quads in the CityZoomPlan format. Deterministic.
static func markers(cfg: CityConfig, cam: CityIsoCamera, ground: Callable, seed: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not active(cfg, cam, true) or cfg.zr_marker_count <= 0:
		return out
	var look := look_of(cam)
	var l3 := Vector3(float(look.x), 0.0, float(look.y))
	var ax := Vector3(-l3.z, 0.0, l3.x)
	var e := cam.eye()
	var d := cam.eye_distance()
	var mid := e + l3 * (d - cfg.lot_bu * 1.5)
	var span := 22.0
	var sel := int(CityMeshKit.hash01(seed, 9880, 0) * float(cfg.zr_marker_count)) % cfg.zr_marker_count
	var pts: Array[Vector3] = []
	for k in cfg.zr_marker_count:
		var p := mid + ax * ((float(k) - float(cfg.zr_marker_count - 1) * 0.5) * span)
		p.y = float(ground.call(CityIsoCamera.world_to_lot(cfg, p))) + 0.06
		pts.append(p)
	var rib := Color(cfg.zr_pink_color.r, cfg.zr_pink_color.g, cfg.zr_pink_color.b, 1.0) * (cfg.zr_marker_gain * 0.35)
	var rw_ := 0.18
	for k in range(pts.size() - 1):
		var a := pts[k]
		var b := pts[k + 1]
		out.append({"pts": [a - l3 * rw_, b - l3 * rw_, b + l3 * rw_, a + l3 * rw_], "cols": [rib, rib, rib, rib], "mode": 2, "cls": CityZoomPlan.Cls.PROPS, "own": 0})
	for k in pts.size():
		var c := Color(cfg.zr_cyan_color.r, cfg.zr_cyan_color.g, cfg.zr_cyan_color.b, 1.0) * cfg.zr_marker_gain
		var r := cfg.zr_marker_r_bu
		if k == sel:
			c = Color(cfg.zr_pink_color.r, cfg.zr_pink_color.g, cfg.zr_pink_color.b, 1.0) * (cfg.zr_marker_gain * 1.6)
			r *= 1.9
			var top := Color(0, 0, 0, 1)
			for dir: Vector3 in [ax, l3]:
				out.append({"pts": [pts[k] - dir * 0.6, pts[k] + dir * 0.6, pts[k] + dir * 0.2 + Vector3.UP * 4.0, pts[k] - dir * 0.2 + Vector3.UP * 4.0], "cols": [c * 0.25, c * 0.25, top, top], "mode": 2, "cls": CityZoomPlan.Cls.PROPS, "own": 0})
		out.append_array(CityZoomPlan._pool(pts[k], r, c, CityZoomPlan.Cls.PROPS, 0))
	return out
