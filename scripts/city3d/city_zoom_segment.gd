class_name CityZoomSegment
extends RefCounted
## Campaign B street depth (S8a2, art call 2026-11-15 "zoom window for 8 / 10 layers"): picks, near a site's anchor lot, the target street segment (CityZoomTarget.for_layers) the street
## camera slides along. A run is ELIGIBLE when one of its staged rows (the zr_stage_rows lots in front of the frontage line, which the view widens into the road) is street over the whole run
## (one straight road). It is STRICT when, besides, the frontage row holds at most zr_segment_max_cross_lots street lots (no cross street opens the facade) and the street frame
## (CityZoomFrame.score) is not gated at any camera pose the layers use (no occluder between the camera line and the frontage, eye lot open, flat ground); its score is the lowest frame
## score over those poses. The best strict run wins (score, then centre lot x, lot y, look index). With none and `zr_segment_relaxed`, the best eligible run wins by fewest cross-street lots,
## fewest gated poses, fewest prism lots between the camera line and the staged rows, best mean raw frame score, then the same lot / look order. Pure and view only (occupancy, the street
## set, a ground callable; no Node, no state); deterministic (candidates in look / lot order, every tie broken by lot then look).
## B-103 (zr_run_on): between the two, a STAGED run wins: eligible, and no camera pose gated once CityZoomRun stages it (the staged rows and the near block melted to open road, every frontage
## gap filled; `check_staged`), so the staging handles the cross streets and the near block; the best by its lowest staged pose score, then the same lot / look order. Slopes still gate.

const REJECT_CROSS := "cross_street"
const REJECT_NO_ROAD := "no_road"
const REJECT_GATED := "gated"


## The along offsets (lots from the target centre) of the distinct street-camera poses of `t`'s layers (CityZoomTarget.layer_camera_along), in layer order.
static func camera_poses(cfg: CityConfig, t: CityZoomTarget) -> Array[float]:
	var out: Array[float] = []
	for k in maxi(t.layers, 1):
		var a := t.layer_camera_along(cfg, k)
		if out.is_empty() or not is_equal_approx(out[out.size() - 1], a):
			out.append(a)
	return out


## The lateral lot offsets (from the frontage point, along the heading) of the cells the segment of `t` touches.
static func run_offsets(t: CityZoomTarget) -> Array[int]:
	var out: Array[int] = []
	var n := int(floorf(t.half_len_lots))
	for j in range(-n, n + 1):
		out.append(j)
	return out


## The frame score without its gate (CityZoomFrame.score's weighted sum), so gated poses can still be ranked.
static func raw_score(cfg: CityConfig, sc: Dictionary) -> float:
	var w := cfg.zr_frame_w
	return w.x * float(sc["row"]) * float(sc["fill"]) + w.y * float(sc["open"]) + w.z * float(sc["wide"]) + w.w * float(sc["backdrop"])


## Checks the segment of `t` against `occ` (CityZoomFrame.occupancy), `road` (street/plaza set, lot -> true) and `ground(lot: Vector2) -> float`. Returns {"ok": bool (strict),
## "eligible": bool, "reason": String (the first strict failure, a REJECT_* kind; "" when ok), "at": float (its along offset), "road_row": int (staged row index of the street, -1 none),
## "cross": int (street lots in the frontage row), "gated_poses": int, "blockers": int (prism lots between the camera line and the staged rows over the run), "score": float (min frame
## score over the camera poses when ok, else 0), "raw": float (mean ungated frame score over the poses), "scores": Array[float] (per pose)}.
## `cross_cap` >= 0 skips the frame scoring when the run has more cross-street lots than that ("pruned": true; the picker's shortcut for runs that cannot win).
static func check(cfg: CityConfig, occ: Dictionary, road: Dictionary, t: CityZoomTarget, ground: Callable, cross_cap: int = -1) -> Dictionary:
	var out := {"ok": false, "eligible": false, "pruned": false, "reason": "", "at": 0.0, "road_row": -1, "cross": 0, "gated_poses": 0, "blockers": 0, "score": 0.0, "raw": 0.0, "scores": [] as Array[float]}
	var front := t.frontage_lot()
	var offs := run_offsets(t)
	for k in t.rows:
		var all := true
		for j: int in offs:
			if not road.has(CityZoomFrame.cell_at(front, t.look, -0.5 - float(k), float(j))):
				all = false
				break
		if all:
			out["road_row"] = k
			break
	if int(out["road_row"]) < 0:
		out["reason"] = REJECT_NO_ROAD
		return out
	out["eligible"] = true
	var d := CityZoomFrame.eye_lots(cfg)
	var cross := 0
	var first_cross := INF
	var blockers := 0
	for j: int in offs:
		if road.has(CityZoomFrame.cell_at(front, t.look, 0.5, float(j))):
			cross += 1
			first_cross = minf(first_cross, float(j))
		var s := -float(t.rows) - 0.5
		while s > -d:
			if occ.has(CityZoomFrame.cell_at(front, t.look, s, float(j))):
				blockers += 1
			s -= 1.0
	out["cross"] = cross
	out["blockers"] = blockers
	if cross_cap >= 0 and cross > maxi(cross_cap, cfg.zr_segment_max_cross_lots):
		out["pruned"] = true
		out["reason"] = REJECT_CROSS
		out["at"] = first_cross
		return out
	var lo := INF
	var raw := 0.0
	var gated := 0
	var first_gate := INF
	var scores: Array[float] = []
	var poses := camera_poses(cfg, t)
	for a: float in poses:
		var f := t.frontage_at(a)
		var g0: float = ground.call(f)
		var g1: float = ground.call(f - Vector2(t.look) * d)
		var sc := CityZoomFrame.score(cfg, occ, road, f, t.look, g1 - g0, ground)
		scores.append(float(sc["score"]))
		raw += raw_score(cfg, sc)
		if bool(sc["gated"]):
			gated += 1
			if first_gate == INF:
				first_gate = a
		lo = minf(lo, float(sc["score"]))
	out["gated_poses"] = gated
	out["raw"] = raw / float(maxi(poses.size(), 1))
	out["scores"] = scores
	if cross > cfg.zr_segment_max_cross_lots:
		out["reason"] = REJECT_CROSS
		out["at"] = first_cross
		return out
	if gated > 0:
		out["reason"] = REJECT_GATED
		out["at"] = first_gate
		return out
	out["ok"] = true
	out["score"] = lo
	return out


## B-103: the run of `t` once CityZoomRun stages it (CityZoomRun.staged_maps over `occ` and `road`): {"ok": bool (eligible, no camera pose gated, at most zr_run_max_fill_share
## of the frontage row filled), "eligible": bool, "score": float (min pose score when ok, else 0), "gated_poses": int, "scores": Array[float] (per pose), "fill": int (frontage gaps
## the infill closes), "melt": int (prism lots the staging clears), "why": String (the first failure: a gate_of name or "fill_share")}.
## `quick` (the picker): stop at the first failure, or ("beaten") once a pose scores under `beat`. `solid`: CityZoomRun.staged_maps.
static func check_staged(cfg: CityConfig, occ: Dictionary, road: Dictionary, t: CityZoomTarget, ground: Callable, quick: bool = false, beat: float = -INF, solid: Dictionary = {}) -> Dictionary:
	var out := {"ok": false, "eligible": false, "score": 0.0, "gated_poses": 0, "scores": [] as Array[float], "fill": 0, "melt": 0, "why": ""}
	var front := t.frontage_lot()
	var offs := run_offsets(t)
	for k in t.rows:
		var all := true
		for j: int in offs:
			if not road.has(CityZoomFrame.cell_at(front, t.look, -0.5 - float(k), float(j))):
				all = false
				break
		if all:
			out["eligible"] = true
			break
	if not bool(out["eligible"]):
		return out
	var cap := cfg.zr_run_max_fill_share * float(CityZoomRun.offsets(cfg, t).size())
	if quick and float(CityZoomRun.gap_lots(cfg, t, occ).size()) > cap:
		out["why"] = "fill_share"
		return out  # the picker's shortcut: the melt never touches the frontage row, so its gaps are known before the maps
	if quick and not _flat_enough(cfg, t, ground):
		out["why"] = "slope"
		return out  # the second shortcut: the slope gate reads only the ground (the staged frontage row is full), so it needs no maps
	var m := CityZoomRun.staged_maps(cfg, t, occ, road, solid)
	var o2: Dictionary = m[0]
	var r2: Dictionary = m[1]
	for c: Vector2i in CityZoomRun.window(cfg, t):
		if o2.has(c) and not occ.has(c):
			out["fill"] = int(out["fill"]) + 1
		elif occ.has(c) and not o2.has(c):
			out["melt"] = int(out["melt"]) + 1
	var d := CityZoomFrame.eye_lots(cfg)
	var lo := INF
	var gated := 0
	var scores: Array[float] = []
	for a: float in camera_poses(cfg, t):
		var f := t.frontage_at(a)
		var g0: float = ground.call(f)
		var g1: float = ground.call(f - Vector2(t.look) * d)
		var sc := CityZoomFrame.score(cfg, o2, r2, f, t.look, g1 - g0, ground)
		scores.append(float(sc["score"]))
		if bool(sc["gated"]):
			gated += 1
			if String(out["why"]) == "":
				out["why"] = gate_of(cfg, sc, g1 - g0)
			if quick:
				break  # the picker only needs to know a pose is gated
		lo = minf(lo, float(sc["score"]))
		if quick and gated == 0 and lo < beat and not is_equal_approx(lo, beat):
			out["why"] = "beaten"
			out["scores"] = scores
			return out  # a pose already scores under the best staged run: this run cannot win
	out["gated_poses"] = gated
	out["scores"] = scores
	# the staging fills gaps in a street wall; it does not invent one: a frontage row with more than zr_run_max_fill_share gaps (a run looking at a street or a park) is no staged run
	if gated == 0 and float(out["fill"]) > cap:
		out["why"] = "fill_share"
	if gated == 0 and float(out["fill"]) <= cap:
		out["ok"] = true
		out["score"] = lo
	return out



## True when no camera pose of `t` fails CityZoomFrame.score's ground gates once the run is staged (the frontage row full): the slope of the rows it samples (-3, -0.5, 0.5 lots)
## against the eye ground within zr_frame_row_flat_bu, and the eye-to-frontage step within zr_frame_flat_bu. The same sums as the scorer, without the occupancy.
static func _flat_enough(cfg: CityConfig, t: CityZoomTarget, ground: Callable) -> bool:
	var d := CityZoomFrame.eye_lots(cfg)
	var n := int(ceilf(CityZoomFrame.half_width_lots(cfg)))
	for a: float in camera_poses(cfg, t):
		var f := t.frontage_at(a)
		var g_eye: float = ground.call(f - Vector2(t.look) * d)
		if absf(g_eye - float(ground.call(f))) > cfg.zr_frame_flat_bu:
			return false
		for j in range(-n, n + 1):
			for sv: float in [-3.0, -0.5, 0.5]:
				var cc := CityZoomFrame.cell_at(f, t.look, sv, float(j))
				if absf(float(ground.call(Vector2(cc) + Vector2(0.5, 0.5))) - g_eye) > cfg.zr_frame_row_flat_bu:
					return false
	return true

## The first gate (CityZoomFrame.score) that rules a gated frame `sc` out: "slope", "eye", "open", "near", "fill" or "flat" (`flat_d`: the eye-to-frontage ground step, BU).
static func gate_of(cfg: CityConfig, sc: Dictionary, flat_d: float) -> String:
	if float(sc.get("slope", 0.0)) > cfg.zr_frame_row_flat_bu:
		return "slope"
	if not bool(sc["eye_ok"]):
		return "eye"
	if float(sc["open"]) < cfg.zr_frame_min_open:
		return "open"
	if float(sc["fill"]) < cfg.zr_frame_min_fill:
		return "fill"
	if absf(flat_d) > cfg.zr_frame_flat_bu:
		return "flat"
	return "near"


## The best segment for a street of `layers` layers within `radius` lots (square; < 0 = zr_segment_search_lots) of `anchor`. Frontage points follow CityZoomFrame.best (the along coordinate
## on a lot boundary, the lateral one on a lot centre). Returns {"target": CityZoomTarget or null, "strict": bool, "reason": String ("" for a strict pick, else why no strict run passed),
## "staged": bool (B-103: a staged pick; its `check` holds "staged", the `check_staged` result), "check": Dictionary (the winner's `check`), "score": float (strict: min frame score;
## staged: min staged pose score; relaxed: mean raw score), "look": int, "tried": int, "rejects": {REJECT_* -> count}}. `solid` (lot -> true; CityView3D.cleared_lots):
## the landmark lots the staging cannot melt.
static func pick(cfg: CityConfig, occ: Dictionary, road: Dictionary, anchor: Vector2i, layers: int, ground: Callable, radius: int = -1, solid: Dictionary = {}) -> Dictionary:
	var r := cfg.zr_segment_search_lots if radius < 0 else radius
	var rejects := {REJECT_CROSS: 0, REJECT_NO_ROAD: 0, REJECT_GATED: 0}
	var best: CityZoomTarget = null
	var best_c := {}
	var best_li := -1
	var rel: CityZoomTarget = null
	var rel_c := {}
	var rel_li := -1
	var stg: CityZoomTarget = null
	var stg_c := {}
	var stg_li := -1
	var tried := 0
	for li in CityZoomFrame.LOOKS.size():
		var look := CityZoomFrame.LOOKS[li]
		for y in range(anchor.y - r, anchor.y + r + 1):
			for x in range(anchor.x - r, anchor.x + r + 1):
				var front := Vector2(float(x), float(y) + 0.5) if look.x != 0 else Vector2(float(x) + 0.5, float(y))
				var t := CityZoomTarget.for_layers(cfg, layers, front - Vector2(look) * float(cfg.zr_stage_rows) * 0.5, look)
				tried += 1
				# a run with more cross-street lots than the best relaxed run (or than a strict run allows, once one is found) cannot win: skip its frame scoring
				var cap := cfg.zr_segment_max_cross_lots
				if best == null and cfg.zr_segment_relaxed:
					cap = int(rel_c["cross"]) if rel != null else 1 << 30
				var c := check(cfg, occ, road, t, ground, cap)
				if bool(c["ok"]):
					if best == null or _before(float(c["score"]), t.centre, li, float(best_c["score"]), best.centre, best_li):
						best = t
						best_c = c
						best_li = li
					continue
				rejects[c["reason"]] = int(rejects[c["reason"]]) + 1
				# B-103: a run the staging makes clean (only while no strict run is known: a strict run always wins)
				if cfg.zr_run_on and best == null and bool(c["eligible"]):
					var cs := check_staged(cfg, occ, road, t, ground, true, float((stg_c["staged"] as Dictionary)["score"]) if stg != null else -INF, solid)
					if bool(cs["ok"]) and (stg == null or _before(float(cs["score"]), t.centre, li, float((stg_c["staged"] as Dictionary)["score"]), stg.centre, stg_li)):
						stg = t
						stg_c = c.duplicate()
						stg_c["staged"] = cs
						stg_li = li
				if bool(c["eligible"]) and not bool(c["pruned"]) and (rel == null or _relaxed_before(c, t.centre, li, rel_c, rel.centre, rel_li)):
					rel = t
					rel_c = c
					rel_li = li
	var summary := "no strict %d-lot run within %d lots of %s (cross street %d, no road %d, gated %d)" % [roundi(CityZoomTarget.half_len_for(cfg, layers) * 2.0), r, str(anchor), int(rejects[REJECT_CROSS]), int(rejects[REJECT_NO_ROAD]), int(rejects[REJECT_GATED])]
	if best != null:
		return {"target": best, "strict": true, "staged": false, "reason": "", "check": best_c, "score": float(best_c["score"]), "look": best_li, "tried": tried, "rejects": rejects}
	if stg != null:
		return {"target": stg, "strict": false, "staged": true, "reason": summary + "; staged pick", "check": stg_c, "score": float((stg_c["staged"] as Dictionary)["score"]), "look": stg_li, "tried": tried, "rejects": rejects}
	if cfg.zr_segment_relaxed and rel != null:
		return {"target": rel, "strict": false, "staged": false, "reason": summary + "; relaxed pick", "check": rel_c, "score": float(rel_c["raw"]), "look": rel_li, "tried": tried, "rejects": rejects}
	return {"target": null, "strict": false, "staged": false, "reason": summary, "check": {}, "score": 0.0, "look": -1, "tried": tried, "rejects": rejects}


## The picked target (strict, else staged, else relaxed), or the default target (CityZoomTarget.for_layers at its default lot) lengthened for `layers` when no run is eligible.
static func pick_or_default(cfg: CityConfig, occ: Dictionary, road: Dictionary, anchor: Vector2i, layers: int, ground: Callable, radius: int = -1, solid: Dictionary = {}) -> CityZoomTarget:
	var p := pick(cfg, occ, road, anchor, layers, ground, radius, solid)
	if p["target"] != null:
		return p["target"]
	return CityZoomTarget.for_layers(cfg, layers)


## The strict order: higher score first, then centre lot x, lot y, look index.
static func _before(s: float, c: Vector2, li: int, bs: float, bc: Vector2, bli: int) -> bool:
	if not is_equal_approx(s, bs):
		return s > bs
	return _lot_before(c, li, bc, bli)


## The relaxed order: fewer cross-street lots, fewer gated poses, fewer blockers, higher mean raw score, then lot / look.
static func _relaxed_before(a: Dictionary, c: Vector2, li: int, b: Dictionary, bc: Vector2, bli: int) -> bool:
	for k: String in ["cross", "gated_poses", "blockers"]:
		if int(a[k]) != int(b[k]):
			return int(a[k]) < int(b[k])
	if not is_equal_approx(float(a["raw"]), float(b["raw"])):
		return float(a["raw"]) > float(b["raw"])
	return _lot_before(c, li, bc, bli)


## Lot then look order (the final tie-break).
static func _lot_before(c: Vector2, li: int, bc: Vector2, bli: int) -> bool:
	if c.x != bc.x:
		return c.x < bc.x
	if c.y != bc.y:
		return c.y < bc.y
	return li < bli
