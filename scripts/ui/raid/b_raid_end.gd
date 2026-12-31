class_name BRaidEnd
extends Control
## M9RAIDEND (alpha audit M9): the raid's end moment on the blueprint, laid over the map when the aftermath opens and before the
## report page slides in. One big stamp (the end screen's four-wedge spray stamp, FwEndStamp: VICTORY when the raid held, DEFEAT
## when it did not), one line of words under it (the outcome: held / breached / HQ hit), and grease-pen marks on what decided it:
## a cross on every site lost, "HQ -n" and "n leaked" beside the HQ stop. Everything is read from the raid's own aftermath record
## (BCampaignState.after, the rules' result); nothing is recomputed here. A press lands the stamp at once (FwEndStamp registers
## with MotionSkip; the pencil marks write on by the kit's own pencil motion). View only: no state changes, no signals up but `landed`.

## The outcomes, in the order they are told: the HQ was hit, the raid held, else the corp got through.
const OUT_HQ_HIT := "hq_hit"
const OUT_HELD := "held"
const OUT_BREACHED := "breached"
## The stamp's word per outcome (the kit's two painted words).
const WORD_HELD := "VICTORY"
const WORD_LOST := "DEFEAT"
## The stamp's width as a share of the board's width, and where its centre sits (shares of the board): the board's right
## side, clear of the report page that comes to rest in the middle of the board.
const STAMP_SHARE := 0.27
const STAMP_AT := Vector2(0.86, 0.4)
## The line's type step and its gap (px) under the stamp's foot.
const LINE_STEP := UiTheme.HEADING
const LINE_GAP := 36.0
## A cross over a lost site: its side (px).
const CROSS_PX := 64.0
## The pencil words beside the HQ stop: offset from its mark (px) and the line gap between them.
const HQ_WORD_AT := Vector2(70.0, -26.0)
const HQ_WORD_GAP := 34.0
## Without a rendering city (headless) the marks sit on the board's lower row: the first mark's spot (share of the board) and the
## step between marks (px).
const ROW_AT := Vector2(0.12, 0.8)
const ROW_STEP := 96.0

## The facts to draw: `after` (the aftermath record), `board` (Rect2 of the board in this node), `stops` (the route's stop ids) and
## `anchor` (Callable(index: int) -> Variant, the stop's screen position in this node's px, or null).
var after: Dictionary = {}
var board: Rect2 = Rect2()
var stops: Array = []
var anchor: Callable = Callable()
## `landed` once the stamp has landed (at once when `animate` is off, after a press, or when its clock runs out).
signal landed
## The stamp (null before `build`), and what was laid (read by the flow test): outcome, the marks' keys.
var stamp: FwEndStamp = null
var outcome_laid: String = ""
var marks_laid: Array[String] = []
var _pen: PencilSet = null


## The raid's outcome from its aftermath record `a` (the rules' own grade and HQ damage). Pure.
static func outcome(a: Dictionary) -> String:
	if int(a.get("hqDmg", 0)) > 0:
		return OUT_HQ_HIT
	if String(a.get("grade", "")) == BCampaignRaid.GRADE_HELD:
		return OUT_HELD
	return OUT_BREACHED


## The stamp's painted word for outcome `o`.
static func stamp_word(o: String) -> String:
	return WORD_HELD if o == OUT_HELD else WORD_LOST


## The one line of words for outcome `o` (TextDb keys).
static func line(o: String) -> String:
	match o:
		OUT_HELD: return TranslationServer.translate("RAID HELD")
		OUT_HQ_HIT: return TranslationServer.translate("HQ HIT")
	return TranslationServer.translate("RAID BREACHED")


## Builds the stamp, the line and the marks. `animate`: the stamp plays its timeline (false: the end state at once).
func build(animate: bool) -> void:
	name = "RaidEnd"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	outcome_laid = outcome(after)
	set_meta("outcome", outcome_laid)
	var centre: Vector2 = board.position + board.size * STAMP_AT
	var foot: float = _build_stamp(centre, animate)
	_pen = PencilSet.under(self)
	_pen.begin()
	var held: bool = outcome_laid == OUT_HELD
	var ink: GreasePencilMark.Ink = GreasePencilMark.Ink.THREAT
	_pen.word("end_line", line(outcome_laid), centre + Vector2(0.0, foot + LINE_GAP), LINE_STEP, GreasePencilMark.Ink.PLAN if held else ink)
	marks_laid.append("end_line")
	var slot: int = 0
	for id in BRaidFacts.lost_sites(after):
		var at: Variant = _anchor_of(stops.find(String(id)))
		var p: Vector2 = at if at is Vector2 else _row_spot(slot)
		slot += 1
		var key: String = "lost_%s" % String(id)
		_pen.cross(key, Rect2(p - Vector2.ONE * CROSS_PX * 0.5, Vector2.ONE * CROSS_PX), ink)
		marks_laid.append(key)
	var hq_dmg: int = int(after.get("hqDmg", 0))
	var leaked: int = int(after.get("leaked", 0))
	if hq_dmg > 0 or leaked > 0:
		var hq: Variant = _anchor_of(stops.find(RaidRoute.HQ))
		var base: Vector2 = (hq as Vector2) + HQ_WORD_AT if hq is Vector2 else _row_spot(slot)
		var row: int = 0
		if hq_dmg > 0:
			_pen.word("hq_dmg", TranslationServer.translate("HQ -%d") % hq_dmg, base, UiTheme.HEADING, GreasePencilMark.Ink.THREAT_CORE)
			marks_laid.append("hq_dmg")
			row += 1
		if leaked > 0:
			_pen.word("leaked", TranslationServer.translate("%d leaked") % leaked, base + Vector2(0.0, HQ_WORD_GAP * row), UiTheme.LABEL, ink)
			marks_laid.append("leaked")
	_pen.end()


## Lays the stamp on `centre`; returns the half height it takes (px).
func _build_stamp(centre: Vector2, animate: bool) -> float:
	stamp = FwEndStamp.new()
	stamp.name = "EndStamp"
	stamp.size = Vector2(1920, 1080)
	add_child(stamp)
	var m: Dictionary = FwEndStampTimeline.motion()
	var half_h: float = 0.0
	if not m.is_empty():
		var c: Array = m["wheel"]["centre_xy"]
		var cu: Array = m["stamp"]["canvas_units"]
		var k: float = board.size.x * STAMP_SHARE / maxf(1.0, float(cu[0]))
		stamp.scale = Vector2.ONE * k
		half_h = float(cu[1]) * k * 0.5
		stamp.position = centre - Vector2(float(c[0]), float(c[1])) * k
	stamp.landed.connect(func() -> void: landed.emit())
	stamp.play(stamp_word(outcome_laid), animate)
	return half_h


func _anchor_of(i: int) -> Variant:
	if i < 0 or not anchor.is_valid():
		return null
	var p: Variant = anchor.call(i)
	return p if p is Vector2 and is_finite((p as Vector2).x) and is_finite((p as Vector2).y) else null


func _row_spot(i: int) -> Vector2:
	return board.position + board.size * ROW_AT + Vector2(ROW_STEP * float(i), 0.0)


## True while the stamp's motion is running.
func is_running() -> bool:
	return stamp != null and stamp.is_running()
