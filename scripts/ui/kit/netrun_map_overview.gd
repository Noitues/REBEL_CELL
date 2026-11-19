class_name NetrunMapOverview
extends Control
## v1c (critic r9 change 4): the OVERVIEW of a v2 netrun (GDD 4.2, 2.5): the whole layered map on one page, each room as a chip
## in its layer's column (its kind word, a red ADJUSTER flag on the rooms the Adjuster runs, walked / current / next
## shading), the links between them, and the final Rack's printed lineup with its danger label under the map. A view: it is
## handed plain data (`NetrunScene.overview_data`) and changes nothing. Z or Esc or CLOSE closes it (`closed`).

signal closed

## The canvas: room chip size, the gaps between columns and rows, and the margins round the map (px at text 1.0).
const CHIP := Vector2(104.0, 30.0)
const COL_GAP := 28.0
const ROW_GAP := 12.0
const PAD := Vector2(10.0, 24.0)
## The canvas's lettering (px).
const FONT_PX := 13
const HEAD_PX := 12
## The flag on an Adjuster room: its size (px) and its word.
const FLAG := Vector2(34.0, 13.0)
const FLAG_WORD := "ADJ" # TR
## F2 C2: what the shading means (the same rule the street map applies: only a room linked from the current one can be picked).
const OPEN_NOTE := "Orange outline: open now (pick it on the map). Every other room opens only from the room before it." # TR

var data: Dictionary = {}
var window: TerminalWindow
var canvas: Control
var lineup_label: Label
var close_button: Button


## `p_data`: {"layers": [[{id, word, adjuster, state, next}]], "final": String (the Rack's header), "lineup": String}.
func _init(p_data: Dictionary = {}) -> void:
	data = p_data
	name = "RouteOverview"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(Palette.NIGHT_SKY, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	window = TerminalWindow.new(tr("OVERVIEW // THE WHOLE NETRUN"), Palette.CELL_ACID)
	window.name = "OverviewWindow"
	add_child(window)
	canvas = _MapCanvas.new(data)
	canvas.name = "OverviewCanvas"
	window.body.add_child(canvas)
	lineup_label = Label.new()
	lineup_label.name = "FinalRackLineup"
	lineup_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	lineup_label.custom_minimum_size.x = canvas.custom_minimum_size.x
	lineup_label.text = "%s\n%s" % [String(data.get("final", "")), String(data.get("lineup", ""))]
	lineup_label.add_theme_font_override("font", Palette.mono())
	lineup_label.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
	window.body.add_child(lineup_label)
	var note := Label.new()
	note.name = "OpenNote"
	note.text = tr(OPEN_NOTE)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD
	note.custom_minimum_size.x = canvas.custom_minimum_size.x
	note.add_theme_font_override("font", Palette.mono())
	note.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
	note.add_theme_color_override("font_color", Palette.TEXT_MID)
	window.body.add_child(note)
	close_button = Button.new()
	close_button.focus_mode = Control.FOCUS_NONE  # A-219: no UI focus
	close_button.name = "CloseOverview"
	close_button.text = tr("CLOSE [Z]")
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	close_button.pressed.connect(close)
	window.body.add_child(close_button)
	window.reset_size()
	window.position = ((get_viewport_rect().size - window.size) * 0.5).floor()


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not is_visible_in_tree():
		return
	var k := event as InputEventKey
	if k.pressed and not k.echo and (k.keycode == KEY_Z or k.keycode == KEY_ESCAPE):
		close()
		get_viewport().set_input_as_handled()


## Closes the overview.
func close() -> void:
	closed.emit()
	queue_free()


## The words every room of the data shows, in layer order (tests read what the player reads).
func room_words() -> PackedStringArray:
	var out := PackedStringArray()
	for layer in data.get("layers", []):
		for room in layer:
			out.append(String(room["word"]) + ("  [%s]" % tr(FLAG_WORD) if bool(room.get("adjuster", false)) else ""))
	return out


## The map's drawing.
class _MapCanvas extends Control:
	var d: Dictionary = {}
	var _at: Dictionary = {}

	func _init(p_data: Dictionary) -> void:
		d = p_data
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var layers: Array = d.get("layers", [])
		var rows := 1
		for layer in layers:
			rows = maxi(rows, (layer as Array).size())
		custom_minimum_size = Vector2(NetrunMapOverview.PAD.x * 2.0 + layers.size() * NetrunMapOverview.CHIP.x + maxi(0, layers.size() - 1) * NetrunMapOverview.COL_GAP,
			NetrunMapOverview.PAD.y + rows * NetrunMapOverview.CHIP.y + maxi(0, rows - 1) * NetrunMapOverview.ROW_GAP + NetrunMapOverview.PAD.x)

	func _draw() -> void:
		var layers: Array = d.get("layers", [])
		var f := Palette.mono()
		_at.clear()
		var h := custom_minimum_size.y - NetrunMapOverview.PAD.y - NetrunMapOverview.PAD.x
		for li in layers.size():
			var layer: Array = layers[li]
			var x := NetrunMapOverview.PAD.x + li * (NetrunMapOverview.CHIP.x + NetrunMapOverview.COL_GAP)
			draw_string(f, Vector2(x, NetrunMapOverview.PAD.y - 8.0), "L%d" % (li + 1), HORIZONTAL_ALIGNMENT_LEFT, NetrunMapOverview.CHIP.x, NetrunMapOverview.HEAD_PX, Palette.TEXT_MID)
			var block := layer.size() * NetrunMapOverview.CHIP.y + maxi(0, layer.size() - 1) * NetrunMapOverview.ROW_GAP
			var y0 := NetrunMapOverview.PAD.y + (h - block) * 0.5
			for ri in layer.size():
				_at[String(layer[ri]["id"])] = Rect2(Vector2(x, y0 + ri * (NetrunMapOverview.CHIP.y + NetrunMapOverview.ROW_GAP)), NetrunMapOverview.CHIP)
		for layer in layers:
			for room in layer:
				var a: Rect2 = _at[String(room["id"])]
				for nid in room.get("next", []):
					if _at.has(String(nid)):
						var b: Rect2 = _at[String(nid)]
						draw_line(Vector2(a.end.x, a.get_center().y), Vector2(b.position.x, b.get_center().y), Color(Palette.TEXT_MID, 0.55), 1.5)
		for layer in layers:
			for room in layer:
				var r: Rect2 = _at[String(room["id"])]
				var st := String(room.get("state", "ahead"))
				var ink := Palette.TEXT_MID
				match st:
					"walked":
						ink = Palette.CELL_ACID
					"current":
						ink = Palette.PAPER
					"next":
						ink = Palette.RING_AVAILABLE
				draw_rect(r, Color(Palette.NIGHT_SKY, 0.9))
				draw_rect(r, ink, false, 2.0 if st == "current" or st == "next" else 1.0)
				draw_string(f, Vector2(r.position.x, r.get_center().y + NetrunMapOverview.FONT_PX * 0.35), String(room["word"]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, NetrunMapOverview.FONT_PX, ink)
				if bool(room.get("adjuster", false)):
					var fl := Rect2(r.position + Vector2(r.size.x - NetrunMapOverview.FLAG.x + 4.0, -NetrunMapOverview.FLAG.y + 3.0), NetrunMapOverview.FLAG)
					draw_rect(fl, Palette.HARM)
					draw_string(f, Vector2(fl.position.x, fl.position.y + NetrunMapOverview.FLAG.y - 3.0), TranslationServer.translate(NetrunMapOverview.FLAG_WORD), HORIZONTAL_ALIGNMENT_CENTER, NetrunMapOverview.FLAG.x, NetrunMapOverview.HEAD_PX - 2, Palette.INK)
