class_name BRunnerCard
extends Control
## The runner's card on every page of a netrun: the fight's own OPERATIVE panel (FwOperativePlate, the kit's texts, heart and free-loss shields) at
## the fight's own place in the lower left, and the cell's credits beside it in the city's lime. It shows what it is given; nothing on it is pressed.

## The credits' foot, share of the way from the panel's top to its foot, and how far right of it they begin (px of the 1280 x 720 picture).
const MONEY_FOOT := 0.86
const MONEY_GAP := 16.0
const MONEY_PX := 34
## What is not banked yet stands behind them, this much smaller.
const LOOSE_PX := 24
const LOOSE_GAP := 10.0
## As credits: none are shown.
const NO_FIGURE := -1

var _plate: Control = null
var _marks: Control = null
var _value: Label = null
var _who: Label = null
var _shields: int = 0
var _credits: int = 0
var _loose: int = 0


func _ready() -> void:
	name = "RunnerCard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var op: Dictionary = FwFightUi.data().get("operative", {})
	_plate = FwOperativePlate.new()
	_plate.size = FwFightView.FRAME
	add_child(_plate)
	for row: Array in [["title", TextDb.mark("OPERATIVE")], ["free", TextDb.mark("FREE LOSSES")]]:
		var l := FwFightUi.plate_label(op.get(row[0], {}))
		l.text = row[1]
		_plate.add_child(l)
		if row[0] == "title":
			_who = l
			_who.name = "Who"
	_value = FwFightUi.plate_label(op.get("value", {}))
	_value.name = "Integrity"
	_plate.add_child(_value)
	_marks = Control.new()
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.draw.connect(_draw_marks.bind(op))
	_plate.add_child(_marks)
	resized.connect(_fit)
	_fit()


## Runner `who` (as the crew calls them; empty: OPERATIVE), their integrity and free losses, the credits banked and those that are not yet.
func show_run(who: String, integrity: int, shields: int, credits: int, loose: int) -> void:
	_who.text = who.to_upper() if who != "" else "OPERATIVE"
	_value.text = str(integrity)
	_shields = shields
	_credits = credits
	_loose = loose
	_marks.queue_redraw()
	queue_redraw()


## Where the panel stands (px).
func panel_rect() -> Rect2:
	return _plate.get_transform() * FwFightUi.operative_rect()


## Where the credits stand (global px): what is won flies there.
func money_rect() -> Rect2:
	return get_global_transform_with_canvas() * _money_box()


func _fit() -> void:
	var k := minf(size.x / FwFightView.FRAME.x, size.y / FwFightView.FRAME.y)
	_plate.scale = Vector2.ONE * k
	_plate.position = (size - FwFightView.FRAME * k) * 0.5
	queue_redraw()


func _draw_marks(op: Dictionary) -> void:
	FwFightUi.draw_heart(_marks, FwFightUi.vec(op["heart"]["at"]))
	for i in _shields:
		FwFightUi.draw_shield(_marks, FwFightUi.vec(op["shield"]["at"]) + Vector2(float(op["shield"]["step"]) * i, 0.0))


func _money_box() -> Rect2:
	var panel := panel_rect()
	var wide := Palette.display().get_string_size("$%d" % _credits, HORIZONTAL_ALIGNMENT_LEFT, -1, MONEY_PX).x
	return Rect2(panel.end.x + MONEY_GAP, panel.position.y + panel.size.y * MONEY_FOOT - MONEY_PX, wide, MONEY_PX)


func _draw() -> void:
	if _credits == NO_FIGURE:
		return
	var box := _money_box()
	CityViewSigns.words(self, "$%d" % _credits, Vector2(box.position.x, box.end.y), MONEY_PX, Palette.CELL_ACID)
	if _loose > 0:
		CityViewSigns.words(self, "+$%d" % _loose, box.end + Vector2(LOOSE_GAP, 0.0), LOOSE_PX, Palette.CELL_ACID)
