class_name HqClosedBook
extends ClosedNotebook
## One of the closed notebooks on the table of HQ: the port's cover with the one small title box all four share, no lines in it, and a title that
## may climb. The pointer or the keyboard on it lifts it.

const LOOK: HqTableLook = preload("res://content/config/hq_table_look.tres")
const LETTERS_SHARE := 0.86
const GLOW := 1.6
const SHADE_PX := 20
const SHADE_AT := Vector2(3, 8)
const SHADE_A := 0.62
const CLOTH_A := 0.3

## Its place in the look file: 0 /root, 1 ROSTER, 2 ARCHIVE, 3 WAR CHEST.
var place := 0
## How far it is lifted, 0 to 1.
var lift := 0.0:
	set(v):
		lift = v
		scale = Vector2.ONE * (1.0 + LOOK.lift_grow * v)
		queue_redraw()


## Paints what the four covers need while the game loads. Returns the motif count.
static func prewarm_all() -> int:
	var n := 0
	for i in LOOK.titles.size():
		n += ClosedNotebook.prewarm(LOOK.titles[i], NotebookCoverArt.STYLE_ARCHIVE if i == 2 else NotebookCoverArt.STYLE_ROSTER, LOOK.sizes[i])
	return n


func _init(p_place: int) -> void:
	place = p_place
	super(LOOK.titles[place], NotebookCoverArt.STYLE_ARCHIVE if place == 2 else NotebookCoverArt.STYLE_ROSTER)
	name = ["Root", "Roster", "Archive", "WarChest"][place]
	fit(LOOK.sizes[place], 1.0)
	cover_seed = NotebookCover.seed_for(title, place == 2)
	lie()


## Puts it where it lies on the table.
func lie() -> void:
	position = LOOK.places[place] - size * 0.5
	rotation_degrees = LOOK.turns[place]


func set_hot(on: bool) -> void:
	if on == hot:
		return
	hot = on
	if Motion.run(&"hq_book_lift", self, ^"lift", float(on)) == null:
		lift = float(on)


## The cover without its spine (this control's px).
func front() -> Rect2:
	var spine := look.closed_spine_w * NotebookCover.SPINE_WIDEN_K
	return Rect2(spine, 0.0, size.x - spine, size.y)


## Paints what lies on the cover: the port's words and stickers.
func _dress(on: Rect2) -> void:
	var pieces := NotebookCover.layout(cover_seed, on.size, true, 1.0)
	NotebookCover.paint(self, on.position, on.size, cover_seed, pieces.filter(HqDesk.faceless) if place == 3 else pieces)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw() -> void:
	var up := Vector2.UP.rotated(-rotation) * LOOK.lift * lift
	draw_set_transform(up)
	var shade := StyleBoxFlat.new()
	shade.bg_color = Color(Palette.SHADOW, 0.01)
	var dark := LOOK.desk == HqTableLook.Desk.TAGGED  # on a lighter table a book lies in a wider, softer shadow
	shade.shadow_color = Color(Palette.SHADOW, SHADE_A if dark else LOOK.top_shade)
	shade.shadow_size = roundi((SHADE_PX if dark else LOOK.top_shade_px) * (1.0 + lift * 0.4))
	shade.shadow_offset = (SHADE_AT if dark else LOOK.top_shade_at).rotated(-rotation) - up * 0.6
	draw_style_box(shade, Rect2(Vector2.ZERO, size))
	var on := front()
	on.position += up
	_dress(on)
	draw_set_transform(up)
	var spine := Rect2(0.0, 0.0, on.position.x - up.x, size.y)
	draw_rect(spine, look.closed_spine)
	draw_texture_rect(_cloth, spine, true, Color(look.closed_spine, CLOTH_A))
	_title_box(up)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _title_box(up: Vector2) -> void:
	var on := front()
	var label := Rect2(Vector2(on.position.x + (on.size.x - LOOK.box.x) * 0.5, LOOK.box_down), LOOK.box)
	for g: Array in [[look.cover_glow_b, look.cover_glow_px * GLOW, 0.7], [look.cover_glow, look.cover_glow_px, 0.75]]:
		var b := StyleBoxFlat.new()
		b.bg_color = look.paper
		b.set_corner_radius_all(roundi(look.cover_label_radius))
		b.shadow_color = Color(g[0], g[2])
		b.shadow_size = roundi(g[1])
		b.set_border_width_all(2)
		b.border_color = look.cover_glow
		draw_style_box(b, label)
	var climb := LOOK.climbs[place]
	var px := LOOK.title_px if climb == 0.0 else roundi(LOOK.title_px * LOOK.climb_letters)
	var word := title.trim_prefix("/")
	var before := px * LOOK.slash.x if word != title else 0.0
	var wide := before + NotebookPieces.graffiti_font().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if wide > LOOK.box.x * LETTERS_SHARE:
		px = floori(px * LOOK.box.x * LETTERS_SHARE / wide)
		before *= LOOK.box.x * LETTERS_SHARE / wide
		wide = LOOK.box.x * LETTERS_SHARE
	var at := Transform2D(deg_to_rad(-climb), label.get_center() + up)
	GraffitiPaint.paint(self, Vector2(before - wide * 0.47, px * 0.36), word, px, -1, 3, GraffitiPaint.Style.FULL, GraffitiTitle.COLOR_TOP, GraffitiTitle.COLOR_BOTTOM, at)
	if word != title:
		draw_set_transform_matrix(at)
		_slash(Vector2(-wide * 0.5, 0.0), px)


## The "/" of a path as one long leaning stroke: as a letter of the graffiti face it reads as an i.
func _slash(at: Vector2, px: float) -> void:
	var foot := at + Vector2(0.0, px * LOOK.slash.y * 0.5)
	var head := at + Vector2(px * LOOK.slash.x, -px * LOOK.slash.y * 0.5)
	var thick := px * LOOK.slash.z
	for layer: Array in [[GraffitiTitle.OUTLINE_DARK, 2.0 * px * (GraffitiTitle.WHITE_K + GraffitiTitle.DARK_K)], [GraffitiTitle.OUTLINE_WHITE, 2.0 * px * GraffitiTitle.WHITE_K], [GraffitiTitle.COLOR_BOTTOM, 0.0]]:
		draw_line(foot, head, layer[0], thick + float(layer[1]), true)
		for end: Vector2 in [foot, head]:
			draw_circle(end, (thick + float(layer[1])) * 0.5, layer[0], true, -1.0, true)
