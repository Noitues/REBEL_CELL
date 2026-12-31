class_name ForTheLost
extends Control
## After a win somebody of us writes into their file: a heart and "for NAME" at one of ours who fell, in our marker. View only.

const HEART := Vector2(15, 14)
const GAP := 6.0
const LINE := 2.0
const POINTS := 28

var who := ""


func _init(p_who: String) -> void:
	name = "ForTheLost"
	who = "for %s" % p_who
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var px := UiTheme.font_px(UiTheme.BODY)
	var words := Palette.hand().get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	custom_minimum_size = Vector2(HEART.x + GAP + words.x, maxf(HEART.y, words.y))


func _draw() -> void:
	var font := Palette.hand()
	var px := UiTheme.font_px(UiTheme.BODY)
	var mid := size.y * 0.5
	var ink := Palette.CELL_PINK
	draw_polyline(heart(Rect2(Vector2(0, mid - HEART.y * 0.5), HEART)), ink, LINE, true)
	draw_string(font, Vector2(HEART.x + GAP, mid + (font.get_ascent(px) - font.get_descent(px)) * 0.5), who, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)


## One line round a heart that fills `r`, from the notch and back to it.
static func heart(r: Rect2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in POINTS + 1:
		var a := TAU * i / POINTS
		var x := pow(sin(a), 3.0)
		var y := -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))
		out.append(r.position + Vector2((x + 1.0) * 0.5, (y + 12.0) / 29.0) * r.size)
	return out
