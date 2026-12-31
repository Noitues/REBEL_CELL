class_name HelixBossMemo
extends CorpMemo
## The warning before the crown (docs/storyboards/transitions/H1b_the_climb.md, shot 8): a stolen memo of the corporation about its own boss, with black bars
## where it does not say what a power does. Five rows, in the order of the Core's lengths, the highest on top; what we have put out has our cross beside
## it. BREACH and BACK are asked for here and decided by the page. English only. View only.

signal breach_pressed
signal back_pressed

const ROW_PX := 18
const BODY_INK := Palette.PAPER_TYPE_INK

var facts: HqFacts
var breach: StickerButton
var back: StickerButton
var _tween: Tween = null
var _goal := 0.0
var _going := false


func _init(p_facts: HqFacts, p_corp: String, p_colour: Color, p_letterhead: String = "") -> void:
	super(p_corp, p_colour, 1.0, p_letterhead)
	name = "BossMemo"
	MotionSkip.register_passive(self)
	facts = p_facts
	head_word = "RE: %s" % (facts.boss.to_upper() if facts.boss != "" else "THE CROWN")
	var look := HelixBossMemo.look()
	custom_minimum_size.x = float(look["wide"])
	body.add_theme_constant_override(&"separation", 0)
	for i in range(facts.powers.size() - 1, -1, -1):
		var row := Control.new()
		row.name = "Power%d" % i
		row.custom_minimum_size.y = float(look["row"])
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.draw.connect(_draw_row.bind(row, i))
		body.add_child(row)
	var gap := Control.new()
	gap.custom_minimum_size.y = 10.0
	body.add_child(gap)
	var asks := HBoxContainer.new()
	asks.add_theme_constant_override(&"separation", 16)
	breach = _ask("BREACH", Palette.NOTE_PINK, breach_pressed)
	back = _ask("BACK", Palette.NOTE_YELLOW, back_pressed)
	asks.add_child(breach)
	asks.add_child(back)
	body.add_child(asks)


## The memo's numbers.
static func look() -> Dictionary:
	return HelixRouteData.helix()["memo"]


## Whether power `i` still burns.
func burns(i: int) -> bool:
	return not facts.powers[i].get("out", false)


func _ask(text: String, paper: Color, pressed: Signal) -> StickerButton:
	var b := StickerButton.new(text, paper)
	b.focus_mode = Control.FOCUS_NONE  # Enter and Esc are the page's own keys
	b.pressed.connect(func() -> void: pressed.emit())
	return b


func _draw_row(on: Control, i: int) -> void:
	var font := Palette.paper_bold()
	var word := String(facts.powers[i].get("name", ""))
	var y := on.size.y * 0.5 + font.get_ascent(ROW_PX) * 0.38
	var state := "BURNS" if burns(i) else "OUT"
	var ink := Palette.END_STAMP_RED if burns(i) else Palette.PAPER_INK_SOFT
	var margin := float(look()["cross"])
	var long := margin + font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, ROW_PX).x
	var tail := font.get_string_size(state, HORIZONTAL_ALIGNMENT_LEFT, -1, ROW_PX).x
	on.draw_string(font, Vector2(margin, y), word, HORIZONTAL_ALIGNMENT_LEFT, -1, ROW_PX, BODY_INK if burns(i) else Palette.PAPER_INK_SOFT)
	on.draw_string(font, Vector2(on.size.x - tail, y), state, HORIZONTAL_ALIGNMENT_LEFT, -1, ROW_PX, ink)
	# What it does is blacked out: words of uneven length, the same each time.
	var from := maxf(float(look()["bars_at"]), long + 14.0)
	var room := on.size.x - tail - from - 14.0
	var high := font.get_ascent(ROW_PX) * 0.95
	var cut := room * (0.32 + 0.09 * float((i * 2) % 5))
	on.draw_rect(Rect2(from, y - high * 0.88, cut - 5.0, high), BODY_INK)
	on.draw_rect(Rect2(from + cut, y - high * 0.88, room - cut, high), BODY_INK)
	if not burns(i):
		var pencil := PencilSet.under(on)
		pencil.begin()
		pencil.cross("out", Rect2(0.0, y - high * 0.86, high, high), GreasePencilMark.Ink.PLAN)
		pencil.end()


## Lays the sheet on the page, from the right.
func come(page: Vector2) -> void:
	size = get_combined_minimum_size()
	position = Vector2(page.x + size.x * 0.05, page.y * float(look()["y"]) - size.y * 0.5)
	_goal = page.x - size.x - float(look()["right"])
	_tween = Motion.run(&"boss_memo_in", self, ^"position:x", _goal)


## Somebody pulls it away again; it frees itself.
func go(page: Vector2) -> void:
	breach.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_going = true
	_goal = page.x + size.x * 0.05
	_tween = Motion.run(&"boss_memo_out", self, ^"position:x", _goal)
	if _tween == null:
		queue_free()
	else:
		_tween.finished.connect(queue_free)


## MotionSkip: the sheet is on its way.
func motion_running() -> bool:
	return _tween != null and _tween.is_valid() and _tween.is_running()


## MotionSkip: it lies there, or is gone, at once.
func complete_motion() -> void:
	if not motion_running():
		return
	_tween.kill()
	_tween = null
	position.x = _goal
	if _going:
		queue_free()
