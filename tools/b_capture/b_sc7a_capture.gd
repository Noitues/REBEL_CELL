extends Node
## SC7a capture pack: the fight screen (A4: wheel up, half-page PAYLOADS hand, UNDO / SEND IT in the bottom corners) in a
## real seeded Campaign B played (the flow driver's moves, no street) to its first fight, the fight view alone on the
## night backdrop at the body's place under the top bar. Shots: `hand` (the page at rest), `held` (a payload carried over
## a target wedge: grease loops, the drop readout), `flip` (END TURN with a new hand drawn: the page mid-way through its
## flip; needs live motion, so windowed). `--tag=before|after` prefixes the names. Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_sc7a_capture.tscn -- --out=<dir> [--tag=after] [--seed=N]`.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const VIEW := preload("res://scripts/ui/b/b_fight_view.gd")
const SETTLE := 20
const MAX_STEPS := 6000
## The body's top (px) under the game's top bar and the view's size there.
const BODY_TOP := 34.0
const VIEW_SIZE := Vector2(1280, 686)
## Cap (frames) on the wait for the page flip to show after END TURN, and the frames into it for the mid-way shot.
const FLIP_WAIT_CAP := 900
const FLIP_MID_FRAMES := 12
const QUIT_FRAMES := 5

var out_dir: String = "user://b_sc7a_capture"
var tag: String = "after"
var campaign_seed: int = 7
var gs: BCampaignSession = null
var view: Control = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--tag="):
			tag = a.substr(6)
		elif a.begins_with("--seed="):
			campaign_seed = int(a.substr(7))
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String, settle: int = SETTLE) -> void:
	await _frames(settle)
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("%s_%s.png" % [tag, name]))
	print("b_sc7a_capture: ", name)


func _at_fight() -> bool:
	return gs.c.screen == BCampaignState.SCREEN_FIGHT and gs.c.fight.outcome == ""


func _on_intent(m: String) -> void:
	gs.move(m)
	view.call("refresh", gs)


func _run() -> void:
	gs = BCampaignSession.new_campaign(campaign_seed)
	for n in MAX_STEPS:
		if _at_fight():
			break
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m)["ok"]):
			break
	if not _at_fight():
		print("b_sc7a_capture: no fight reached")
		get_tree().quit(1)
		return
	var bg := ColorRect.new()
	bg.color = Palette.NIGHT_STREET
	bg.size = Vector2(1280, 720)
	add_child(bg)
	view = VIEW.new()
	view.position = Vector2(0, BODY_TOP)
	view.size = VIEW_SIZE
	add_child(view)
	view.connect("intent", _on_intent)
	view.call("refresh", gs)
	await _shot("hand", 30)
	var fs: TakeoverSession = gs.ss.fs
	for hi in fs.s.deck.hand.size():
		var c: TakeoverCardState = fs.s.deck.hand[hi]
		if TakeoverSession.TARGETED.has(fs.C.card(c.k).target) and fs.why_not(c).is_empty():
			var seg: int = -1
			for i in fs.s.segs.size():
				if fs.can_target(c, i):
					seg = i
					break
			view.call("begin_carry", hi) if view.has_method("begin_carry") else view.call("press_card", hi)
			view.call("set_hover", seg)
			if view.has_method("carry_to"):
				view.call("carry_to", view.call("content_point", seg) + Vector2(24, 26))
			await _shot("held")
			view.call("set_hover", -1)
			view.call("press_card", hi)  # clicking it again puts it back
			break
	await _frames(SETTLE)
	view.call("_commit_pressed")
	for i in FLIP_WAIT_CAP:
		await get_tree().process_frame
		if view.has_node("PageFlip"):
			break
	await _shot("flip", FLIP_MID_FRAMES)
	await _frames(QUIT_FRAMES)
	get_tree().quit()
