class_name CityZoomOcclude
extends RefCounted
## ART zoom rules (docs ZOOM_RULES.md 5.2 and 5.3): which buildings the street camera hides or flattens, and which small things (lamps, poles, signs, trees...) stay out of the lens.
## Pure and view only. The classification is a function of the camera pose, the frontage point and the prisms; ties break by distance, then prism key. The same city comes back on zoom-out.

enum Cls { BACKDROP, HOST, FAR, NEAR, OCCLUDER }
enum Treat { KEEP, HIDE, FLATTEN }
const SAMPLES := 5


## The classification of every prism that matters for a street view: {prism index -> {"cls": Cls, "treat": Treat, "dist": float}}. Backdrop and untouched prisms are left out.
## `eye` world position, `look` unit X/Z from the eye to the far frontage, `focus` the far frontage base point (world), `hosts` {prism key -> true} always kept.
## `fov_h` the camera's horizontal field of view in degrees (the frame edge for the flatten rule).
## PERF5f: `grid` (CityPrismGrid of `prisms`; null: every prism is tested) limits the walk to the prisms near the eye; the result is the same.
static func classify(cfg: CityConfig, prisms: Array[Dictionary], eye: Vector3, look: Vector2, focus: Vector3, hosts: Dictionary, fov_h: float,
		grid: CityPrismGrid = null, focus_r: float = -1.0) -> Dictionary:
	var out := {}
	var e2 := Vector2(eye.x, eye.z)
	var f2 := Vector2(focus.x, focus.z)
	var l := look.normalized()
	var ax := l.orthogonal()
	var win := cfg.zr_window_bu + cfg.lot_bu
	var tri := PackedVector2Array([e2, f2 + ax * win, f2 - ax * win])
	var half := deg_to_rad(fov_h * 0.5) + deg_to_rad(8.0)
	var order: Array = []
	var reach: float = 6.0 * cfg.lot_bu + f2.distance_to(e2)
	var cand: PackedInt32Array = near_cands(cfg, grid, e2, f2, l, reach, focus_r) if grid != null else PackedInt32Array()
	var seen := {}
	for i in (cand.size() if grid != null else prisms.size()):
		var n: int = cand[i] if grid != null else i
		if seen.has(n):
			continue
		seen[n] = true
		var pr: Dictionary = prisms[n]
		var c: Vector2 = pr["centre"]
		if c.distance_to(e2) > reach:
			continue
		order.append([c.distance_to(e2), int(pr["key"]), n])
	order.sort()  # distance, then key, then index: deterministic
	for o: Array in order:
		var n: int = o[2]
		var pr: Dictionary = prisms[n]
		var key := int(pr["key"])
		var c: Vector2 = pr["centre"]
		var s := (c - f2).dot(l)
		var a := (c - f2).dot(ax)
		var poly: PackedVector2Array = pr["poly"]
		var near_d := _nearest(poly, c, e2)
		var share := 0.0  # PERF1: sampled only where it is read (an occluder or a near building), the same value as before
		var cls := Cls.BACKDROP
		if hosts.has(key):
			cls = Cls.HOST
		elif s > cfg.lot_bu * 1.1 and near_d >= cfg.zr_hide_dist_bu:
			cls = Cls.BACKDROP
		elif absf(a) <= win and s >= -cfg.lot_bu * 0.25 and s <= cfg.lot_bu * 1.1:
			cls = Cls.FAR
		elif s < -cfg.lot_bu * 0.25:
			share = _share_in(poly, c, tri, cfg.zr_corridor_pad_bu)
			cls = Cls.OCCLUDER if share > 0.0 else Cls.NEAR
		var treat := Treat.KEEP
		if cls == Cls.HOST:
			treat = Treat.KEEP
		elif near_d < cfg.zr_hide_dist_bu and s < cfg.lot_bu * 1.1:
			treat = Treat.HIDE
		elif cls == Cls.OCCLUDER:
			treat = Treat.HIDE if share > cfg.zr_hide_share else Treat.FLATTEN
		elif cls == Cls.NEAR:
			var ang := absf(wrapf((c - e2).angle() - l.angle(), -PI, PI))
			if ang <= half and absf(a) <= win and float(pr["h"]) > cfg.zr_podium_bu:
				treat = Treat.FLATTEN
		if treat != Treat.KEEP or cls == Cls.HOST or cls == Cls.FAR:
			out[n] = {"cls": cls, "treat": treat, "dist": float(o[0])}
	return out


## The melt amount (0 = as drawn, 1 = fully hidden / flattened) at focus screen scale `ppb`: the ease over zr_occ_ppb.
static func amount(cfg: CityConfig, ppb: float) -> float:
	return smoothstep(cfg.zr_occ_ppb.x, cfg.zr_occ_ppb.y, ppb)


## The cut height (BU over the base) a building of height `h` draws at melt `amt` when flattened: it sinks from its height to the podium.
static func flatten_height(cfg: CityConfig, h: float, amt: float) -> float:
	return lerpf(h, minf(cfg.zr_podium_bu, h), amt)


## The dissolve share (0..1) of a hidden building at melt `amt`.
static func hide_share(amt: float) -> float:
	return clampf(amt, 0.0, 1.0)


## The packed INSTANCE_CUSTOM.w of prism `pr` under treatment `t` at melt `amt` (NetrunInstancePack bits; 0 = untouched).
static func packed_w(cfg: CityConfig, pr: Dictionary, t: int, amt: float) -> float:
	var top := float(pr["h"])
	if t == Treat.HIDE:
		return NetrunInstancePack.pack(top, top, 1.0, 0.0, hide_share(amt))
	if t == Treat.FLATTEN:
		return NetrunInstancePack.pack(top, flatten_height(cfg, top, amt), 1.0, 0.0, 0.0)
	return 0.0


## True when a small thing at world `p` of extent (width, height) BU must be suppressed for the lens (5.3): nearer than zr_lens_depth_bu in depth, or a tall thing in the
## middle of the frame closer than zr_lens_near_bu.
static func lens_suppress(cfg: CityConfig, cam: CityIsoCamera, p: Vector3, size: Vector2) -> bool:
	var depth := (p - cam.eye()).dot(cam.forward())
	if depth < cfg.zr_lens_depth_bu:
		return true
	if depth > cfg.zr_lens_near_bu:
		return false
	var a := cam.project(p)
	var b := cam.project(p + Vector3.UP * size.y)
	if a == Vector2.INF or b == Vector2.INF:
		return true
	var px_w := size.x * cam.viewport.x / maxf(cam.ortho * depth / maxf(cam.eye_distance(), 0.001), 0.001)
	var cx := a.x / cam.viewport.x
	var half_w := px_w * 0.5 / cam.viewport.x
	var lo := 0.5 - cfg.zr_lens_centre * 0.5
	var hi := 0.5 + cfg.zr_lens_centre * 0.5
	var in_centre := cx + half_w > lo and cx - half_w < hi
	return in_centre and absf(a.y - b.y) / cam.viewport.y > cfg.zr_lens_tall


## True when world `p` projects inside the central `zr_lens_push` share of the frame width and is nearer than `max_depth` BU (a lamp there is pushed to another kerb slot).
static func in_push_zone(cfg: CityConfig, cam: CityIsoCamera, p: Vector3, max_depth: float) -> bool:
	var depth := (p - cam.eye()).dot(cam.forward())
	if depth <= 0.0 or depth > max_depth:
		return false
	var a := cam.project(p)
	if a == Vector2.INF:
		return false
	return absf(a.x / cam.viewport.x - 0.5) < cfg.zr_lens_push * 0.5


## PZ1: the candidates `classify` reads from `grid` (may hold repeats): every prism it can mark lies within zr_hide_dist_bu of
## the eye (a footprint's reach on top), or near the strip from the eye to the focus and back along the look from the focus
## (the corridor triangle, the focus row, the near wedge's window), so a far-back eye (the jack's dive from the map) reads a
## strip of the city, not the disk of its whole distance. Same marks as the disk (test_pz1_zoom). `focus_r` > 0 (the jack's
## dive, whose corridor hide covers the strip anyway): only the prisms near the eye and within `focus_r` of the focus.
static func near_cands(cfg: CityConfig, grid: CityPrismGrid, e2: Vector2, f2: Vector2, l: Vector2, reach: float,
		focus_r: float = -1.0) -> PackedInt32Array:
	var dist := e2.distance_to(f2)
	var strip := cfg.zr_window_bu + cfg.lot_bu * 2.2 + cfg.zr_corridor_pad_bu + grid.reach
	var hide_r := cfg.zr_hide_dist_bu + grid.reach
	if focus_r > 0.0 and focus_r < reach:
		var near_f := grid.near(e2, hide_r)
		near_f.append_array(grid.near(f2, focus_r))
		return near_f
	if strip * 3.0 >= reach:
		return grid.near(e2, reach)  # a short reach: the disk is as small
	var out := grid.near(e2, hide_r)
	out.append_array(grid.near_segment(e2, f2, strip))
	out.append_array(grid.near_segment(f2, f2 - l * dist, strip))
	return out


static func _nearest(poly: PackedVector2Array, c: Vector2, e: Vector2) -> float:
	var d := c.distance_to(e)
	for p in poly:
		d = minf(d, p.distance_to(e))
	return d


## Share of a SAMPLES x SAMPLES grid over the footprint's bounds that lies inside triangle `tri` grown by `pad` (BU).
static func _share_in(poly: PackedVector2Array, c: Vector2, tri: PackedVector2Array, pad: float) -> float:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in poly:
		lo = lo.min(p)
		hi = hi.max(p)
	# PERF1: no sample can lie in the triangle or within `pad` of its edges when the boxes (the triangle's grown by `pad`) miss
	var tlo := tri[0].min(tri[1]).min(tri[2]) - Vector2(pad, pad)
	var thi := tri[0].max(tri[1]).max(tri[2]) + Vector2(pad, pad)
	if hi.x < tlo.x or lo.x > thi.x or hi.y < tlo.y or lo.y > thi.y:
		return 0.0
	var hits := 0
	for i in SAMPLES:
		for j in SAMPLES:
			var p := Vector2(lerpf(lo.x, hi.x, (float(i) + 0.5) / float(SAMPLES)), lerpf(lo.y, hi.y, (float(j) + 0.5) / float(SAMPLES)))
			if _in_tri(p, tri, pad):
				hits += 1
	return float(hits) / float(SAMPLES * SAMPLES)


static func _in_tri(p: Vector2, t: PackedVector2Array, pad: float) -> bool:
	var inside := true
	var sign_ := 0.0
	var near_edge := false
	for i in 3:
		var a := t[i]
		var b := t[(i + 1) % 3]
		var cr := (b - a).cross(p - a)
		if sign_ == 0.0:
			sign_ = signf(cr)
		elif signf(cr) != sign_ and cr != 0.0:
			inside = false
		var seg := Geometry2D.get_closest_point_to_segment(p, a, b)
		if seg.distance_to(p) <= pad:
			near_edge = true
	return inside or near_edge
