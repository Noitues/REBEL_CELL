class_name WavesStepStrip
extends Control
## The printed rotation (GDD 2.1) with the SET dial (GDD 2.7): this END TURN's step (a pending Twist added), next turn's
## step with its three SET buttons, and the one after. A view: a click emits `set_picked`; it never changes the fight.

## The player clicked a SET value; -1 = the printed step (clears the choice).
signal set_picked(value: int)
## V1k: the pointer is over a SET value (-1 = the printed one) or left the dial (NO_HOVER).
signal set_hovered(value: int)

const NO_HOVER := -2
## V1k: the readout line takes the top of the strip; the rest sits TOP lower.
const TOP := 24.0

var look: WavesLookData
var rules: WavesRules
var state: WavesState
## The chosen SET value (-1 = printed).
var chosen: int = -1
## V1k: the one-line readout of where next turn's landings fall under the chosen / hovered SET.
var landing_text: String = ""
var _font: Font
var _hover: int = NO_HOVER
var _dial: Array[Rect2] = []


## Gives the view its look and rules.
func setup(p_look: WavesLookData, p_rules: WavesRules) -> void:
	look = p_look
	rules = p_rules
	_font = load(look.font_path) as Font
	if _font == null:
		_font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_to_group(MotionSkip.CLICK_GROUP)  # I1: a click on a SET value is not eaten by a running subtitle
	add_to_group(PlaytestBridge.GROUP)


## Shows `p_state` and the chosen SET value.
func show_state(p_state: WavesState, p_chosen: int, p_landing_text: String = "") -> void:
	state = p_state
	chosen = p_chosen
	landing_text = p_landing_text
	queue_redraw()


func _step_at(i: int) -> int:
	if i < 0 or i >= state.steps.size():
		return 0
	return state.steps[i]


## F1 (R12 C7): the SET value the dial highlights: the chosen one, else the printed step of next turn (never another).
func picked_value() -> int:
	if state == null:
		return -1
	return chosen if chosen >= 0 else _step_at(state.turn)


func _draw() -> void:
	if state == null or look == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), look.panel)
	draw_rect(Rect2(Vector2.ZERO, size), look.panel_edge, false, 1.0)
	var fs := look.font_normal
	draw_string(_font, Vector2(8, 18 + TOP), tr("STEP STRIP"), HORIZONTAL_ALIGNMENT_LEFT, -1, look.font_small, look.text_dim)
	var cell := size.x / 3.0
	var now := _step_at(state.turn - 1)
	if state.twist_ring > 0:
		now += state.twist_amount
	draw_string(_font, Vector2(8, 46 + TOP), "%s %+d" % [tr("THIS END"), now], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, look.text)
	draw_string(_font, Vector2(cell * 2.0 + 8.0, 46 + TOP), "%s %+d" % [tr("THEN"), _step_at(state.turn + 1)],
		HORIZONTAL_ALIGNMENT_LEFT, -1, fs, look.text_dim)
	var printed := _step_at(state.turn)
	draw_string(_font, Vector2(cell + 8.0, 18 + TOP), tr("SET NEXT [Q W E]"), HORIZONTAL_ALIGNMENT_LEFT, -1, look.font_small,
		look.accent)
	_dial = []
	var vals := rules.config.set_steps
	var bw := (cell - 12.0) / float(vals.size())
	for i in vals.size():
		var r := Rect2(cell + 6.0 + bw * float(i), 24.0 + TOP, bw - 4.0, size.y - TOP - 30.0)
		_dial.append(r)
		var v := vals[i]
		var is_printed := v == printed
		var picked := v == picked_value()
		draw_rect(r, look.accent if picked else look.ring_fill)
		draw_rect(r, look.panel_edge if not is_printed else look.hover, false, 2.0 if is_printed else 1.0)
		var col := look.bg if picked else look.text
		draw_string(_font, r.position + Vector2(r.size.x * 0.5 - 8.0, r.size.y * 0.5 + 2.0), "%+d" % v,
			HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		if is_printed:
			# F1 (R12 C7): the printed step is marked on its chip, so the default highlight reads as "the step as printed".
			draw_string(_font, r.position + Vector2(2.0, r.size.y - 3.0), tr("printed"), HORIZONTAL_ALIGNMENT_LEFT,
				r.size.x - 2.0, look.font_small, col)
	if landing_text != "":
		draw_string(_font, Vector2(8, 17), landing_text, HORIZONTAL_ALIGNMENT_LEFT, size.x - 16.0, look.font_small, look.text)


## A1 (action mode): the SET values as pressable actions; invoking one emits `set_picked` exactly as a click on its chip does.
func playtest_actions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if state == null or rules == null:
		return out
	var printed := _step_at(state.turn)
	for i in _dial.size():
		var v: int = rules.config.set_steps[i]
		var r := Rect2(get_global_position() + _dial[i].position, _dial[i].size)
		out.append({"label": "SET NEXT %+d" % v, "kind": "set_chip", "enabled": true, "rect": r,
			"invoke": func() -> void: set_picked.emit(-1 if v == printed or v == chosen else v),
			"sig": func() -> String: return str(chosen)})
	return out


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and _hover != NO_HOVER:
		_hover = NO_HOVER
		set_hovered.emit(NO_HOVER)


func _gui_input(event: InputEvent) -> void:
	if state == null:
		return
	if event is InputEventMouseMotion:
		var h := NO_HOVER
		for i in _dial.size():
			if _dial[i].has_point(event.position):
				var hv := rules.config.set_steps[i]
				h = -1 if hv == _step_at(state.turn) else hv
		if h != _hover:
			_hover = h
			set_hovered.emit(h)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in _dial.size():
			if _dial[i].has_point(event.position):
				var v := rules.config.set_steps[i]
				var printed := _step_at(state.turn)
				set_picked.emit(-1 if v == printed or v == chosen else v)
				return
