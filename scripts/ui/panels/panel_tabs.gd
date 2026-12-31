class_name PanelTabs
extends Control
## The three stickers at the top edge, in the same place in every mode: PAUSE, HQ, CREW, each with its key.

signal pressed(id: StringName)

const IDS: Array[StringName] = [&"pause", &"hq", &"crew"]
const ACTIONS := {&"pause": &"open_settings", &"hq": &"open_hq", &"crew": &"open_crew"}
## The white cut and the black body round a sign (px), and how each lies.
const RIM := 2.5
const INK := 2.0
const TILTS: Array[float] = [-4.0, 3.0, -3.0]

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


## The tab's rectangle on the sheet.
func tab_rect(i: int) -> Rect2:
	return Rect2(Vector2(i * (look.tab_size.x + look.tab_gap), look.tab_drop), look.tab_size)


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
		var hot := _over == i
		var r := tab_rect(i)
		var k := look.tab_sign * (1.12 if hot or lit else 1.0)
		var at := r.position + Vector2(look.tab_size.x * 0.44, look.tab_size.y * 0.42 - (2.0 if hot else 0.0))
		_cut(_shapes(IDS[i]), at, k, TILTS[i], _hue(IDS[i], lit), 5.0 if hot else 3.0)
		if waits.has(IDS[i]):
			ChoiceMark.draw(self, r.position + Vector2(look.tab_size.x - 9.0, 11.0), 0.55)
		var words := InputPrompt.chip_text(ACTIONS[IDS[i]]).trim_prefix("[").trim_suffix("]")
		var font := Palette.display()
		var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, look.tab_letter).x
		CityViewSigns.words(self, words, Vector2(r.end.x - w, r.end.y - 1.0), look.tab_letter, Palette.TEXT_HI)


func _hue(id: StringName, lit: bool) -> Color:
	if lit:
		return Palette.STICKER_SAFE
	return Palette.CELL_PINK if id == &"hq" else Palette.CELL_ACID if id == &"crew" else Palette.STICKER_DIE_CUT


## The sticker of these shapes (units of the sign): the white cut all round, the black body, the colour.
func _cut(shapes: Array[PackedVector2Array], at: Vector2, k: float, tilt: float, hue: Color, lift: float) -> void:
	var place := Transform2D(deg_to_rad(tilt), at)
	for coat: Array in [[RIM + INK, Palette.SHADOW, Vector2(1.0, lift)], [RIM + INK, Palette.STICKER_DIE_CUT, Vector2.ZERO], [INK, Palette.VINYL_EXTRUDE, Vector2.ZERO], [0.0, hue, Vector2.ZERO]]:
		for s in shapes:
			var ring := PackedVector2Array()
			for p in s:
				ring.append(place * (p * k) + (coat[2] as Vector2))
			if coat[0] > 0.0:
				for q in Geometry2D.offset_polygon(ring, coat[0], Geometry2D.JOIN_ROUND):
					draw_colored_polygon(q, coat[1])
			else:
				draw_colored_polygon(ring, coat[1])


## What the sign is made of: two bars, our house, three heads.
func _shapes(id: StringName) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	match id:
		&"pause":
			for x: float in [-0.8, 0.2]:
				out.append(PackedVector2Array([Vector2(x, -0.9), Vector2(x + 0.6, -0.9), Vector2(x + 0.6, 0.9), Vector2(x, 0.9)]))
		&"hq":
			out.append(PackedVector2Array([Vector2(-1.05, 0.0), Vector2(0, -1.0), Vector2(1.05, 0.0), Vector2(0.68, 0.0), Vector2(0.68, 0.9), Vector2(-0.68, 0.9), Vector2(-0.68, 0.0)]))
		&"crew":
			for x: float in [-0.95, 0.95, 0.0]:
				var big := 1.0 if x == 0.0 else 0.8
				var c := Vector2(x, -0.42 if x == 0.0 else -0.2)
				var head := PackedVector2Array()
				var body := PackedVector2Array()
				for q in 16:
					head.append(c + Vector2.from_angle(TAU * q / 16.0) * 0.4 * big)
				for q in 11:
					var a := PI + PI * q / 10.0
					body.append(Vector2(x + cos(a) * 0.66 * big, 0.9 + sin(a) * 0.78 * big))
				out.append_array([head, body])
	return out
