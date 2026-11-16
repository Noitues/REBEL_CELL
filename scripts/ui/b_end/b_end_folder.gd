class_name BEndFolder
extends Control
## Campaign B end screen (D1, the corp file folder; art-pass `solace_endscreens/v2`): the open manila folder on the desk,
## two pages with the spine's shadow between them, the tab with the case label and the corporation's crest dot, and
## the hazard strip under the tab in the corporation's hue. The papers (print, log, slip, memo, notes, stamps) are its
## children, laid in board px, so the folder drops and tilts as one (BEndScreen's arrival). Look only.

var look: BEndLook = BEndLook.shared()
## The case label on the tab and the corporation's hue.
var tab_text: String = ""
var hue: Color = Palette.NO_TINT
var _manila: Texture2D = null


func _init(p_tab: String = "", p_hue: Color = Palette.NO_TINT) -> void:
	tab_text = p_tab
	hue = p_hue
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if look != null and ResourceLoader.exists(look.manila_path):
		_manila = load(look.manila_path) as Texture2D


func _draw() -> void:
	if look == null:
		return
	var L := look
	var f := L.folder_rect
	PaperLie.draw_contact_shadow(self, f, L.board.y)
	PaperLie.draw_contact_shadow(self, L.tab_rect, L.board.y)
	for r in [L.tab_rect, f]:
		if _manila != null:
			draw_texture_rect_region(_manila, r, Rect2(r.position, r.size))
		else:
			draw_rect(r, Palette.END_MANILA)
		draw_rect(r, L.manila_edge, false, 1.0)
	# the spine: a soft shadow either side of the fold
	var n: int = 4
	for i in n:
		var w: float = L.spine_px * float(n - i) / float(n)
		draw_rect(Rect2(L.spine_x - w, f.position.y, w * 2.0, f.size.y), L.spine_shadow)
	# the tab: a typed label and the corporation's crest dot
	var tr_ := L.tab_rect
	var fs := UiTheme.font_px(UiTheme.BODY)
	var font := EndFaces.typed_bold()
	var cy := tr_.position.y + tr_.size.y * 0.5
	draw_circle(Vector2(tr_.position.x + tr_.size.y * 0.5 + UiTheme.SP_XS, cy), tr_.size.y * 0.3, hue)
	var tx := tr_.position.x + tr_.size.y + UiTheme.SP_S
	HighContrast.draw_text(self, font, Vector2(tx, cy + font.get_ascent(fs) * 0.4), tab_text, HORIZONTAL_ALIGNMENT_LEFT,
		tr_.end.x - tx - UiTheme.SP_XS, fs, L.ink)
	# the hazard strip under the tab, across the left page
	var sy := tr_.end.y + UiTheme.SP_XS
	var x := f.position.x + UiTheme.SP_M
	var x_end := L.spine_x - UiTheme.SP_M
	draw_rect(Rect2(x, sy, x_end - x, L.strip_height), L.ink)
	var k := 0
	while x < x_end:
		var w := minf(L.strip_step * 0.5, x_end - x)
		var poly := PackedVector2Array([Vector2(x, sy + L.strip_height), Vector2(x + L.strip_height * 0.6, sy),
			Vector2(x + L.strip_height * 0.6 + w, sy), Vector2(x + w, sy + L.strip_height)])
		if k % 2 == 0 and x + L.strip_height * 0.6 + w <= x_end:
			draw_colored_polygon(poly, hue)
		x += L.strip_step * 0.5
		k += 1
