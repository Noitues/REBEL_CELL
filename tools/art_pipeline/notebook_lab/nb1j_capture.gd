extends Node
## NB1j: captures generated notebook covers (NotebookCover, the Control form; no build patches needed) led by a chosen image
## category: for each category id given, the first seed from 1 whose lead is that category, at the design size. Dev tooling.
##   python tools/run_windowed.py --log <log> --timeout 300 -- res://tools/art_pipeline/notebook_lab/nb1j_capture.tscn -- --out=<dir> --cats=hacking,medical

const DESK := Color("#262A31")
const SETTLE_FRAMES := 4
const SEED_SEARCH := 400

var _out: String = "user://nb1j"
var _cats: PackedStringArray = PackedStringArray(["hacking", "medical"])


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--cats="):
			_cats = a.substr(7).split(",")
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	NbFontWarm.attach(self)
	for c in _cats:
		var found: int = -1
		for s in range(1, SEED_SEARCH):
			if String(NotebookCover.cover_categories(s)[0]) == c:
				found = s
				break
		if found < 0:
			print("NB1J_CAPTURE no seed for %s" % c)
			continue
		await _shoot(c, found)
	print("NB1J_CAPTURE done")
	get_tree().quit(0)


func _shoot(cat: String, p_seed: int) -> void:
	var size := Vector2i(NotebookCover.DESIGN_SIZE)
	var vp := SubViewport.new()
	vp.size = size + Vector2i(40, 40)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var bg := ColorRect.new()
	bg.color = DESK
	bg.size = Vector2(vp.size)
	vp.add_child(bg)
	var t0: int = Time.get_ticks_msec()
	NotebookCover.prewarm(p_seed, NotebookCover.DESIGN_SIZE)
	var ms: int = Time.get_ticks_msec() - t0
	var cover := NotebookCover.new(p_seed, NotebookCover.DESIGN_SIZE)
	cover.position = Vector2(20.0, 20.0)
	vp.add_child(cover)
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	cover.queue_redraw()
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	var img: Image = vp.get_texture().get_image()
	var path: String = "%s/nb1j_cover_%s.png" % [_out, cat]
	print("NB1J_CAPTURE %s seed=%d cats=%s prewarm_ms=%d err=%d" % [path, p_seed, str(NotebookCover.cover_categories(p_seed)), ms, img.save_png(path)])
	vp.queue_free()
