extends Node
## FWB15 capture: the real campaign (BGame, the `--fw` switch on) played by the scripted player, four-wedge fights shown as the
## campaign shows them. Frames: the SECOND HOLSTER pick row (HQ workshop), a street node opening a four-wedge fight (integrity 15),
## a mid SEND IT frame, the first fight's end, then in the next fight the opening hand with a unique + GLITCH, a TURRET / SIGNAL
## mode wedge, integrity low, and the loss end. The hand, the mode cards and the integrity are set on the live fight state for the
## frame (a capture-only edit, never a rule), the rest is played through the campaign's own moves. Windowed only:
##   python tools/run_windowed.py --log <log> --timeout 1500 -- --resolution 1280x720 res://tools/fw_lab/fw_campaign_capture.tscn -- --fw --out=<dir> [--seed=7]

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const Greedy := preload("res://tests/integration/test_fwb9_street_run.gd")
const MAX_STEPS := 4000
const SETTLE := 24
const SIZE := Vector2i(1280, 720)
const SEND_WAIT_FRAMES := 14
const MAX_LOOT_SHOTS := 4
const WANT_HAND: Array[String] = ["GLITCH", "KWALL", "DOUBLETAP", "TURRET", "SIGMODE"]

var _out := "D:/rc_tmp/captures/fwb_art/frames"
var _seed := 7
var game: BGame = null
var _got: Dictionary = {}
var _loot_shots := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--seed="):
			_seed = int(a.trim_prefix("--seed="))
	Settings.resolution = SIZE
	Settings.apply_display()
	DirAccess.make_dir_recursive_absolute(_out)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name_: String) -> void:
	await _frames(SETTLE)
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img.get_size() != SIZE:
		img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	img.save_png(_out.path_join(name_ + ".png"))
	_got[name_] = true
	print("FWCAP shot ", name_)


func _fw() -> FwStreetAdapter:
	return game.gs.ss.fw if game.gs != null and game.gs.ss != null else null


func _in_fw() -> bool:
	return game.gs.c.screen == BCampaignState.SCREEN_FIGHT and _fw() != null


func _view() -> FwFightScreen:
	return game.view as FwFightScreen


func _holster_frame() -> void:
	var c: BCampaignState = game.gs.c
	if c.w2 == 0:
		c.w2 = 1
	var op: BOperativeState = c.crew[0]
	var w: Dictionary = TalentWheel2.empty()
	w["core"] = "CQB"
	(w["seg"] as Array)[0] = TalentWheel2.HOLSTER
	op.wheel = w
	game.refresh()
	game.open_hq()
	await _frames(SETTLE)
	await _shot("holster_row")
	game.call("_close_overlay")
	await _frames(10)


func _run() -> void:
	await _frames(12)
	game.new_campaign(_seed)
	for i in 3600:
		if game.gs != null:
			break
		await get_tree().process_frame
	await _frames(10)
	print("FWCAP four-wedge switch ", game.gs.netrun_fight)
	for i in 400:
		if game.gs.c.screen == BCampaignState.SCREEN_MAP:
			break
		var m0: String = Driver.next_move(game.gs)
		if m0 == "" or not bool(game.gs.move(m0)["ok"]):
			break
	game.refresh()
	await _frames(120)
	await _holster_frame()
	var fights: int = 0
	var was_in: bool = false
	var sent_shot := false
	for step in MAX_STEPS:
		if _got.has("end_loss") and _got.has("end_win"):
			break
		var c: BCampaignState = game.gs.c
		if _in_fw():
			var a: FwStreetAdapter = _fw()
			if not was_in:
				was_in = true
				fights += 1
				sent_shot = false
				await _frames(40)
				if fights == 1:
					await _shot("fight_open")
				else:
					await _frames(0)
			if a.is_over():
				var oc: String = a.state.outcome
				await _shot("end_" + ("win" if oc == "win" else "loss"))
				game.apply_intent(FwStreetAdapter.MOVE_CONTINUE)
				was_in = false
				await _frames(30)
				continue
			if fights >= 2 and not _got.has("hand_unique"):
				await _fight2_frames(a)
				continue
			if fights == 1 and not sent_shot:
				sent_shot = true
				_view().view.send_it_pressed.emit()
				await _frames(SEND_WAIT_FRAMES)
				await _shot("mid_send_it")
				await _frames(200)
				continue
			if fights >= 2 and _got.has("integrity_low") and not _got.has("end_loss"):
				game.apply_intent(FwStreetAdapter.MOVE_SEND)   # lose it by sending with no plays
			else:
				game.apply_intent(Greedy.greedy_move(a))
			await _frames(4)
			continue
		was_in = false
		var m: String = ""
		if c.screen == BCampaignState.SCREEN_NETRUN and c.street != null:
			await _frames(60)
		if (c.screen == BCampaignState.SCREEN_REWARD or c.screen == BCampaignState.SCREEN_NRWARD) and fights >= 1 and _loot_shots < MAX_LOOT_SHOTS:
			_loot_shots += 1   # FWB15b: the loot pages of a won four-wedge fight (the offer's stickers draw the kit faces)
			await _shot("loot_reward_%d" % _loot_shots)
		m = Driver.next_move(game.gs)
		if m == "":
			break
		var res: Dictionary = game.apply_intent(m)
		if not bool(res["ok"]):
			print("FWCAP refused ", m)
			break
		await _frames(6)
	print("FWCAP done ", _got.keys(), " fights ", fights)
	get_tree().quit(0)


## The second fight: the hand with a unique and GLITCH, the mode cards played, the integrity low.
func _fight2_frames(a: FwStreetAdapter) -> void:
	await _frames(30)
	await _shot("fight2_open")
	var s: FwState = a.state
	for i in mini(WANT_HAND.size(), s.hand.size()):
		s.hand[i] = WANT_HAND[i]
	s.energy = 9
	game.refresh()
	await _shot("hand_unique")
	for want: String in ["TURRET", "SIGMODE"]:
		var h: int = s.hand.find(want)
		if h < 0:
			continue
		for mv in FwPlay.moves(s, a.content):
			if int(mv["h"]) == h and s.wedges[int(mv["i"])].o == FwResolver.C:   # FWB15b: the mode card turns a corp wedge
				game.apply_intent(FwStreetAdapter.play_move(h, int(mv["i"])))
				break
	await _shot("mode_wedge")
	s.integrity = 1
	game.refresh()
	await _shot("integrity_low")
	_got["hand_unique"] = true
