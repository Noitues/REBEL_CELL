extends Control
## Film of HQ in the game itself: the city map, HQ opened over it, a book opened and put back, HQ closed.
##   bash tools/cloud/render.sh out.avi 15 res://tools/hq_table/hq_table_game.tscn -- [--book=0..3]

const SEED := 2
const READ_S := 1.2


func _ready() -> void:
	var place := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--book="):
			place = int(a.trim_prefix("--book="))
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	BJumpDriver.enable()
	var game := BGame.new()
	game.save_path = "user://hq_table_film.json"
	game.autosave = false
	game.session_log_on = false
	add_child(game)
	game.new_campaign(SEED)
	while game.gs == null:
		await get_tree().process_frame
	var d := BJumpDriver.new()
	d.gs = game.gs
	while game.gs.c.screen != BCampaignState.SCREEN_MAP:
		game.gs.move(d.next_move(BJumpDriver.HQ_READY))
	game.gs.c.credits = 60
	game.refresh()
	await _wait(READ_S)
	var t := Time.get_ticks_msec()
	game.open_hq()
	print("HQ opened in %d ms" % (Time.get_ticks_msec() - t))
	var table := game.overlay as HqTable
	await _wait(READ_S)
	t = Time.get_ticks_msec()
	table.pick(place)
	print("book laid out in %d ms" % (Time.get_ticks_msec() - t))
	while table.moving():
		await get_tree().process_frame
	await _wait(READ_S)
	table.put_back()
	while table.picked_place >= 0:
		await get_tree().process_frame
	table.closed.emit()
	await _wait(READ_S)
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
