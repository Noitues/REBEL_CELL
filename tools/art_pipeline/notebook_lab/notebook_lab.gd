extends Node
## NB1.5: the notebook kit's lab and capture. Draws the new pieces in place at 1920x1080 (cover, sticker page,
## implant page, talent page, and a component sheet) and writes PNGs. Needs the real renderer: run it windowed
## from a worktree, holding D:/rc_tmp/critic/godot_slot3.lock:
##   python tools/run_windowed.py --log <log> --timeout 300 -- res://tools/art_pipeline/notebook_lab/notebook_lab.tscn -- --out=D:/rc_tmp/critic/ui/nb1
## User args: --out=<dir> (default user://nb1), --only=cover,sticker,implant,talent,parts.
## Dev tooling: its strings are lab text, not game text.

const SIZE := Vector2i(1920, 1080)
const DESK := Color("#262A31")
const SETTLE_FRAMES := 4

var _out: String = "user://nb1"
var _only: PackedStringArray = PackedStringArray()


## A tiny layer that draws callbacks (pen arrows, circles) over a page.
class PenLayer extends Control:
	var strokes: Array = []
	var color: Color = Color("#2A3A8A")

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for s in strokes:
			draw_polyline(s as PackedVector2Array, color, 2.5, true)


## Inks each [route, colour] as a trace bus (NbTrace.draw).
class TraceLayer extends Control:
	var strokes: Array = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for s in strokes:
			NbTrace.draw(self, s[0] as PackedVector2Array, s[1] as Color, 3, 6.0, 3.0)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--only="):
			_only = a.substr(7).split(",")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out) if _out.begins_with("user://") else _out)
	_run.call_deferred()


func _run() -> void:
	var shots: Dictionary = {
		"cover": _cover, "sticker": _sticker_page, "implant": _implant_page, "talent": _talent_page, "parts": _parts, "slots": _slots,
		"titles": _titles, "chips": _chips,
	}
	for k in ["cover", "sticker", "implant", "talent", "parts", "slots", "titles", "chips"]:
		if not _only.is_empty() and not _only.has(k):
			continue
		await _shoot(k, shots[k])
	print("NOTEBOOK_LAB done")
	get_tree().quit(0)


func _shoot(shot_name: String, builder: Callable) -> void:
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var root := Control.new()
	root.size = Vector2(SIZE)
	vp.add_child(root)
	var bg := ColorRect.new()
	bg.color = DESK
	bg.size = Vector2(SIZE)
	root.add_child(bg)
	builder.call(root)
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	_redraw_all(root)
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	var img: Image = vp.get_texture().get_image()
	var path: String = "%s/nb1_%s.png" % [_out, shot_name]
	var err: int = img.save_png(path if not path.begins_with("user://") else ProjectSettings.globalize_path(path))
	print("NOTEBOOK_LAB %s %s err=%d" % [shot_name, path, err])
	vp.queue_free()


## Font atlases grow while the first frame draws glyphs; a second draw reads the settled atlas.
func _redraw_all(n: Node) -> void:
	if n is CanvasItem:
		(n as CanvasItem).queue_redraw()
	for c in n.get_children():
		_redraw_all(c)


# --- helpers ----------------------------------------------------------------------------------------

func _put(parent: Node, c: Control, pos: Vector2, rot_deg: float = 0.0) -> Control:
	c.position = pos
	c.pivot_offset = c.size * 0.5
	c.rotation_degrees = rot_deg
	parent.add_child(c)
	return c


func _label(parent: Node, text: String, pos: Vector2, fs: int, col: Color, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_override("font", font if font != null else Palette.mono())
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l


func _implant_names() -> Array[String]:
	var out: Array[String] = []
	var f := FileAccess.open("res://assets/text/strings.csv", FileAccess.READ)
	if f == null:
		return ["ACID TIP", "ANTIBODY", "AUTO-DOC", "AUTOLOADER", "BACKDOOR", "BLAST DOORS"]
	while not f.eof_reached():
		var row: PackedStringArray = f.get_csv_line()
		if row.size() >= 2 and row[0].begins_with("BImplantData.b_implant_") and row[0].ends_with(".display_name"):
			out.append(row[1])
	return out


## An open book: a dark board, two lined pages, the cloth spine. Returns [left page, right page].
func _open_book(root: Control) -> Array:
	var board := ColorRect.new()
	board.color = Color("#14121A")
	board.position = Vector2(110.0, 50.0)
	board.size = Vector2(1700.0, 980.0)
	root.add_child(board)
	var left := NbLinedPaper.new(Vector2(800.0, 930.0))
	left.gutter = NbLinedPaper.Gutter.RIGHT
	var right := NbLinedPaper.new(Vector2(800.0, 930.0))
	right.gutter = NbLinedPaper.Gutter.LEFT
	right.grain_seed = 9
	_put(root, left, Vector2(135.0, 75.0))
	root.add_child(NbClothSpine.new(Vector2(50.0, 930.0)))
	(root.get_child(root.get_child_count() - 1) as Control).position = Vector2(935.0, 75.0)
	_put(root, right, Vector2(985.0, 75.0))
	return [left, right]


# --- shots ------------------------------------------------------------------------------------------

func _cover(root: Control) -> void:
	var titles: Array = [["ROSTER", 11, Vector2(150.0, 60.0)], ["ARCHIVE", 24, Vector2(1000.0, 60.0)]]
	for t in titles:
		var cover := NotebookCover.new(int(t[1]), Vector2(730.0, 960.0))
		_put(root, cover, t[2] as Vector2)
		var lr := cover.label_rect()
		var title := GraffitiTitle.new(String(t[0]), 100, int(t[1]))
		title.fit_width(lr.size.x * 0.82)
		title.position = lr.position + Vector2((lr.size.x - title.size.x) * 0.5, lr.size.y * 0.04)
		cover.add_child(title)
		var sub := _label(cover, "OPERATIVES LOG" if t[0] == "ROSTER" else "RUNS LOG", Vector2.ZERO, 22, Color("#14101C"))
		sub.position = lr.position + Vector2(lr.size.x * 0.1, lr.size.y * 0.82)


func _sticker_page(root: Control) -> void:
	var pages: Array = _open_book(root)
	var left: Control = pages[0]
	var right: Control = pages[1]
	_put(left, NbHighlighter.new(Vector2(300.0, 50.0)), Vector2(60.0, 40.0))
	_label(left, "STICKERS", Vector2(80.0, 40.0), 34, Color("#14101C"), Palette.display())
	var ink := PenLayer.new()
	left.add_child(ink)
	for i in 4:
		var cell := Vector2(60.0 + float(i % 2) * 360.0, 150.0 + float(i / 2) * 380.0)
		var frame := NbPhotoFrame.new(Vector2(300.0, 340.0))
		_put(left, frame, cell, -3.0 + float(i) * 2.0)
		var mini := NotebookCover.new(100 + i, frame.window_rect().size)
		mini.draw_label = false
		mini.position = frame.window_rect().position
		frame.add_child(mini)
		_put(left, NbTape.new(Vector2(110.0, 30.0), 3 + i), cell + Vector2(95.0, -12.0), -4.0 + float(i))
	var notes: Array = [NbPostIt.Colour.YELLOW, NbPostIt.Colour.PINK, NbPostIt.Colour.GREEN, NbPostIt.Colour.BLUE, NbPostIt.Colour.ORANGE]
	var words: Array = ["HEAT", "GHOST", "RELAY", "SURGE", "DECOY"]
	for i in notes.size():
		var pi := NbPostIt.new(notes[i], Vector2(190.0, 190.0))
		pi.text = String(words[i])
		pi.font_size = 30
		_put(right, pi, Vector2(70.0 + float(i % 3) * 230.0, 110.0 + float(i / 3) * 250.0), -6.0 + float(i) * 3.5)
	var pen := PenLayer.new()
	right.add_child(pen)
	for s in NbPenMarks.arrow_strokes(Vector2(140.0, 640.0), Vector2(380.0, 590.0), 5):
		pen.strokes.append(s)
	pen.strokes.append(NbPenMarks.underline_stroke(Vector2(70.0, 760.0), Vector2(420.0, 760.0), 8))
	_put(right, NbHighlighter.new(Vector2(340.0, 46.0), NbHighlighter.PINK, 4), Vector2(70.0, 800.0))
	_label(right, "TRUST NO ONE", Vector2(90.0, 804.0), 30, Color("#14101C"), Palette.display())


func _implant_page(root: Control) -> void:
	var pages: Array = _open_book(root)
	var names: Array[String] = _implant_names()
	var colours: Array = [NbPostIt.Colour.YELLOW, NbPostIt.Colour.PINK, NbPostIt.Colour.GREEN, NbPostIt.Colour.BLUE]
	var n: int = 0
	for side in 2:
		var page: Control = pages[side]
		_put(page, NbHighlighter.new(Vector2(300.0, 50.0), NbHighlighter.YELLOW, 2 + side), Vector2(60.0, 30.0))
		_label(page, "IMPLANTS", Vector2(84.0, 32.0), 34, Color("#14101C"), Palette.display())
		for i in 6:
			var cell := Vector2(40.0 + float(i % 2) * 380.0, 130.0 + float(i / 2) * 265.0)
			var chip := NbChip.new(i % 4, Vector2(160.0, 160.0))
			chip.chip_seed = n + 1
			chip.window_style = i % 4 as NbChip.Die
			_put(page, NbTape.new(Vector2(130.0, 34.0), n + 20), cell + Vector2(10.0, 4.0), -3.0 + float(i % 3) * 3.0)
			_put(page, chip, cell + Vector2(14.0, 30.0), -2.0 + float(n % 4) * 1.5)
			var pi := NbPostIt.new(colours[n % colours.size()], Vector2(160.0, 130.0))
			pi.text = (names[n % maxi(names.size(), 1)] if not names.is_empty() else "IMPLANT")
			pi.font_size = 20
			_put(page, pi, cell + Vector2(180.0, 70.0), 1.5 - float(n % 3))
			n += 1


func _talent_page(root: Control) -> void:
	var pages: Array = _open_book(root)
	var left: Control = pages[0]
	var right: Control = pages[1]
	var frame := NbPhotoFrame.new(Vector2(330.0, 400.0))
	frame.taped = true
	frame.window_color = Color("#2A1F44")
	_put(left, frame, Vector2(420.0, 60.0), 3.0)
	var title := GraffitiTitle.new("GHOST", 110, 4)
	title.position = Vector2(40.0, 480.0)
	left.add_child(title)
	var t2 := GraffitiTitle.new("BREAKER", 150, 9)
	t2.fit_width(560.0)
	t2.position = Vector2(40.0, 640.0)
	left.add_child(t2)
	var pen := PenLayer.new()
	left.add_child(pen)
	for s in NbPenMarks.arrow_strokes(Vector2(250.0, 580.0), Vector2(410.0, 330.0), 6, -0.25):
		pen.strokes.append(s)
	for s in HandMarks.loop_strokes(Vector2(180.0, 400.0), Vector2(140.0, 44.0), 3):
		pen.strokes.append(s)
	_label(left, "PORT SCAN", Vector2(100.0, 385.0), 26, Color("#14101C"), Palette.hand())
	_label(left, "FIREWALL", Vector2(60.0, 250.0), 26, Color("#14101C"), Palette.hand())
	# the talent circuit
	var hub := NbCircuitNode.new("GHOST", NbCircuitNode.Tone.CYAN, Vector2(150.0, 110.0))
	hub.pins_per_side = 4
	_put(right, hub, Vector2(120.0, 160.0))
	var kids: Array = ["DECOY", "SNIPE", "SURGE", "DEFRAG"]
	var tones: Array = [NbCircuitNode.Tone.PINK, NbCircuitNode.Tone.PINK, NbCircuitNode.Tone.CYAN, NbCircuitNode.Tone.GREY]
	var from: PackedVector2Array = hub.pin_points(NbCircuitNode.Edge.RIGHT, 4)
	var traces := TraceLayer.new()
	right.add_child(traces)
	for i in kids.size():
		var node := NbCircuitNode.new(String(kids[i]), tones[i], Vector2(210.0, 52.0))
		node.pins_per_side = 1
		var np: Vector2 = Vector2(520.0, 90.0 + float(i) * 110.0)
		_put(right, node, np)
		var a: Vector2 = hub.position + from[i]
		var b: Vector2 = np + node.pin_points(NbCircuitNode.Edge.LEFT, 1)[0]
		var route: PackedVector2Array = NbTrace.route(a, b, 30 + i)
		var cols: Array = [Color("#FF6BC4"), Color("#FF6BC4"), Color("#5CE1FF"), Color("#8890A0")]
		traces.strokes.append([route, cols[i]])
	var hub2 := NbCircuitNode.new("RELAY", NbCircuitNode.Tone.CYAN, Vector2(150.0, 110.0))
	hub2.pins_per_side = 4
	_put(right, hub2, Vector2(120.0, 620.0))
	var from2: PackedVector2Array = hub2.pin_points(NbCircuitNode.Edge.RIGHT, 3)
	for i in 3:
		var node2 := NbCircuitNode.new(["PORT SCAN", "HEAT", "LOCKDOWN"][i], NbCircuitNode.Tone.GREY, Vector2(210.0, 52.0))
		node2.pins_per_side = 1
		var np2: Vector2 = Vector2(520.0, 590.0 + float(i) * 110.0)
		_put(right, node2, np2)
		var route2: PackedVector2Array = NbTrace.route(hub2.position + from2[i], np2 + node2.pin_points(NbCircuitNode.Edge.LEFT, 1)[0], 50 + i)
		traces.strokes.append([route2, Color("#5CE1FF")])
	right.move_child(traces, 0)


func _parts(root: Control) -> void:
	var y: float = 40.0
	for sz in [40, 64, 96, 140]:
		var t := GraffitiTitle.new("ROSTER", sz, 11)
		_put(root, t, Vector2(40.0, y))
		var t2 := GraffitiTitle.new("ARCHIVE", sz, 24)
		_put(root, t2, Vector2(40.0 + t.size.x + 40.0, y))
		y += t.size.y + 10.0
	var x: float = 1100.0
	for i in 4:
		var chip := NbChip.new(i, Vector2(120.0, 120.0))
		chip.window_style = i as NbChip.Die
		_put(root, chip, Vector2(x + float(i) * 150.0, 60.0))
	for i in 5:
		var pi := NbPostIt.new(i as NbPostIt.Colour, Vector2(110.0, 110.0))
		pi.text = "HEAT"
		pi.font_size = 22
		_put(root, pi, Vector2(x + float(i) * 150.0, 240.0), -4.0 + float(i) * 2.0)
	_put(root, NbTape.new(Vector2(140.0, 34.0), 1), Vector2(x, 400.0))
	_put(root, NbTape.new(Vector2(140.0, 34.0), 2, NbTape.Kind.DARK), Vector2(x + 170.0, 400.0))
	_put(root, NbHighlighter.new(Vector2(260.0, 46.0)), Vector2(x + 340.0, 396.0))
	_put(root, NbPhotoFrame.new(Vector2(200.0, 240.0)), Vector2(x, 480.0), -3.0)
	var hub := NbCircuitNode.new("GHOST", NbCircuitNode.Tone.CYAN, Vector2(150.0, 100.0))
	hub.pins_per_side = 4
	_put(root, hub, Vector2(x + 260.0, 500.0))
	var cover := NotebookCover.new(5, Vector2(300.0, 395.0))
	_put(root, cover, Vector2(x + 450.0, 480.0))



## The pieces through the build's swap slots (NotebookLook, "Sticker cover" group) on the real notebook classes. The shared
## look is edited in memory here only (a lab preview; nothing is saved).
func _slots(root: Control) -> void:
	var look: NotebookLook = NotebookLook.shared()
	look.graffiti_font_path = GraffitiTitle.FONT_PATH
	look.cover_art_path = "res://assets/ui/notebook/nb_cover_art.png"
	look.chip_art_path = "res://assets/ui/notebook/nb_chip_green.png"
	look.photo_frame_path = "res://assets/ui/notebook/nb_photo_frame.png"
	NbFontWarm.attach(root)
	var x: float = 80.0
	for t in ["ROSTER", "ARCHIVE"]:
		var book := ClosedNotebook.new(t, NotebookCoverArt.STYLE_ARCHIVE if t == "ARCHIVE" else NotebookCoverArt.STYLE_ROSTER)
		book.fit(Vector2(420.0, 560.0), 2.2)
		book.rotation_degrees = 0.0
		_put(root, book, Vector2(x, 60.0))
		x += 470.0
	var photo: Control = NotebookPieces.photo("GHOST", "GHOST", "GHOST", 260.0, 3, -3.0)
	photo.position = Vector2(1060.0, 50.0)
	root.add_child(photo)
	var imp := load("res://content/b/implant/b_implant_acidtip.tres") as BImplantData
	var chip: Control = NotebookPieces.implant_big(imp, 200.0, 1)
	chip.position = Vector2(1400.0, 80.0)
	root.add_child(chip)
	# the proposed graffiti hook: GraffitiPaint.paint in a draw callback (what draw_graffiti could call)
	var c := Control.new()
	c.size = Vector2(1400.0, 300.0)
	c.position = Vector2(80.0, 700.0)
	c.draw.connect(func() -> void:
		GraffitiPaint.paint(c, Vector2(20.0, 150.0), "ROSTER", 120, 11)
		GraffitiPaint.paint(c, Vector2(560.0, 150.0), "GHOST", 120, 4)
		NotebookPieces.draw_graffiti(c, Vector2(1000.0, 150.0), "GHOST", 120, Color("#FF3DA8"), 2))
	root.add_child(c)


## NB1b: the graffiti titles on white label boxes (the way they sit on the notebook covers): GraffitiPaint for three words.
func _titles(root: Control) -> void:
	NbFontWarm.attach(root)
	var words: Array = [["ROSTER", Vector2(60.0, 70.0), 160], ["ARCHIVE", Vector2(990.0, 70.0), 160], ["GHOST", Vector2(60.0, 520.0), 150], ["BREAKER", Vector2(990.0, 520.0), 150]]
	for w in words:
		var box := Control.new()
		box.position = w[1]
		box.size = Vector2(870.0, 400.0)
		var word: String = w[0]
		var px: int = w[2]
		box.draw.connect(func() -> void:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color("#F6F4EE")
			sb.set_corner_radius_all(20)
			box.draw_style_box(sb, Rect2(Vector2.ZERO, box.size))
			var f := GraffitiTitle.face()
			var tw: float = f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * GraffitiPaint.OVERLAP_K
			GraffitiPaint.paint(box, Vector2((box.size.x - tw) * 0.5, 250.0), word, px))
		root.add_child(box)


## NB1b.3: the implants with the longest names, through the notebook's real implant piece (post-it fitted): a row at the
## dossier's chip size, then three at twice that.
func _chips(root: Control) -> void:
	NbFontWarm.attach(root)
	var ids: Array[String] = ["buffered", "chainrx", "clusterpack", "acidtip", "autodoc", "antibody"]
	for i in ids.size():
		var d := load("res://content/b/implant/b_implant_%s.tres" % ids[i]) as BImplantData
		var x: float = 60.0 + float(i) * 300.0
		var paper := ColorRect.new()
		paper.color = Color("#F6F4EE")
		paper.position = Vector2(x - 20.0, 80.0)
		paper.size = Vector2(290.0, 190.0)
		root.add_child(paper)
		var c: Control = NotebookPieces.implant_big(d, 92.0, i)
		c.position = Vector2(x, 100.0)
		root.add_child(c)
	for i in 3:
		var d := load("res://content/b/implant/b_implant_%s.tres" % ids[i]) as BImplantData
		var x: float = 60.0 + float(i) * 620.0
		var paper := ColorRect.new()
		paper.color = Color("#F6F4EE")
		paper.position = Vector2(x - 20.0, 330.0)
		paper.size = Vector2(600.0, 460.0)
		root.add_child(paper)
		var c: Control = NotebookPieces.implant_big(d, 184.0, i)
		c.position = Vector2(x, 360.0)
		root.add_child(c)
