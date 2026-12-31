extends Node
## NB1: bakes the notebook kit's texture slots (A-202: drawn by Godot code, baked by this tool, PNGs committed):
##   assets/ui/notebook/nb_cover_art.png      NotebookLook.cover_art_path   (ROSTER cover body, no spine, label left clear; NB1e: an OPTIONAL
##                                            cache of `NotebookCover.generate`, never the source: with the path empty the cover is generated)
##   assets/ui/notebook/nb_cover_art_archive.png   the ARCHIVE cover (same path + "_archive", see NB1b patch)
##   assets/ui/notebook/nb_chip_<way>.png     NotebookLook.chip_art_path    (one per colourway: green blue magenta gold)
##   assets/ui/notebook/nb_photo_frame.png    NotebookLook.photo_frame_path (the instant-photo card, window left dark)
## Needs the real renderer (windowed, from a worktree, holding D:/rc_tmp/critic/godot_slot3.lock):
##   python tools/run_windowed.py --log <log> --timeout 300 -- res://tools/art_pipeline/notebook_lab/notebook_bake.tscn
## User arg --covers-only bakes just the two covers. Same code = same images (NbHash).

const DIR := "res://assets/ui/notebook/"
const COVER_SIZE := Vector2i(560, 740)
const CHIP_PX := 256
## The photo card as NotebookPieces.photo lays it out: width 256, pad = look.photo_pad, picture height = 1.12 x its width.
const PHOTO_W := 256
const PHOTO_PAD_K := 0.07
const PHOTO_H_K := 1.12
const COVER_SEED := 11
const COVER_SEED_ARCHIVE := 24
const SETTLE_FRAMES := 4
const WAYS: Array[String] = ["green", "blue", "magenta", "gold"]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var covers_only: bool = OS.get_cmdline_user_args().has("--covers-only")
	# NB1b: one cover per notebook (ROSTER = nb_cover_art, ARCHIVE = nb_cover_art_archive; seeds differ)
	for entry in [["nb_cover_art", COVER_SEED], ["nb_cover_art_archive", COVER_SEED_ARCHIVE]]:
		var cover := NotebookCover.new(int(entry[1]), Vector2(COVER_SIZE))
		cover.baked = true
		await _bake(cover, COVER_SIZE, String(entry[0]))
	if covers_only:
		print("NOTEBOOK_BAKE done (covers only)")
		get_tree().quit(0)
		return
	for i in WAYS.size():
		var chip := NbChip.new(i as NbChip.Colourway, Vector2(CHIP_PX, CHIP_PX))
		chip.chip_seed = i + 1
		chip.window_style = i as NbChip.Die
		await _bake(chip, Vector2i(CHIP_PX, CHIP_PX), "nb_chip_%s" % WAYS[i])
	var pad: float = float(PHOTO_W) * PHOTO_PAD_K
	var frame_h: int = roundi((float(PHOTO_W) - pad * 2.0) * PHOTO_H_K + pad * 2.0)
	var frame := NbPhotoFrame.new(Vector2(PHOTO_W, frame_h))
	frame.side_k = PHOTO_PAD_K
	frame.top_k = pad / float(frame_h)
	frame.bottom_k = frame.top_k
	frame.flat = true
	await _bake(frame, Vector2i(PHOTO_W, frame_h), "nb_photo_frame")
	print("NOTEBOOK_BAKE done")
	get_tree().quit(0)


func _bake(c: Control, px: Vector2i, file: String) -> void:
	var vp := SubViewport.new()
	vp.size = px
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	vp.add_child(c)
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	_redraw_all(c)
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	var img: Image = vp.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(DIR + file + ".png")
	print("NOTEBOOK_BAKE %s err=%d" % [path, img.save_png(path)])
	vp.queue_free()


func _redraw_all(n: Node) -> void:
	if n is CanvasItem:
		(n as CanvasItem).queue_redraw()
	for c in n.get_children():
		_redraw_all(c)
