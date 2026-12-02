class_name RaidWorkOrderLook
extends Control
## INCOMING in the raid look (set 7, designer ruling 3): the intercepted corp work order, the one corp document kept
## as a document. At rest it is folded to a corner under the glass: the corp seal, `ROUND n · units`, the next round's
## units as small printed v4 icons with counts, a dog-ear, the edge of the red stamp, the unfold chevron and the Tab
## key. While Tab is held (`open`, a view selection) it unfolds over the shop: letterhead, WORK ORDER, TARGET with its
## redaction, one head per round (`ROUND n · units`, done ones struck) with each route's units, AUTHORIZED and the
## INTERCEPTED stamp. Drawn over the `WorkOrder` seam (BRaidWorkOrder keeps the rows); what to show is
## RaidLookMarks'. View only.

const NODE_NAME := "WorkOrderLook"
## The order's seal is the corp's initial in a ring; the redaction bar covers this share of the target line.
const REDACT_SHARE := 0.42
## The unfold chevron's half width and drop (share of the Tab key's box).
const CHEVRON := Vector2(0.35, 0.22)
## The signature squiggle: points and their wobble (share of a line).
const SIGN_POINTS := 9
const SIGN_WOBBLE := 0.18

var look: RaidLook = RaidLook.shared()
## The raid's corp (S8e seam: BRaidView.raid_corp, set by the skin; "" = the look's default unit_corp).
var corp: String = ""
var k: RaidContent = null
## The waves as rows (BRaidWorkOrder.rows_of) and the round now (0 = the briefing).
var rows: Array = []
var round_now: int = 0
var target: String = ""
## RV1: the raid's config for the unit legend's numbers (null = no legend).
var lv: BRaidConfigData = null
## Unfolded (Tab held).
var open: bool = false:
	set(v):
		open = v
		z_index = look.open_z if v else 0
		queue_redraw()


func _ready() -> void:
	name = NODE_NAME
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## The folded corner's paper (local px).
func corner_rect() -> Rect2:
	var sz: Vector2 = look.corner_size
	var cn: Dictionary = RaidLookMarks.corner(rows, round_now)
	if int(cn.get("next_round", 0)) > 0:
		var lay: Dictionary = unit_rows(look, cn["next"], _corner_units_w())
		sz.y += unit_row_h(lay) * maxi(0, int(lay["rows"]) - 1)
	return Rect2(Vector2(size.x - sz.x - look.doc_pad, look.doc_pad), sz)


## The width the corner's units row has (from after the round coin to the dog-ear).
func _corner_units_w() -> float:
	return look.corner_size.x - look.doc_pad - look.number_px * 1.5 - look.dog_ear_px


## The width a lane's units have in the unfolded document.
func _doc_units_w() -> float:
	return look.doc_width - look.doc_pad * 3.0 - look.number_px * 1.4


## The unfolded document's paper (local px).
func doc_rect() -> Rect2:
	var lines: int = 4
	for r in RaidLookMarks.doc_rows(rows, round_now):
		lines += 1
		for ln in r["lanes"]:
			lines += maxi(1, int(unit_rows(look, ln["kinds"], _doc_units_w())["rows"]))
	var h: float = look.title_px * 2.0 + look.doc_pad * 3.0 + look.doc_line * lines + look.legend_line * RaidLegend.line_count(rows, lv)
	var top: float = look.doc_pad
	if is_inside_tree():  # RV1: the unfolded order stays on the screen (the legend makes it tall): lifted off the bottom edge, never above the top
		var vp: float = get_viewport_rect().size.y
		top = maxf(look.doc_pad - global_position.y, minf(top, vp - look.doc_pad - h - global_position.y))
	return Rect2(Vector2(size.x - look.doc_width - look.doc_pad, top), Vector2(look.doc_width, h))


func _draw() -> void:
	if open:
		_draw_doc()
	else:
		_draw_corner()


func _paper(r: Rect2, ear: float) -> void:
	var c: Vector2 = r.get_center()
	draw_set_transform(c, deg_to_rad(look.paper_tilt_deg), Vector2.ONE)
	var q := Rect2(r.position - c, r.size)
	var pts := PackedVector2Array([q.position, Vector2(q.end.x, q.position.y), Vector2(q.end.x, q.end.y - ear),
		Vector2(q.end.x - ear, q.end.y), Vector2(q.position.x, q.end.y)])
	var sh := PackedVector2Array()
	for p in pts:
		sh.append(p + DefaceDraw.SHADOW_OFFSET)
	draw_colored_polygon(sh, Color(Palette.CLEAR, DefaceDraw.SHADOW_ALPHA))
	draw_colored_polygon(pts, look.paper)
	if ear > 0.0:
		draw_colored_polygon(PackedVector2Array([Vector2(q.end.x, q.end.y - ear), Vector2(q.end.x - ear, q.end.y - ear),
			Vector2(q.end.x - ear, q.end.y)]), look.paper_shade)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _text(f: Font, at: Vector2, t: String, px: int, col: Color) -> float:
	draw_string(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
	return f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


func _seal(c: Vector2) -> void:
	draw_arc(c, look.seal_px, 0.0, TAU, 32, look.seal, 2.0, true)
	draw_arc(c, look.seal_px * 0.8, 0.0, TAU, 32, look.seal, 1.0, true)
	var f: Font = Palette.display()
	var t: String = tr(look_corp()).left(1)
	var w: float = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, look.head_px).x
	draw_string(f, c + Vector2(-w * 0.5, f.get_ascent(look.head_px) * 0.5 - 1.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, look.head_px, look.seal)


## The corp whose order this is (its word for the letterhead).
func look_corp() -> String:
	return corp_id().to_upper()


## Critic r1 / build (the "+n" read as a forecast): how units [{k, n}] are laid in `width` px. Every kind is its icon
## and "xN" (never summed into an overflow chip): at full size when the row holds them all, else shrunk in
## `order_units_scale_step` steps down to `order_units_min_scale`, and at that size wrapped onto more rows.
## Returns {scale, rows, items: [{k, n, dx, row}]} (dx from the row's start). Pure: the tests read it.
static func unit_rows(p_look: RaidLook, units: Array, width: float) -> Dictionary:
	var f: Font = Palette.mono()
	var sc: float = 1.0
	while true:
		var fits: bool = _units_width(p_look, f, units, sc) <= width
		if fits or sc <= p_look.order_units_min_scale:
			break
		sc = maxf(p_look.order_units_min_scale, sc - p_look.order_units_scale_step)
	var items: Array[Dictionary] = []
	var row: int = 0
	var dx: float = 0.0
	for u in units:
		var w: float = _unit_w(p_look, f, u, sc)
		if dx > 0.0 and dx + w > width:
			row += 1
			dx = 0.0
		items.append({"k": String(u["k"]), "n": int(u["n"]), "dx": dx, "row": row})
		dx += w
	return {"scale": sc, "rows": row + 1 if not units.is_empty() else 0, "items": items}


static func _unit_w(p_look: RaidLook, f: Font, u: Dictionary, sc: float) -> float:
	var px: int = maxi(1, roundi(p_look.doc_px * sc))
	return p_look.glyph_small_px * 0.4 * sc * 2.4 + f.get_string_size("x%d" % int(u["n"]), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x \
		+ p_look.doc_pad * 0.6 * sc


static func _units_width(p_look: RaidLook, f: Font, units: Array, sc: float) -> float:
	var w: float = 0.0
	for u in units:
		w += _unit_w(p_look, f, u, sc)
	return w


## The height (px) one more row of units takes at layout `lay`'s scale.
func unit_row_h(lay: Dictionary) -> float:
	return look.doc_line * float(lay["scale"])


## Units [{k, n}] as small printed v4 icons with x counts from `x` on baseline `y` within `limit_x` (unit_rows: every kind
## shown, shrunk or wrapped onto rows under the first). Returns the rows used.
func _units(units: Array, x: float, y: float, limit_x: float) -> int:
	var f: Font = Palette.mono()
	var lay: Dictionary = unit_rows(look, units, maxf(1.0, limit_x - x))
	var sc: float = float(lay["scale"])
	var r: float = look.glyph_small_px * 0.4 * sc
	var px: int = maxi(1, roundi(look.doc_px * sc))
	for it in lay["items"]:
		var at := Vector2(x + float(it["dx"]), y + unit_row_h(lay) * int(it["row"]))
		RaidVehicle.draw(self, Vector2(at.x + r, at.y - px * 0.35), r, RaidLookMarks.unit_type(look, String(it["k"])), StringName(corp_id()))
		_text(f, Vector2(at.x + r * 2.4, at.y), "x%d" % int(it["n"]), px, look.paper_ink)
	return int(lay["rows"])


func _draw_corner() -> void:
	var r: Rect2 = corner_rect()
	_paper(r, look.dog_ear_px)
	# The edge of the red stamp, top right.
	var s0: Vector2 = Vector2(r.end.x - look.doc_pad * 2.5, r.position.y + look.doc_pad * 0.6)
	draw_polyline(PackedVector2Array([s0, Vector2(r.end.x - look.doc_pad * 0.6, s0.y), Vector2(r.end.x - look.doc_pad * 0.6, s0.y + look.doc_pad * 1.6)]),
		look.stamp_red, 3.0, true)
	var cn: Dictionary = RaidLookMarks.corner(rows, round_now)
	var sc := Vector2(r.position.x + look.doc_pad + look.seal_px, r.position.y + look.doc_pad + look.seal_px)
	_seal(sc)
	var fd: Font = Palette.display()
	var x0: float = sc.x + look.seal_px + look.doc_pad * 0.6
	var base: float = sc.y + fd.get_ascent(look.head_px) * 0.4
	var w: float = _text(fd, Vector2(x0, base), tr("ROUND %d · %d") % [int(cn["round"]), int(cn["units"])], look.head_px, look.paper_ink)
	draw_line(Vector2(x0, base + 4.0), Vector2(x0 + w, base + 4.0), look.seal, 2.0)
	# The next round, printed small.
	var y: float = r.position.y + look.corner_size.y - look.doc_pad * 0.8
	if int(cn["next_round"]) > 0:
		var nc := Vector2(r.position.x + look.doc_pad + look.number_px * 0.5, y - look.doc_px * 0.35)
		draw_circle(nc, look.number_px * 0.62, look.paper_ink)
		var t: String = str(int(cn["next_round"]))
		var tw: float = fd.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, look.number_px).x
		draw_string(fd, nc + Vector2(-tw * 0.5, fd.get_ascent(look.number_px) * 0.4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, look.number_px, look.paper)
		_units(cn["next"], nc.x + look.number_px, y, nc.x + look.number_px + _corner_units_w())
	# The unfold chevron and the Tab key under the corner.
	var key_c := Vector2(r.end.x - look.glyph_px, r.end.y + look.glyph_px * 0.9)
	var kr := Rect2(key_c - Vector2(look.glyph_px, look.glyph_px * 0.62), Vector2(look.glyph_px * 2.0, look.glyph_px * 1.24))
	draw_rect(kr, look.glass)
	draw_rect(kr, look.glass_edge, false, look.glass_edge_px)
	RaidGlyphs.draw(self, look, look.glyph_tab, key_c, look.glyph_small_px, look.glyph_fill)
	var ch := Vector2(kr.position.x - look.glyph_px * 0.8, key_c.y)
	var cw: Vector2 = CHEVRON * look.glyph_px
	draw_polyline(PackedVector2Array([ch + Vector2(-cw.x, -cw.y), ch + Vector2(0, cw.y), ch + Vector2(cw.x, -cw.y)]), look.glass_edge, 2.0, true)


func _draw_doc() -> void:
	var r: Rect2 = doc_rect()
	_paper(r, 0.0)
	var fd: Font = Palette.display()
	var fm: Font = Palette.mono()
	# Fold creases (it was folded to the corner).
	for i in [1, 2]:
		var yy: float = r.position.y + r.size.y * i / 3.0
		draw_line(Vector2(r.position.x, yy), Vector2(r.end.x, yy), look.paper_shade, 1.0)
	var x: float = r.position.x + look.doc_pad
	var sc := Vector2(x + look.seal_px, r.position.y + look.doc_pad + look.seal_px)
	_seal(sc)
	var y: float = sc.y + fd.get_ascent(look.title_px) * 0.4
	_text(fd, Vector2(sc.x + look.seal_px + look.doc_pad * 0.6, y), tr(look_corp()), look.title_px, look.seal)
	y = sc.y + look.seal_px + look.doc_pad * 0.6
	draw_line(Vector2(x, y), Vector2(r.end.x - look.doc_pad, y), look.seal, 2.0)
	y += look.doc_line
	_text(fd, Vector2(x, y), tr("WORK ORDER"), look.head_px, look.paper_ink)
	y += look.doc_line
	var tw: float = _text(fm, Vector2(x, y), tr("TARGET") + "  " + target, look.doc_px, look.paper_ink)
	var bar_w: float = (r.size.x - look.doc_pad * 3.0 - tw) * REDACT_SHARE
	if bar_w > 0.0:
		draw_rect(Rect2(Vector2(x + tw + look.doc_pad, y - look.doc_px * 0.75), Vector2(bar_w, look.doc_px * 0.9)), look.paper_ink)
	y += look.doc_line
	for row in RaidLookMarks.doc_rows(rows, round_now):
		var head: String = tr("ROUND %d · %d") % [int(row["round"]), int(row["units"])]
		if String(row["state"]) == RaidLookMarks.ROW_NOW:
			draw_rect(Rect2(Vector2(x - 4.0, y - look.number_px * 0.9), Vector2(r.size.x - look.doc_pad * 1.5, look.doc_line)),
				Color(look.paper_shade, 0.9))
		var hw: float = _text(fd, Vector2(x, y), head, look.number_px, look.paper_ink)
		if String(row["state"]) == RaidLookMarks.ROW_DONE:
			draw_line(Vector2(x, y - look.number_px * 0.35), Vector2(x + hw, y - look.number_px * 0.35), look.stamp_red, 2.0)
		y += look.doc_line
		for ln in row["lanes"]:
			var lc := Vector2(x + look.doc_pad + look.number_px * 0.4, y - look.doc_px * 0.35)
			draw_arc(lc, look.number_px * 0.6, 0.0, TAU, 24, look.stamp_red, 2.0, true)
			var lw: float = fd.get_string_size(String(ln["lane"]), HORIZONTAL_ALIGNMENT_LEFT, -1, look.number_px).x
			draw_string(fd, lc + Vector2(-lw * 0.5, fd.get_ascent(look.number_px) * 0.4), String(ln["lane"]), HORIZONTAL_ALIGNMENT_LEFT, -1,
				look.number_px, look.stamp_red)
			var n_rows: int = _units(ln["kinds"], lc.x + look.number_px, y, r.end.x - look.doc_pad)
			y += look.doc_line + look.doc_line * maxi(0, n_rows - 1)
	y = _legend(fm, x, y, r)
	y += look.doc_line * 0.5
	var aw: float = _text(fm, Vector2(x, y), tr("AUTHORIZED"), look.doc_px, look.paper_faint)
	var sig := PackedVector2Array()
	for i in SIGN_POINTS:
		var t: float = float(i) / float(SIGN_POINTS - 1)
		sig.append(Vector2(x + aw + look.doc_pad + t * look.doc_width * 0.3, y - look.doc_line * SIGN_WOBBLE * (1.0 if i % 2 == 0 else -1.0)))
	draw_polyline(sig, look.paper_ink, 1.5, true)
	# The INTERCEPTED stamp, tilted over the lower right.
	var st: String = tr("INTERCEPTED")
	var sw: float = fd.get_string_size(st, HORIZONTAL_ALIGNMENT_LEFT, -1, look.head_px).x
	var sp := Vector2(r.end.x - sw - look.doc_pad * 2.0, r.end.y - look.doc_pad * 1.5)
	draw_set_transform(sp, deg_to_rad(look.stamp_tilt_deg), Vector2.ONE)
	draw_rect(Rect2(Vector2(-6.0, -look.head_px * 1.05), Vector2(sw + 12.0, look.head_px * 1.35)), look.stamp_red, false, 2.5)
	draw_string(fd, Vector2.ZERO, st, HORIZONTAL_ALIGNMENT_LEFT, -1, look.head_px, look.stamp_red)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## RV1: the unit legend under the rounds: UNITS (one icon and line per C5 kind that comes) and UNIT STATES (the six C6
## states with their ticks), at `legend_px`. Returns the baseline y after it.
func _legend(fm: Font, x: float, y: float, r: Rect2) -> float:
	if lv == null:
		return y
	var px: int = look.legend_px
	var ir: float = look.legend_line * look.legend_icon_share
	var kinds: Array[String] = RaidLegend.kinds_in(rows)
	if not kinds.is_empty():
		_text(fm, Vector2(x, y), tr("UNITS"), px, look.paper_faint)
		y += look.legend_line
		for kd in kinds:
			RaidVehicle.draw(self, Vector2(x + ir, y - px * 0.35), ir, RaidLookMarks.unit_type(look, kd), StringName(corp_id()))
			_text(fm, Vector2(x + ir * 2.6, y), RaidLegend.unit_line(kd, lv), px, look.paper_ink)
			y += look.legend_line
	if RaidLegend.states_on(lv):
		_text(fm, Vector2(x, y), tr("UNIT STATES"), px, look.paper_faint)
		y += look.legend_line
		for st in RaidLegend.state_rows(lv):
			RaidVehicle.draw(self, Vector2(x + ir, y - px * 0.35), ir, RaidVehicle.FAST, StringName(corp_id()), 1.0, [String(st["status"])])
			_text(fm, Vector2(x + ir * 2.6, y), String(st["line"]), px, look.paper_ink)
			y += look.legend_line
	return y


## The corp this look draws: the raid's (`corp`), else the look's default.
func corp_id() -> String:
	return corp if corp != "" else look.unit_corp
