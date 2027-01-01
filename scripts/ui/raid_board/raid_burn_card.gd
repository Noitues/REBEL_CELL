class_name RaidBurnCard
extends Button
## A netrun card that can be burned in a raid, for good: a dark card at the lower edge, its sign on hot orange. It looks out of the
## edge until it is pointed at; pressed once it stands ready with its foot alight, pressed again it burns.

## It was set alight.
signal burned(id: String)

const SIZE := Vector2(96, 124)
const RADIUS := 9
const BORDER := 3.0
const ART := Rect2(9, 9, 78, 72)
const SIGN := 27.0
const NAME_AT := 104.0
const FLAMES := 7
const FLAME := 15.0
const SWAY := 9.0
## Its upper edge is scorched like the stack it feeds: in so many bites, so deep (px, least and most), a glowing line so wide under them.
const BITES := 11
const BITE := Vector2(4, 13)
const GLOW := 2.5

var id: String
## How far (px) it stands out of the edge; the row eases it there.
var out := 0.0
var ready_to_burn := false
var ash := -1.0  # 0 to 1 while it burns
## Seconds it takes to burn.
var burn_seconds := 0.5
var _word: String
var _t := 0.0


func _init(p_id: String, p_word: String) -> void:
	id = p_id
	_word = p_word
	name = "Burn_" + p_id
	accessibility_name = String(p_word)
	flat = true
	custom_minimum_size = SIZE
	size = SIZE
	focus_mode = Control.FOCUS_ALL
	for key in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
		add_theme_stylebox_override(key, StyleBoxEmpty.new())


func _pressed() -> void:
	if ash >= 0.0:
		return
	if ready_to_burn:
		ash = 0.0
		disabled = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		burned.emit(id)


func _process(delta: float) -> void:
	_t += delta
	if ash >= 0.0:
		ash = minf(1.0, ash + delta / burn_seconds)
		if ash >= 1.0:
			queue_free()
	if ash >= 0.0 or ready_to_burn:
		queue_redraw()


func _draw() -> void:
	var left := SIZE.y * (1.0 - maxf(0.0, ash))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.VINYL_INK
	sb.set_corner_radius_all(RADIUS)
	sb.set_border_width_all(int(BORDER))
	sb.border_color = Palette.STICKER_DIE_CUT
	sb.shadow_color = Palette.SHADOW
	sb.shadow_size = 5
	draw_style_box(sb, Rect2(0, 0, SIZE.x, left))
	var art := ART.intersection(Rect2(0, 0, SIZE.x, left))
	if art.has_area():
		draw_rect(art, Palette.HEAT_FLAGGED)
	if left > ART.get_center().y + SIGN:
		RaidBoardGlyphs.solid(self, id, ART.get_center(), SIGN, Palette.VINYL_INK)
	if left > NAME_AT + BORDER:
		var font := Palette.display()
		var px := UiTheme.font_px(UiTheme.BODY)
		var room := SIZE.x - BORDER * 4.0
		while px > UiTheme.CAPTION and font.get_string_size(String(_word), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
			px -= 1
		draw_string(font, Vector2(BORDER * 2.0, NAME_AT), String(_word), HORIZONTAL_ALIGNMENT_CENTER, room, px, Palette.TEXT_HI)
	_scorched(left)
	if ash >= 0.0 or ready_to_burn:
		_flames(left)


## Its upper edge, eaten by fire, as far down as `y`.
func _scorched(y: float) -> void:
	if y < BITE.y + BORDER:
		return
	var edge := PackedVector2Array()
	for i in BITES + 1:
		edge.append(Vector2(SIZE.x * i / BITES, lerpf(BITE.x, BITE.y, RaidBoardEffects.luck(i * 5 + _word.length()))))
	var black := edge.duplicate()
	black.append_array([Vector2(SIZE.x, -1), Vector2(0, -1)])
	draw_colored_polygon(black, Palette.VINYL_INK)
	draw_polyline(edge, Palette.HEAT_FLAGGED, GLOW, true)


## Fire along its foot, at height `y`.
func _flames(y: float) -> void:
	for tone: Array in [[1.0, Palette.HEAT_FLAGGED], [0.6, Palette.RESIST_GOLD]]:
		for i in FLAMES:
			var x := SIZE.x * (i + 0.5) / FLAMES
			var high := (FLAME + SWAY * sin(_t * 11.0 + i * 2.3)) * float(tone[0]) * (1.0 if ash < 0.0 else 1.5)
			var wide := SIZE.x / FLAMES * 0.75 * float(tone[0])
			draw_colored_polygon(PackedVector2Array([Vector2(x - wide, y + 2.0), Vector2(x - wide * 0.5, y - high * 0.5), Vector2(x + sin(_t * 7.0 + i) * 3.0, y - high), Vector2(x + wide * 0.5, y - high * 0.45), Vector2(x + wide, y + 2.0)]), tone[1])
