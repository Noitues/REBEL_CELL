extends Node
## Netrun FASTPATH rev 2, R0 (debug only, never the shipped path): replays a recorded kit layout (kit_proof.py --record's
## proof_layout.json, or a planner's entries in the same form) on NetrunKitStage at the proof's camera (the whole layout at
## 1:1), and saves the frame at full size and LANCZOS-downscaled to the layout's `downscale` (the proof's 1920x1080), for
## the pixel diff against the proof. It proves the stage's drawer apart from the planner. Windowed only:
##   python tools/run_windowed.py --log <log> -- res://tools/b_capture/netrun_replay_capture.tscn -- \
##       --layout=<json> --out=<dir> [--art=<folder for sprites the game kit leaves out>] [--tags=backdrop,room,ui]
## Saves <out>/replay_full.png and <out>/replay_1920.png; prints NRREPLAY lines.

const SETTLE := 8

var _layout := "res://tests/fixtures/netrun/proof_layout_e7.json"
var _out := "user://netrun_replay"
var _art := ""
var _tags := PackedStringArray()
## --direct: the stage at the downscale size, the camera zoomed to fit (the game's condition; no LANCZOS step).
var _direct := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--layout="):
			_layout = a.trim_prefix("--layout=")
		elif a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--art="):
			_art = a.trim_prefix("--art=")
		elif a.begins_with("--tags="):
			_tags = a.trim_prefix("--tags=").split(",")
		elif a == "--direct":
			_direct = true
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	var f := FileAccess.open(_layout, FileAccess.READ)
	if f == null:
		print("NRREPLAY no layout %s" % _layout)
		get_tree().quit(1)
		return
	var lay: Dictionary = JSON.parse_string(f.get_as_text()) as Dictionary
	var sz: Array = lay["size"]
	var ents: Array[Dictionary] = []
	for e: Variant in lay["entries"]:
		var d: Dictionary = e as Dictionary
		if _tags.is_empty() or _tags.has(String(d.get("tag", ""))):
			ents.append(d)
	var bgv: Array = lay["bg"]
	var bg := Color8(int(bgv[0]), int(bgv[1]), int(bgv[2]), int(bgv[3]))
	var stage := NetrunKitStage.new()
	stage.art_fallback = _art
	var ds: Array = lay.get("downscale", [1920, 1080])
	var full := Vector2(float(sz[0]), float(sz[1]))
	stage.size = Vector2i(int(ds[0]), int(ds[1])) if _direct else Vector2i(full)
	add_child(stage)
	stage.setup(CityView3D.CONFIG)
	var zk: float = float(stage.size.x) / full.x
	stage.camera.zoom = Vector2(zk, zk)
	stage.camera.position = full * 0.5
	stage.show_entries(ents, bg, Rect2(Vector2.ZERO, full))
	print("NRREPLAY layout=%s entries=%d size=%s" % [_layout, ents.size(), str(stage.size)])
	for i in SETTLE:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = stage.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	if _direct:
		img.save_png(_out.path_join("replay_1920.png"))
		print("NRREPLAY saved direct %s" % _out)
		get_tree().quit(0)
		return
	img.save_png(_out.path_join("replay_full.png"))
	img.resize(int(ds[0]), int(ds[1]), Image.INTERPOLATE_LANCZOS)
	img.save_png(_out.path_join("replay_1920.png"))
	print("NRREPLAY saved %s" % _out)
	get_tree().quit(0)
