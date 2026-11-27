extends Node
## PRS2 capture pack: the netrun-complete page on a full roster (`reward_full`), after selling one (`reward_sold`), the ROSTER notebook with
## bench / active (`roster`), the HQ crew file (`hq`) and the raid setup choosing the active crew (`raid_setup`). Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_prs2_capture.tscn -- --out=<dir>`.

const SCENE := "res://scenes/b/b_game.tscn"
const SEED := 7
const SETTLE := 90
const MAX_STEPS := 1500
const RICH := 70

var out_dir: String = "user://b_prs2_capture"
var game: BGame = null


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
	print("b_prs2_capture: ", name)


func _until_screen(screen: String) -> void:
	for i in 3600:
		if game.gs != null and game.gs.c.screen == screen:
			return
		await get_tree().process_frame


func _fresh() -> void:
	if game != null:
		remove_child(game)
		game.queue_free()
		await _frames(2)
	game = load(SCENE).instantiate()
	game.save_path = "user://b_prs2_capture.save"
	add_child(game)
	await _frames(10)


## Fills the roster to `n` through the rules' own add_op.
func _fill(n: int) -> void:
	var g: BCampaignSession = game.gs
	var i: int = 0
	while g.c.crew.size() < n:
		var k: String = String(g.cr.op_classes[i % g.cr.op_classes.size()])
		var roll: Array[BOperativeState] = g.roll_set(PackedStringArray([k]))
		g.add_op(k, roll[0])
		i += 1


func _run() -> void:
	await _fresh()
	var title: Control = game.view
	title.call("press_new")
	(title.get("seed_edit") as LineEdit).text = str(SEED)
	title.call("confirm_new")
	await _until_screen(BCampaignState.SCREEN_OPS)
	game.gs.move("op:" + game.gs.c.cand[1].cls)
	game.gs.move("start")
	BJumpDriver.enable()
	var d := BJumpDriver.new()
	d.gs = game.gs
	for n in MAX_STEPS:
		if game.gs.c.screen == BCampaignState.SCREEN_NRWARD:
			break
		var m: String = d.next_move(BJumpDriver.HQ_READY)
		if m == "":
			break
		game.gs.move(m)
	_fill(game.gs.roster_cap())
	game.gs.c.credits = RICH
	game.gs.c.nr = [game.gs._nr_entry("op"), game.gs._nr_entry("imp"), game.gs._nr_entry("wpn")]
	game.refresh()
	await _shot("reward_full")
	game.gs.move("sell:%d" % game.gs.c.crew[-1].id)
	game.refresh()
	await _shot("reward_sold")
	game.gs.move("nr:skip")
	if not game.gs.c.adv.is_empty():
		game.gs.move("advance:no")
	game.refresh()
	await _frames(20)
	if game.view.has_method("open_roster"):
		game.view.call("open_roster")
	await _shot("roster")
	if game.view.has_method("close_roster"):
		game.view.call("close_roster")
	game.open_hq()
	await _shot("hq")
	await _fresh()
	game.start_jump(BJumpDriver.RAID_INCOMING)
	await _frames(5)
	_fill(game.gs.roster_cap())
	game.gs.move("bench:%d" % game.gs.active_crew()[0].id)
	game.refresh()
	await _shot("raid_setup", 120)
	get_tree().quit()
