extends Node
## NB2: the closed notebooks at their host sizes, the whole cover and the strip a parked book shows
## (`NotebookCover.parked_visible_h`), as PNGs in `--out=<dir>` with the prefix `--tag=<nb1w|nb2>`. Windowed only:
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_nb2_capture.tscn -- --out=D:/rc_tmp/nb2/c --tag=nb2`.

var out_dir: String = "D:/rc_tmp/nb2/c"
var tag: String = "nb2"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--tag="):
			tag = a.substr(6)
	_run.call_deferred()


func _shot(nb: ClosedNotebook, name_s: String) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(nb.size)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	vp.add_child(nb)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	img.save_png("%s/%s_%s_full.png" % [out_dir, tag, name_s])
	var vis: int = ceili(NotebookCover.parked_visible_h(nb.size.y, 1.4 if nb.shows_lines() else 1.0))
	img.get_region(Rect2i(0, 0, img.get_width(), vis)).save_png("%s/%s_%s_park.png" % [out_dir, tag, name_s])
	print("nb2: %s %s parked_h %d" % [name_s, nb.size, vis])
	vp.queue_free()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	await get_tree().process_frame
	var look: NotebookLook = NotebookLook.shared()
	var roster := ClosedNotebook.new(tr("ROSTER"))
	roster.size = look.closed_size
	await _shot(roster, "roster")
	var roster_big := ClosedNotebook.new(tr("ROSTER"))
	roster_big.fit(Vector2(280.0, 340.0), 1.0)
	await _shot(roster_big, "roster_big")
	var arch := ClosedNotebook.new(tr("ARCHIVE"), NotebookCoverArt.STYLE_ARCHIVE)
	arch.fit(Vector2(280.0, 340.0), 1.0)
	await _shot(arch, "archive_big")
	var arch_door := ClosedNotebook.new(tr("ARCHIVE"), NotebookCoverArt.STYLE_ARCHIVE)
	arch_door.fit(BHqScreen.DOOR_COVER, BHqScreen.DOOR_COVER_WORD)
	await _shot(arch_door, "archive_door")
	var shop := ClosedNotebook.new(tr("SLAP STACK"))
	shop.fit(BOfferView.BOOK_SIZE, BOfferView.BOOK_WORD)
	await _shot(shop, "slap_shop")
	var fight := ClosedNotebook.new(tr("SLAP STACK"))
	fight.fit(BGame.fight_cover_size(), 1.0)
	await _shot(fight, "slap_fight")
	print("nb2: done")
	get_tree().quit(0)
