extends Node
## PTH1 capture pack: sticker handling. Fight shots (seed 7's first fight): `hover` (a sticker's dog-eared corner), `peel`
## (a sticker mid-peel, carried), `valid` (carried over a legal wedge: the sticker and a pen circle only), `hub` (an unaimed
## sticker over the wheel: the pen circle round the hub), `nudge` (a NUDGE carried: the two arrows), `deleted`, `stack` (the
## sheets); then the reward page (`reward`: the Slap Stack dog-ear). Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_pth1_capture.tscn -- --out=<dir> [--seed=N]`.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const VIEW := preload("res://scripts/ui/b/b_fight_view.gd")
const SETTLE := 20
const MAX_STEPS := 6000
const BODY_TOP := 34.0
const VIEW_SIZE := Vector2(1280, 686)
const QUIT_FRAMES := 5
const EXTRA_DELETED := 8

var out_dir: String = "user://b_pth1_capture"
var campaign_seed: int = 7
var gs: BCampaignSession = null
var view: Control = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--seed="):
			campaign_seed = int(a.substr(7))
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String, settle: int = SETTLE) -> void:
	await _frames(settle)
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("%s.png" % name))
	print("b_pth1_capture: ", name)


func _drive_to(screen: String) -> bool:
	for n in MAX_STEPS:
		if gs.c.screen == screen and (screen != BCampaignState.SCREEN_FIGHT or gs.c.fight.outcome == ""):
			return true
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m)["ok"]):
			break
	return gs.c.screen == screen


func _on_intent(m: String) -> void:
	gs.move(m)
	view.call("refresh", gs)


func _key_with_target(fs: TakeoverSession, target: String) -> String:
	var keys: Array = fs.C.cards.keys()
	IdSort.sort_ids(keys)
	for key in keys:
		var d: BCardData = fs.C.card(String(key))
		if d != null and d.target == target and d.kind != "JUNK":
			return String(key)
	return ""


func _put(fs: TakeoverSession, k: String, at: int = 0) -> void:
	fs.s.deck.hand[at] = TakeoverCardState.make(900 + at, k, 0)
	fs.s.en = 9
	view.call("_rebuild")


func _drop() -> void:
	view.call("_drop")
	view.call("close_sheet")
	view.call("set_hover", -1)


func _run() -> void:
	gs = BCampaignSession.new_campaign(campaign_seed)
	if not _drive_to(BCampaignState.SCREEN_FIGHT):
		print("b_pth1_capture: no fight reached")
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
	var fs: TakeoverSession = gs.ss.fs
	await _frames(30)
	view.call("_set_card_hot", 1)
	await _shot("1_hover", 6)
	view.call("_set_card_hot", -1)
	var aimed: String = _key_with_target(fs, "corp")
	_put(fs, aimed)
	view.call("begin_carry", 0)
	view.call("carry_to", Vector2(520, 360))
	view.set("_peel_t", 0.5)
	await _shot("2_peel", 2)
	var seg: int = -1
	for i in fs.s.segs.size():
		if fs.can_target(fs.s.deck.hand[0], i):
			seg = i
			break
	view.call("set_hover", seg)
	view.call("carry_to", view.call("content_point", seg) + Vector2(24, 26))
	await _shot("3_valid")
	_drop()
	await _frames(SETTLE)
	_put(fs, _key_with_target(fs, TakeoverSession.T_NONE))
	view.call("begin_carry", 0)
	view.call("carry_to", VIEW.CENTER + Vector2(40, 30))
	await _shot("4_hub")
	_drop()
	await _frames(SETTLE)
	_put(fs, _key_with_target(fs, TakeoverSession.T_DIR))
	view.call("begin_carry", 0)
	view.call("carry_to", VIEW.CENTER + Vector2(VIEW.R_OUT + 70.0, 0.0))
	await _shot("5_nudge")
	_drop()
	await _frames(SETTLE)
	var keys: Array = fs.C.cards.keys()
	IdSort.sort_ids(keys)
	for i in EXTRA_DELETED:
		fs.s.deck.exh.append(TakeoverCardState.make(800 + i, String(keys[i % keys.size()]), 0))
	fs.s.deck.exh.append(TakeoverCardState.make(850, String(keys[0]), 0))
	view.call("_rebuild")
	view.call("open_sheet", "deleted")
	await _shot("6_deleted")
	view.call("close_sheet")
	view.call("open_sheet", "stack")
	await _shot("7_stack")
	view.call("close_sheet")
	bg.queue_free()
	view.queue_free()
	await _frames(SETTLE)
	var gs2: BCampaignSession = BCampaignSession.new_campaign(campaign_seed)
	gs = gs2
	if _drive_to(BCampaignState.SCREEN_REWARD):
		var rv := BRewardScreen.new()
		rv.size = Vector2(1280, 720)
		add_child(rv)
		rv.call("refresh", gs)
		await _shot("8_reward", 30)
	await _frames(QUIT_FRAMES)
	get_tree().quit()
