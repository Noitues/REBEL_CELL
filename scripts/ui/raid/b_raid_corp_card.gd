class_name BRaidCorpCard
extends Control
## SC5c: the corp card of the raid screen (designer B5 hybrid, top right): the corp's seal and name, ROUND r / R, one icon
## with xN per unit kind of the round (every kind, never an overflow "+n", no total: only counts the lanes can back), the
## INTERCEPTED stamp (designer 2026-11-17) and the INTEL tab under its bottom left edge. Screen-anchored HUD: art draws
## the world marks; the card reads the work order's rows (BRaidWorkOrder.rows_of) and the raid look (RaidLook) for its
## paper, ink, seal and stamp. Read only; Tab (held) still unfolds the full order (art's RaidWorkOrderLook).

const NODE_NAME := "CorpCard"
## The card and its tab at the 1920 reference (px): paper, tab height, tilt and the row heights inside the paper.
const PAPER_SIZE := Vector2(340, 150)
## RS1b pass 8 (judge raid_ig11: "fill or collapse the half-empty Solace panel"): the paper's height with no unit row.
const PAPER_FOLDED_H := 96.0
const TAB_SIZE := Vector2(72, 28)
const TILT_DEG := 0.0
const PAD := 14.0
const SEAL_R := 17.0
const HEAD_PX := 24
const ROUND_PX := 26
## AV1: the smallest the ROUND line shrinks to (screen px) when the EARLY WARNING words would run off the card.
const MIN_ROUND_PX := 8
const UNIT_PX := 34
const STAMP_PX := 15
## RS1b pass 9: the INTERCEPTED badge's room round its word (1920 reference px).
const STAMP_PAD := 5.0
const ICON_R := 19.0
## SC5h: the step from one unit icon to its count: the icon's dashed ring is wider than its radius, so the count never touches it.
const UNIT_STEP := 3.1
## SC5h: the room after a count before the next icon's ring (the ring reaches 0.3 radius left of its icon).
const UNIT_GAP := 18.0

var look: RaidLook = RaidLook.shared()
## The raid's corp id as the look's icon sets name it ("" = the look's default).
var corp: String = ""
## A-203 pass 9: the unit icons' set when the raid view shows foes in another ink than the corp's (the noir holo
## mode's `hostile_corp_color` off = the fixed red: the baked `rebel_cell` set); "" = the corp's own set.
var icon_corp: StringName = &""
var round_now: int = 1
var rounds: int = 1
## SV1 (SY29 EARLY WARNING): the last round the plan shows (RaidSetup.peek_last_round with wave_pre); 0 = not shown (no doctrine).
var early_to: int = 0
## The round's units [{k, n}] in content id order (RaidLookMarks.round_units).
var units: Array[Dictionary] = []
## The scale of the 1920 reference to this view's width.
var u: float = 1.0
var _xf := Transform2D.IDENTITY
## PHB1: the drawn unit icons [[center (control px), radius, unit id]], for the look-up.
var _unit_hits: Array = []


## PHB1 look-up seam: [kind, id] of the unit icon under the global point `g`, empty when none.
func lookup_at(g: Vector2) -> PackedStringArray:
	var p: Vector2 = get_global_transform().affine_inverse() * g
	for h in _unit_hits:
		if p.distance_to(h[0] as Vector2) <= float(h[1]):
			return PackedStringArray([ArchiveLookup.UNITS, String(h[2])])
	return PackedStringArray()


func _ready() -> void:
	name = NODE_NAME
	mouse_filter = Control.MOUSE_FILTER_PASS
	UiTip.note(self, tr("Known intel on this raid. Hold TAB for the full order."))


## Sets what the card shows and sizes the control (paper plus the tab under it).
func show_card(p_corp: String, p_round: int, p_rounds: int, p_units: Array[Dictionary], p_u: float) -> void:
	corp = p_corp
	round_now = p_round
	rounds = p_rounds
	units = p_units
	u = p_u
	custom_minimum_size = (paper_size(units.size()) + Vector2(0, TAB_SIZE.y)) * u
	size = custom_minimum_size
	queue_redraw()


## The paper's size (1920 reference px) with `unit_kinds` kinds in its unit row: folded to the name and ROUND rows when
## there are none. Pure.
static func paper_size(unit_kinds: int) -> Vector2:
	return PAPER_SIZE if unit_kinds > 0 else Vector2(PAPER_SIZE.x, PAPER_FOLDED_H)


func _px(base: float) -> int:
	return maxi(10, roundi(base * u))


func _corp_id() -> String:
	return corp if corp != "" else look.unit_corp


func _draw() -> void:
	var paper := Rect2(Vector2.ZERO, paper_size(units.size()) * u)
	var c: Vector2 = paper.get_center()
	_xf = Transform2D(deg_to_rad(TILT_DEG), c)
	draw_set_transform_matrix(_xf)
	var q := Rect2(paper.position - c, paper.size)
	draw_style_box(GlassPanel.new(BRewardLook.GLASS, BHqLook.cyan(), false, false), q)
	var fd: Font = Palette.display()
	var pad: float = PAD * u
	# row 1: the seal and the corp's name, the INTERCEPTED stamp at the right
	var sc: Vector2 = q.position + Vector2(pad + SEAL_R * u, pad + SEAL_R * u)
	draw_arc(sc, SEAL_R * u, 0.0, TAU, 32, BHqLook.cyan(), 2.0, true)
	draw_arc(sc, SEAL_R * u * 0.78, 0.0, TAU, 32, BHqLook.cyan(), 1.0, true)
	var initial: String = tr(_corp_id().to_upper()).left(1)
	var ipx: int = _px(HEAD_PX)
	var iw: float = fd.get_string_size(initial, HORIZONTAL_ALIGNMENT_LEFT, -1, ipx).x
	draw_string(fd, sc + Vector2(-iw * 0.5, fd.get_ascent(ipx) * 0.36), initial, HORIZONTAL_ALIGNMENT_LEFT, -1, ipx, BHqLook.cyan())
	var name_w: float = _text(fd, sc + Vector2(SEAL_R * u + 8.0 * u, fd.get_ascent(ipx) * 0.36), tr(_corp_id().to_upper()), ipx, BHqLook.cyan())
	_stamp(Vector2(q.end.x - pad, sc.y), sc.x + SEAL_R * u + 8.0 * u + name_w + 10.0 * u)
	# row 2: ROUND r / R
	var rpx: int = _px(ROUND_PX)
	var ry: float = sc.y + SEAL_R * u + fd.get_ascent(rpx) + 4.0 * u
	var round_line: String = (tr("ROUND %d / %d") % [round_now, rounds]) + ((tr("  .  EARLY WARNING: to round %d") % early_to) if early_to > 0 else "")
	var line_w: float = q.end.x - q.position.x - pad * 2.0
	while rpx > MIN_ROUND_PX and fd.get_string_size(round_line, HORIZONTAL_ALIGNMENT_LEFT, -1, rpx).x > line_w:  # AV1: the EARLY WARNING words never run off the card
		rpx -= 1
	_text(fd, Vector2(q.position.x + pad, ry), round_line, rpx, Palette.TEXT_HI)
	# row 3: every unit kind of the round with xN (squeezed to fit, never cut)
	var upx: int = _px(UNIT_PX)
	var uy: float = q.end.y - pad * 0.7
	var x: float = q.position.x + pad
	var fm: Font = Palette.display()
	var r: float = ICON_R * u
	var gap: float = UNIT_GAP * u
	var avail: float = q.size.x - pad * 2.0
	var need: float = 0.0
	for e in units:
		need += r * UNIT_STEP + fm.get_string_size("x%d" % int(e["n"]), HORIZONTAL_ALIGNMENT_LEFT, -1, upx).x + gap
	var shrink: float = minf(1.0, avail / maxf(1.0, need))
	_unit_hits.clear()
	for e in units:
		_unit_hits.append([_xf * Vector2(x + r, uy - upx * 0.35), r * shrink * 1.4, String(e["k"])])  # PHB1: where a right-click looks a unit up
		RaidVehicle.draw(self, Vector2(x + r, uy - upx * 0.35), r * shrink, RaidLookMarks.unit_type(look, String(e["k"])), icon_corp if icon_corp != &"" else StringName(_corp_id()))
		x += r * UNIT_STEP * shrink
		x += _text(fm, Vector2(x, uy), "x%d" % int(e["n"]), maxi(10, roundi(upx * shrink)), Palette.TEXT_HI) + gap * shrink
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_tab(paper)


## The INTERCEPTED stamp (the raid look's stamp red and tilt), right aligned at `right`, vertically centered on `cy`, kept to the
## right of `min_x` (it shrinks to fit).
func _stamp(at: Vector2, min_x: float) -> void:
	var fd: Font = Palette.display()
	var word: String = tr("INTERCEPTED")
	var px: int = _px(STAMP_PX)
	var w: float = fd.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	# RS1b pass 9 (judge raid_ig12: "fit the INTERCEPTED stamp inside its badge"): the badge is the word's ink box (its
	# ascent and descent) plus STAMP_PAD each side, and the word shrinks until the whole badge fits the room
	var sp: float = STAMP_PAD * u
	var room: float = at.x - min_x - 12.0 * u - sp * 2.0
	if w > room and room > 0.0:
		px = maxi(8, floori(px * room / w))
		w = fd.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var asc: float = fd.get_ascent(px)
	var desc: float = fd.get_descent(px)
	var badge := Rect2(Vector2(-sp, -asc - sp), Vector2(w + sp * 2.0, asc + desc + sp * 2.0))
	var origin := Vector2(at.x - badge.end.x - 4.0 * u, at.y + (asc - desc) * 0.5)
	draw_set_transform_matrix(_xf * Transform2D(deg_to_rad(look.stamp_tilt_deg), origin))
	# CO1: red is reserved (harm); the intercept stamp is inked amber, the color of a warning that has not landed
	draw_rect(badge, BRewardLook.AMBER, false, 2.0)
	draw_string(fd, Vector2.ZERO, word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, BRewardLook.AMBER)
	draw_set_transform_matrix(_xf)


## The INTEL tab under the paper's bottom left edge: the corp's ink with INTEL in the paper's color.
func _tab(paper: Rect2) -> void:
	var r := Rect2(Vector2(paper.position.x + 10.0 * u, paper.end.y - 2.0 * u), TAB_SIZE * u)
	draw_rect(r, BHqLook.cyan())
	var f: Font = Palette.display()
	var px: int = _px(14.0)
	var word: String = tr("INTEL")
	var w: float = f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(f, Vector2(r.get_center().x - w * 0.5, r.get_center().y + f.get_ascent(px) * 0.36), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(BRewardLook.GLASS, 1.0))


func _text(f: Font, at: Vector2, t: String, px: int, col: Color) -> float:
	draw_string(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
	return f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
