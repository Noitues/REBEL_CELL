class_name RaidBoardReport
extends Control
## How a raid ended, as their paper, told in a fixed order: what evidence they found, what it costs the HQ, who is gone, what became of
## the places, and last the verdict: their stamp when they found something, our sticker in the same place when all was burned or the HQ
## holds. It reads the result of the last frame and knows no rules. One clock drives it, so any moment of it can be shown and a press
## shows the end.

## All of it stands there: what leads on may come.
signal told_all

const LOOK: RaidEndLookData = preload("res://content/config/raid_end_look.tres")
## The paper keeps this far from the edges of the screen (px).
const EDGE := 18.0
const STICKER_TILT := -7.0
## Room under the rows for the verdict (px).
const FOOT := 132.0
## The middle of the verdict: this far from the paper's right edge, and above its foot (px).
const FACE_TILT := -4.0
const FACE_EDGE := 3.0
const VERDICT := Vector2(150, 84)
## The same for a lost upgrade, from the left edge.
const LOST := Vector2(74, 84)
const LOST_TILT := -9.0
const STAMP_GROWS := 1.35
## A sheet of evidence (px), how high its arc is, and how it is lined.
const PAGE := Vector2(24, 32)
const ARC := 90.0
const LINES := 4
## Where the sheets come from when nobody says: the middle of the top edge, where the bar is (px under it).
const BAR_LOW := 34.0
const TITLE := "RAID REPORT" # TR
## TAKEN is only ever ours, for a site we won: what they get is LOST, whom they get is CAUGHT (CURRENT.md).
const LOST_WORD := "LOST" # TR
const CAUGHT := "CAUGHT" # TR
const BURNED := "ALL BURNED" # TR
const HOLDS := "CELL HOLDS" # TR
const HELD_OUT := "HELD OUT" # TR
const BEHIND := "STAYED BEHIND" # TR
const NOTHING_LEFT := "0% LEFT" # TR
## How often a combo was made.
const TIMES := "×%d"
const BACK := "%s (%d%% WON BACK)" # TR

var paper: RaidPaper
var sticker: RaidSticker
## An upgrade the cell lost with this raid, clipped to the paper.
var lost: RaidUpgradeSticker
## The player has seen a report before: it goes faster.
var again := false
## So many times as fast it is told at least.
var pace := 1.0
## Where the sheets come from and what stays lit beside the paper, in px (INF = the bar, and the half the paper is not in).
var sheets_from := Vector2.INF
var lit := Vector2.INF
## The house's rectangle on the screen (px; none = no house): the paper leaves it whole, with some air.
var house := Rect2()
## Whose class is what (&"breaker", ... by name): a person's row has their photo.
var faces: Dictionary = {}
var _at := Vector2.ZERO
var _home := Vector2.ZERO
var _age := INF
var _found := 0
var _clean := false
var _evidence: Label
var _rows: Array[Dictionary] = []  # {row, value, at}: what lands when
var _lost_from := Vector2.ZERO
var _dark := TextureRect.new()
var _sheets := Control.new()


func _init() -> void:
	name = "Report"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	fade.colors = PackedColorArray([Color(Palette.NET_BG_OUTER, 0.0), Color(Palette.NET_BG_OUTER, 0.25), Color(Palette.NET_BG_OUTER, 1.0)])
	var spot := GradientTexture2D.new()
	spot.gradient = fade
	spot.fill = GradientTexture2D.FILL_RADIAL
	spot.fill_from = Vector2(0.5, 0.5)
	spot.fill_to = Vector2(0.5, 0.6)
	spot.width = 512
	spot.height = 512
	_dark.name = "Dark"
	_dark.texture = spot
	_dark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.hide()
	add_child(_dark)
	_sheets.name = "Sheets"
	_sheets.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheets.z_index = 1
	_sheets.draw.connect(_draw_sheets)
	add_child(_sheets)


func _enter_tree() -> void:
	MotionSkip.register(self)


## Takes the report away.
func clear() -> void:
	for n: Node in [paper, sticker, lost]:
		if n != null:
			n.queue_free()
	paper = null
	sticker = null
	lost = null
	_evidence = null
	_rows.clear()
	_age = INF
	_dark.hide()
	_sheets.queue_redraw()


## The board is left and the paper slides away, `share` of the way: the light comes back with it.
func lighten(share: float) -> void:
	_dark.modulate.a = LOOK.report_dim * (1.0 - share)


## Shows the report on `result` (RaidBoardModel's last frame) of the raid on `site`, its centre as near to `at` as the screen allows;
## `jump` puts all of it there at once. `targets` are the names of the places the last raid went for: only they get a row, of all the places
## the result knows (an ordinary raid says none: its site is in the head).
func open(corporation: StringName, site: String, result: Dictionary, at: Vector2, jump: bool, targets: Array = []) -> void:
	clear()
	_found = int(result["left"])
	_clean = result["clean"]
	var holds: bool = result.get("holds", false)
	var ours := _clean or holds
	paper = RaidPaper.new(corporation, tr(TITLE), "" if ours else LOST_WORD)
	paper.custom_minimum_size = Vector2(LOOK.report_wide, 0)
	paper.row_high = LOOK.report_row
	paper.row_label_px = LOOK.report_label_px
	paper.row_value_px = LOOK.report_value_px
	paper.paper.clip = false  # one is enough, and that one lies on their seal
	paper.title_label.add_theme_font_size_override(&"font_size", UiTheme.font_px(UiTheme.HEADING))
	paper.set_sub(site)
	paper.sub_label.add_theme_font_size_override(&"font_size", UiTheme.font_px(UiTheme.BASE_SIZE))
	_tell(result, targets)
	paper.reserve_foot(FOOT)
	paper.paper.stamp_slot.pivot_offset = CorpPaperPanel.STAMP_SLOT * 0.5
	_at = at
	paper.minimum_size_changed.connect(_fit)
	add_child(paper)
	paper.paper.resized.connect(_show)  # the panel puts its stamp back to its own place then
	if ours:
		sticker = RaidSticker.new(tr(HOLDS if holds else BURNED), UiTheme.DISPLAY, RaidSticker.YELLOW, STICKER_TILT).stamp_only()
		add_child(sticker)
	_dark.show()
	_age = INF if jump or Settings.reduce_motion else 0.0
	_fit()


## Clips what the cell lost with this raid to the paper: `b` flies there from `from` (px) and is struck through.
func lose(b: RaidUpgradeSticker, from: Vector2) -> void:
	lost = b
	b.disabled = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.pivot_offset = RaidUpgradeSticker.SMALL * 0.5
	_lost_from = from
	add_child(b)
	_show()


## MotionSkip: true while it is being told.
func motion_running() -> bool:
	return paper != null and _age != INF


## MotionSkip: all of it is there at once.
func complete_motion() -> void:
	if motion_running():
		_end()


## A press while it is told shows the end, and does nothing else.
func _input(event: InputEvent) -> void:
	if motion_running():
		MotionSkip.handle(event, self)


## Its rows, in the order they always have. What the HQ has lost or won is what it had before against what it has now.
func _tell(result: Dictionary, targets: Array) -> void:
	_evidence = _row(tr("EVIDENCE FOUND"), str(_found), _clean, LOOK.report_up) # TR
	var hq: Dictionary = result.get("hq", {})
	var back := int(result["back"])
	var change := int(hq["after"]) - int(hq["before"]) if not hq.is_empty() else back - int(result["share"])
	var label := tr("CELL HQ") # TR
	if back > 0 and int(result["share"]) > 0:
		label = tr(BACK) % [label, back]
	var value := "%+d%%" % change if change != 0 else tr("NO DAMAGE") # TR
	if not hq.is_empty() and int(hq["after"]) <= 0:
		value = tr(NOTHING_LEFT)
		change = -1
	_row(label, value, change >= 0, LOOK.report_cost)
	var then := LOOK.report_cost + LOOK.report_next_row
	var people: Array = result.get("people", [])
	for q: Dictionary in people:  # all of them are lost to us
		_photo(_row(q["who"], tr(CAUGHT if q["gone"] else BEHIND), false, then), q["who"])
	if people.is_empty() and String(result["who"]) != "":
		var out: bool = result["gone"] or result["stayed"]
		_photo(_row(result["who"], tr(CAUGHT) if out else tr("GOT AWAY"), not out, then), result["who"]) # TR
	for q: Dictionary in result.get("places", []):
		if q["name"] in targets:
			_row(q["name"], tr(LOST_WORD) if q["taken"] else tr(HELD_OUT), not q["taken"], then)
	for q: Dictionary in result.get("combos", []):  # what we did to them, by its name
		_row(q["word"], TIMES % int(q["times"]), true, then)


func _row(label: String, value: String, good: bool, at: float) -> Label:
	var v := paper.add_row(label, value, Palette.GAIN_INK if good else Palette.HARM_INK)
	_rows.append({"row": v.get_parent(), "value": v, "at": at})
	return v


## The photo of `who` goes before their name in the row of `value`: the row is a person, the stamp is the place.
func _photo(value: Label, who: String) -> void:
	if not faces.has(who):
		return
	var photo := Control.new()
	photo.name = "Photo"
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	photo.custom_minimum_size = Vector2.ONE * LOOK.report_face
	photo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	photo.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, photo.size)
		photo.draw_set_transform(r.size * 0.5, deg_to_rad(FACE_TILT))
		r.position = -r.size * 0.5
		photo.draw_rect(r, Palette.INK)
		photo.draw_rect(r.grow(-1.0), Palette.PAPER)
		PortraitArt.draw_operative(photo, r.grow(-FACE_EDGE), faces[who], StringName(who), who))
	var row := value.get_parent()
	row.add_child(photo)
	row.move_child(photo, 0)


## The words wrap only once they are laid out: the sheet is as high as they need then.
func _fit() -> void:
	if paper == null:
		return  # one that was taken away still says how large it is
	paper.reset_size()
	var least := Vector2(EDGE, EDGE)
	_home = (_at - paper.size * 0.5).clamp(least, (size - paper.size - least).max(least))
	if house.has_area():
		var air := LOOK.report_air + absf(sin(paper.rotation)) * paper.size.y * 0.5  # it lies a little askew
		if house.get_center().x > _home.x + paper.size.x * 0.5:
			_home.x = maxf(EDGE, minf(_home.x, house.position.x - air - paper.size.x))
		else:
			_home.x = minf(size.x - EDGE - paper.size.x, maxf(_home.x, house.end.x + air))
	if sticker != null:
		sticker.reset_size()
	var spot := lit if lit != Vector2.INF else Vector2(size.x * (0.7 if _home.x + paper.size.x * 0.5 < size.x * 0.5 else 0.3), size.y * 0.5)
	var wide := LOOK.report_lit * 10.0  # the light ends a tenth of the picture from its middle
	_dark.size = Vector2(wide, wide)
	_dark.position = spot - _dark.size * 0.5
	_show()


func _process(delta: float) -> void:
	if not motion_running():
		return
	var before := _age
	_age += delta * maxf(pace, LOOK.report_again if again else 1.0)
	if _age >= LOOK.report_told:
		_end()
		return
	if sticker != null and before < LOOK.report_verdict and _age >= LOOK.report_verdict:
		sticker.slap()
	_show()


func _end() -> void:
	_age = INF
	_show()
	told_all.emit()


## Everything as it is at this moment of the telling.
func _show() -> void:
	if paper == null:
		return
	var up := _part(0.0, LOOK.report_up)
	var knock := _part(LOOK.report_verdict, LOOK.report_stamp.x * 2.0)
	paper.position = _home + Vector2(0, (size.y - _home.y) * pow(1.0 - up, 3.0) + LOOK.report_knock * (sin(knock * PI) if knock < 1.0 else 0.0))
	_dark.modulate.a = LOOK.report_dim * up
	for q: Dictionary in _rows:
		var land := _part(q["at"], LOOK.report_blow.x)
		var value: Label = q["value"]
		(q["row"] as Control).modulate.a = 1.0 if land > 0.0 else 0.0
		if value != _evidence:
			value.pivot_offset = value.size * Vector2(1.0, 0.5)
			value.scale = Vector2.ONE * lerpf(LOOK.report_blow.y, 1.0, land)
	var counted := _part(LOOK.report_up, LOOK.report_counted - LOOK.report_up)
	_evidence.custom_minimum_size.x = maxf(_evidence.custom_minimum_size.x, _evidence.get_minimum_size().x)
	_evidence.text = str(roundi(_found * counted))
	var stamped := _part(LOOK.report_verdict, LOOK.report_stamp.x)
	var slot := paper.paper.stamp_slot
	slot.position = paper.size - VERDICT - CorpPaperPanel.STAMP_SLOT * 0.5
	slot.scale = Vector2.ONE * STAMP_GROWS * lerpf(LOOK.report_stamp.y, 1.0, stamped)
	slot.modulate.a = stamped
	if sticker != null:
		sticker.visible = _age >= LOOK.report_verdict
		sticker.position = paper.position + paper.size - VERDICT - sticker.size * 0.5
	if lost != null:
		var flown := _part(LOOK.report_lost, LOOK.report_flight)
		lost.visible = flown > 0.0
		lost.position = _lost_from.lerp(paper.position + Vector2(LOST.x, paper.size.y - LOST.y), flown * flown) - RaidUpgradeSticker.SMALL * 0.5
		lost.rotation_degrees = LOST_TILT * flown
		lost.struck = flown >= 1.0
	_sheets.queue_redraw()


## How much (0 to 1) of what starts at `from` and takes `seconds` is done.
func _part(from: float, seconds: float) -> float:
	return 1.0 if _age == INF else clampf((_age - from) / seconds, 0.0, 1.0)


## The sheets they found, in one arc from the bar to the row they are counted in: only as many as there are.
func _draw_sheets() -> void:
	if not motion_running() or _found <= 0:
		return
	var n := mini(_found, LOOK.report_sheets)
	var from := sheets_from if sheets_from != Vector2.INF else Vector2(size.x * 0.5, BAR_LOW)
	var row: Control = _rows[0]["row"]
	var to := paper.position + row.position + paper.body.position + row.size * Vector2(1.0, 0.5) - Vector2(PAGE.x, 0)
	var first := LOOK.report_up - LOOK.report_flight * 0.5
	var every := (LOOK.report_counted - first - LOOK.report_flight) / maxi(1, n - 1)
	for i in n:
		var t := (_age - first - every * i) / LOOK.report_flight
		if t <= 0.0 or t >= 1.0:
			continue
		var wild := RaidBoardEffects.luck(i) - 0.5
		var at := from.lerp(to, t * (0.6 + 0.4 * t)) + Vector2(wild * 26.0, -ARC * sin(t * PI) + (RaidBoardEffects.luck(i + 31) - 0.5) * 22.0) * (1.0 - t * t)
		_sheets.draw_set_transform(at, (1.0 - t) * (2.5 * wild + 1.2), Vector2.ONE * (1.25 - 0.35 * t))
		_sheets.draw_rect(Rect2(-PAGE * 0.5 - Vector2.ONE * 2.0, PAGE + Vector2.ONE * 4.0), Palette.VINYL_EXTRUDE)
		_sheets.draw_rect(Rect2(-PAGE * 0.5, PAGE), Palette.PAPER if i % 2 == 0 else Palette.PAPER_ALT)
		for q in LINES:
			var y := -PAGE.y * 0.32 + q * PAGE.y * 0.2
			_sheets.draw_line(Vector2(-PAGE.x * 0.34, y), Vector2(PAGE.x * (0.34 if (q + i) % 3 != 0 else 0.1), y), Color(Palette.INK, 0.6), 2.0)
	_sheets.draw_set_transform(Vector2.ZERO)
