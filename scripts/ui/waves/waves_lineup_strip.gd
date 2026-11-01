class_name WavesLineupStrip
extends Control
## The printed lineup (GDD 2.1): every wave's kinds and widths from the start, "waves remaining", and a wave's exact
## sectors once it has entered ring +2. Waves already entered are dimmed. A view: it reads a WavesState.

var look: WavesLookData
var rules: WavesRules
var state: WavesState
var _font: Font


## Gives the view its look and rules.
func setup(p_look: WavesLookData, p_rules: WavesRules) -> void:
	look = p_look
	rules = p_rules
	_font = load(look.font_path) as Font
	if _font == null:
		_font = ThemeDB.fallback_font


## Shows `p_state`.
func show_state(p_state: WavesState) -> void:
	state = p_state
	queue_redraw()


## F1 (R12 C2): the count the strip prints: waves not yet resolved (still to enter plus still on the rings), the rules' count.
func waves_left() -> int:
	return WavesResolver.waves_left(state) if state != null else 0


func _draw() -> void:
	if state == null or look == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), look.panel)
	draw_rect(Rect2(Vector2.ZERO, size), look.panel_edge, false, 1.0)
	var left := waves_left()
	draw_string(_font, Vector2(6, 15), "%s %d" % [tr("WAVES LEFT"), left], HORIZONTAL_ALIGNMENT_LEFT, -1,
		look.font_small, look.accent)
	var x := 100.0
	var unit_w := 9.0
	for wi in state.lineup.size():
		var wave: Array = state.lineup[wi]
		var entered := wi < state.next_wave
		var climax := wi == state.lineup.size() - 1
		var wave_w := 6.0
		for e in wave:
			wave_w += float(e["width"]) * unit_w + 30.0
		var r := Rect2(x, 3.0, wave_w, size.y - 6.0)
		var edge := look.accent if climax else look.panel_edge
		draw_rect(r, look.ring_fill if not entered else Color(look.ring_fill, 0.4))
		draw_rect(r, edge, false, 1.0)
		var cx := x + 3.0
		for e in wave:
			var w := float(e["width"]) * unit_w
			var col := look.unit_edge if not entered else Color(look.unit_edge, 0.35)
			draw_rect(Rect2(cx, 8.0, w, 8.0), col)
			var tag := String(e["kind"]).left(3).to_upper()
			draw_string(_font, Vector2(cx, size.y - 6.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, look.font_small,
				look.text if not entered else look.text_dim)
			cx += w + 30.0
		x += wave_w + 6.0
