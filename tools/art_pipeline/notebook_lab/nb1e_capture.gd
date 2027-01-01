extends Node
## NB1e: the in-place capture of the generated notebook covers on the real ClosedNotebook (with the NB1b..NB1e patches applied in a
## throwaway state): the ROSTER and ARCHIVE covers, a big ROSTER for the title close-up, a strip of 4 ROSTER covers with different
## seeds, and a hash check that the same seed paints the same pixels twice. Dev tooling: its strings are lab text.
##   python tools/run_windowed.py --log <log> --timeout 300 -- res://tools/art_pipeline/notebook_lab/nb1e_capture.tscn -- --out=D:/rc_tmp/critic/ui/nb1e
## User args: --out=<dir>.

const DESK := Color("#262A31")
const SETTLE_FRAMES := 4
const STRIP_SEEDS: Array[int] = [11, 13, 17, 19]

var _out: String = "user://nb1e"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out) if _out.begins_with("user://") else _out)
	_run.call_deferred()


func _run() -> void:
	NbFontWarm.attach(self)
	NotebookLook.shared().graffiti_font_path = GraffitiTitle.FONT_PATH  # the shared look is edited in memory only (nothing saved)
	var hashes: Array[int] = []
	await _shoot("roster", Vector2i(520, 640), [["ROSTER", NotebookCoverArt.STYLE_ROSTER, -1, Vector2(420.0, 560.0), Vector2(50.0, 40.0)]], hashes)
	await _shoot("roster_again", Vector2i(520, 640), [["ROSTER", NotebookCoverArt.STYLE_ROSTER, -1, Vector2(420.0, 560.0), Vector2(50.0, 40.0)]], hashes)
	await _shoot("archive", Vector2i(520, 640), [["ARCHIVE", NotebookCoverArt.STYLE_ARCHIVE, -1, Vector2(420.0, 560.0), Vector2(50.0, 40.0)]], hashes)
	await _shoot("big", Vector2i(900, 1180), [["ROSTER", NotebookCoverArt.STYLE_ROSTER, -1, Vector2(840.0, 1120.0), Vector2(30.0, 30.0)]], hashes)
	var strip: Array = []
	for i in STRIP_SEEDS.size():
		strip.append(["ROSTER", NotebookCoverArt.STYLE_ROSTER, STRIP_SEEDS[i], Vector2(420.0, 560.0), Vector2(30.0 + float(i) * 460.0, 40.0)])
	await _shoot("strip", Vector2i(1900, 640), strip, hashes)
	print("NB1E_HASH same_seed_same_pixels=%s roster=%d again=%d" % [hashes[0] == hashes[1], hashes[0], hashes[1]])
	print("NB1E_CAPTURE done")
	get_tree().quit(0)


func _shoot(shot_name: String, px: Vector2i, books: Array, hashes: Array[int]) -> void:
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
	for b in books:
		var book := ClosedNotebook.new(b[0], b[1])
		book.cover_seed = b[2]
		book.fit(b[3], 2.2)
		book.rotation_degrees = 0.0
		book.position = b[4]
		root.add_child(book)
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	_redraw_all(root)
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	var img: Image = vp.get_texture().get_image()
	hashes.append(hash(img.get_data()))
	var path: String = "%s/nb1e_%s.png" % [_out, shot_name]
	print("NB1E_CAPTURE %s err=%d" % [path, img.save_png(path if not path.begins_with("user://") else ProjectSettings.globalize_path(path))])
	vp.queue_free()


func _redraw_all(n: Node) -> void:
	if n is CanvasItem:
		(n as CanvasItem).queue_redraw()
	for c in n.get_children():
		_redraw_all(c)
