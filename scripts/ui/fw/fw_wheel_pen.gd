class_name FwWheelPen
extends RefCounted
## FWB7 (B3b): the forecast grease pen generated from a wheel model, a port of the generator at rest (D:/rc_art/wv1 @ 28030eb68, WV6):
## wv3.js forecastArches3 / archPts3 / archSvg3 / arrowD (the reach arches and the helpers' "+n" marks) and wv2.js forecastMarksWV2
## (struck health with the new number, TAKE / LOSE round a flipped wedge, the status changes), stacked as frame3 draws them before
## SEND IT (arches, then every wedge's marks, then the strikes) inside penLayer (wvKnock over wvWax). The model needs "reach"
## (FwReach.items) and "forecast" (FwWheelModel.forecast_of). Besides the SVG fragment it returns the same marks as strokes in the
## kit's <still>_pen.json shape (polylines flattened to frame px, captions), which FwPenLayer draws, and the pen's glyph icons alone.
## Mid-SEND-IT pen (inked / crossed arches, number marks) is playback: B3c.

const PEN_CTX_ARCH := "arch"
const PEN_CTX_MARK := "forecast_pen"
const PEN_CTX_STRIKE := "forecast_strike"
## Flattening step for the strokes (frame px), about the kit pen.json's sampling.
const FLATTEN_PX := 3.0
## In the fight (a model that is "quiet") the pen is a finer one than the kit's.
const QUIET_K := 0.6
const NEW_PX := 44.0  ## the new number, where the old one stood
const TO_COME_PX := 40.0  ## a status on its way: its picture alone


## {svg: penLayer fragment, strokes: [pen.json strokes], glyphs: the glyph icons alone (a fragment)}. `marks` = false draws the arches
## only (the spin end: the new forecast draws itself, the old marks are gone).
static func build(m: Dictionary, marks: bool = true) -> Dictionary:
	var acc: Dictionary = {"svg": "", "strokes": [], "glyphs": ""}
	if not m.has("reach") or not m.has("forecast"):
		return acc
	_arches(m, acc)
	if marks:
		var strike: Dictionary = {"svg": "", "strokes": [], "glyphs": ""}
		for w: Dictionary in m.get("wedges", []):
			_marks(m, w, acc, strike)
		acc["svg"] = String(acc["svg"]) + String(strike["svg"])
		(acc["strokes"] as Array).append_array(strike["strokes"])
	if String(acc["svg"]) != "":
		acc["svg"] = "<g filter=\"url(#wvKnock)\"><g filter=\"url(#wvWax)\">%s</g></g>" % acc["svg"]
	return acc


## The forecast changes the health or the owner of wedge `i`: the pencil writes its number anew.
static func changes(m: Dictionary, i: int) -> bool:
	if not m.has("reach") or not m.has("forecast") or not bool(m.get("pen_marks", true)):
		return false
	var w: Dictionary = m["wedges"][i]
	var n: Dictionary = m["forecast"]["wedges"][i]
	return String(w["side"]) != String(n["side"]) or int(w["hp"]) != int(n["hp"])


# ---------- arches (wv3.js forecastArches3 + archSvg3 at p = 1) ----------

static func _arches(m: Dictionary, acc: Dictionary) -> void:
	var g: Dictionary = FwWheelSvg.glyphs()
	var wv: Dictionary = g["WV"]
	var quiet := bool(m.get("quiet", false))
	var pen_w: float = float(g["SA"]["penW"]) * (QUIET_K if quiet else 1.0)
	var geo: Dictionary = m.get("geometry", {})
	var r0: float = float(geo.get("R0", 146))
	var ws: Array = m.get("wedges", [])
	for it: Dictionary in m["reach"]:
		var i: int = int(it["i"])
		var a: float = float(ws[i]["angle_deg"])
		var corp: bool = String(it["o"]) == FwResolver.C
		var col: String = String(wv["corp"] if corp else wv["you"])
		var w: float = (1.45 if bool(it["heavy"]) else 1.0) * pen_w * 0.78
		for j: int in it["tg"]:
			var bt: float = float(ws[j]["angle_deg"])
			var b: float = a + (fposmod(fposmod(bt - a, 360.0) + 540.0, 360.0) - 180.0)
			if bool(it["help"]):
				var gv: int = int((it["gain"] as Dictionary).get(j, 0))
				if gv == 0 or quiet:  # the new health counts it in
					continue
				var sd: float = -1.0 if b < a else 1.0
				var p: Vector2 = _pt(geo, r0 - 24, b - sd * 7)
				var ico: String
				if String(ws[i]["type"]) == FwResolver.HEAL:
					ico = FwWheelSvg.cat_icon("HEAL", p.x - 9, p.y, 22, col, String(wv["ink"]), false)
				else:
					ico = FwWheelSvg.glyph("HASBLOCK", p.x - 9, p.y, 26, col, String(wv["ink"]), false)
				acc["svg"] = String(acc["svg"]) + ico
				acc["glyphs"] = String(acc["glyphs"]) + ico
				_text(acc, p.x + 3, p.y + 8, "+%d" % gv, col, 22, 0.0, "start", PEN_CTX_ARCH, j)
				continue
			var pts: Array[Vector2] = arch_pts(geo, a, b, corp)
			_path(acc, _pts_d(pts), col, w, PEN_CTX_ARCH, i, pts)
			var ah: Array[Vector2] = _arrow(pts, 15.0 if bool(it["heavy"]) else 12.0)
			_path(acc, "M%s,%s L%s,%s L%s,%s" % [FwWheelSvg.f1(ah[0].x), FwWheelSvg.f1(ah[0].y), FwWheelSvg.f1(ah[1].x), FwWheelSvg.f1(ah[1].y),
				FwWheelSvg.f1(ah[2].x), FwWheelSvg.f1(ah[2].y)], col, w if quiet else maxf(3.4, w), PEN_CTX_ARCH, i, ah)


## The forecast arch from wedge angle a to b (archPts3): a shallow quadratic inside the inner rim, or a rim-hugging bulge past 75 degrees.
static func arch_pts(geo: Dictionary, a: float, b: float, corp: bool) -> Array[Vector2]:
	var r0: float = float(geo.get("R0", 146))
	var d: float = b - a
	var sd: float = -1.0 if d < 0 else 1.0
	var a0: float = a + sd * 3
	var a1: float = b - sd * 3
	var n: int = maxi(10, int(_js_round(absf(a1 - a0) / 3.0)))
	var pts: Array[Vector2] = []
	if absf(d) <= 75:
		var rc: float = r0 - 34 - absf(d) * 0.3 - (18.0 if corp else 0.0)
		var q0: Vector2 = _pt(geo, r0 - 4, a0)
		var q1: Vector2 = _pt(geo, r0 - 6, a1)
		var qm: Vector2 = _pt(geo, rc, (a0 + a1) / 2.0)
		for q in n + 1:
			var t: float = float(q) / n
			var u: float = 1.0 - t
			pts.append(Vector2(u * u * q0.x + 2 * u * t * qm.x + t * t * q1.x, u * u * q0.y + 2 * u * t * qm.y + t * t * q1.y))
	else:
		var bul: float = 30.0 + (16.0 if corp else 0.0)
		for q in n + 1:
			var t2: float = float(q) / n
			pts.append(_pt(geo, r0 - 5 - bul * minf(1.0, sin(PI * t2) * 2.2), a0 + (a1 - a0) * t2))
	return pts


## arrowD: the two barbs and the tip at the end of a polyline.
static func _arrow(pts: Array[Vector2], ah: float) -> Array[Vector2]:
	var n: int = pts.size() - 1
	var p1: Vector2 = pts[n]
	var pm: Vector2 = pts[maxi(0, n - 2)]
	var u: Vector2 = p1 - pm
	var ul: float = u.length()
	if ul == 0:
		ul = 1
	var e: Vector2 = u / ul
	return [Vector2(p1.x - ah * e.x - ah * 0.6 * e.y, p1.y - ah * e.y + ah * 0.6 * e.x), p1,
		Vector2(p1.x - ah * e.x + ah * 0.6 * e.y, p1.y - ah * e.y - ah * 0.6 * e.x)]


# ---------- forecast marks on one wedge (wv2.js forecastMarksWV2) ----------

static func _marks(m: Dictionary, w: Dictionary, acc: Dictionary, strike: Dictionary) -> void:
	var g: Dictionary = FwWheelSvg.glyphs()
	var wv: Dictionary = g["WV"]
	var ra: Dictionary = g["RA"]
	var pen_w: float = float(g["SA"]["penW"])
	var geo: Dictionary = m.get("geometry", {})
	var r0: float = float(geo.get("R0", 146))
	var r1: float = float(geo.get("R1", 372))
	var i: int = int(w["index"])
	var n: Dictionary = m["forecast"]["wedges"][i]
	var a: float = float(w["angle_deg"])
	var side0: String = String(w["side"])
	var side1: String = String(n["side"])
	var flip: bool = side0 != side1
	var hp0: int = int(w["hp"])
	var hp1: int = int(n["hp"])
	var hpp: Vector2 = _pt(geo, float(ra["hp"]), a - 4.2)
	var cs: Array = FwWheelSvg.chips(w)
	if flip or hp0 != hp1:
		var gain: String = side1 if flip else (_other(side0) if hp1 < hp0 else side0)
		var pc: String = String(wv["you"] if gain == "ours" else wv["corp"])
		var sp: Array[Vector2] = [Vector2(hpp.x - 18, hpp.y + 10), Vector2(hpp.x + 18, hpp.y - 10)]
		var quiet := bool(m.get("quiet", false))
		if quiet:
			var op: Vector2 = _pt(geo, float(ra["hp"]), a + FwWheelSvg.OLD_DEG)
			sp = [op + Vector2(-13.0, 7.0), op + Vector2(13.0, -7.0)]
		_path(strike, "M%s,%s L%s,%s" % [FwWheelSvg.f1(sp[0].x), FwWheelSvg.f1(sp[0].y), FwWheelSvg.f1(sp[1].x), FwWheelSvg.f1(sp[1].y)],
			pc, pen_w * 0.8 * (QUIET_K if quiet else 1.0), PEN_CTX_STRIKE, i, sp)
		var pp: Vector2 = hpp if quiet else _pt(geo, float(ra["hp"]) + 4, a + 9)
		if flip:
			var cx: float = float(geo.get("cx", 960))
			var cy: float = float(geo.get("cy", 468))
			_path(acc, FwWheelSvg._sector(cx, cy, a - 15.6, a + 15.6, r0 - 4, r1 + 6), pc, pen_w + 1.4, PEN_CTX_MARK, i,
				_sector_pts(geo, a - 15.6, a + 15.6, r0 - 4, r1 + 6))
			var tp: Vector2 = _pt(geo, float(ra["icon"]) + 22 if cs.size() > 0 else float(ra["st"]) + 20, a)
			_text(acc, tp.x, tp.y + 14, "TAKE" if side1 == "ours" else "LOSE", pc, 38, -8.0, "middle", PEN_CTX_MARK, i)
		_text(acc, pp.x, pp.y + (NEW_PX * 0.36 if quiet else 13.0), str(hp1), pc, NEW_PX if quiet else 38.0, 0.0, "middle", PEN_CTX_MARK, i, String(wv["paper"]) if quiet and side1 == "ours" and gain != "ours" else "")
	if flip:
		return
	var spots: Array[Vector2] = []
	for mi in cs.size():
		var off: float = (mi - (cs.size() - 1) / 2.0) * 15.5 if cs.size() > 1 else 0.0
		spots.append(_pt(geo, float(ra["st"]), a + off))
	var mm: int = 0
	for k: String in FwWheelSvg.STAT:
		var b0: int = int((w["statuses"] as Dictionary).get(k, 0))
		var b1: int = int((n["statuses"] as Dictionary).get(k, 0))
		if b1 <= b0:
			continue
		if bool(m.get("quiet", false)):  # its picture, if it is not on the wedge yet; how many, the right button says
			if b0 == 0:
				var at: Vector2 = _pt(geo, float(ra["st"]), a + (((cs.size() - 1) / 2.0 + 1 + mm) * 13 if cs.size() > 0 else mm * 13.0))
				var soon: String = FwWheelSvg.glyph(String(g["SGLY"][k]), at.x, at.y, TO_COME_PX, String(wv["you"] if _other(side0) == "ours" else wv["corp"]), String(wv["paper"] if side0 == "ours" else wv["ink"]), false)
				acc["svg"] = String(acc["svg"]) + soon
				acc["glyphs"] = String(acc["glyphs"]) + soon
				mm += 1
			continue
		var pc2: String = String(wv["you"] if _other(side0) == "ours" else wv["corp"])
		var ex: int = -1
		for ci in cs.size():
			if String(cs[ci][0]) == k and cs[ci][1] != null:
				ex = ci
				break
		if ex >= 0:
			if cs.size() > 1:
				_text(acc, spots[ex].x, spots[ex].y - 26, "→%d" % b1, pc2, 26, 0.0, "middle", PEN_CTX_MARK, i)
			else:
				var q: Vector2 = _pt(geo, float(ra["st"]) - 2, a + 13.5)
				_text(acc, q.x, q.y + 11, "→%d" % b1, pc2, 30, 0.0, "middle", PEN_CTX_MARK, i)
		else:
			var off2: float = ((cs.size() - 1) / 2.0 + 1 + mm) * 13 if cs.size() > 0 else mm * 13.0
			var q2: Vector2 = _pt(geo, float(ra["st"]), a + (off2 if cs.size() > 0 else 0.0))
			var gl: String = FwWheelSvg.glyph(String(g["SGLY"][k]), q2.x - 14, q2.y, 50, pc2, String(wv["ink"]), false)
			acc["svg"] = String(acc["svg"]) + gl
			acc["glyphs"] = String(acc["glyphs"]) + gl
			_text(acc, q2.x + 10, q2.y + 12, str(b1), pc2, 32, 0.0, "start", PEN_CTX_MARK, i)
			mm += 1


# ---------- emitters: the SVG (penD / penT) and the stroke list together ----------

static func _path(acc: Dictionary, d: String, col: String, w: float, ctx: String, wedge: int, pts: Array[Vector2]) -> void:
	acc["svg"] = String(acc["svg"]) + FwWheelSvg.pen_d(d, col, w)
	(acc["strokes"] as Array).append({"kind": "polyline", "context": ctx, "layer": "forecast_pen", "wedge": wedge, "opacity": 0.95,
		"subpaths": [_flatten(pts)], "width": w, "colour": col, "dash": null})


static func _text(acc: Dictionary, x: float, y: float, t: String, col: String, fs: float, rot: float, anc: String, ctx: String, wedge: int, rim: String = "") -> void:
	var ink: String = rim if rim != "" else String(FwWheelSvg.glyphs()["WV"]["ink"])
	var fpen: String = String(FwWheelSvg.glyphs()["FONTS"]["FPEN"])
	acc["svg"] = String(acc["svg"]) + ("<text x=\"%s\" y=\"%s\" text-anchor=\"%s\" font-family=\"%s\" font-size=\"%s\" fill=\"%s\" stroke=\"%s\" stroke-width=\"%s\" paint-order=\"stroke\" stroke-linejoin=\"round\" transform=\"rotate(%s %s %s)\">%s</text>" % [
		FwWheelSvg.f1(x), FwWheelSvg.f1(y), anc, fpen.replace("\"", "&quot;"), FwWheelSvg.js(fs), col, ink, FwWheelSvg.fx(fs * 0.18, 1),
		FwWheelSvg.js(rot), FwWheelSvg.f1(x), FwWheelSvg.f1(y), t])
	(acc["strokes"] as Array).append({"kind": "caption", "context": ctx, "layer": "forecast_pen", "wedge": wedge, "opacity": 1, "text": t,
		"x": float(FwWheelSvg.f1(x)), "y": float(FwWheelSvg.f1(y)), "anchor": anc, "font_family": fpen, "font_size": fs, "rotation_deg": rot,
		"scale": 1, "fill": col, "outline_colour": ink, "outline_width": float(FwWheelSvg.fx(fs * 0.18, 1)), "paint_order": "stroke"})


## A polyline resampled about every FLATTEN_PX (as the kit's pen.json subpaths), points as [x, y] pairs.
static func _flatten(pts: Array[Vector2]) -> Array:
	var out: Array = []
	for k in pts.size():
		if k > 0:
			var seg: Vector2 = pts[k] - pts[k - 1]
			var steps: int = int(floor(seg.length() / FLATTEN_PX))
			for q in range(1, steps):
				var p: Vector2 = pts[k - 1] + seg * (float(q) / steps)
				out.append([snappedf(p.x, 0.1), snappedf(p.y, 0.1)])
		out.append([snappedf(pts[k].x, 0.1), snappedf(pts[k].y, 0.1)])
	return out


static func _sector_pts(geo: Dictionary, a0: float, a1: float, r0: float, r1: float) -> Array[Vector2]:
	var pts: Array[Vector2] = []
	var n: int = 24
	for q in n + 1:
		pts.append(_pt(geo, r1, a0 + (a1 - a0) * q / n))
	for q in n + 1:
		pts.append(_pt(geo, r0, a1 - (a1 - a0) * q / n))
	pts.append(pts[0])
	return pts


static func _pts_d(pts: Array[Vector2]) -> String:
	var s: String = ""
	for q in pts.size():
		s += ("L" if q > 0 else "M") + FwWheelSvg.f1(pts[q].x) + "," + FwWheelSvg.f1(pts[q].y)
	return s


static func _pt(geo: Dictionary, r: float, deg: float) -> Vector2:
	return FwWheelSvg._p(float(geo.get("cx", 960)), float(geo.get("cy", 468)), r, deg)


static func _other(side: String) -> String:
	return "corp" if side == "ours" else "ours"


## JavaScript Math.round (halves up).
static func _js_round(v: float) -> float:
	return floor(v + 0.5)
