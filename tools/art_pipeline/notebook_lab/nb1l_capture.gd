extends Node
## NB1l: ROSTER covers on the real ClosedNotebook (NB1b..NB1e patches applied in a throwaway state), one led by each category given,
## with the title, laid out in a grid; and the hero skull at 2x. Dev tooling: its strings are lab text.
##   python tools/run_windowed.py --log <log> --timeout 300 -- res://tools/art_pipeline/notebook_lab/nb1l_capture.tscn -- --out=<dir> --cats=a,b,c [--name=roster_1]

const DESK := Color("#262A31")
const SETTLE_FRAMES := 4
const SEED_SEARCH := 600
const BOOK := Vector2(420.0, 560.0)
const PER_ROW := 3

var _out: String = "user://nb1l"
var _cats: PackedStringArray = PackedStringArray()
var _name: String = "roster"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--cats="):
			_cats = a.substr(7).split(",")
		elif a.begins_with("--name="):
			_name = a.substr(7)
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	NbFontWarm.attach(self)
	NotebookLook.shared().graffiti_font_path = GraffitiTitle.FONT_PATH  # in memory only
	var books: Array = []
	for c in _cats:
		var found: int = -1
		for s in range(1, SEED_SEARCH):
			if String(NotebookCover.cover_categories(s)[0]) == c:
				found = s
				break
		print("NB1L_CAPTURE %s seed=%d" % [c, found])
		if found >= 0:
			books.append(found)
	var rows: int = ceili(float(books.size()) / float(PER_ROW))
	var px := Vector2i(PER_ROW * 460 + 20, rows * 600 + 20)
	var vp := SubViewport.new()
	vp.size = px
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var root := Control.new()
	root.size = Vector2(px)
	vp.add_child(root)
	var bg := ColorRect.new()
	bg.color = DESK
	bg.size = Vector2(px)
	root.add_child(bg)
	for i in books.size():
		var book := ClosedNotebook.new("ROSTER", NotebookCoverArt.STYLE_ROSTER)
		book.cover_seed = books[i]
		book.fit(BOOK, 2.2)
		book.rotation_degrees = 0.0
		book.position = Vector2(30.0 + float(i % PER_ROW) * 460.0, 30.0 + float(i / PER_ROW) * 600.0)
		root.add_child(book)
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	_redraw_all(root)
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	var path: String = "%s/nb1l_%s.png" % [_out, _name]
	print("NB1L_CAPTURE %s err=%d" % [path, vp.get_texture().get_image().save_png(path)])
	print("NB1L_CAPTURE done")
	get_tree().quit(0)


func _redraw_all(n: Node) -> void:
	if n is CanvasItem:
		(n as CanvasItem).queue_redraw()
	for c in n.get_children():
		_redraw_all(c)
