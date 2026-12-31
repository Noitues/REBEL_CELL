class_name ClosedNotebook
extends Control
## PTN1 CY8 / PNA1 NB1: a closed composition notebook that is a button: a black cover on a cloth spine, sticker-bombed in neon
## graffiti and die-cut stickers (NotebookCoverArt, seeded by the title), a white label glowing at its edge with its title
## written in graffiti (hot pink marker with drips) and, on a big book, a few typed lines under it, a little tilt on the desk.
## The mouse on it lifts it a few px (anticipation); a click sends `pressed` (the owner opens the book).
## Look: NotebookLook (Closed notebook and Sticker cover groups). View only.

signal pressed

var look: NotebookLook = NotebookLook.shared()
var title: String = "":
	set(v):
		title = v
		queue_redraw()
## The mouse is on the book (it is lifted).
var hot: bool = false
## The title's size multiple (a bigger book letters its label bigger); it is always fitted to the label's width.
var word_scale: float = 1.0
## PNA1: the cover's style (NotebookCoverArt.STYLE_ROSTER / STYLE_ARCHIVE: which words and pictograms the bombing uses) and the
## typed lines under the title on the label (left off on a small book, see NotebookLook.cover_lines_min_h).
var style: int = NotebookCoverArt.STYLE_ROSTER
var lines: PackedStringArray = PackedStringArray()
var _marble: Texture2D = null
var _cloth: Texture2D = null
## NB1e: the cover's seed (-1: the generator's seed for this title and style, `NotebookCover.seed_for`; set it to see another cover).
var cover_seed: int = -1
## NB1b: the cover art slot texture, loaded here (a texture first loaded inside _draw paints that frame white).
var _art: Texture2D = null


func _init(p_title: String = "", p_style: int = NotebookCoverArt.STYLE_ROSTER) -> void:
	name = "ClosedNotebook"
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL  # PTE1 MF1: the keyboard opens it too (Enter / Space)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	style = p_style
	title = p_title
	NbFontWarm.attach(self)  # NB1w: the title is lettered through GraffitiPaint (draw_string): the face needs a Label laid out first
	size = look.closed_size
	custom_minimum_size = size
	pivot_offset = size * 0.5
	rotation_degrees = look.closed_tilt_deg
	_marble = load(look.marble_path) as Texture2D
	_cloth = load(look.cloth_path) as Texture2D
	_art = NotebookPieces.cover_art(look.cover_art_path, style)
	mouse_entered.connect(func() -> void: set_hot(true))
	mouse_exited.connect(func() -> void: set_hot(false))


## NB1w: paints (and caches) the sticker-bombed cover a closed notebook of `p_title` / `p_style` at `p_size` will draw (its marble and
## every motif texture), so the first open finds them warm. Call while the game loads, with the real size the notebook is shown at.
## Returns the motif count. Pure apart from the NbMotifs / marble caches.
static func prewarm(p_title: String, p_style: int, p_size: Vector2, p_lines: bool = false) -> int:
	var look: NotebookLook = NotebookLook.shared()
	var spine_w: float = look.closed_spine_w * NotebookCover.SPINE_WIDEN_K
	var body := Vector2(p_size.x - spine_w, p_size.y)
	var big: bool = p_lines and p_size.y >= look.cover_lines_min_h
	var seed_n: int = NotebookCover.seed_for(p_title, p_style == NotebookCoverArt.STYLE_ARCHIVE)
	NotebookCover.marble_texture(seed_n)
	return NotebookCover.prewarm(seed_n, body, 1.0, 1.4 if big else 1.0)


## What this book's first drawing would paint, in pieces: call one in each frame while something else is shown.
func warm_steps() -> Array[Callable]:
	var seed_n: int = cover_seed if cover_seed >= 0 else NotebookCover.seed_for(title, style == NotebookCoverArt.STYLE_ARCHIVE)
	var body := Vector2(size.x - look.closed_spine_w * NotebookCover.SPINE_WIDEN_K, size.y)
	return NotebookCover.prewarm_steps(seed_n, body, NbMotifs.screen_scale(self), 1.4 if shows_lines() else 1.0)


## Resizes the book (px) and its title scale (the pivot follows).
func fit(p_size: Vector2, p_word_scale: float) -> void:
	size = p_size
	custom_minimum_size = p_size
	pivot_offset = p_size * 0.5
	word_scale = p_word_scale
	queue_redraw()


## Sets the typed lines on the label (a big book only).
func set_lines(p_lines: PackedStringArray) -> void:
	lines = p_lines
	queue_redraw()


## Lifts or lowers the book (the mouse entering / leaving; tests).
func set_hot(on: bool) -> void:
	if on == hot:
		return
	hot = on
	queue_redraw()


## True when the cover shows its typed lines (a big book with lines).
func shows_lines() -> bool:
	return size.y >= look.cover_lines_min_h and not lines.is_empty()


func _gui_input(e: InputEvent) -> void:
	if has_focus() and e.is_action_pressed(&"ui_accept"):
		accept_event()
		pressed.emit()
		return
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pressed.emit()


func _draw() -> void:
	var lift: float = look.closed_lift_px if hot else 0.0
	var r := Rect2(Vector2(0.0, -lift), size)
	var rad: float = minf(look.cover_corner, minf(r.size.x, r.size.y) * 0.18)
	var shade := StyleBoxFlat.new()
	shade.bg_color = Palette.SHADOW
	shade.corner_radius_top_right = roundi(rad)
	shade.corner_radius_bottom_right = roundi(rad)
	draw_style_box(shade, Rect2(r.position + look.closed_shadow_offset, r.size))
	# a composition book: black cover, round outer corners, a worn light edge, the cloth spine down the left
	var cover := StyleBoxFlat.new()
	cover.bg_color = look.closed_cover
	cover.corner_radius_top_right = roundi(rad)
	cover.corner_radius_bottom_right = roundi(rad)
	cover.corner_radius_top_left = 2
	cover.corner_radius_bottom_left = 2
	draw_style_box(cover, r)
	# NB1e: the cloth binding is about 30 % wider (nothing is drawn over it)
	var spine_w: float = look.closed_spine_w * NotebookCover.SPINE_WIDEN_K
	var spine := Rect2(r.position, Vector2(spine_w, r.size.y))
	var sp := StyleBoxFlat.new()
	sp.bg_color = look.closed_spine
	sp.corner_radius_top_left = 2
	sp.corner_radius_bottom_left = 2
	# the label: white paper, glowing at its edge, the title in graffiti across it (PNA1 NB1: the cover sticker-bombed)
	var body := Rect2(r.position + Vector2(spine_w, 0.0), Vector2(r.size.x - spine_w, r.size.y))
	var big: bool = shows_lines()
	# NB1e: the label sits high on the book (its top edge NotebookCover.LABEL_TOP_K down), the generator keeps that box clear
	var label: Rect2 = NotebookCover.label_for(body.size, true, 1.4 if big else 1.0)
	label.position += body.position
	var lw: float = label.size.x
	var seed_n: int = cover_seed if cover_seed >= 0 else NotebookCover.seed_for(title, style == NotebookCoverArt.STYLE_ARCHIVE)
	var art_tex: Texture2D = _art  # optional baked cache of the generator (cover_art_path); else the cover is generated by code
	if art_tex != null:
		draw_texture_rect(art_tex, body, false)
	else:
		NotebookCover.generate(self, body, seed_n, 1.4 if big else 1.0)
	draw_style_box(sp, spine)
	if _cloth != null:
		draw_texture_rect(_cloth, spine, true, Color(look.closed_spine, 0.6))
	var edge := StyleBoxFlat.new()
	edge.bg_color = Color(Palette.SHADOW, 0.0)
	edge.set_border_width_all(1)
	edge.border_color = Color(Palette.PAPER, look.cover_edge_wear)
	edge.corner_radius_top_right = roundi(rad)
	edge.corner_radius_bottom_right = roundi(rad)
	draw_style_box(edge, r)
	var gp := StyleBoxFlat.new()  # the label's glow: pink outside, cyan at the edge
	gp.bg_color = look.paper
	gp.set_corner_radius_all(roundi(look.cover_label_radius))
	gp.shadow_color = Color(look.cover_glow_b, 0.7)
	gp.shadow_size = roundi(look.cover_glow_px * 1.6)
	draw_style_box(gp, label)
	var gl := StyleBoxFlat.new()
	gl.bg_color = look.paper
	gl.set_corner_radius_all(roundi(look.cover_label_radius))
	gl.set_border_width_all(2)
	gl.border_color = look.cover_glow
	gl.shadow_color = Color(look.cover_glow, 0.75)
	gl.shadow_size = roundi(look.cover_glow_px)
	draw_style_box(gl, label)
	var px: int = roundi(UiTheme.font_px(look.closed_word_step) * word_scale * (1.8 if big else 1.0))
	var w: float = NotebookPieces.graffiti_font().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	# NB1d: every book letters its word across the label (the lettered word about 75-85 % of its width, capped by the label's height)
	px = mini(floori(px * lw * 0.95 / maxf(1.0, w)), floori(label.size.y * (0.3 if big else 0.42)))
	w = NotebookPieces.graffiti_font().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if w > lw * 0.9:
		px = maxi(1, floori(px * lw * 0.9 / w))
		w = NotebookPieces.graffiti_font().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var title_y: float = NotebookCover.title_baseline_y(label, px, big)  # NB2: the word sits in the upper part of the box
	var base := Vector2(label.position.x + (label.size.x - w) * 0.5, title_y)
	NotebookPieces.draw_graffiti(self, base + Vector2(2.0, 3.0), title, px, look.cover_glow, 0)  # the cyan under-layer: the word fades pink to cyan
	NotebookPieces.draw_graffiti(self, base, title, px, Palette.CELL_PINK)
	if big:
		var lpx: int = roundi(UiTheme.font_px(look.cover_line_step))
		var y: float = label.position.y + label.size.y * 0.78
		draw_line(Vector2(label.position.x + lw * 0.06, y - lpx), Vector2(label.end.x - lw * 0.06, y - lpx), Color(look.cover_glow, 0.8), 1.5)
		for ln in lines:
			draw_string(Palette.mono(), Vector2(label.position.x + lw * 0.08, y), ln, HORIZONTAL_ALIGNMENT_LEFT, lw * 0.84, lpx, look.pen)
			y += lpx * 1.35
