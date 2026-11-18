class_name RaidStopMarks
extends RefCounted
## Art lane B, batch 4 (B-107 raid plates a-f and `raid_marks.png` "ROUTE: TARGET/FELL . THEN . END", A-159 item a):
## the raid route's stops on the raid city as plain data. Each stop of the rules' stop banner
## (BCampaignRaid.route_banner) gets a role by its place on the route (TARGET first, END . HQ last, THEN between) and
## a state by what the raid did there (current, to come, fell, held, taken by the corp on a lost result, called off
## after a hold); the stops are joined stop to stop by a dotted route, its legs past a hold greyed. Placing them on
## screen reuses CityMapMarks' screen-space approach (B-106): the ring is a world circle floating
## `zr_mm_stop_float_bu` over the ground, projected through the raid camera, so the roofs never hide it. Pure and
## static (no nodes, no RNG): RaidStopMarksLayer draws what this returns (test_raid_marks.gd). Reads state only.

## Roles (CityMapMarks' ids: the same ring kinds as the campaign map's).
const TARGET := CityMapMarks.R_TARGET
const THEN := CityMapMarks.R_THEN
const END := CityMapMarks.R_END
## States.
const CUR := "cur"
const NEXT := "next"
const HQ_END := "end"
const FELL := "fell"
const HELD := "held"
const TAKEN := "taken"
const CALLED_OFF := "called_off"
## The moment shown (BRaidView.STEP_*).
const STEP_AFTER := "after"
## Critic r2 raid (designer's B5 hybrid, B3's map marks): a route leg's style. APPROACH = a leg the corp still has to
## travel (white dots with an arrowhead); PASSED = a leg the raid already travelled (out of a fallen or taken stop: dim
## dashes, no head); OFF = a leg past our hold, the route called off by our response (grey dashes, no head).
const STYLE_APPROACH := "approach"
const STYLE_PASSED := "passed"
const STYLE_OFF := "off"


## The stops of banner `b` (route_banner: stops, stop, fell) at view step `step`; `held` = the raid's result was held
## (the aftermath), `lost` = the ids the corp took on a lost result (BRaidMoments._lost_sites). Returns [{i, id, role,
## state, hq}] in route order ([] without a routed raid).
static func stops(b: Dictionary, step: String, held: bool, lost: Array = []) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ids: Array = b.get("stops", [])
	var fell: Array = b.get("fell", [])
	var cur: int = int(b.get("stop", 1)) - 1
	var after: bool = step == STEP_AFTER
	for i in ids.size():
		var id: String = String(ids[i])
		var hq: bool = id == RaidRoute.HQ
		var role: String = TARGET if i == 0 else (END if i == ids.size() - 1 or hq else THEN)
		var state: String = NEXT
		if after and not held and not hq and (fell.has(id) or lost.has(id) or i == cur):
			state = TAKEN
		elif fell.has(id):
			state = FELL
		elif i == cur and after:
			state = HELD if held else HQ_END
		elif i == cur:
			state = CUR
		elif after and held and i > cur:
			state = CALLED_OFF
		elif hq:
			state = HQ_END
		out.append({"i": i, "id": id, "role": role, "state": state, "hq": hq})
	return out


## The sites the corp took in aftermath record `a` (the stops that fell, then the target taken / retaken), each once
## (the ids BRaidMoments stamps with the corp's ink).
static func lost_of(a: Dictionary) -> Array:
	var out: Array = []
	for id in a.get("fell", []):
		if id != null and not out.has(String(id)):
			out.append(String(id))
	for key in ["taken", "retaken"]:
		if a.get(key) != null and not out.has(String(a[key])):
			out.append(String(a[key]))
	return out


## The legs of the route between consecutive stops `st` (stops): [{from, to, off, style}], `off` when the leg runs past a
## held stop (the plates' "route called off": its dots grey); `style` per STYLE_* (a leg out of a fallen or taken stop
## was travelled; past a hold, called off; else the corp's approach).
static func legs(st: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var past_hold: bool = false
	for i in range(1, st.size()):
		var from_st: String = String(st[i - 1]["state"])
		if from_st == HELD:
			past_hold = true
		var style: String = STYLE_APPROACH
		if past_hold:
			style = STYLE_OFF
		elif from_st == FELL or from_st == TAKEN:
			style = STYLE_PASSED
		out.append({"from": i - 1, "to": i, "off": past_hold, "style": style})
	return out


## Critic r2 raid (B5): the grease-pencil ring stop `s` takes (the kit's wax with its dark under-stroke), by role: the
## TARGET red, THEN white, END . HQ pink; only on a stop still in the corp's plan (CUR, NEXT, the HQ end). A fallen,
## taken, held or called-off stop keeps its crisp mark (struck, ticked, greyed): -1.
static func pencil_ink(s: Dictionary) -> int:
	if not String(s["state"]) in [CUR, NEXT, HQ_END]:
		return -1
	match String(s["role"]):
		TARGET:
			return GreasePencilMark.Ink.THREAT
		THEN:
			return GreasePencilMark.Ink.NOTE
	return GreasePencilMark.Ink.HOME


## Critic r2 raid (B5): the stops that show faint slot previews at view step `step`: the later stops of the plan (after
## the stop being fought, still NEXT or the HQ end), never the current stop (its real slots are on the board) and never
## in the aftermath. Indices into `st`.
static func previews(st: Array, step: String) -> Array[int]:
	var out: Array[int] = []
	if step == STEP_AFTER:
		return out
	var cur: int = -1
	for i in st.size():
		if String(st[i]["state"]) == CUR:
			cur = i
			break
	if cur < 0:
		return out
	for i in range(cur + 1, st.size()):
		if String(st[i]["state"]) in [NEXT, HQ_END]:
			out.append(i)
	return out


## Critic r3 raid (judge raid_ig2, B5's lit city): the city grade's light pools: `focus` = the index of the stop being
## fought (CUR) when its mark is on the board, else -1 (its landmark takes the warm pool); `pools` = the other stops
## still in the corp's plan (NEXT, the HQ end) on the board, in route order (cool pools). A fallen, held or taken stop
## is not lit. Indices into `st` (each with "state" and "on").
static func grade_lights(st: Array) -> Dictionary:
	var focus: int = -1
	var pools: Array[int] = []
	for i in st.size():
		if not bool(st[i].get("on", false)):
			continue
		var state: String = String(st[i]["state"])
		if state == CUR and focus < 0:
			focus = i
		elif state in [NEXT, HQ_END]:
			pools.append(i)
	return {"focus": focus, "pools": pools}


## The faint slot squares previewed on a stop's lot: `quad` = the lot's four screen corners (in order round it),
## `pattern` = slot centres as shares of the lot (0..1 each way), `half` = each slot's half size as a share of the lot.
## Each slot is the lot's own quad scaled down round its centre (bilinear, so it lies on the lot's projected plane).
static func preview_slots(quad: PackedVector2Array, pattern: Array, half: float) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	if quad.size() < 4:
		return out
	for c in pattern:
		var q := PackedVector2Array()
		for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var u: Vector2 = Vector2(c) + corner * half
			q.append(_bilerp(quad, u))
		out.append(q)
	return out


static func _bilerp(quad: PackedVector2Array, u: Vector2) -> Vector2:
	return quad[0].lerp(quad[1], u.x).lerp(quad[3].lerp(quad[2], u.x), u.y)


## The sticker word id over stop `s` ("" = the role's own label): FELL, HELD, else the role.
static func label(s: Dictionary) -> String:
	match String(s["state"]):
		FELL, TAKEN:
			return FELL
		HELD:
			return HELD
	return String(s["role"])


## The campaign station [col, row] of stop `id` on campaign state `c` (our HQ at col 0 on `our_row`); [] when the
## campaign has no such site.
static func station(c: BCampaignState, id: String) -> Array:
	if id == RaidRoute.HQ:
		return [0, c.our_row]
	var s: Dictionary = c.site(id)
	return [int(s["col"]), int(s["row"])] if not s.is_empty() else []


# ---------------------------------------------------------------- on screen (pure maths)

## Stop `s`'s marks on screen under camera `cam` (view px, its board at `off`): the ring's centre on the stop's real
## building `cell` (lots) floating `lift` BU over `ground` (lot -> height), and the ring's polylines (the TARGET's
## crosshair hairs, the THEN ring's dashes, the fell / taken X): {c: Vector2, parts: Array[PackedVector2Array], r_px}.
static func project_stop(cfg: CityConfig, cam: CityIsoCamera, cell: Rect2i, ground: Callable, lift: float, bpp: float, role: String,
		state: String, off: Vector2) -> Dictionary:
	var cl := Vector2(cell.position) + Vector2(cell.size) * 0.5
	var c0: Vector3 = CityIsoCamera.lot_to_world(cfg, cl, _g(ground, cl) + lift)
	var r: float = maxf(Vector2(cell.size).length() * 0.5 * cfg.lot_bu * cfg.zr_mm_ring_r_k, cfg.zr_mm_ring_min_px * bpp)
	var ring: PackedVector3Array = CityMapMarks.ring_points(c0, r, cfg.zr_mm_ring_n)
	var world: Array[PackedVector3Array] = []
	var dashed: bool = role == THEN and (state == NEXT or state == CALLED_OFF)
	if dashed:
		world.append_array(CityMapMarks.dashed(ring, cfg.zr_mm_dash_px * bpp, cfg.zr_mm_gap_px * bpp))
	else:
		world.append(ring)
	if (state in [CUR, FELL, TAKEN] and role != END) or (role == TARGET and state == NEXT):  # our HQ under attack glows red instead (raid_e)
		for q in 4:
			var d: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * float(q) / 4.0)
			world.append(PackedVector3Array([c0 + d * r * cfg.zr_mm_hair_in_k, c0 + d * r * cfg.zr_mm_hair_out_k]))
	if state in [FELL, TAKEN]:
		for q in 2:
			var d2: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * (0.125 + 0.25 * float(q)))
			world.append(PackedVector3Array([c0 - d2 * r, c0 + d2 * r]))
	var parts: Array[PackedVector2Array] = []
	for w in world:
		parts.append(_px(cam, w, off))
	var c: Vector2 = cam.project(c0)
	var rim: Vector2 = cam.project(c0 + Vector3.RIGHT * r)
	return {"c": c - off if c != Vector2.INF else Vector2.INF, "parts": parts, "r_px": c.distance_to(rim) if c != Vector2.INF and rim != Vector2.INF else 0.0}


## Polyline `lots` (lot centres) at `lift` BU over `ground` on screen under `cam` (view px less `off`).
static func project_lots(cfg: CityConfig, cam: CityIsoCamera, lots: PackedVector2Array, ground: Callable, lift: float, off: Vector2) -> PackedVector2Array:
	var w := PackedVector3Array()
	for lp in lots:
		w.append(CityIsoCamera.lot_to_world(cfg, lp, _g(ground, lp) + lift))
	return _px(cam, w, off)


## Dots every `step` px along screen polyline `pts` (the first point included), each with the direction of travel:
## [{p, d}].
static func dots(pts: PackedVector2Array, step: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if pts.size() < 2 or step <= 0.0:
		return out
	var carry: float = 0.0
	for i in range(1, pts.size()):
		var a: Vector2 = pts[i - 1]
		var seg: float = a.distance_to(pts[i])
		if seg <= 0.0:
			continue
		var d: Vector2 = (pts[i] - a) / seg
		var s: float = carry
		while s <= seg:
			out.append({"p": a + d * s, "d": d})
			s += step
		carry = s - seg
	return out


## Point `p` kept inside `r` less `inset` on every side (an off-board stop's anchor on the board's edge), and whether
## it was moved.
static func clamp_in(p: Vector2, r: Rect2, inset: float) -> Dictionary:
	var g: Rect2 = r.grow(-inset)
	if p == Vector2.INF:
		return {"p": g.get_center(), "moved": true}
	var q := Vector2(clampf(p.x, g.position.x, g.end.x), clampf(p.y, g.position.y, g.end.y))
	return {"p": q, "moved": not q.is_equal_approx(p)}


static func _px(cam: CityIsoCamera, w: PackedVector3Array, off: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in w:
		var q: Vector2 = cam.project(p)
		if q != Vector2.INF:
			out.append(q - off)
	return out


static func _g(ground: Callable, lot: Vector2) -> float:
	return float(ground.call(lot)) if ground.is_valid() else 0.0
