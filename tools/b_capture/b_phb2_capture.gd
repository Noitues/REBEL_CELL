extends Node
## PHB2 capture pack: `--part=pages` (default): the ROSTER spread (`roster`), the HQ with the full-size ARCHIVE top at its foot and the
## doctrine wheel with every slot open (`hq`); `--part=stash`: the stash box after (`stash_after`) and at its old size (`stash_before`);
## `--part=deck`: the reward deck page (`deck`). Windowed only (one part per run, the city's 3D leaks render IDs over a long run):
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_phb2_capture.tscn -- --out=<dir> --part=stash`.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const SETTLE := 40
const MAX_STEPS := 6000

var out_dir: String = "user://b_phb2_capture"
var part: String = "pages"
var game: BGame = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--part="):
			part = a.substr(7)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await _frames(SETTLE)
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("b_phb2_capture: ", name)


func _clear() -> void:
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()


func _run() -> void:
	match part:
		"stash":
			await _stash()
		"deck":
			await _deck()
		_:
			await _pages()
	print("b_phb2_capture: done ", part)
	get_tree().quit()


func _pages() -> void:
	var g := BCampaignSession.new_campaign(5)
	g.move("op:" + g.cr.op_classes[0])
	g.move("op:" + g.cr.op_classes[1])
	g.move("start")
	var rb := BRosterBook.new().setup(g, -1)
	add_child(rb)
	await _shot("roster")
	rb.open_op(g.c.crew[0].id)  # PHB3: the operative spread (two equal pages)
	await _shot("roster_op")
	_clear()
	var hq: Control = (load("res://scenes/b/b_hq.tscn") as PackedScene).instantiate()
	add_child(hq)
	hq.call("setup", g)
	await _shot("hq")


func _show(gs: BCampaignSession) -> BRewardScreen:
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	game.gs = gs
	game.refresh()
	await _frames(10)
	return game.view as BRewardScreen


func _stash() -> void:
	var gs := BCampaignSession.new_campaign(2)
	for n in MAX_STEPS:
		if gs.c.screen == BCampaignState.SCREEN_EVENT and gs.c.offer != null:
			break
		gs.move(Driver.next_move(gs))
	var v: BRewardScreen = await _show(gs)
	await _shot("stash_after")
	var box: Control = v.find_child("StashBox", true, false)
	if box != null:
		box.scale = Vector2.ONE
		box.position = BRewardScreen.STASH_AT
	await _shot("stash_before")


func _deck() -> void:
	var gs := BCampaignSession.new_campaign(7)
	for n in MAX_STEPS:
		if gs.c.screen == BCampaignState.SCREEN_REWARD:
			break
		gs.move(Driver.next_move(gs))
	var v: BRewardScreen = await _show(gs)
	v.open_stack()
	await _shot("deck")
