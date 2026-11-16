class_name CityZoomRun
extends RefCounted
## Campaign B staged run (B-103: option 1 of A-132; docs ZOOM_RULES.md, round "staged_run"): the round-3 staged street stretched over the WHOLE target segment (CityZoomTarget.for_layers), built
## once per target, so a netrun street of 8 or 10 layers reads as one continuous street of rooms the camera slides along (CityZoomTarget.layer_camera_along). Three view rules, all lot based:
## 1. the staged rows (zr_stage_rows lots in front of the frontage line) run the segment plus zr_run_margin_lots at each end (`cells`, the road shader's lot data, CityZoomStage.cells format);
## 2. the near block melts: every lot from the staged rows back to the camera line plus zr_run_back_lots (`near`) is cleared; the buildings touching the staged rows or those lots are hidden
##    as occluders (`hidden`; hosts never), and the lots read as wet forecourt, cross streets included;
## 3. every gap in the frontage row (a cross street, an empty lot; `fill`) gets a view-only infill building (`infill`, prism dictionaries in the CityModel format, never added to the model):
##    the facade of the nearest frontage building within zr_run_fill_search_lots, the height the mean of the nearest buildings either side, so the street wall runs unbroken.
## Pure: a function of the target, the config, the prisms and the ground; deterministic (lots in offset order, ties to the lower offset, prisms in index order). No Node, no state.

## How far CityZoomFrame.score scans the open road either side of a pose (its `left / right < 16` loop), in lots.
const WIDE_LOTS := 16

## The target this run stages.
var target: CityZoomTarget = null
## The staged road over the run: lot -> {"axis", "off", "w", "cross"} (CityZoomStage.cells format).
var cells: Dictionary = {}
## The melted near side: lot -> true for every lot between the staged rows and the camera line (+ zr_run_back_lots) over the run.
var near: Dictionary = {}
## The frontage-row gap lots the infill closes, in offset order.
var fill: Array[Vector2i] = []
## The prisms (model indices) the run hides, ascending.
var hidden: Array[int] = []
## The view-only infill buildings (CityModel prism dictionaries), one per `fill` lot, same order.
var infill: Array[Dictionary] = []


## The lateral lot offsets (from the frontage point, along the heading) the run stages: the segment plus zr_run_margin_lots each side, on lot centres.
static func offsets(cfg: CityConfig, t: CityZoomTarget) -> Array[int]:
	var n := ceili(t.half_len_lots + cfg.zr_run_margin_lots)
	var out: Array[int] = []
	for j in range(-n, n + 1):
		out.append(j)
	return out


## The offsets the infill reads its neighbours from: `offsets` plus zr_run_fill_search_lots each side (an end gap takes its neighbour beyond the run).
static func neighbour_offsets(cfg: CityConfig, t: CityZoomTarget) -> Array[int]:
	var n := ceili(t.half_len_lots + cfg.zr_run_margin_lots) + cfg.zr_run_fill_search_lots
	var out: Array[int] = []
	for j in range(-n, n + 1):
		out.append(j)
	return out


## The staged road of the run: the zr_stage_rows rows in front of the frontage line over `offsets`, in the CityZoomStage.cells lot format (the road runs across the view).
static func stage_cells(cfg: CityConfig, t: CityZoomTarget) -> Dictionary:
	var out := {}
	var rows := maxi(t.rows, 1)
	var sgn := t.look.x + t.look.y
	var front := t.frontage_lot()
	for k in rows:
		for j: int in offsets(cfg, t):
			out[CityZoomFrame.cell_at(front, t.look, -0.5 - float(k), float(j))] = {"axis": 1 if t.look.x != 0 else 0, "off": (rows - 1 - k) if sgn > 0 else k, "w": rows, "cross": 0}
	return out


## The near lots of the run: every lot whose span along the look meets [-(eye distance + zr_run_back_lots), -rows] lots from the frontage line, over `offsets`.
static func near_lots(cfg: CityConfig, t: CityZoomTarget) -> Dictionary:
	var out := {}
	var reach := CityZoomFrame.eye_lots(cfg) + cfg.zr_run_back_lots
	var front := t.frontage_lot()
	for j: int in offsets(cfg, t):
		var s := -float(maxi(t.rows, 1)) - 0.5
		while s >= -reach - 0.5:
			out[CityZoomFrame.cell_at(front, t.look, s, float(j))] = true
			s -= 1.0
	return out


## The frontage-row lots over `offsets` that no lot of `occ` covers (the gaps the infill closes), in offset order.
static func gap_lots(cfg: CityConfig, t: CityZoomTarget, occ: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var front := t.frontage_lot()
	for j: int in offsets(cfg, t):
		var c := CityZoomFrame.cell_at(front, t.look, 0.5, float(j))
		if not occ.has(c):
			out.append(c)
	return out


## The infill height (BU) between the nearest frontage heights `left` and `right` (INF = none that side): their mean, one alone, or zr_frame_h_bu with neither; never under zr_podium_bu.
static func fill_height(cfg: CityConfig, left: float, right: float) -> float:
	var h := cfg.zr_frame_h_bu
	if left != INF and right != INF:
		h = (left + right) * 0.5
	elif left != INF:
		h = left
	elif right != INF:
		h = right
	return maxf(h, cfg.zr_podium_bu)


## The nearest frontage neighbours of the gap at offset `j`: {"left": [offset, value] or [], "right": ...} looked up in `at` (offset -> value) within zr_run_fill_search_lots.
static func neighbours(cfg: CityConfig, at: Dictionary, j: int) -> Dictionary:
	var out := {"left": [], "right": []}
	for k in range(1, cfg.zr_run_fill_search_lots + 1):
		if (out["left"] as Array).is_empty() and at.has(j - k):
			out["left"] = [j - k, at[j - k]]
		if (out["right"] as Array).is_empty() and at.has(j + k):
			out["right"] = [j + k, at[j + k]]
	return out


## The occupancy and street set the frame scorer sees once the run is staged (CityZoomSegment's staged check): the staged rows and near lots are open road (the melt and the wet
## forecourt), every frontage gap holds a building of `fill_height` from its neighbours' heights in `occ`. Returns [occ, road]: new dictionaries over the run's scoring window only
## (`window`; the inputs are not touched, and a whole-city copy per candidate would cost the picker seconds). `solid` lots (lot -> true: a landmark, a staged compound;
## CityView3D.cleared_lots) never melt and score as towers.
static func staged_maps(cfg: CityConfig, t: CityZoomTarget, occ: Dictionary, road: Dictionary, solid: Dictionary = {}) -> Array:
	var o2 := {}
	var r2 := {}
	for c: Vector2i in window(cfg, t):
		if occ.has(c):
			o2[c] = occ[c]
		if road.has(c):
			r2[c] = true
		if solid.has(c):
			o2[c] = maxf(float(occ.get(c, 0.0)), cfg.zr_frame_tower_bu)
	var cl := stage_cells(cfg, t)
	cl.merge(near_lots(cfg, t))
	for c: Vector2i in cl:
		if solid.has(c):
			continue
		o2.erase(c)
		r2[c] = true
	var front := t.frontage_lot()
	var at := {}
	for j: int in neighbour_offsets(cfg, t):
		var c := CityZoomFrame.cell_at(front, t.look, 0.5, float(j))
		if o2.has(c):
			at[j] = float(o2[c])
	for j: int in offsets(cfg, t):
		if at.has(j):
			continue
		var nb := neighbours(cfg, at, j)
		var l: Array = nb["left"]
		var r: Array = nb["right"]
		o2[CityZoomFrame.cell_at(front, t.look, 0.5, float(j))] = fill_height(cfg, INF if l.is_empty() else float(l[1]), INF if r.is_empty() else float(r[1]))
		r2.erase(CityZoomFrame.cell_at(front, t.look, 0.5, float(j)))
	return [o2, r2]



## The lots CityZoomFrame.score reads for any camera pose of the run of `t`: the offsets plus WIDE_LOTS + 1 each side (its road-width scan), from behind the eye (zr_run_back_lots + 1)
## to the zr_frame_back_rows rows behind the frontage. Lot order (along the look, then the offsets).
static func window(cfg: CityConfig, t: CityZoomTarget) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var n := ceili(t.half_len_lots + cfg.zr_run_margin_lots) + WIDE_LOTS + 1
	var front := t.frontage_lot()
	var s0 := -ceili(CityZoomFrame.eye_lots(cfg) + cfg.zr_run_back_lots) - 1
	for k in range(s0, cfg.zr_frame_back_rows + 1):
		for j in range(-n, n + 1):
			out.append(CityZoomFrame.cell_at(front, t.look, float(k) + 0.5, float(j)))
	return out


## Stages the run of target `t` over `prisms` (CityModel prisms). `ground(lot: Vector2) -> float` (BU); `hosts` {prism key -> true} are never hidden. `solid` lots
## (a landmark's, CityView3D.cleared_lots) are never a gap; the run cannot melt them (CityZoomSegment rejects a run whose camera they block).
static func build(cfg: CityConfig, t: CityZoomTarget, prisms: Array, ground: Callable, hosts: Dictionary = {}, solid: Dictionary = {}) -> CityZoomRun:
	var r := CityZoomRun.new()
	r.target = t
	r.cells = stage_cells(cfg, t)
	r.near = near_lots(cfg, t)
	var melt := r.cells.duplicate()
	melt.merge(r.near)
	for n: int in CityZoomStage.hidden_prisms(prisms, melt):
		if not hosts.has(int(prisms[n]["key"])):
			r.hidden.append(n)
	var gone := {}
	for n: int in r.hidden:
		gone[n] = true
	# the frontage row as it stands after the melt: lot -> [highest top, its prism, lowest base, its prism] (ties: lower index); the top gives the height, the base part the facade
	var top_of := {}
	for n in prisms.size():
		if gone.has(n):
			continue
		var cell: Rect2i = prisms[n]["cell"]
		var top := float(prisms[n]["y0"]) + float(prisms[n]["h"])
		for y in range(cell.position.y, cell.end.y):
			for x in range(cell.position.x, cell.end.x):
				var k := Vector2i(x, y)
				if not top_of.has(k):
					top_of[k] = [top, n, float(prisms[n]["y0"]), n]
					continue
				var e: Array = top_of[k]
				if top > float(e[0]):
					e[0] = top
					e[1] = n
				if float(prisms[n]["y0"]) < float(e[2]):
					e[2] = float(prisms[n]["y0"])
					e[3] = n
	var front := t.frontage_lot()
	var at := {}
	for j: int in neighbour_offsets(cfg, t):
		var c := CityZoomFrame.cell_at(front, t.look, 0.5, float(j))
		if top_of.has(c):
			at[j] = [int(top_of[c][1]), int(top_of[c][3])]
	for j: int in offsets(cfg, t):
		if at.has(j):
			continue
		var c := CityZoomFrame.cell_at(front, t.look, 0.5, float(j))
		if solid.has(c):
			continue
		r.fill.append(c)
		var nb := neighbours(cfg, at, j)
		var l: Array = nb["left"]
		var rt: Array = nb["right"]
		var g := _lot_ground(c, ground)
		var lh := INF if l.is_empty() else _top(prisms[int((l[1] as Array)[0])]) - g
		var rh := INF if rt.is_empty() else _top(prisms[int((rt[1] as Array)[0])]) - g
		var tn := -1
		if not l.is_empty() and (rt.is_empty() or j - int(l[0]) <= int(rt[0]) - j):
			tn = int((l[1] as Array)[1])
		elif not rt.is_empty():
			tn = int((rt[1] as Array)[1])
		r.infill.append(infill_prism(cfg, c, g, fill_height(cfg, lh, rh), prisms[tn] if tn >= 0 else {}))
	return r


## One view-only infill building on lot `c` (base `g`, height `h` BU) with the facade of `tpl` (a CityModel prism; {} = a plain sprawl body): its key, territory and ink, a flat roof, and
## the template's setbacks from its own lot edges (so the street wall keeps one line).
static func infill_prism(cfg: CityConfig, c: Vector2i, g: float, h: float, tpl: Dictionary) -> Dictionary:
	var a := CityIsoCamera.lot_to_world(cfg, Vector2(c))
	var b := CityIsoCamera.lot_to_world(cfg, Vector2(c) + Vector2.ONE)
	var lo := Vector2(a.x, a.z)
	var hi := Vector2(b.x, b.z)
	if not tpl.is_empty():
		var tc: Rect2i = tpl["cell"]
		var ta := CityIsoCamera.lot_to_world(cfg, Vector2(tc.position))
		var tb := CityIsoCamera.lot_to_world(cfg, Vector2(tc.end))
		var plo := Vector2(INF, INF)
		var phi := Vector2(-INF, -INF)
		for p: Vector2 in tpl["poly"]:
			plo = plo.min(p)
			phi = phi.max(p)
		var cap := cfg.lot_bu * 0.3
		lo += (plo - Vector2(ta.x, ta.z)).clamp(Vector2.ZERO, Vector2(cap, cap))
		hi -= (Vector2(tb.x, tb.z) - phi).clamp(Vector2.ZERO, Vector2(cap, cap))
	var poly := PackedVector2Array([lo, Vector2(hi.x, lo.y), hi, Vector2(lo.x, hi.y)])
	var pr := {"poly": poly, "y0": g, "h": h, "taper": 0.0, "ink": tpl.get("ink", Color(0, 0, 0)), "terr": tpl.get("terr", &""), "key": int(tpl.get("key", c.x * 7919 + c.y)),
		"building": int(tpl.get("building", -1)), "cell": Rect2i(c, Vector2i.ONE), "centre": (lo + hi) * 0.5, "chunk": tpl.get("chunk", Vector2i.ZERO), "hq": false, "ground": g, "infill": true}
	return pr


## True when a camera with its eye at lot point `eye_lot` looking along `look` stands on this run: the target's look, inside the run's offsets and between the camera line's back reach and
## the staged rows.
func covers(cfg: CityConfig, eye_lot: Vector2, look: Vector2i) -> bool:
	if target == null or look != target.look:
		return false
	var rel := eye_lot - target.frontage_lot()
	var s := rel.dot(Vector2(target.look))
	var a := rel.dot(Vector2(target.heading()))
	var reach := CityZoomFrame.eye_lots(cfg) + cfg.zr_run_back_lots
	return absf(a) <= target.half_len_lots + cfg.zr_run_margin_lots and s >= -reach - 0.5 and s <= -float(maxi(target.rows, 1))


## The run `r` when camera `cam` stands on it under the staging (CityZoomStage.active with the zoom rules on: a perspective camera fully in the Street band, zr_stage_on), else null.
## The City band and every non-street camera never see a run.
static func on_cam(cfg: CityConfig, r: CityZoomRun, cam: CityIsoCamera) -> CityZoomRun:
	if r == null or cam == null or not CityZoomStage.active(cfg, cam, true):
		return null
	return r if r.covers(cfg, CityIsoCamera.world_to_lot(cfg, cam.eye()), CityZoomStage.look_of(cam)) else null


## The occluder classes of the run (CityZoomOcclude.classify format): every hidden prism an OCCLUDER under HIDE.
func classes() -> Dictionary:
	var out := {}
	for n: int in hidden:
		out[n] = {"cls": CityZoomOcclude.Cls.OCCLUDER, "treat": CityZoomOcclude.Treat.HIDE, "dist": 0.0}
	return out


## The world X/Z rect the road and its streaks cover for the whole run: the union of CityZoomDress.rect_for at every layer camera pose (built once per target).
func road_rect(cfg: CityConfig) -> Rect2:
	var out := Rect2()
	var first := true
	for a: float in CityZoomSegment.camera_poses(cfg, target):
		var rc := CityZoomDress.rect_for(cfg, target.street_cam_at(cfg, a))
		out = rc if first else out.merge(rc)
		first = false
	return out


## The lowest ground (BU) at the corners of lot `c`.
static func _lot_ground(c: Vector2i, ground: Callable) -> float:
	var g := INF
	for d: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2(0, 1), Vector2.ONE]:
		g = minf(g, float(ground.call(Vector2(c) + d)))
	return g


static func _top(pr: Dictionary) -> float:
	return float(pr["y0"]) + float(pr["h"])
