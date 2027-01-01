extends Node
## Captures of the D1 end memo: won (the golden seed 2 campaign replayed), lost (the same campaign, the HQ overrun), and a lost memo mid-arrival.
## Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_look_capture.tscn -- --out=<dir>`.

const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const SETTLE := 150
## Frames to run after the last shot so the freed scenes are gone before the quit.
const QUIT_FRAMES := 5

var out_dir: String = "user://b_look_capture"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String, settle: int = SETTLE) -> void:
	await _frames(settle)
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("b_look_capture: ", name)


func _clear() -> void:
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()


func _run() -> void:
	var rp: Dictionary = Golden.replay("01_seed2_won.json")
	var gs: BCampaignSession = rp["session"]
	var end := (load("res://scenes/b/b_end.tscn") as PackedScene).instantiate() as BEndScreen
	add_child(end)
	end.setup(gs)
	await _shot("end_won")
	gs.c.result = "lost"
	gs.c.end_kind = "hq"
	gs.c.hq_hp = 0
	end.setup(gs)
	await _shot("end_lost_mid_arrival", 6)
	await _shot("end_lost")
	print("b_look_capture: done")
	# Free what the pack holds before the quit (the segfault on exit): the scenes and the session first, then a few frames.
	_clear()
	end = null
	gs = null
	rp.clear()
	await _frames(QUIT_FRAMES)
	get_tree().quit(0)
