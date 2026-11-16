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
	return Rect2(Vector2(size.x - look.corner_size.x - look.doc_pad, look.doc_pad), look.corner_size)


## The unfolded document's paper (local px).
func doc_rect() -> Rect2:
	var lines: int = 4
	for r in RaidLookMarks.doc_rows(rows, round_now):
		lines += 1 + (r["lanes"] as Array).size()
	var h: float = look.title_px * 2.0 + look.doc_pad * 3.0 + look.doc_line * lines
	return Rect2(Vector2(size.x - look.doc_width - look.doc_pad, look.doc_pad), Vector2(look.doc_width, h))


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


## Units [{k, n}] as small printed v4 icons with x counts from `x` on baseline `y`, up to `limit_x`: the kinds that
## do not fit are summed as "+n" units. Returns the end x.
func _units(units: Array, x: float, y: float, limit_x: float) -> float:
	var f: Font = Palette.mono()
	var r: float = look.glyph_small_px * 0.4
	for i in units.size():
		var u: Dictionary = units[i]
		var t: String = "x%d" % int(u["n"])
		var more: String = "+%d" % RaidLookMarks.count(units.slice(i + 1))
		var need: float = r * 2.4 + f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, look.doc_px).x + look.doc_pad * 0.6
		if i + 1 < units.size():
			need += f.get_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, -1, look.doc_px).x
		if x + need > limit_x:
			return x + _text(f, Vector2(x, y), "+%d" % RaidLookMarks.count(units.slice(i)), look.doc_px, look.paper_ink)
		RaidVehicle.draw(self, Vector2(x + r, y - look.doc_px * 0.35), r, RaidLookMarks.unit_type(look, String(u["k"])),
			StringName(corp_id()))
		x += r * 2.4
		x += _text(f, Vector2(x, y), t, look.doc_px, look.paper_ink) + look.doc_pad * 0.6
	return x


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
	var y: float = r.end.y - look.doc_pad * 0.8
	if int(cn["next_round"]) > 0:
		var nc := Vector2(r.position.x + look.doc_pad + look.number_px * 0.5, y - look.doc_px * 0.35)
		draw_circle(nc, look.number_px * 0.62, look.paper_ink)
		var t: String = str(int(cn["next_round"]))
		var tw: float = fd.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, look.number_px).x
		draw_string(fd, nc + Vector2(-tw * 0.5, fd.get_ascent(look.number_px) * 0.4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, look.number_px, look.paper)
		_units(cn["next"], nc.x + look.number_px, y, r.end.x - look.dog_ear_px)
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
			_units(ln["kinds"], lc.x + look.number_px, y, r.end.x - look.doc_pad)
			y += look.doc_line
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


## The corp this look draws: the raid's (`corp`), else the look's default.
func corp_id() -> String:
	return corp if corp != "" else look.unit_corp
