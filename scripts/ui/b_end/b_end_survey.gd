class_name BEndSurvey
extends Control
## Campaign B end screen (D1 v2, image slot B "survey map"): a glossy print taped into the folder, the corporation's HQ
## at night washed to a survey (a faint grid, a title block), with the Cell's network over it in red grease pencil:
## each claimed site looped on its avenue (chain) and cross street (tier), the claims joined along each avenue in order.
## Won: the Corp HQ looped too (the hero loop). Lost: every claimed site crossed out and one slash over the print. The
## caption under the picture is the corp's typed survey line. Look only: `sites` are copies the screen hands it.

var look: BEndLook = BEndLook.shared()
var won: bool = false
## The sites to plot: {id, col, row, claimed (bool), hq (bool)} and the grid's columns and rows.
var sites: Array[Dictionary] = []
var cols: int = 1
var rows: int = 1
var caption: String = ""
var title: String = ""
## The survey's title block (art's switch; B7 has none, so off by default).
var show_title_block: bool = false
## The pencil: the cell's own pink grease pencil (red is reserved; the deface uses the same pink).
const INK := GreasePencilMark.Ink.HOME
var pencil: PencilSet = null
var _picture: Texture2D = null
var _stock: Texture2D = null


func _init(p_picture: String = "", p_won: bool = false) -> void:
	won = p_won
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(p_picture):
		_picture = load(p_picture) as Texture2D
	if look != null and ResourceLoader.exists(look.stock_path):
		_stock = load(look.stock_path) as Texture2D
	pencil = PencilSet.under(self)
	resized.connect(lay_pencil)


func _ready() -> void:
	lay_pencil()


## The picture's rect inside the white stock (local px).
func picture_rect() -> Rect2:
	var i: float = look.survey_inset
	return Rect2(Vector2(i, i), Vector2(size.x - i * 2.0, size.y - i - look.survey_caption_h))


## Where site (col, row) sits on the picture (local px): columns left to right, rows top to bottom, cell centres.
func site_at(col: int, row: int) -> Vector2:
	var p := picture_rect().grow(-look.hq_loop.x)
	return p.position + Vector2((float(col) - 0.5) / float(maxi(1, cols)) * p.size.x, (float(row) + 0.5) / float(maxi(1, rows)) * p.size.y)


## The marks the pencil lays: {key: {kind: "loop" | "line" | "cross", ...}} (also read by the tests).
func marks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var by_row: Dictionary = {}
	for s in sites:
		if bool(s.get("claimed", false)):
			var r: int = int(s["row"])
			if not by_row.has(r):
				by_row[r] = []
			(by_row[r] as Array).append(s)
	for r in rows:
		if not by_row.has(r):
			continue
		var row_sites: Array = by_row[r]
		row_sites.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["col"]) < int(b["col"]))
		var line := PackedVector2Array()
		for s in row_sites:
			line.append(site_at(int(s["col"]), r))
		if line.size() >= 2:
			out.append({"key": "line%d" % r, "kind": "line", "points": line})
		for s in row_sites:
			var c := site_at(int(s["col"]), r)
			out.append({"key": "loop_" + String(s["id"]), "kind": "loop", "at": c, "id": String(s["id"])})
			if not won:
				out.append({"key": "cross_" + String(s["id"]), "kind": "cross", "at": c, "id": String(s["id"])})
	for s in sites:
		if bool(s.get("hq", false)) and won:
			out.append({"key": "hq", "kind": "hq", "at": site_at(int(s["col"]), int(s["row"])), "id": String(s["id"])})
	if not won:
		var p := picture_rect().grow(-look.site_loop.x)
		out.append({"key": "slash", "kind": "line", "points": PackedVector2Array([p.position, p.end])})
	return out


## The part of the picture shown in print rect `p` (picture px): the centre, cropped to cover `p` (BEndCityPhoto crops
## to the map's frame instead).
func picture_src(p: Rect2) -> Rect2:
	var tw := Vector2(_picture.get_width(), _picture.get_height())
	var k := maxf(p.size.x / tw.x, p.size.y / tw.y)
	return Rect2((tw - p.size / k) * 0.5, p.size / k)


## Lays the pencil over the print (once it has its size).
func lay_pencil() -> void:
	if look == null or size == Vector2.ZERO or not is_inside_tree():
		return
	pencil.begin()
	var ink := INK
	for m in marks():
		var key: String = m["key"]
		var seed: int = absi(key.hash()) % 997
		match String(m["kind"]):
			"line":
				pencil.stroke(key, [m["points"]] as Array[PackedVector2Array], ink, PencilSet.AUTO, 0.0, false, seed)
			"loop":
				pencil.circle(key, m["at"], look.site_loop, ink, seed)
			"cross":
				var c: Vector2 = m["at"]
				pencil.cross(key, Rect2(c - look.site_loop, look.site_loop * 2.0), ink, 0.0, seed)
			"hq":
				pencil.circle(key, m["at"], look.hq_loop, ink, seed, PencilSet.AUTO, true)
	pencil.end()
	queue_redraw()


## How far the picture (and its wash) shows, 0..1: a print is developed (1); BEndCityPhoto fades its still in.
func picture_alpha() -> float:
	return 1.0


func _draw() -> void:
	if look == null:
		return
	var r := Rect2(Vector2.ZERO, size)
	PaperLie.draw_contact_shadow(self, r, look.board.y)
	if _stock != null:
		draw_texture_rect(_stock, r, false)
	else:
		draw_rect(r, Palette.END_REPORT)
	var p := picture_rect()
	# critic end r1: a photo still developing shows its bare stock (no flat wash); a developed one fades in
	var a: float = picture_alpha()
	if _picture != null:
		draw_texture_rect_region(_picture, p, picture_src(p), Color(Palette.NO_TINT, a))
	var wash: Color = look.wash_won if won else look.wash_lost
	wash.a *= a
	draw_rect(p, wash)
	var x := p.position.x + look.grid_step
	while x < p.end.x:
		draw_line(Vector2(x, p.position.y), Vector2(x, p.end.y), look.grid_ink, 1.0)
		x += look.grid_step
	var y := p.position.y + look.grid_step
	while y < p.end.y:
		draw_line(Vector2(p.position.x, y), Vector2(p.end.x, y), look.grid_ink, 1.0)
		y += look.grid_step
	# B7 has no title block: the print is bare under the grid; a look can switch it on
	if show_title_block:
		var tb := Rect2(p.end - look.title_block - Vector2.ONE * UiTheme.SP_S, look.title_block)
		draw_rect(tb, Palette.END_REPORT)
		draw_rect(tb, look.ink, false, 1.0)
		var font := EndFaces.typed_bold()
		var fs := UiTheme.font_px(UiTheme.CAPTION)
		HighContrast.draw_text(self, font, tb.position + Vector2(UiTheme.SP_XS, tb.size.y * 0.5 + font.get_ascent(fs) * 0.4), title,
			HORIZONTAL_ALIGNMENT_LEFT, tb.size.x - UiTheme.SP_S, fs, look.ink)
	# the caption under the picture, in the auditor's ballpoint
	var hand := EndFaces.ballpoint()
	var hs := UiTheme.font_px(UiTheme.LABEL)
	HighContrast.draw_text(self, hand, Vector2(0.0, p.end.y + (look.survey_caption_h + hand.get_ascent(hs)) * 0.5), caption,
		HORIZONTAL_ALIGNMENT_CENTER, size.x, hs, Palette.END_BALLPOINT)
