extends Node
## NB1w timing: the first open of each notebook cover (ROSTER on the map dock, ARCHIVE door, SLAP STACK in the shop and under the
## fight), cold (`--warm=0`) or after `BGame.warm_covers()` (`--warm=1`): prints the ms the first frame with that cover took, and
## the warm call's own cost. Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_nb1w_capture.tscn -- --warm=1`.

var warm: bool = false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--warm="):
			warm = a.substr(7) == "1"
	_run.call_deferred()


func _first_frame_ms(nb: ClosedNotebook) -> float:
	var t0: int = Time.get_ticks_usec()
	add_child(nb)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return float(Time.get_ticks_usec() - t0) / 1000.0


func _run() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if warm:
		var t0: int = Time.get_ticks_usec()
		var n: int = BGame.warm_covers()
		print("nb1w: warm_covers %d motifs %.1f ms" % [n, float(Time.get_ticks_usec() - t0) / 1000.0])
	var look: NotebookLook = NotebookLook.shared()
	var roster := ClosedNotebook.new(tr("ROSTER"))
	print("nb1w: ROSTER %.1f ms" % await _first_frame_ms(roster))
	var arch := ClosedNotebook.new(tr("ARCHIVE"), NotebookCoverArt.STYLE_ARCHIVE)
	arch.fit(BHqScreen.DOOR_COVER, BHqScreen.DOOR_COVER_WORD)
	print("nb1w: ARCHIVE %.1f ms" % await _first_frame_ms(arch))
	var slap := ClosedNotebook.new(tr("SLAP STACK"))
	slap.fit(BOfferView.BOOK_SIZE, BOfferView.BOOK_WORD)
	print("nb1w: SLAP STACK shop %.1f ms" % await _first_frame_ms(slap))
	var fight := ClosedNotebook.new(tr("SLAP STACK"))
	fight.fit(BGame.fight_cover_size(), 1.0)
	print("nb1w: SLAP STACK fight %.1f ms" % await _first_frame_ms(fight))
	print("nb1w: done ", look.closed_size)
	get_tree().quit(0)
