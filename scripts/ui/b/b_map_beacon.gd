class_name BMapBeacon
extends RefCounted
## Critic r1 city / C3 "Beacon city" (D:/rc_tmp/critic/alts/city/alt_C3.png, ALTS.md C3 3): one site of the Campaign B
## map as a beacon on its real building, built on the site marker kit (SiteMarker: the spec words, the ring's radius
## and width, the tier pips' geometry; SiteMarkerLayout: the label declutter). Three looks on the ground:
##   locked   no beam, a dim dashed hollow ring, a small marker (the kit's not-yet size);
##   open     an orange beam (its height grows with the tier), a solid ring and an outer pulse ring, an orange core;
##   claimed  a filled lime hex plate with a short thick beam.
## Our HQ is a pink hex plate with the heart; the Corp HQ red double rings; a taken site its ring in corp red. Under each
## beacon a chip "A2 . T2" with the tier pips. Static painters on the map's site layer plus pure geometry the tests read;
## BMapView passes every value in (Call Down) and nothing here reads or changes game state. Tokens: BMapLook BEACON_*.

## Our HQ's id on the map (BMapView's "_home").
const HOME := "_home"
## States (BCampaignSession.site_state words).
const ST_LOCKED := "locked"
const ST_OPEN := "open"
const ST_CLAIMED := "claimed"
const ST_TAKEN := "taken"


## The kit marker spec of a beacon (SiteMarker words): our HQ is CORE, the Corp HQ (no kind) the CENTRAL SERVER; open is
## selectable (AV_NEXT), claimed is ours, the rest not yet. Pure.
static func spec(state: String, tier: int, kind: String, home: bool) -> Dictionary:
	var k: String = SiteMarker.KIND_CORE if home else (SiteMarker.KIND_CENTRAL_SERVER if kind == "" else SiteMarker.KIND_SITE)
	var st: String = SiteMarker.ST_CORPORATE
	if home or state == ST_CLAIMED:
		st = SiteMarker.ST_CLAIMED
	elif state == ST_TAKEN:
		st = SiteMarker.ST_TAKEN
	var av: String = SiteMarker.AV_NOT_YET
	if st == SiteMarker.ST_CLAIMED:
		av = SiteMarker.AV_YOURS
	elif state == ST_OPEN:
		av = SiteMarker.AV_NEXT
	return {"kind": k, "status": st, "avail": av, "tier": tier, "exploit": 0, "corp": &"", "pinned": true, "won": st == SiteMarker.ST_CLAIMED}


## The ground ring's radii (px): the kit ring's radius, squashed to the map's ground.
static func ring_radii(sp: Dictionary) -> Vector2:
	var r: float = SiteMarker.ring_radius(sp) * BMapLook.BEACON_RING_K
	return Vector2(r, r * BMapLook.BEACON_SQUASH)


## The beam's height (px) over the ground point: open grows with the tier, claimed and our HQ short, locked none.
static func beam_h(state: String, tier: int, home: bool, corp: bool) -> float:
	if home or state == ST_CLAIMED:
		return BMapLook.BEACON_SHORT_BEAM
	if corp:
		return BMapLook.BEACON_BEAM_BASE + BMapLook.BEACON_BEAM_PER_TIER * float(tier)
	if state == ST_OPEN:
		return BMapLook.BEACON_BEAM_BASE + BMapLook.BEACON_BEAM_PER_TIER * float(maxi(0, tier - 1))
	return 0.0


## The beacon's ink: open orange, claimed lime, our HQ pink, taken and the Corp HQ corp red, locked dim.
static func ink(state: String, home: bool, corp: bool) -> Color:
	if home:
		return BMapLook.HOME
	if corp or state == ST_TAKEN:
		return Palette.HARM
	return BMapLook.state_color(state)


## The chip's words under a beacon ("A2 . T2"; our HQ "HQ . 20/20"; the Corp HQ "CORP HQ . T4").
static func chip_words(id: String, tier: int, home: bool, corp: bool, hq_hp: int, hq_max: int) -> String:
	if home:
		return "HQ . %d/%d" % [hq_hp, hq_max]
	if corp:
		return "CORP HQ . T%d" % tier
	return "%s . T%d" % [id, tier]


## The chip's size (px) for `words` (its text at the chip px, padding, and room for the tier pips).
static func chip_size(words: String, pips: int) -> Vector2:
	var f: Font = Palette.display()
	var px: int = UiTheme.font_px(BMapLook.BEACON_CHIP_PX)
	var w: float = f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + BMapLook.BEACON_CHIP_PAD.x * 2.0
	if pips > 0:
		w += BMapLook.BEACON_PIP_GAP + float(pips) * (SiteMarker.PIP_S + SiteMarker.PIP_GAP)
	return Vector2(w, f.get_height(px) + BMapLook.BEACON_CHIP_PAD.y * 2.0)


## The chip's default rect: centred under the ground ring, `BEACON_CHIP_GAP` below it.
static func chip_rect(g: Vector2, sp: Dictionary, sz: Vector2) -> Rect2:
	var rr: Vector2 = ring_radii(sp)
	return Rect2(Vector2(g.x - sz.x * 0.5, g.y + rr.y + BMapLook.BEACON_CHIP_GAP), sz)


## The rect a pointer picks the beacon by (px): the ground ring grown by the pick pad, and the beam's foot.
static func hit_rect(g: Vector2, sp: Dictionary) -> Rect2:
	var rr: Vector2 = ring_radii(sp) + Vector2.ONE * BMapLook.BEACON_PICK_PAD
	return Rect2(g - Vector2(rr.x, rr.y + BMapLook.BEACON_PICK_LIFT), Vector2(rr.x * 2.0, rr.y * 2.0 + BMapLook.BEACON_PICK_LIFT))


## The grade's lit spots (UV of the view `vs`): every site's and our HQ's ground point in id order, then each shown raid
## stop's anchor (`off` = the site layer's offset); at most BMapLook.GRADE_SPOTS, sites first, so no site (a raid entry
## among them) is ever left in the dark. Pure.
static func grade_spots(anchors: Dictionary, stops: Array, off: Vector2, vs: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var ids: Array = anchors.keys()
	IdSort.sort_ids(ids)
	for id in ids:
		pts.append(((anchors[id] as Vector2) + off) / vs)
	for st in stops:
		if bool(st.get("on", false)):
			pts.append(((st["anchor"] as Vector2) + off) / vs)
	if pts.size() > BMapLook.GRADE_SPOTS:
		pts.resize(BMapLook.GRADE_SPOTS)
	return pts


## Critic r2 (city_03): the band along wax curve `curve` (screen px) as one box per segment grown by `half`, moved into
## the site layer by `off`. Pure: the tests read it.
static func arrow_band(curve: PackedVector2Array, half: float, off: Vector2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for i in range(1, curve.size()):
		out.append(Rect2(curve[i - 1] - off, Vector2.ZERO).expand(curve[i] - off).grow(half))
	return out


## Draws beacon `b` on `ci`: {g (ground px), state, tier, home, corp, hot}. The ground mark first, then the beam.
static func draw(ci: CanvasItem, b: Dictionary) -> void:
	var g: Vector2 = b["g"]
	var state: String = String(b["state"])
	var tier: int = int(b["tier"])
	var home: bool = bool(b["home"])
	var corp: bool = bool(b["corp"])
	var hot: bool = bool(b.get("hot", false))
	var sp: Dictionary = spec(state, tier, "" if corp else "site", home)
	var col: Color = ink(state, home, corp)
	var rr: Vector2 = ring_radii(sp) * (BMapLook.BEACON_HOT_K if hot else 1.0)
	var w: float = SiteMarker.ring_width(sp) * BMapLook.BEACON_LINE_K * (BMapLook.BEACON_HOT_K if hot else 1.0)
	if home or state == ST_CLAIMED:
		_hex_plate(ci, g, rr, col)
	elif corp:
		_ellipse(ci, g, rr, col, w)
		_ellipse(ci, g, rr * BMapLook.BEACON_CORP_OUTER, col, w)
	elif state == ST_OPEN or state == ST_TAKEN:
		_ellipse(ci, g, rr + Vector2.ONE * BMapLook.BEACON_PULSE_GAP, Color(col, BMapLook.BEACON_PULSE_ALPHA), w * 0.5)
		_ellipse(ci, g, rr, col, w)
		if state == ST_OPEN:
			ci.draw_circle(g, BMapLook.BEACON_CORE_R, col)
	else:
		_dashed_ellipse(ci, g, rr, Color(col, BMapLook.BEACON_LOCKED_ALPHA), w)
	var h: float = beam_h(state, tier, home, corp) * (BMapLook.BEACON_HOT_K if hot else 1.0)
	if h > 0.0:
		var bw: float = BMapLook.BEACON_BEAM_W_SHORT if (home or state == ST_CLAIMED) else BMapLook.BEACON_BEAM_W
		_beam(ci, g, h, bw, col, hot)
	if home:
		_heart(ci, g - Vector2(0.0, h + BMapLook.BEACON_HEART_R), BMapLook.BEACON_HEART_R, col)


## Draws the chip of beacon `b` in rect `r`: navy glass, the beacon's ink edge, the words, then the kit's tier pips.
static func draw_chip(ci: CanvasItem, b: Dictionary, r: Rect2) -> void:
	var col: Color = ink(String(b["state"]), bool(b["home"]), bool(b["corp"]))
	var locked: bool = String(b["state"]) == ST_LOCKED and not bool(b["home"]) and not bool(b["corp"])
	ci.draw_rect(r, BMapLook.GLASS)
	ci.draw_rect(r, Color(col, BMapLook.BEACON_LOCKED_ALPHA) if locked else col, false, BMapLook.EDGE_PX * (BMapLook.BEACON_HOT_K if bool(b.get("hot", false)) else 1.0))
	var f: Font = Palette.display()
	var px: int = UiTheme.font_px(BMapLook.BEACON_CHIP_PX)
	var words: String = String(b["words"])
	var tx: float = r.position.x + BMapLook.BEACON_CHIP_PAD.x
	ci.draw_string(f, Vector2(tx, r.position.y + BMapLook.BEACON_CHIP_PAD.y + f.get_ascent(px)), words, HORIZONTAL_ALIGNMENT_LEFT, -1, px,
		Palette.TEXT_MID if locked else Palette.TEXT_HI)
	var n: int = int(b.get("pips", 0))
	var x: float = tx + f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + BMapLook.BEACON_PIP_GAP
	var y: float = r.get_center().y - SiteMarker.PIP_S * 0.5
	for i in n:
		ci.draw_rect(Rect2(Vector2(x, y), Vector2.ONE * SiteMarker.PIP_S), Color(col, BMapLook.BEACON_LOCKED_ALPHA) if locked else col)
		x += SiteMarker.PIP_S + SiteMarker.PIP_GAP


static func _ellipse_pts(g: Vector2, rr: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in BMapLook.BEACON_ARC_POINTS + 1:
		var a: float = TAU * float(i) / float(BMapLook.BEACON_ARC_POINTS)
		pts.append(g + Vector2(cos(a) * rr.x, sin(a) * rr.y))
	return pts


static func _ellipse(ci: CanvasItem, g: Vector2, rr: Vector2, col: Color, w: float) -> void:
	ci.draw_polyline(_ellipse_pts(g, rr), Palette.INK, w + BMapLook.BEACON_BACK_W, true)
	ci.draw_polyline(_ellipse_pts(g, rr), col, w, true)


static func _dashed_ellipse(ci: CanvasItem, g: Vector2, rr: Vector2, col: Color, w: float) -> void:
	var pts: PackedVector2Array = _ellipse_pts(g, rr)
	for i in pts.size() - 1:
		if i % 2 == 0:
			ci.draw_line(pts[i], pts[i + 1], col, w, true)


## A flat hexagon on the ground (squashed like the rings), filled in `col` with an ink rim and a darker lip under it.
static func _hex_plate(ci: CanvasItem, g: Vector2, rr: Vector2, col: Color) -> void:
	var top := PackedVector2Array()
	var lip := PackedVector2Array()
	for i in 6:
		var a: float = TAU * float(i) / 6.0
		top.append(g + Vector2(cos(a) * rr.x, sin(a) * rr.y))
		lip.append(g + Vector2(cos(a) * rr.x, sin(a) * rr.y + BMapLook.BEACON_HEX_LIP))
	ci.draw_colored_polygon(lip, col.darkened(BMapLook.BEACON_LIP_DARK))
	ci.draw_colored_polygon(top, col)
	var loop: PackedVector2Array = top.duplicate()
	loop.append(top[0])
	ci.draw_polyline(loop, Palette.INK, BMapLook.BEACON_BACK_W * 0.5, true)


## A light column from the ground point up `h` px: the ink fading to nothing at its top, a white core (hot: brighter).
static func _beam(ci: CanvasItem, g: Vector2, h: float, w: float, col: Color, hot: bool) -> void:
	var top: Vector2 = g - Vector2(0.0, h)
	var quad := PackedVector2Array([g - Vector2(w * 0.5, 0.0), g + Vector2(w * 0.5, 0.0), top + Vector2(w * 0.5, 0.0), top - Vector2(w * 0.5, 0.0)])
	ci.draw_polygon(quad, PackedColorArray([Color(col, BMapLook.BEACON_BEAM_ALPHA), Color(col, BMapLook.BEACON_BEAM_ALPHA), Color(col, 0.0), Color(col, 0.0)]))
	var cw: float = BMapLook.BEACON_CORE_W * (BMapLook.BEACON_HOT_K if hot else 1.0)
	var core := PackedVector2Array([g - Vector2(cw * 0.5, 0.0), g + Vector2(cw * 0.5, 0.0), top + Vector2(cw * 0.5, 0.0), top - Vector2(cw * 0.5, 0.0)])
	var ca: float = 1.0 if hot else BMapLook.BEACON_CORE_ALPHA
	ci.draw_polygon(core, PackedColorArray([Color(Palette.TEXT_HI, ca), Color(Palette.TEXT_HI, ca), Color(Palette.TEXT_HI, 0.0), Color(Palette.TEXT_HI, 0.0)]))


## Our HQ's heart over its plate (two lobes and a point), in `col` with an ink rim.
static func _heart(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in BMapLook.BEACON_ARC_POINTS:
		var t: float = TAU * float(i) / float(BMapLook.BEACON_ARC_POINTS)
		var x: float = 16.0 * pow(sin(t), 3)
		var y: float = 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
		pts.append(c + Vector2(x, -y) * (r / 16.0))
	ci.draw_colored_polygon(pts, col)
	var loop: PackedVector2Array = pts.duplicate()
	loop.append(pts[0])
	ci.draw_polyline(loop, Palette.INK, BMapLook.BEACON_BACK_W * 0.5, true)
