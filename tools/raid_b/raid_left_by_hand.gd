extends Control
## A raid left in the middle for the title and taken up again with CONTINUE, in the real picture and with a real save; before that HQ and CREW over the raid.
## Writes a picture of each, and says how long it takes.
##   godot --path . res://tools/raid_b/raid_left_by_hand.tscn -- --out=<folder> [--moves=12] [--seed=2]

const PATIENCE := 90.0

var _game := BGame.new()
var _t := 0.0
var _out := "user://"


func _process(delta: float) -> void:
	_t += delta


func _said(name_: String, otherwise: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name_):
			return a.trim_prefix(name_)
	return otherwise


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_out = _said("--out=", _out)
	BCityPage.forced = true
	BCampaignSession.dev_allowed = true
	await get_tree().process_frame
	_game.session_log_on = false
	_game.autosave = false
	add_child(_game)
	_game.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_game.gs = BCampaignSession.new_campaign(int(_said("--seed=", "2")))
	_game.save_path = _game.slots.path(3) if _game.slots.has_method(&"path") else _game.save_path
	var g := _game.gs
	for i in g.pick_n():
		g.move("op:%s" % g.c.cand[0].cls)
	g.move("start")
	g.move("dev:heat:%d" % g.K.lv(g.cr.heat_mark_levers[0]))
	_game.autosave = true
	_game.refresh()
	await _until(func() -> bool: return _page() != null and _page().sign_of(&"raid") != null)
	_page().sign_of(&"raid").pressed.emit()
	await _until(func() -> bool: return _page().raid.trip != null and _page().raid.trip.coming != null and _page().raid.trip.coming.hand.verb.visible)
	_page().raid.trip.coming.hand.complete_motion()
	_page().raid.trip.coming.to_the_posts.emit()
	var trip := _page().raid.trip
	await _until(func() -> bool: return not trip.posts.motion_running())
	await _wait(3.0)
	var live := trip.live
	while live.moves.size() < int(_said("--moves=", "12")):
		if not live.is_busy():
			var move := RaidLivePlayer.next(live)
			live.play({"do": "step"} if move["do"] == "go" else move)
			trip.board.finish()
		await get_tree().process_frame
	await _wait(2.0)
	await _shot("1_board")
	for id: StringName in [&"hq", &"crew"]:
		WorldPanels.layer().open(id)
		await _wait(1.2)
		await _shot("2_%s" % id)
	WorldPanels.layer().close_now()
	var from := Time.get_ticks_usec()
	print("saved: %s, in %.1f ms" % [_game.save_game(true), (Time.get_ticks_usec() - from) / 1000.0])
	var was := live.model.frames[-1] as Dictionary
	var moves := live.moves.size()
	_game._to_title()
	await _until(func() -> bool: return _game.view is BTitleView)
	await _wait(3.0)
	await _shot("3_title")
	_t = 0.0
	print("continue: ", (_game.view as BTitleView).press_continue())
	for i in 6:
		await _wait(0.5)
		await _shot("4_back_%d" % i)
	await _until(func() -> bool: return _page() != null and _page().raid != null and _page().raid.trip != null and _page().raid.trip.board != null)
	print("the board is there after %.2f s" % _t)
	await _wait(1.0)
	await _shot("5_again")
	var now := _page().raid.trip.live
	print("moves %d of %d, the same picture: %s" % [now.moves.size(), moves, now.model.frames[-1] == was])
	get_tree().quit()


func _page() -> BCityPage:
	return _game.view as BCityPage


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _until(done: Callable) -> void:
	var from := _t
	while not done.call():
		if _t - from > PATIENCE:
			print("STUCK at %s" % [_game.view])
			get_tree().quit(1)
			return
		await get_tree().process_frame


func _shot(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join("%s.png" % name_))
	print("%5.2f %s" % [_t, name_])
