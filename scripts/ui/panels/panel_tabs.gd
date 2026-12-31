class_name PanelTabs
extends Control
## The three stickers at the top edge, in the same place in every mode: PAUSE, HQ, CREW, each with its key.

signal pressed(id: StringName)

const IDS: Array[StringName] = [&"pause", &"hq", &"crew"]
const ACTIONS := {&"pause": &"open_settings", &"hq": &"open_hq", &"crew": &"open_crew"}
const RIM := 3
const CORNER := 10

var look: PanelLook
var open: StringName = &"":
	set(v):
		open = v
		queue_redraw()
## The panels on which a choice waits: their tabs carry the sign, small.
var waits: Array[StringName] = []:
	set(v):
		waits = v
		queue_redraw()
## The panels there are where the player is now; the others have no tab and no key.
var shown: Array[StringName] = IDS:
	set(v):
		shown = v
		queue_redraw()
var _over := -1


func _init(p_look: PanelLook) -> void:
	look = p_look
	name = "PanelTabs"
	add_to_group(MotionSkip.PANEL_STICKERS)
	position = look.tabs_at.position
	size = look.tabs_at.size
	focus_mode = FOCUS_NONE
	mouse_filter = MOUSE_FILTER_STOP
	mouse_exited.connect(func() -> void: _hover(-1))
	Settings.hints_changed.connect(queue_redraw)


## The panels that still answer something in `mode` (PanelLayer.MODES): a campaign that is over has no HQ and no crew any more, their file has both.
static func of_mode(mode: StringName) -> Array[StringName]:
	return [&"pause"] as Array[StringName] if mode == &"over" else IDS


## The tab's rectangle on the sheet, hanging or lifted.
func tab_rect(i: int) -> Rect2:
	var y := 0.0 if IDS[i] == open else -look.tab_lift
	return Rect2(Vector2(i * (look.tab_size.x + look.tab_gap), y), look.tab_size)


## The tab under a point of the screen, &"" for none.
func tab_at(at: Vector2) -> StringName:
	for i in IDS.size():
		if shown.has(IDS[i]) and tab_rect(i).has_point(at - global_position):
			return IDS[i]
	return &""


func _get_tooltip(at: Vector2) -> String:
	match tab_at(at + global_position):
		&"pause":
			return "Pause: options, codex, save and quit."
		&"hq":
			return "HQ: what is ours"
		&"crew":
			return "Crew: who we are, deck and talents"
	return ""


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover(IDS.find(tab_at((event as InputEventMouseMotion).global_position)))


func _hover(i: int) -> void:
	if i != _over:
		_over = i
		queue_redraw()


func _draw() -> void:
	for i in IDS.size():
		if not shown.has(IDS[i]):
			continue
		var lit := IDS[i] == open
		var r := tab_rect(i)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Palette.STICKER_FILL_YELLOW[0] if lit else Palette.VINYL_INK
		sb.border_color = Palette.STICKER_DIE_CUT
		sb.set_border_width_all(RIM)
		sb.border_width_top = 0
		sb.corner_radius_bottom_left = CORNER
		sb.corner_radius_bottom_right = CORNER
		sb.shadow_color = Palette.SHADOW
		sb.shadow_size = RIM + 1
		var light := 1.0 if open != &"" or _over == i else look.tab_rest
		sb.border_color = sb.border_color * Color(light, light, light)
		draw_style_box(sb, r)
		var ink := Palette.VINYL_INK if lit else Palette.TEXT_HI * Color(light, light, light)
		var at := r.position + Vector2(look.tab_size.x * 0.5, look.tab_size.y * 0.42)
		match IDS[i]:
			&"pause":
				for x: float in [-0.72, 0.18]:
					draw_rect(Rect2(at + Vector2(x, -0.82) * look.tab_sign, Vector2(0.54, 1.64) * look.tab_sign), ink)
			&"hq":
				RaidBoardGlyphs.site(self, "HQ", at, look.tab_sign, ink if lit else Palette.CELL_PINK)
			&"crew":
				_heads(at, ink, sb.bg_color)
		if waits.has(IDS[i]):
			ChoiceMark.draw(self, r.position + Vector2(look.tab_size.x - 9.0, 13.0), 0.55)
		var words := InputPrompt.chip_text(ACTIONS[IDS[i]]).trim_prefix("[").trim_suffix("]")
		var font := Palette.display()
		var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, look.tab_letter).x
		draw_string(font, r.position + Vector2((look.tab_size.x - w) * 0.5, look.tab_size.y * 0.9), words, HORIZONTAL_ALIGNMENT_LEFT, -1, look.tab_letter, ink)


func _heads(at: Vector2, ink: Color, ground: Color) -> void:
	var s := look.tab_sign
	for q: Array in [[Vector2(-0.64, -0.27), 0.41, 0.64], [Vector2(0.64, -0.27), 0.41, 0.64], [Vector2(0, -0.45), 0.55, 0.82]]:
		var c: Vector2 = at + q[0] * s
		draw_circle(c, (q[1] + 0.14) * s, ground, true, -1.0, true)
		draw_circle(c, q[1] * s, ink, true, -1.0, true)
		var body := PackedVector2Array()
		for k in 13:
			body.append(c + Vector2(cos(PI + PI * k / 12.0) * q[2], q[1] + 0.82 + sin(PI + PI * k / 12.0) * 0.73) * s)
		draw_colored_polygon(body, ink)
