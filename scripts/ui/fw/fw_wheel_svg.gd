class_name FwWheelSvg
extends RefCounted
## FWB6 (B3a): the four-wedge wheel's SVG role layers generated from a wheel model (FwWheelModel; the dict shape of the kit's
## <still>_state.json), in Godot, instead of the kit's per-still SVGs. A port of the art generator (D:/rc_art/wv1 @ 28030eb68,
## WV6 mode): wv1_lib.js (geoWV, glyphWV, catWV, tx, penD, loopWV, statusWV, buffWV), wv1_pages.js (hubWV, needlesWV), wv2.js
## wedgeWV2 (paper, ink, ink pen, stickers) and wv5.js wheelGrav5 (wheel base). Pictogram / icon fragments and filter defs are data
## exported from the generator (wheel_glyphs.json, tools/fw_lab/gen/export_wheel_glyphs.mjs), never typed here.
## Not ported (the lab draws them another way): wedge_under / wedge_paint / drips (FwWedgePaint bake + FwDripPass). The forecast pen
## is FwWheelPen (FWB7), drawn as role forecast_pen when the model carries "reach"; SEND IT fx (FwSenditFx), ui. Pure string building: no Node, no state change.

const GLYPHS_PATH := "res://scripts/ui/fw/wheel_glyphs.json"
const CHIP_STEP := 46.0         ## FWB24: chip height at scale 1 (face 42 + border); the column steps by this x the chip scale
const CHIP_RIM_INSET := 30.0    ## FWB24: the first chip's center sits this far inside the wedge rim R1
const CHIP_FULL_MAX := 3        ## FWB24: up to this many chips keep scale 1.0
const CHIP_SCALE_MANY := 0.8    ## FWB24: scale above CHIP_FULL_MAX chips
const CHIP_LAYOUT := "rim"      ## FWB25: "rim" (a row along the wedge's outer rim, overlapping, on the arc tangent) or "column" (FWB24, kept); "kit" = the generator's own (parity test)
const CHIP_KIT_SC := 0.8        ## the generator's chip scale for 2+ chips ("kit" layout)
const CHIP_KIT_STEP_DEG := 15.5 ## the generator's arc step between chips ("kit" layout)
const CHIP_FACE_W := 78.0       ## FWB25: the sticker face incl. border at scale 1 (width x height)
const CHIP_FACE_H := 50.0
const CHIP_RIM_R_INSET := 20.0  ## FWB25: the rim row's center line sits this far inside the wedge rim R1
const CHIP_RIM_OVERLAP := 0.06  ## FWB25: each chip covers this share of the previous chip's width: its plain border only, never an icon or count
const CHIP_RIM_ROW_MAX := 3     ## FWB25: chips per rim row at full icon size; more chips go to a second row on an inner arc
const CHIP_RIM_ROW_PAD := 1.0   ## FWB25: gap between two rows, beyond the chip height
const CHIP_RIM_SC_TWO_ROWS := 0.55   ## FWB25: scale cap with two rows (the inner row reaches into the attack icon / value area: keep it low)
const CHIP_RIM_SPAN := 140.0    ## FWB25: the row's total length along the arc (inside the wedge width at the rim, 2 R sin 14.4 = 172)
const CHIP_RIM_SC_MAX := 0.8    ## FWB25: a short row never grows past this scale
const ICON_JAM := "#1fe0ff"     ## art NF10 (designer 1A): the JAM sticker icon in its family color
const ICON_MARK := "#ff7f9f"    ## art NF10: the MARK sticker icon (red 40 % toward white)
const STAT: Array[String] = ["VIRUS", "JAM", "MARK"]   ## FW.STAT, chip order
## What the top needle says, from its point (px): as the kit's plate has it, and in a live wheel, where the screen ends over the needle: beside it.
const OVER_TOP := Vector2(80, -40)
const BY_TOP := Vector2(70, -8)
const NEEDLES: Array[int] = [0, 4, 8]                   ## FW.NEEDLES
const NULL_INK := "#2e2a42"   ## wedge_NULL_ink's fill (the kit's icon)
const WEDGE_ROLES: Array[String] = ["wedge_paper", "wedge_ink", "wedge_inkPen", "wedge_st"]
const ROLES: Array[String] = ["backdrop", "wheel_base", "wedge_paper", "wedge_ink", "wedge_inkPen", "hub", "wedge_st", "needles"]

## The layout `_wedge` uses (default CHIP_LAYOUT); a lab or test may set it ("rim", "column", "kit").
static var chip_layout: String = CHIP_LAYOUT
static var _g: Dictionary = {}
static var _re_fff: RegEx = null
static var _re_olfill: RegEx = null
static var _re_olstroke: RegEx = null
## A live wheel ("quiet"): the number of a wedge of theirs that waits (it acts under a needle only) at half strength, the box and the lettering of its health (and those of the kit's
## stills), how far the red stroke over a jammed picture reaches (share of the picture's size).
const WAITS := "#7b8389"
const HP_BOX := Vector2(50, 44)
const HP_PX := 40.0
const HP_BOX_KIT := Vector2(42, 36)
const HP_PX_KIT := 28.0
const STRIKE := 0.36
const STRIKE_INK := 9.0
const STRIKE_PX := 5.0
## A number about to change: so large, and so far beside the one the pencil writes in its place.
const OLD_PX := 24.0
const OLD_DEG := 8.4
## The turns a wedge is jammed, counted in strokes under its picture.
const TALLY := Vector2(9.0, 18.0)
const TALLY_GAP := 13.0
const TAG_K := 1.22  ## a tag under a needle in the fight, against the kit's
const SCORE_K := 1.7  ## the count in the hub of a fight that is over


## The generator's data tables (glyph fragments, palette, fonts, filter defs).
static func glyphs() -> Dictionary:
	if _g.is_empty():
		var f := FileAccess.open(GLYPHS_PATH, FileAccess.READ)
		if f != null:
			_g = JSON.parse_string(f.get_as_text())
	return _g


## Every role layer of one wheel model as standalone SVG documents: role -> svg (ROLES), plus "<role>_<ii>" per wedge for the
## WEDGE_ROLES (only wedges that draw something in that role), plus "full" (the roles stacked in paint order).
static func layers(m: Dictionary) -> Dictionary:
	var frags: Dictionary = fragments(m)
	var out: Dictionary = {}
	var cam: String = camera_transform(m)
	var full: String = ""
	for role: String in ROLES:
		var body: String = ""
		if role in WEDGE_ROLES:
			for i in 12:
				var p: String = (frags["wedges"][i] as Dictionary).get(role, "")
				if p == "":
					continue
				body += p
				out["%s_%02d" % [role, i]] = _doc(m, cam, p, role)
		else:
			body = frags[role]
		out[role] = _doc(m, cam, body, role)
		full += body if role != "backdrop" else ""
	if m.has("reach"):   # FWB7: the forecast pen (FwWheelPen), over the needles
		var built: Dictionary = FwWheelPen.build(m, bool(m.get("pen_marks", true)))
		var pen: String = String(built["svg"])
		if String(built["glyphs"]) != "":  # FwPenLayer draws the strokes and the words; the pictures among them are a layer
			out["forecast_glyphs"] = _doc(m, cam, String(built["glyphs"]), "forecast_glyphs")
		out["forecast_pen"] = _doc(m, cam, pen, "forecast_pen")
		full += pen
	out["full"] = _doc(m, cam, full, "full")
	return out


## The role fragments before wrapping: {backdrop, wheel_base, hub, needles, wedges: [ {wedge_paper, wedge_ink, wedge_inkPen,
## wedge_st} x 12 ]}. Each wedge fragment carries the generator's own per-wedge group (wedgeWV2's role wrapper) and its "places": every
## thing drawn on it as {role: "ink" / "st", at, r (px), turns: it lies along the rim} (FwWheelParts).
static func fragments(m: Dictionary) -> Dictionary:
	var geo: Dictionary = m.get("geometry", {})
	var cx: float = float(geo.get("cx", 960))
	var cy: float = float(geo.get("cy", 468))
	var r0: float = float(geo.get("R0", 146))
	var r1: float = float(geo.get("R1", 372))
	var wv: Dictionary = glyphs()["WV"]
	var base: String = "<circle cx=\"%s\" cy=\"%s\" r=\"%s\" fill=\"#0b0e13\" stroke=\"#232b36\" stroke-width=\"10\"/><circle cx=\"%s\" cy=\"%s\" r=\"%s\" fill=\"#06080b\"/>" % [
		js(cx), js(cy), js(r1 + 6), js(cx), js(cy), js(r0 - 1)]
	var wedges: Array = []
	for w: Dictionary in m.get("wedges", []):
		wedges.append(_wedge(m, w))
	return {"backdrop": _backdrop(), "wheel_base": base, "hub": "<g>%s</g>" % _hub(m, cx, cy, float(geo.get("hubR", 80))),
			"needles": "<g>%s</g>" % _needles(m, cx, cy, r1, wv), "wedges": wedges}


## The camera group's transform: "" at rest; translate + scale toward the focus wedge during a push-in (frame3: g.P(250, angle)).
static func camera_transform(m: Dictionary) -> String:
	var k: float = float(m.get("camera_push_k", 0.0))
	var s: float = float(m.get("camera_scale", 1.0))
	if k <= 0.001 or s == 1.0:
		return ""
	var fw: int = int(m.get("camera_focus_wedge", -1))
	var geo: Dictionary = m.get("geometry", {})
	var f: Vector2 = Vector2(float(geo.get("cx", 960)), float(geo.get("cy", 468)))
	for w: Dictionary in m.get("wedges", []):
		if int(w["index"]) == fw:
			f = _p(f.x, f.y, 250.0, float(w["angle_deg"]))
	return "translate(%s,%s) scale(%s)" % [f1(f.x * (1.0 - s)), f1(f.y * (1.0 - s)), fx(s, 4)]


# ---------- document ----------

static func _doc(_m: Dictionary, cam: String, body: String, role: String) -> String:
	var defs: String = ""
	var need: Dictionary = {}
	var re := RegEx.new()
	re.compile("url\\(#([^)\"]+)\\)")
	for mm in re.search_all(body):
		need[mm.get_string(1)] = true
	var table: Dictionary = glyphs()["defs"]
	for id: String in table.keys():
		if need.has(id):
			defs += String(table[id])
	for id: String in need.keys():
		if String(id).begins_with("wvc2_"):
			defs += _clip_defs.get(id, "")
	var bg: String = ""
	if role == "backdrop" or role == "full":
		bg = _backdrop()
	var inner: String = body if role != "backdrop" else ""
	return "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"1920\" height=\"1080\" viewBox=\"0 0 1920 1080\"><defs>%s</defs>%s<g transform=\"%s\">%s</g></svg>" % [defs, bg, cam, inner]


static func _backdrop() -> String:
	var bg: String = String(glyphs()["WV"]["bg"])
	return "<rect width=\"1920\" height=\"1080\" fill=\"%s\"/><radialGradient id=\"wvVig\" cx=\".5\" cy=\".44\" r=\".7\"><stop offset=\"0\" stop-color=\"#151a22\"/><stop offset=\"1\" stop-color=\"#07090d\"/></radialGradient><rect width=\"1920\" height=\"1080\" fill=\"url(#wvVig)\"/>" % bg


static var _clip_defs: Dictionary = {}


# ---------- one wedge (wv2.js wedgeWV2, pen off) ----------

static func _wedge(m: Dictionary, w: Dictionary) -> Dictionary:
	var g: Dictionary = glyphs()
	var wv: Dictionary = g["WV"]
	var ra: Dictionary = g["RA"]
	var sa: Dictionary = g["SA"]
	var fonts: Dictionary = g["FONTS"]
	var geo: Dictionary = m.get("geometry", {})
	var cx: float = float(geo.get("cx", 960))
	var cy: float = float(geo.get("cy", 468))
	var r0: float = float(geo.get("R0", 146))
	var r1: float = float(geo.get("R1", 372))
	var i: int = int(w["index"])
	var a: float = float(w["angle_deg"])
	var ours: bool = String(w["side"]) == "ours"
	var t: String = String(w["type"])
	var cat: String = String(g["WCAT"][t])
	var k4: int = i % 4
	var acts: int = int(w.get("acts", 0))
	var flipped: bool = bool(w.get("just_taken", false))
	var jam: bool = acts == 0 or flipped
	var nul: bool = t == FwResolver.NULL_TYPE   # NF24: no value and no zz on a NULL wedge, its icon in the NULL ink
	var quiet: bool = bool(m.get("quiet", false))
	var struck := quiet and jam and not flipped and not nul and int((w.get("statuses", {}) as Dictionary).get("JAM", 0)) > 0
	var old := quiet and FwWheelPen.changes(m, i)  # the pencil writes the new number in its place
	var old_p := _p(cx, cy, float(ra["hp"]), a + OLD_DEG)
	var val: String = ""
	if not jam:
		val = ("" if _idle(m, w) else "×2") if t == "STATUS" else str(int(w.get("value", 0)))
	var clip: String = "wvc2_%d" % i
	_clip_defs[clip] = "<clipPath id=\"%s\"><path d=\"%s\"/></clipPath>" % [clip, _sector(cx, cy, a - 14.2, a + 14.2, r0 + 3, r1 - 2)]
	var isz: float = 118.0 if t == "ATTACK" else 104.0
	var ip: Vector2 = _p(cx, cy, float(ra["icon"]), a - 3.4)
	var vp: Vector2 = _p(cx, cy, float(ra["icon"]) - 24, a + 9.4)
	var hp_p: Vector2 = _p(cx, cy, float(ra["hp"]), a - 4.2)
	var ink: String = String(wv["ink"])
	var paper := ""
	var ink_s := ""
	var pen := ""
	if ours:
		paper = "<g filter=\"url(#wvTorn%d)\"><path d=\"%s\" fill=\"%s\"/></g>" % [k4, _sector(cx, cy, a - 15.4, a + 15.4, r0 - 3, r1 + 6), wv["paper"]]
		ink_s += spray14("ic2%d" % i, cat_icon(t, ip.x, ip.y, isz, NULL_INK if nul else ("#3a3a44" if jam else ink), ink, true))
		if val != "":
			ink_s += spray14("v2%d" % i, tx(vp.x, vp.y + 22, val, {"f": fonts["FSTEN"], "w": 900, "fs": 64, "c": "#fff", "st": ink, "sw": 10}))
		if jam and not flipped and not nul and not struck:
			ink_s += tx(vp.x, vp.y + 12, "zz", {"f": fonts["FPEN"], "fs": 32, "c": "#fff", "st": ink, "sw": 6})
		if old:
			ink_s += tx(old_p.x, old_p.y + OLD_PX * 0.34, str(int(w["hp"])), {"f": fonts["FSTEN"], "w": 900, "fs": OLD_PX, "c": "#fff", "st": ink, "sw": 5})
		else:
			ink_s += tx(hp_p.x, hp_p.y + 14, str(int(w["hp"])), {"f": fonts["FSTEN"], "w": 900, "fs": 42, "c": "#fff", "st": ink, "sw": 8})
		pen = pen_d(_loop(hp_p.x, hp_p.y + 1, 20, 24, FwRng8.keyed("wv1lp%d" % i)), ink, 3.6)
	else:
		var hair: String = String(wv["hair"])
		paper = "<path d=\"%s\" fill=\"%s\" stroke=\"%s\" stroke-width=\"1.4\"/>" % [_sector(cx, cy, a - 14.4, a + 14.4, r0 + 2, r1), wv["plate"], hair]
		paper += "<path d=\"%s\" fill=\"none\" stroke=\"%s\" stroke-width=\".7\" opacity=\".45\"/>" % [_sector(cx, cy, a - 13.2, a + 13.2, r0 + 10, r1 - 10), hair]
		paper += "<path d=\"%s\" fill=\"%s\" opacity=\"%s\"/>" % [_sector(cx, cy, a - 14.4, a + 14.4, r1 - 7, r1), cat, "0.35" if jam else "0.95"]
		for q in range(-12, 13, 3):
			var p0: Vector2 = _p(cx, cy, r1 - 10, a + q)
			var p1: Vector2 = _p(cx, cy, r1 - (15.0 if q % 6 != 0 else 20.0), a + q)
			paper += "<path d=\"M%s,%s L%s,%s\" stroke=\"%s\" stroke-width=\".8\" opacity=\".55\"/>" % [f1(p0.x), f1(p0.y), f1(p1.x), f1(p1.y), hair]
		ink_s += "<g opacity=\".7\">%s</g>" % cat_icon(t, ip.x + 3, ip.y + 3, isz, "#000", "#000", true)
		ink_s += cat_icon(t, ip.x, ip.y, isz, "#8d9aa5" if jam else cat, "#000", true)
		if val != "":
			ink_s += tx(vp.x, vp.y + 18, val, {"f": fonts["FMONO"], "w": 700, "fs": 52, "c": WAITS if quiet and not bool(w.get("under_needle", false)) else "#eef6fb"})
		var lp: Vector2 = _p(cx, cy, float(ra["icon"]) + 38, a + 9.6)
		if not quiet:
			ink_s += tx(lp.x, lp.y + 4, String(g["TSHORT"][t]), {"f": fonts["FMONO"], "w": 600, "fs": 12, "c": wv["dim"] if jam else cat, "ls": 1.5})
		if jam and not quiet:  # its icon is grey
			ink_s += tx(ip.x, ip.y + 5, "JAMMED", {"f": fonts["FMONO"], "w": 700, "fs": 13, "c": "#9aa6b4", "ls": 1.5, "st": wv["plate"], "sw": 5})
		var hb := HP_BOX if quiet else HP_BOX_KIT
		var hs := HP_PX if quiet else HP_PX_KIT
		ink_s += "<rect x=\"%s\" y=\"%s\" width=\"%s\" height=\"%s\" rx=\"2\" fill=\"#071016\" stroke=\"%s\" stroke-width=\"1.2\"/>" % [f1(hp_p.x - hb.x * 0.5), f1(hp_p.y - hb.y * 0.5), js(hb.x), js(hb.y), hair]
		if old:
			ink_s += tx(old_p.x, old_p.y + OLD_PX * 0.36, str(int(w["hp"])), {"f": fonts["FMONO"], "w": 700, "fs": OLD_PX, "c": "#eef6fb"})
		else:
			ink_s += tx(hp_p.x, hp_p.y + roundf(hs * 0.36), str(int(w["hp"])), {"f": fonts["FMONO"], "w": 700, "fs": hs, "c": "#eef6fb"})
	if struck:  # it cannot act: its picture is struck through, and under it one stroke for each turn of it, from two on
		var d := Vector2(isz, isz) * STRIKE  # across the sword
		for ink_w: Array in [[ink, STRIKE_INK], [String(wv["bad"]), STRIKE_PX]]:
			ink_s += "<path d=\"M%s,%s L%s,%s\" stroke=\"%s\" stroke-width=\"%s\" stroke-linecap=\"round\" fill=\"none\"/>" % [f1(ip.x - d.x), f1(ip.y - d.y), f1(ip.x + d.x), f1(ip.y + d.y), ink_w[0], js(ink_w[1])]
		var turns := int((w["statuses"] as Dictionary)["JAM"])
		for q in (turns if turns > 1 else 0):  # one alone reads as a 1
			var foot := ip + Vector2((q - (turns - 1) * 0.5) * TALLY_GAP, isz * 0.5 + TALLY.y * 0.6)
			for ink_w: Array in [[ink, STRIKE_INK], [String(wv["bad"]), STRIKE_PX]]:
				ink_s += "<path d=\"M%s,%s L%s,%s\" stroke=\"%s\" stroke-width=\"%s\" stroke-linecap=\"round\" fill=\"none\"/>" % [f1(foot.x - TALLY.x * 0.25), f1(foot.y), f1(foot.x + TALLY.x * 0.25), f1(foot.y - TALLY.y), ink_w[0], js(ink_w[1])]
	# stickers: status chips at RA.st, buff tags on the rim
	var st := ""
	var places: Array[Dictionary] = [{"role": "ink", "at": ip, "r": isz * 0.5, "turns": false}, {"role": "ink", "at": hp_p, "r": 26.0, "turns": false}]
	if old:
		places.append({"role": "ink", "at": old_p, "r": 16.0, "turns": false})
	if ours or val != "":
		places.append({"role": "ink", "at": vp, "r": 30.0, "turns": false})
	if not ours and not quiet:
		places.append({"role": "ink", "at": _p(cx, cy, float(ra["icon"]) + 38, a + 9.6), "r": 16.0, "turns": false})
	var cs: Array = chips(w)
	if struck:
		cs = cs.filter(func(c: Array) -> bool: return String(c[0]) != "JAM" or bool(c[2]))
	for mi in cs.size():
		var c: Array = cs[mi]
		var lay: Dictionary = chip_slot(cs.size(), mi, float(ra["st"]), r1, a, chip_layout)
		var sp: Vector2 = _p(cx, cy, float(lay["r"]), a + float(lay["dang"]))
		var chip: String = status_sticker(sp.x, sp.y, String(c[0]), c[1], String(sa["sticker"]) if ours else "print", "A2%d_%d" % [i, mi], bool(c[2]), float(lay["sc"]))
		if float(lay["rot"]) != 0.0:
			chip = "<g transform=\"rotate(%s,%s,%s)\">%s</g>" % [fx(float(lay["rot"]), 1), f1(sp.x), f1(sp.y), chip]
		st += chip
		places.append({"role": "st", "at": sp, "r": 30.0 * float(lay["sc"]), "turns": float(lay["rot"]) != 0.0})
	var bs: Array = []
	for b in w.get("buffs", []) as Array:
		if not FwPlay.MODE_SD.has(String(b)):   # FWB15b (designer G7, icon only): a mode card shows as the wedge's type icon, never as a tag with its id
			if ours or not quiet or bool(w.get("under_needle", false)):  # else under the mouse (FwWheelModel.hidden_tags)
				bs.append(b)
	if not ours and bool(w.get("under_needle", false)) and not jam and String(m.get("corp_signature", "")) != "":
		bs.append(String(m["corp_signature"]) + "*")
	for mi in bs.size():
		var bp: Vector2 = _p(cx, cy, r1 + 19, a + (mi - (bs.size() - 1) / 2.0) * 9.6)
		var b: String = String(bs[mi])
		var sig: bool = b.ends_with("*")
		places.append({"role": "st", "at": bp, "r": 22.0, "turns": false})
		st += buff_tag(bp.x, bp.y, b.left(-1) if sig else b, not ours, "A2%db%d" % [i, mi], sig, TAG_K if quiet else 1.0)
	if bool(m.get("bare", false)):
		return {"places": [], "wedge_paper": "<g>%s</g>" % paper}
	var out: Dictionary = {"places": places}
	for pair: Array in [["wedge_paper", paper], ["wedge_ink", ink_s], ["wedge_inkPen", pen], ["wedge_st", st]]:
		if String(pair[1]) != "":
			out[pair[0]] = ("<g filter=\"url(#wvWax)\"><g>%s</g></g>" if pair[0] == "wedge_inkPen" else "<g>%s</g>") % pair[1]
	return out


## Chip slot `mi` of `n` on the wedge at angle `a` (deg): {r: radius, dang: angle offset from the wedge center (deg), rot: extra
## rotation (deg), sc: scale}. One chip sits at `r_st` (RA.st), unchanged. Two or more follow `layout`:
## "column" (FWB24): one column on the center line, the first CHIP_RIM_INSET inside the rim, each next CHIP_STEP x scale nearer the hub.
## "kit": the generator's layout (scale 0.8, CHIP_KIT_STEP_DEG apart on the arc), for the kit parity test.
## "rim" (FWB25): rows of up to CHIP_RIM_ROW_MAX chips (a second row on an inner arc beyond that) on the circle CHIP_RIM_R_INSET inside the rim, each chip on the arc tangent (never upside down), the next
## one drawn on top and shifted away from the previous chip's count side by (1 - CHIP_RIM_OVERLAP) of its width (only the border is covered); a row is
## CHIP_RIM_SPAN long (scale shrinks to fit, CHIP_RIM_SC_MAX at most) and centered on the wedge.
static func chip_slot(n: int, mi: int, r_st: float, r1: float, a: float = -90.0, layout: String = CHIP_LAYOUT) -> Dictionary:
	if n <= 1:
		return {"r": r_st, "sc": 1.0, "dang": 0.0, "rot": 0.0}
	if layout == "kit":
		return {"r": r_st, "sc": CHIP_KIT_SC, "dang": (mi - (n - 1) / 2.0) * CHIP_KIT_STEP_DEG, "rot": 0.0}
	if layout == "column":
		var scc: float = CHIP_SCALE_MANY if n > CHIP_FULL_MAX else 1.0
		return {"r": r1 - CHIP_RIM_INSET - mi * CHIP_STEP * scc, "sc": scc, "dang": 0.0, "rot": 0.0}
	var step1: float = CHIP_FACE_W * (1.0 - CHIP_RIM_OVERLAP)
	var rows: int = ceili(float(n) / CHIP_RIM_ROW_MAX)
	var kmax: int = ceili(float(n) / rows)   # chips in the fullest row (rows fill from the outer one)
	var sc: float = minf(CHIP_RIM_SC_MAX if rows == 1 else CHIP_RIM_SC_TWO_ROWS, CHIP_RIM_SPAN / (CHIP_FACE_W + (kmax - 1) * step1))
	var row: int = floori(float(mi) / kmax)
	var pos: int = mi % kmax
	var k: int = mini(kmax, n - row * kmax)   # chips in this row
	var r: float = r1 - CHIP_RIM_R_INSET - row * (CHIP_FACE_H * sc + CHIP_RIM_ROW_PAD)
	var rot: float = fposmod(a + 90.0 + 90.0, 360.0) - 90.0   # a + 90 folded into [-90, 270)
	var flip: bool = rot > 90.0
	if flip:
		rot -= 180.0
	var x: float = ((k - 1) / 2.0 - pos) * step1 * sc   # local x: chip 0 of a row on the count side, later chips toward the other
	var dang: float = rad_to_deg(x / r) * (-1.0 if flip else 1.0)
	return {"r": r, "sc": sc, "dang": dang, "rot": rot + dang}


## A STATUS wedge with nothing to apply (FW.info idle): no status buff on it, no REFLECT, and not a corp wedge under a needle (that one
## carries the corp signature status).
static func _idle(m: Dictionary, w: Dictionary) -> bool:
	if String(w["type"]) != "STATUS":
		return false
	for b in w.get("buffs", []):
		if String(b) in STAT or String(b) == "REFLECT":
			return false
	return not (String(w["side"]) == "corp" and bool(w.get("under_needle", false)) and String(m.get("corp_signature", "")) in STAT)


## Status chips in the generator's order: harms (count), block, immunities (no count): [key, count or null, immune].
static func chips(w: Dictionary) -> Array:
	var cs: Array = []
	var sts: Dictionary = w.get("statuses", {})
	for s: String in STAT:
		if int(sts.get(s, 0)) > 0:
			cs.append([s, int(sts[s]), false])
	for s: String in FwWheelKitSticker.HARMS:   # FWB21: the NF8 / NF9 harms follow the generator's three
		if int(sts.get(s, 0)) > 0:
			cs.append([s, int(sts[s]), false])
	if int(w.get("block", 0)) > 0:
		cs.append(["BLK", int(w["block"]), false])
	var imm: Dictionary = w.get("immune", {})
	for s: String in STAT:
		if imm.get(s, false):
			cs.append([s, null, true])
	for s: String in FwWheelKitSticker.HELPS:   # FWB21: states that help come last: THORNS (count), then CHARGED (no count)
		if int(sts.get(s, 0)) > 0:
			cs.append([s, int(sts[s]), false])
	if bool(w.get("charged", false)):
		cs.append([FwWheelKitSticker.STATE_KIND, null, false])
	if int(w.get("refit", 0)) > 0:   # FWB31: FIELD REFIT is last, so the rim layout of the chips before it is unchanged
		cs.append([FwWheelKitSticker.REFIT_KIND, int(w["refit"]), false])
	return cs


# ---------- hub / needles (wv1_pages.js) ----------

static func _hub(m: Dictionary, cx: float, cy: float, r: float) -> String:
	var g: Dictionary = glyphs()
	var wv: Dictionary = g["WV"]
	var fonts: Dictionary = g["FONTS"]
	var rr: FwRng8 = FwRng8.keyed("wv1hub" + String(g["SA"]["nm"]))
	var dark: String = String(wv["plate2"]) if bool(m.get("bare", false)) else "#050407"  # over: the hub is a plate of the wheel's blue
	var s := ""
	if bool(m.get("bare", false)):
		s = "<circle cx=\"%s\" cy=\"%s\" r=\"%s\" fill=\"%s\"/>" % [js(cx), js(cy), js(float((m["geometry"] as Dictionary).get("R0", 146)) - 4.0), dark]
	s += "<g filter=\"url(#wvTornP1)\"><path d=\"%s\" fill=\"%s\"/></g>" % [_blob(cx, cy, r + 6, rr, 46), dark]
	for k in 10:
		var t: float = rr.next() * 6.283
		var x0: float = cx + cos(t) * (r - 4)
		var y0: float = cy + sin(t) * (r - 4)
		var ln: float = 10 + rr.next() * 26
		s += "<path d=\"M%s,%s L%s,%s\" stroke=\"%s\" stroke-width=\"%s\" stroke-linecap=\"round\"/>" % [f1(x0), f1(y0), f1(cx + cos(t) * (r + ln)), f1(cy + sin(t) * (r + ln)), dark, f1(3 + rr.next() * 4)]
	if bool(m.get("bare_hub", false)):  # a lost fight: nobody counts any more (LockLosing)
		return s
	s += _splat(cx, cy, r * 0.9, ["#ff3fc0", "#1fe0ff", "#c6ff2e", "#ffd21f"], rr, 22)
	if not bool(m.get("quiet", false)):  # the calendar says it
		s += tx(cx, cy - 38, "TURN %d" % int(m.get("turn", 1)), {"f": fonts["FMONO"], "w": 600, "fs": 12, "c": wv["dim"], "ls": 2})
	var k := SCORE_K if bool(m.get("bare", false)) else 1.0
	s += tx(cx - 24 * k, cy + 12 * k, str(int(m.get("ours_owned", 0))), {"f": fonts["FSTEN"], "w": 900, "fs": 50 * k, "c": wv["you"], "st": wv["ink"], "sw": 6})
	s += tx(cx, cy + 8 * k, ":", {"f": fonts["FUI"], "w": 800, "fs": 30 * k, "c": wv["dim"]})
	s += tx(cx + 24 * k, cy + 12 * k, str(int(m.get("corp_owned", 0))), {"f": fonts["FMONO"], "w": 700, "fs": 40 * k, "c": wv["corp"]})
	return s


static func _needles(m: Dictionary, cx: float, cy: float, r1: float, wv: Dictionary) -> String:
	var fonts: Dictionary = glyphs()["FONTS"]
	var by_slot: Dictionary = {}
	for n: Dictionary in m.get("needles", []):
		by_slot[int(n["slot"])] = int(n["wedge"])
	var s := ""
	for q: int in NEEDLES:
		var a: float = -90.0 + q * 30
		var w: Dictionary = _wedge_at(m, int(by_slot.get(q, -1)))
		var corp: bool = String(w.get("side", "ours")) == "corp"
		var acts: int = int(w.get("acts", 0))
		var threat: bool = corp and acts > 0
		var p: Vector2 = _p(cx, cy, r1 + 36, a)
		var pa: Vector2 = _p(cx, cy, r1 + 74, a - 4.6)
		var pb: Vector2 = _p(cx, cy, r1 + 74, a + 4.6)
		s += "<path d=\"M%s,%s L%s,%s L%s,%s Z\" fill=\"%s\" stroke=\"%s\" stroke-width=\"3\" stroke-linejoin=\"round\"/>" % [f1(p.x), f1(p.y), f1(pa.x), f1(pa.y), f1(pb.x), f1(pb.y), wv["bad"] if threat else wv["paper"], wv["ink"]]
		var c2: Vector2 = _p(cx, cy, r1 + 60, a)
		s += "<circle cx=\"%s\" cy=\"%s\" r=\"4\" fill=\"%s\"/>" % [f1(c2.x), f1(c2.y), wv["ink"]]
		var side: float = 1.0 if cos(a * PI / 180.0) >= 0 else -1.0
		var top: bool = q == 0
		var at_top: Vector2 = BY_TOP if bool(m.get("quiet", false)) else OVER_TOP
		var lx: float = p.x + at_top.x if top else p.x + side * 58
		var ly: float = p.y + at_top.y if top else p.y + 36
		if bool(m.get("bare", false)):
			continue
		if not corp:
			s += tx(lx, ly, "×2", {"f": fonts["FSTEN"], "w": 900, "fs": 30, "c": wv["you"], "st": wv["ink"], "sw": 6})
		elif bool(m.get("quiet", false)):
			pass  # the needle's red is the threat
		elif acts == 0:
			s += tx(lx, ly, "JAMMED", {"f": fonts["FMONO"], "w": 700, "fs": 13, "c": wv["dim"], "ls": 1.5})
		else:
			s += "<rect x=\"%s\" y=\"%s\" width=\"92\" height=\"22\" rx=\"2\" fill=\"%s\"/>" % [f1(lx - 46), f1(ly - 15), wv["bad"]]
			s += tx(lx, ly + 1, "THREAT", {"f": fonts["FMONO"], "w": 700, "fs": 14, "c": "#fff", "ls": 2})
	return s


static func _wedge_at(m: Dictionary, idx: int) -> Dictionary:
	for w: Dictionary in m.get("wedges", []):
		if int(w["index"]) == idx:
			return w
	return {}


# ---------- stickers (wv1_lib.js statusWV / buffWV) ----------

## One status sticker (style slap = ours, print = corp).
static func status_sticker(x: float, y: float, k: String, n: Variant, style: String, seed: String, imm: bool, sc: float) -> String:
	if FwWheelKitSticker.handles(k) or (k == "VIRUS" and n != null and not imm):   # NF10: the kit's VIRUS sticker carries the purple icon
		var kr: FwRng8 = FwRng8.keyed("wv1st" + seed + k)
		var kt: float = (kr.next() - 0.5) * 12 if style == "slap" else 0.0
		var ks: String = FwWheelKitSticker.sticker(k, n, style, sc, kt)   # "<g transform="rotate(t) scale(sc)">...</g>": one group with the translate
		if ks == "":
			return ""
		var body: String = ks.substr(ks.find(">") + 1, ks.length() - ks.find(">") - 1 - 4)
		return "<g transform=\"translate(%s,%s) rotate(%s)%s\">%s</g>" % [f1(x), f1(y), fx(kt, 1), (" scale(%s)" % fx(sc, 3)) if sc != 1.0 else "", body]
	var g: Dictionary = glyphs()
	var wv: Dictionary = g["WV"]
	var fonts: Dictionary = g["FONTS"]
	var harm: bool = not imm and (g["HARM"] as Dictionary).has(k)
	var rr: FwRng8 = FwRng8.keyed("wv1st" + seed + k)
	var gly: String = String(g["SGLY"][k])
	var w: float = (70.0 if n != null else 46.0) * sc
	var h: float = 42.0 * sc
	var tilt: float = (rr.next() - 0.5) * 12 if style == "slap" else 0.0
	var ico_x: float = -w / 2 + 22 * sc if n != null else 0.0
	var isz: float = ((44.0 if k == "VIRUS" else 38.0) if style == "print" else (44.0 if k == "VIRUS" else (42.0 if k == "BLK" else 40.0))) * sc
	var icon := func(fill0: String, ink: String) -> String:
		var fill: String = ("#5d6b78" if style == "tape" else "#3d4650") if imm else fill0
		var o: String = glyph(gly, ico_x, 0, isz, fill, ink, style == "print")
		if imm:
			o += glyph("IMMUNE", ico_x, 0, 46 * sc, String(wv["corp"]) if style == "print" else "#00b8e6", "#fff", true)
		return o
	var cnt := func(col: String, f: String) -> String:
		if n == null:
			return ""
		return tx(w / 2 - 15 * sc, 12 * sc, str(int(n)), {"f": f if f != "" else fonts["FSTEN"], "w": 700 if f != "" else 900, "fs": (28.0 if f != "" else 34.0) * sc, "c": col})
	var s := ""
	if style == "print":
		s += "<rect x=\"%s\" y=\"%s\" width=\"%s\" height=\"%s\" rx=\"3\" fill=\"%s\" stroke=\"%s\" stroke-width=\"1.6\"/>" % [js(-w / 2), js(-h / 2), js(w), js(h), "#2a0b12" if harm else "#0a2430", wv["bad"] if harm else wv["corp"]]
		s += icon.call(_harm_icon("#ff8091" if harm else String(wv["corp"]), k, imm), "#000") + cnt.call("#ff8091" if harm else "#bff3ff", String(fonts["FMONO"]))
	else:
		var bd: float = 4 * sc
		s += "<g filter=\"url(#wvShadow)\"><rect x=\"%s\" y=\"%s\" width=\"%s\" height=\"%s\" rx=\"%s\" fill=\"%s\"/></g>" % [js(-w / 2 - bd), js(-h / 2 - bd), js(w + 2 * bd), js(h + 2 * bd), js(10 * sc), wv["paper"]]
		s += "<rect x=\"%s\" y=\"%s\" width=\"%s\" height=\"%s\" rx=\"%s\" fill=\"%s\" stroke=\"%s\" stroke-width=\"%s\"/>" % [js(-w / 2), js(-h / 2), js(w), js(h), js(7 * sc), "#120a0e" if harm else "#ffffff", wv["bad"] if harm else wv["corp"], js(3 * sc)]
		s += icon.call(_harm_icon("#fff" if harm else String(wv["corp"]), k, imm), "#000" if harm else String(wv["ink"])) + cnt.call("#fff" if harm else String(wv["ink"]), "")
	return "<g transform=\"translate(%s,%s) rotate(%s)\">%s</g>" % [f1(x), f1(y), fx(tilt, 1), s]


## NF10: the icon fill of a JAM / MARK sticker (not immune), `fallback` otherwise.
static func _harm_icon(fallback: String, k: String, imm: bool) -> String:
	if imm:
		return fallback
	return ICON_JAM if k == "JAM" else (ICON_MARK if k == "MARK" else fallback)


## One buff tag on the rim (a slap sticker for ours, a printed label for the corp; sig = the corp signature).
static func buff_tag(x: float, y: float, k: String, corp: bool, seed: String, sig: bool, k_size: float = 1.0) -> String:
	var g: Dictionary = glyphs()
	var wv: Dictionary = g["WV"]
	var rr: FwRng8 = FwRng8.keyed("wv1bf" + seed)
	var t: String = String((g["BUFFT"] as Dictionary).get(k, k))
	var w: float = (t.length() * 11 + 18) * k_size
	var h: float = 24 * k_size
	if corp:
		return "<g transform=\"translate(%s,%s)\"><rect x=\"%s\" y=\"%s\" width=\"%s\" height=\"%s\" rx=\"2\" fill=\"%s\" stroke=\"%s\" stroke-width=\"1.4\"/>%s</g>" % [
			f1(x), f1(y), js(-w / 2), js(-h / 2), js(w), js(h), "#2a0b12" if sig else "#0a2430", wv["bad"] if sig else wv["corp"],
			tx(0, 6 * k_size, t, {"f": g["FONTS"]["FMONO"], "w": 700, "fs": 14 * k_size, "c": "#ff8091" if sig else wv["corp"]})]
	var c: String = String((g["BUFFC"] as Dictionary).get(k, wv["you"]))
	var r: float = (rr.next() - 0.5) * 14
	return "<g transform=\"translate(%s,%s) rotate(%s)\"><g filter=\"url(#wvShadow)\"><rect x=\"%s\" y=\"%s\" width=\"%s\" height=\"%s\" rx=\"8\" fill=\"%s\"/></g><rect x=\"%s\" y=\"%s\" width=\"%s\" height=\"%s\" rx=\"5\" fill=\"%s\"/>%s</g>" % [
		f1(x), f1(y), fx(r, 1), js(-w / 2 - 3), js(-h / 2 - 3), js(w + 6), js(h + 6), wv["paper"], js(-w / 2), js(-h / 2), js(w), js(h), c,
		tx(0, 7 * k_size, t, {"f": "\"Anton\",sans-serif", "w": 400, "fs": 19 * k_size, "c": wv["ink"], "ls": 0.5})]


# ---------- glyphs ----------

## A card-system pictogram (glyphWV) at (x, y), size sz, in `fill` with the ink outline (no_out: none).
static func glyph(name: String, x: float, y: float, sz: float, fill: String, ink: String, no_out: bool) -> String:
	var g: Dictionary = glyphs()
	var p: Variant = (g["pic"] as Dictionary).get(name)
	if p == null:
		return ""
	var body: String
	if (p as Dictionary).has("raw"):
		var raw: String = String(p["raw_solid"] if fill == ink else p["raw"])
		body = _fff(raw, fill).replace(String(g["INK9"]), ink)
	else:
		var wv: String = String(p["w"])
		body = ("" if no_out else ol13(wv, ink)) + _fff(wv, fill)
		if p.get("k") != null:
			body += String(p["k"]).replace(String(g["INK9"]), ink)
	return "<g transform=\"translate(%s,%s) scale(%s)\">%s</g>" % [f1(x), f1(y), fx(sz / 100.0, 3), body]


## The type icon (catWV).
static func cat_icon(t: String, x: float, y: float, sz: float, fill: String, ink: String, no_out: bool) -> String:
	var w: String = String(glyphs()["icon"][t])
	return "<g transform=\"translate(%s,%s) scale(%s)\">%s%s</g>" % [f1(x), f1(y), fx(sz / 100.0, 3), "" if no_out else ol13(w, ink), _fff(w, fill)]


## The FW10 outline of a white-only fragment (ol13).
static func ol13(w: String, ink: String) -> String:
	_ensure_re()
	var ow: float = float(glyphs()["OW10"])
	var s: String = _re_olfill.sub(w, "fill=\"%s\" stroke=\"%s\" stroke-width=\"%s\" stroke-linejoin=\"round\"" % [ink, ink, js(ow)], true)
	var out := ""
	var at: int = 0
	for mm in _re_olstroke.search_all(s):
		out += s.substr(at, mm.get_start() - at) + "stroke=\"%s\" stroke-width=\"%s\"" % [ink, js(float(mm.get_string(1)) + ow)]
		at = mm.get_end()
	return out + s.substr(at)


## The spray stencil filter group (spray14): the filter index is a hash of the key.
static func spray14(key: String, s: String) -> String:
	var h: int = 7
	for i in key.length():
		h = (h * 31 + key.unicode_at(i)) & 0xFFFFFFFF
	return "<g filter=\"url(#f14_sp%d)\">%s</g>" % [h % 3, s]


# ---------- printed text and pen ----------

## The generator's printed text element (tx).
static func tx(x: float, y: float, t: String, o: Dictionary) -> String:
	var s: String = "<text x=\"%s\" y=\"%s\" text-anchor=\"%s\" font-family=\"%s\" font-weight=\"%s\" font-size=\"%s\" fill=\"%s\"" % [
		f1(x), f1(y), o.get("anc", "middle"), String(o.get("f", glyphs()["FONTS"]["FUI"])).replace("\"", "&quot;"), js(float(o.get("w", 800))), js(float(o.get("fs", 16))), o.get("c", "#fff")]
	if o.has("ls"):
		s += " letter-spacing=\"%s\"" % js(float(o["ls"]))
	if o.has("st"):
		s += " stroke=\"%s\" stroke-width=\"%s\" paint-order=\"stroke\" stroke-linejoin=\"round\"" % [o["st"], js(float(o.get("sw", 3)))]
	if o.has("rot"):
		s += " transform=\"rotate(%s %s %s)\"" % [js(float(o["rot"])), f1(x), f1(y)]
	if o.has("op"):
		s += " opacity=\"%s\"" % js(float(o["op"]))
	return s + ">%s</text>" % t


## A grease-pen stroke (penD).
static func pen_d(d: String, col: String, w: float, dash: String = "", op: float = 0.95) -> String:
	return "<path d=\"%s\" fill=\"none\" stroke=\"%s\" stroke-width=\"%s\" stroke-linecap=\"round\" stroke-linejoin=\"round\"%s opacity=\"%s\"/>" % [
		d, col, js(w), (" stroke-dasharray=\"%s\"" % dash) if dash != "" else "", js(op)]


static func _loop(cx: float, cy: float, rx: float, ry: float, rr: FwRng8) -> String:
	var d := ""
	var n: int = 30
	var st: float = rr.next() * 6.28
	for k in n + 1:
		var t: float = st + float(k) / n * 6.28 * 1.15
		var j: float = 1 + (rr.next() - 0.5) * 0.08 + float(k) / n * 0.1
		d += ("L" if k > 0 else "M") + f1(cx + cos(t) * rx * j) + "," + f1(cy + sin(t) * ry * j)
	return d


static func _blob(x: float, y: float, r: float, rr: FwRng8, n: int) -> String:
	var d := ""
	for k in n + 1:
		var t: float = float(k) / n * 6.2832
		var q: float = rr.next()
		var radius: float = r * (1.18 + rr.next() * 0.25 if q < 0.12 else 0.95 + rr.next() * 0.08)
		d += ("L" if k > 0 else "M") + f1(x + cos(t) * radius) + "," + f1(y + sin(t) * radius)
	return d + "Z"


static func _splat(x: float, y: float, rad: float, hues: Array, rr: FwRng8, n: int) -> String:
	var s := ""
	for k in n:
		var t: float = rr.next() * 6.283
		var d: float = rad * (0.3 + rr.next() * rr.next() * 1.4)
		var r: float = 0.8 + rr.next() * rr.next() * 5
		s += "<circle cx=\"%s\" cy=\"%s\" r=\"%s\" fill=\"%s\" opacity=\"%s\"/>" % [f1(x + cos(t) * d), f1(y + sin(t) * d), f1(r), hues[int(floor(rr.next() * 4))], fx(0.6 + rr.next() * 0.4, 2)]
	return s


# ---------- geometry and number format ----------

static func _p(cx: float, cy: float, r: float, deg: float) -> Vector2:
	var q: float = deg * PI / 180.0
	return Vector2(cx + r * cos(q), cy + r * sin(q))


static func _sector(cx: float, cy: float, a0: float, a1: float, r0: float, r1: float) -> String:
	var p0: Vector2 = _p(cx, cy, r1, a0)
	var p1: Vector2 = _p(cx, cy, r1, a1)
	var p2: Vector2 = _p(cx, cy, r0, a1)
	var p3: Vector2 = _p(cx, cy, r0, a0)
	return "M%s,%s A%s,%s 0 0 1 %s,%s L%s,%s A%s,%s 0 0 0 %s,%s Z" % [f1(p0.x), f1(p0.y), js(r1), js(r1), f1(p1.x), f1(p1.y), f1(p2.x), f1(p2.y), js(r0), js(r0), f1(p3.x), f1(p3.y)]


## JavaScript toFixed(1).
static func f1(v: float) -> String:
	return fx(v, 1)


## JavaScript toFixed(n): printf rounding, except an exact binary tie, which toFixed rounds away from zero (printf: to even).
static func fx(v: float, n: int) -> String:
	var k: float = pow(10.0, n)
	var a: float = absf(v) * k
	if a - floorf(a) == 0.5:
		v = signf(v) * (floorf(a) + 1.0) / k
	return ("%." + str(n) + "f") % v


## JavaScript's default number to string for the values the generator prints raw (integers without ".0").
static func js(v: float) -> String:
	if v == floorf(v) and absf(v) < 1e15:
		return str(int(v))
	return str(v)


static func _fff(s: String, fill: String) -> String:
	_ensure_re()
	return _re_fff.sub(s, fill, true)


static func _ensure_re() -> void:
	if _re_fff != null:
		return
	_re_fff = RegEx.create_from_string("(?i)#fff\\b")
	_re_olfill = RegEx.create_from_string("fill=\"#fff\"")
	_re_olstroke = RegEx.create_from_string("stroke=\"#fff\" stroke-width=\"([\\d.]+)\"")
