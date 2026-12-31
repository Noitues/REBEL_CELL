class_name NotePanel
extends HudDialogPanel
## The paper a question of the notebook is written on: a post-it held by a strip of paper tape, in place of the terminal's glass.

var look: PauseLook = load(PauseLook.PATH)


func _init(p_title: String = "", p_destructive: bool = false) -> void:
	super(p_title, p_destructive)
	_glass.visible = false
	var pad := StyleBoxEmpty.new()
	pad.content_margin_left = look.note_pad.x
	pad.content_margin_right = look.note_pad.x
	pad.content_margin_top = look.note_pad.y
	pad.content_margin_bottom = look.note_pad.x
	add_theme_stylebox_override(&"panel", pad)


func _draw() -> void:
	draw_colored_polygon(_sheet(look.note_shadow_by), look.note_shadow)
	draw_colored_polygon(_sheet(Vector2.ZERO), look.note_paper)
	var c := look.note_curl
	draw_colored_polygon(PackedVector2Array([Vector2(size.x - c, size.y), Vector2(size.x, size.y - c), size - Vector2(c, c)]), look.note_paper.lightened(0.35))
	draw_rect(Rect2(Vector2((size.x - look.note_tape_size.x) * 0.5, -look.note_tape_size.y * 0.5), look.note_tape_size), look.note_tape)


## The note has no header.
func _draw_words() -> void:
	pass


func _sheet(by: Vector2) -> PackedVector2Array:
	var c := look.note_curl
	return PackedVector2Array([by, Vector2(size.x, 0) + by, Vector2(size.x, size.y - c) + by, Vector2(size.x - c, size.y) + by, Vector2(0, size.y) + by])
