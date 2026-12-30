class_name RaidBoardReport
extends Control
## How a raid ended, as their paper: what evidence they found, what it costs the HQ, what became of the one who held the
## site. They stamp it when they found something; when all was burned our sticker is on it instead. It reads the result
## of the last frame and knows no rules.

const WIDE := 330.0
## How far below its place the paper comes from (px), and how long that takes (seconds).
const RISE := 420.0
const RISE_SECONDS := 0.4
const STICKER_TILT := -7.0
## Room under the rows for our sticker (px).
const FOOT := 124.0
## Our sticker clears the last printed line by this much (px).
const LIFT := 6.0
## Seconds from the paper to our sticker on it.
const STICKER_AFTER := 0.5
const TITLE := "RAID REPORT" # TR
const SEIZED := "SEIZED" # TR
const BURNED := "ALL BURNED" # TR

var paper: RaidPaper
var sticker: RaidSticker
var _at := Vector2.ZERO
var _home := Vector2.ZERO
var _age := INF


func _init() -> void:
	name = "Report"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func clear() -> void:
	for n: Node in [paper, sticker]:
		if n != null:
			n.queue_free()
	paper = null
	sticker = null
	_age = INF


## Shows the report on `result` (RaidBoardModel's last frame) of the raid on `site`, its centre on `at`; `jump` puts it there at once.
func open(corporation: StringName, site: String, result: Dictionary, at: Vector2, jump: bool) -> void:
	clear()
	var clean: bool = result["clean"]
	paper = RaidPaper.new(corporation, tr(TITLE), "" if clean else SEIZED)
	paper.custom_minimum_size = Vector2(WIDE, 0)
	paper.set_sub(site)
	paper.add_row(tr("EVIDENCE FOUND"), str(int(result["left"])), Palette.GAIN_INK if clean else Palette.HARM_INK) # TR
	var cost := int(result["back"]) - int(result["share"])
	paper.add_row(tr("CELL HQ"), "%+d%%" % cost if cost != 0 else tr("NO DAMAGE"), Palette.HARM_INK if cost < 0 else Palette.GAIN_INK) # TR
	if String(result["who"]) != "":
		var lost: bool = result["gone"] or result["stayed"]
		paper.add_row(result["who"], tr("TAKEN") if lost else tr("GOT AWAY"), Palette.HARM_INK if lost else Palette.GAIN_INK) # TR
	_at = at
	if clean:
		paper.reserve_foot(FOOT)
	paper.minimum_size_changed.connect(_fit)
	add_child(paper)
	if clean:
		sticker = RaidSticker.new(tr(BURNED), UiTheme.DISPLAY, RaidSticker.YELLOW, STICKER_TILT).stamp_only()
		add_child(sticker)
		sticker.visible = jump
	_age = INF if jump else 0.0
	_fit()


## The words wrap only once they are laid out: the sheet is as high as they need then.
func _fit() -> void:
	paper.reset_size()
	_home = _at - paper.size * 0.5
	_move()
	if sticker != null:
		sticker.reset_size()
		sticker.position = Vector2(_at.x - sticker.size.x * 0.5, _home.y + paper.size.y - (FOOT + sticker.size.y) * 0.5 - LIFT)


func _process(delta: float) -> void:
	if paper == null or _age == INF:
		return
	_age += delta
	_move()
	if _age >= RISE_SECONDS + STICKER_AFTER:
		_age = INF
		if sticker != null:
			sticker.visible = true
			sticker.slap()


func _move() -> void:
	var left := 1.0 - clampf(_age / RISE_SECONDS, 0.0, 1.0)
	paper.position = _home + Vector2(0, RISE * left * left)
	paper.modulate.a = 1.0 - left * left
