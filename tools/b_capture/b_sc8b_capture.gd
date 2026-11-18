extends Node
## SC8b capture pack: the campaign end screens after the data fixes: the win (golden seed 2), the loss by HQ (city
## campaign seed 7, the HQ overrun as the rules set it), the loss at the boss (end_kind "boss"). Each shot waits for the
## arrival to finish. Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_sc8b_capture.tscn -- --out=<dir>`.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const CAMPAIGN_SEED := 7
const MAX_STEPS := 6000
const SETTLE := 30
const ARRIVAL_WAIT_CAP := 1200
const PHOTO_WAIT_CAP := 1800
const QUIT_FRAMES := 5

var out_dir: String = "user://b_sc8b_capture"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await _frames(SETTLE)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("b_sc8b_capture: ", name)


func _city(kind: String) -> BCampaignSession:
	var g := BCampaignSession.new_campaign(CAMPAIGN_SEED, null, null, BCitySource.maker())
	for i in MAX_STEPS:
		if g.c.screen in [BCampaignState.SCREEN_END, BCampaignState.SCREEN_BRIEF]:
			break
		var m: String = Driver.next_move(g)
		if m == "" or not bool(g.move(m)["ok"]):
			break
	var c: BCampaignState = g.c
	c.screen = BCampaignState.SCREEN_END
	c.result = "lost"
	c.end_kind = kind
	if kind == "hq":
		c.hq_hp = 0
	return g


func _show(g: BCampaignSession, name: String) -> void:
	var end := (load("res://scenes/b/b_end.tscn") as PackedScene).instantiate() as BEndScreen
	add_child(end)
	end.setup(g)
	for i in ARRIVAL_WAIT_CAP:
		if not end.motion_running():
			break
		await get_tree().process_frame
	for i in PHOTO_WAIT_CAP:
		if not (end.photo is BEndCityPhoto) or (end.photo as BEndCityPhoto).developed() or end.photo.get("_vp") == null:
			break
		await get_tree().process_frame
	await _shot(name)
	remove_child(end)
	end.queue_free()


func _run() -> void:
	await _show(Golden.replay("01_seed2_won.json")["session"], "win")
	await _show(_city("hq"), "lose_hq")
	await _show(_city("boss"), "lose_boss")
	print("b_sc8b_capture: done")
	await _frames(QUIT_FRAMES)
	get_tree().quit(0)
