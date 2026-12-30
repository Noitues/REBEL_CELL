class_name BuffCard
extends Control
## A card of the four-wedge fight on a panel, only to look at: {"id", "name", "says", "cost", "marks": chevrons of its time mark}.

static var look: BuffCardLook = load("res://content/config/buff_card_look.tres")
const NAME_ROOM := 0.84
const COST_AT := Vector2(4, 30)
const MARK_INSET := 12.0

var card: Dictionary
var k := 1.0
var _tilt := 0.0


func _init(p_card: Dictionary, p_scale: float, n: int) -> void:
	texture_repeat = TEXTURE_REPEAT_ENABLED  # marble and spray are tiled
	card = p_card
	k = p_scale
	name = "BuffCard"
	size = look.size * k
	mouse_filter = MOUSE_FILTER_IGNORE
	_tilt = deg_to_rad(look.tilts[n % look.tilts.size()])


func _draw() -> void:
	var half := look.size * 0.5
	draw_set_transform(half * k, _tilt, Vector2.ONE * k)
	NotebookKit.halo(self, StringName(String(card.get("rarity", ""))), Vector2.ZERO, half * 0.9)
	var picture := look.pictures.get(StringName(String(card["id"]))) as Texture2D
	if picture != null:
		var room := look.size / picture.get_size()
		var of := picture.get_size() * minf(room.x, room.y)
		draw_texture_rect(picture, Rect2(-of * 0.5, of), false)
	else:
		_plain(half)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * k)
	var pen := Palette.STICKER_DIE_CUT
	draw_string_outline(Palette.display(), COST_AT, str(card["cost"]), HORIZONTAL_ALIGNMENT_LEFT, -1, look.cost_px, 8, pen)
	draw_string(Palette.display(), COST_AT, str(card["cost"]), HORIZONTAL_ALIGNMENT_LEFT, -1, look.cost_px, Palette.SIGN_BLUE)
	_time(int(card["marks"]))


## The space for the picture, and the name along its foot.
func _plain(half: Vector2) -> void:
	var tones := NotebookKit.look.card_tones
	var sb := StyleBoxFlat.new()
	sb.bg_color = tones[posmod(String(card["id"]).hash() >> 5, tones.size())]
	sb.border_color = Palette.STICKER_DIE_CUT
	sb.set_border_width_all(look.edge)
	sb.set_corner_radius_all(look.corner)
	sb.shadow_color = Palette.SHADOW
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(3, 5)
	var r := Rect2(-half * Vector2(0.92, 0.86), half * 2.0 * Vector2(0.92, 0.86))
	draw_style_box(sb, r)
	var inside := r.grow(-look.edge - 3.0)
	NotebookKit.polygon(self, PackedVector2Array([inside.position, Vector2(inside.end.x, inside.position.y), inside.end, Vector2(inside.position.x, inside.end.y)]), NotebookKit.look.spray, 1.0, sb.bg_color)
	var band := Rect2(r.position.x - 2.0, r.end.y - look.name_px - 14.0, r.size.x + 4.0, look.name_px + 8.0)
	draw_rect(band, Palette.VINYL_INK)
	PanelKit.fit(self, tr(String(card["name"])), Vector2(0, band.end.y - look.name_px * 0.36), look.size.x * NAME_ROOM, look.name_px, Palette.STICKER_FILL_YELLOW[0], 0.5)


## One chevron to the right, or two downwards.
func _time(marks: int) -> void:
	var m := look.mark_size
	for i in marks:
		var c := Vector2(look.size.x - MARK_INSET, MARK_INSET + i * m.y * 0.95)
		var turn := 0.0 if marks == 1 else PI * 0.5
		var line: Array[Vector2] = [c + Vector2(-m.x * 0.5, -m.y).rotated(turn), c + Vector2(m.x * 0.5, 0).rotated(turn), c + Vector2(-m.x * 0.5, m.y).rotated(turn)]
		for rim: bool in [true, false]:
			var ink := Palette.STICKER_DIE_CUT if rim else Palette.SIGN_BLUE if marks == 1 else Palette.CELL_ACID
			var w := look.mark_width + (5.0 if rim else 0.0)
			for k in 3:
				draw_circle(line[k], w * 0.5, ink, true, -1.0, true)
				if k > 0:
					draw_line(line[k - 1], line[k], ink, w, true)
