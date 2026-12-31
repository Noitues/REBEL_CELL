class_name BLossPrintout
extends Control
## SC3 (B-107 `loss_printout.png`, the variant panel; T4 lost, DECISIONS 2026-11-16 "transitions v5 rulings" 6): the corp's
## intrusion-trace printout after a lost netrun room, on tractor-feed paper. OPERATIVE LOST (the runner flatlined, gone for
## good: the deck, the unbanked credits and raid assets lost with them, the Heat, banked things safe at HQ, TRACE BURNED) or,
## when the safety net caught the runner, OPERATIVE EXTRACTED (the deck back as at the last bank, the unbanked things lost,
## SAFETY NET used once). Every value is the session's (StreetSession.street_death's record). View only; the page's
## GRID VIEW sends `continue`.
## Art seam (T4 lost: "bits rising from the bottom of the screen, typewritering into the page"): `set_reveal(k)` types the
## lines in from 0 (blank paper) to 1 (all shown; the default, and the end state under reduce effects / headless).

const PAPER_SIZE := Vector2(520, 560)
const ROW_H := 26.0
const COL_X := 160.0

## True when the safety net caught the runner (OPERATIVE EXTRACTED).
var saved: bool = false
## The typed lines in order (the reveal walks them).
var lines: Array[Label] = []
var _stamp: Control = null


## Builds the printout from session `gs` (the offer is the lost one).
func setup(gs: BCampaignSession) -> BLossPrintout:
	var c: BCampaignState = gs.c
	var s: StreetState = c.street
	saved = c.offer != null and c.offer.saved
	name = "LossPrintout"
	size = PAPER_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	draw.connect(_paint)
	var ink: Color = BRewardLook.TYPE_INK
	var green: Color = BRewardLook.STAMP_GREEN
	var mono: Font = Palette.paper() if Palette.paper() != null else Palette.mono()
	var x0: float = BRewardLook.HOLE_INSET * 2.0 + UiTheme.SP_S
	var y: float = UiTheme.SP_L
	_line(tr("%s  //  SECURITY OPS  //  INTRUSION TRACE") % c.corp.to_upper(), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION),
		ink, Vector2(x0, y))
	y += UiTheme.SP_L
	var title: String = tr("OPERATIVE EXTRACTED") if saved else tr("OPERATIVE LOST")
	_line(title, Palette.display(), UiTheme.font_px(UiTheme.DISPLAY), ink, Vector2(x0, y)).name = "Title"
	y += UiTheme.font_px(UiTheme.DISPLAY) + UiTheme.SP_M
	var op: BOperativeState = c.op(s.op) if s != null else null
	var cs: String = op.cs if op != null else (c.lost_ops[c.lost_ops.size() - 1] if not c.lost_ops.is_empty() else "?")
	var px: int = UiTheme.font_px(UiTheme.BODY)
	var rows: Array = [[tr("OPERATIVE"), cs, ink]]
	if saved:
		rows.append([tr("STATUS"), tr("lives (back to HQ)"), green])
	else:
		rows.append([tr("STATUS"), tr("FLATLINED, for good"), ink])
	if s != null:
		rows.append([tr("SITE"), "%s  T%d" % [s.name, s.d_st], ink])
	for r in rows:
		_row(String(r[0]), String(r[1]), r[2], mono, px, x0, y)
		y += ROW_H
	y += UiTheme.SP_S
	_line(tr("LOST WITH THE RUN") if saved else tr("LOST WITH THE OPERATIVE"), Palette.mono(), px, ink, Vector2(x0, y))
	y += ROW_H + 2.0
	var lost: Array = []
	lost.append([tr("DECK"), tr("as at the last bank") if saved else tr("the whole deck"), ink])
	lost.append([tr("UNBANKED CR"), tr("%d lost") % (s.lost_cr if s != null else 0), ink])
	lost.append([tr("RAID ASSETS"), tr("unbanked lost"), ink])
	var heat: int = int(c.last.get("heat", 0))
	if heat > 0:
		lost.append([tr("HEAT"), "+%d" % heat, Palette.HEAT_FLAGGED])
	if saved:
		lost.append([tr("SAFETY NET"), tr("used (once)"), ink])
	for r in lost:
		_row(String(r[0]), String(r[1]), r[2], mono, px, x0, y)
		y += ROW_H
	y += UiTheme.SP_S
	_line(tr("banked credits and assets: safe at HQ"), mono, UiTheme.font_px(UiTheme.CAPTION), ink, Vector2(x0, y))
	if c.offer != null and c.offer.boss:  # SY34: a lost AUTOCLAVE fight
		y += ROW_H
		_line(tr("AUTOCLAVE HOLDS. The retry raid on the HQ is coming.") if saved else tr("AUTOCLAVE HOLDS. The runner is lost; the retry raid on the HQ is coming."),
			mono, UiTheme.font_px(UiTheme.CAPTION), ink, Vector2(x0, y)).name = "BossLossLine"
	_stamp = BRewardLook.stamp(tr("SAFETY NET USED") if saved else tr("TRACE BURNED"), green if saved else ink,
		UiTheme.font_px(UiTheme.HEADING), -6.0 if not saved else -4.0)
	y += UiTheme.SP_L + UiTheme.SP_S
	size = Vector2(PAPER_SIZE.x, minf(PAPER_SIZE.y, y + _stamp.size.y + UiTheme.SP_L * 2.0))
	_stamp.position = Vector2(size.x - _stamp.size.x - UiTheme.SP_L * 2.0, size.y - _stamp.size.y - UiTheme.SP_L)
	add_child(_stamp)
	return self


func _line(t: String, font: Font, px: int, col: Color, at: Vector2) -> Label:
	var l := BRewardLook.text(t, font, px, col)
	l.position = at
	add_child(l)
	lines.append(l)
	return l


func _row(cap: String, val: String, col: Color, font: Font, px: int, x0: float, y: float) -> void:
	_line("%s %s" % [cap, ".".repeat(maxi(2, 12 - cap.length()))], font, px, BRewardLook.TYPE_INK, Vector2(x0, y))
	var v: Label = _line(val, font, px, col, Vector2(x0 + COL_X, y))
	v.clip_text = true
	v.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.size = Vector2(PAPER_SIZE.x - x0 - COL_X - BRewardLook.HOLE_INSET * 2.0, v.get_minimum_size().y)


func _paint() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(Rect2(r.position + BRewardLook.SHADOW_OFFSET * 2.0, r.size), BRewardLook.SHADOW)
	draw_rect(r, BRewardLook.PAPER)
	var band := Palette.PAPER_ALT
	var y: float = BRewardLook.HOLE_STEP
	while y < size.y:
		draw_rect(Rect2(BRewardLook.HOLE_INSET * 2.0, y, size.x - BRewardLook.HOLE_INSET * 4.0, BRewardLook.HOLE_STEP * 0.5),
			Color(band, 0.35))
		y += BRewardLook.HOLE_STEP * 2.0
	BRewardLook.draw_feed_holes(self, size, Palette.DESK_DARK)
	draw_line(Vector2(BRewardLook.HOLE_INSET * 2.0, UiTheme.SP_L * 2.0 - 4.0), Vector2(size.x - BRewardLook.HOLE_INSET * 2.0,
		UiTheme.SP_L * 2.0 - 4.0), BRewardLook.TYPE_INK, 2.0)


## Art seam (T4 lost typewriter): shows the lines typed in up to `k` (0 = blank paper, 1 = all); the stamp lands at 1.
func set_reveal(k: float) -> void:
	var n: int = lines.size()
	var t: float = clampf(k, 0.0, 1.0) * n
	for i in n:
		lines[i].visible_ratio = clampf(t - i, 0.0, 1.0)
	if _stamp != null:
		_stamp.visible = k >= 1.0
