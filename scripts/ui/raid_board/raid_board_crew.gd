class_name RaidBoardCrew
extends VBoxContainer
## The crew at the lower left: who they are, what they are, which site they hold. Before a raid one is picked here and set down on a
## site; whoever has no post yet is lit.

## `sign` was picked, to be put on a site.
signal picked(sign: String)

const ROW := Vector2(178, 40)
const FACE := 18.0
const EMPTY := -1.0

var look: RaidBoardLookData
var rows: Dictionary = {}  # sign -> Button
var _held := ""


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look
	name = "Crew"
	add_theme_constant_override("separation", 2)


func open(model: RaidBoardModel) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	rows.clear()
	for q: Dictionary in model.data["crew"]:
		var b := Button.new()
		b.name = "Crew_" + String(q["sign"])
		b.accessibility_name = q["sign"]
		b.flat = true
		b.custom_minimum_size = ROW
		for key in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
			b.add_theme_stylebox_override(key, StyleBoxEmpty.new())
		b.pressed.connect(func() -> void: picked.emit(q["sign"]))
		b.draw.connect(_draw_row.bind(b, q))
		rows[q["sign"]] = b
		add_child(b)


## Who holds what in frame `f`, and who is in hand.
func show_frame(model: RaidBoardModel, f: Dictionary, held: String = "") -> void:
	_held = held
	for sign: String in rows:
		var b: Button = rows[sign]
		var site := -1
		for q: Array in f["posts"]:
			if q[0] == sign:
				site = int(q[1])
		var here := false
		if site >= 0:
			for g: Dictionary in model.data["targets"]:
				here = here or g["name"] == model.data["sites"][site]["name"]
		b.disabled = f["phase"] != "crew"
		b.set_meta("kind", model.data["sites"][site]["kind"] if site >= 0 else "")
		b.set_meta("here", here)
		b.queue_redraw()


func _draw_row(b: Button, q: Dictionary) -> void:
	var kind := String(b.get_meta("kind", ""))
	var free := kind == "" and not b.disabled
	var c: Color = look.border if b.get_meta("here", false) or _held == q["sign"] else (Palette.TEXT_HI if free else Palette.TEXT_MID)
	var at := Vector2(FACE + 4.0, ROW.y * 0.5)
	if free or _held == q["sign"] or b.is_hovered() and not b.disabled:
		b.draw_rect(Rect2(0, 1, ROW.x, ROW.y - 2), Color(look.border, 0.28 if _held == q["sign"] else 0.14))
	var plate := Rect2(FACE, 3, ROW.x - FACE, ROW.y - 6)
	b.draw_rect(plate, PaletteSkins.chrome(Palette.TERMINAL_BG))
	b.draw_line(plate.position + Vector2(FACE, 0.5), Vector2(plate.end.x, plate.position.y + 0.5), PaletteSkins.chrome(Color(Palette.NET_CYAN, 0.3)), 1.0)
	b.draw_line(Vector2(plate.end.x - 1.0, plate.position.y), plate.end - Vector2(1.0, 0), Color(c, 0.9), 2.0)
	b.draw_circle(at, FACE, Palette.NET_BG_OUTER, true, -1.0, true)
	RaidBoardGlyphs.solid(b, String(q["cls"]), at, FACE * 0.72, c)
	b.draw_arc(at, FACE, 0, TAU, 28, c, 2.0, true)
	for y in range(int(plate.position.y) + 2, int(plate.end.y), 3):  # a terminal's lines
		b.draw_line(Vector2(plate.position.x + FACE, y), Vector2(plate.end.x - 2.0, y), Color(Palette.NET_BG_OUTER, 0.45), 1.0)
	var font := Palette.mono()
	var px := UiTheme.font_px(UiTheme.LABEL)
	var p := at + Vector2(FACE + 10.0, px * 0.38)
	b.draw_string_outline(font, p, q["sign"], HORIZONTAL_ALIGNMENT_LEFT, -1, px, 5, Palette.VINYL_EXTRUDE)
	b.draw_string(font, p, q["sign"], HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)
	var post := Vector2(ROW.x - 20.0, ROW.y * 0.5)
	if kind != "":
		RaidBoardGlyphs.site(b, kind, post, 9.0, c)
	elif free:
		for i in 6:
			b.draw_arc(post, 10.0, TAU * i / 6.0, TAU * (i + 0.55) / 6.0, 5, c, 2.0, true)
