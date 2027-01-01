class_name BTakeTag
extends Button
## A price tag that is the button: "TAKE" stamped on the kraft and the price beside it in red pencil. The mouse lifts it, a press pulls it down. Too dear, the
## price is grey, never struck out (that reads as a discount); a thing that cannot be had for another reason has a faded tag. It decides nothing: the owner names it, gives it its `move`
## and listens to `pressed`.

const WORD_PX := 25
const PRICE_PX := 27
const PEN_STEP := UiTheme.HEADING
const ROOM := Vector2(12.0, 7.0)
const HOLE_ROOM := 28.0
const STRING := 20.0
const LIFT := 4.0
const PULL := 3.0
const SECONDS := 0.09
const GONE := 0.4

static var _large: KraftTagLook = null

var tag: KraftTag = null
var _way: Tween = null


## `word` and what it costs; `why`: the session's refusal ({}: it can be had). `index`: the same thing's tag always hangs the same way.
func _init(word: String, price: int, why: Dictionary, index: int) -> void:
	if _large == null:
		_large = KraftTagLook.shared().duplicate() as KraftTagLook
		_large.price_px = PRICE_PX
		_large.pad = ROOM
		_large.hole_room = HOLE_ROOM
		_large.string_len = STRING
	flat = true
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for key in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
		add_theme_stylebox_override(key, StyleBoxEmpty.new())
	var dear: bool = String(why.get("why", "")) == StreetSession.WHY_CREDITS
	tag = KraftTag.new("", index, KraftTag.State.SHORT if dear else KraftTag.State.OK)
	tag.look = _large
	tag.word_px = WORD_PX
	tag.pen_step = PEN_STEP
	tag.word = word
	tag.text = "$%d" % price
	add_child(tag)
	size = tag.size
	disabled = not why.is_empty()
	modulate.a = GONE if disabled and not dear else 1.0
	mouse_entered.connect(_hang.bind(-LIFT))
	mouse_exited.connect(_hang.bind(0.0))
	button_down.connect(_hang.bind(PULL))
	button_up.connect(_hang.bind(0.0))


## Hangs the tag's knot at `foot` of its host.
func hang_at(foot: Vector2) -> void:
	position = foot - tag.tie_point()


func _hang(by: float) -> void:
	if disabled:
		return
	if _way != null:
		_way.kill()
	if not Motion.animating():
		tag.position.y = by
		return
	_way = create_tween()
	_way.tween_property(tag, ^"position:y", by, SECONDS).set_trans(Tween.TRANS_SINE)
