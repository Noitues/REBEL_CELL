extends Node
## PTF1 capture pack: the hover forecast in grease pen (CB14) and the shield overlay (CB21). Seed 7's first fight, a few
## programs played so the turn has something to forecast. Shots: `1_idle`, `2_segment` (the wedge with the most effects in
## and out), `3_send` (SEND IT hovered), `4_shield` (a shielded wedge under a hover). Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_ptf1_capture.tscn -- --out=<dir> [--seed=N]`.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const VIEW := preload("res://scripts/ui/b/b_fight_view.gd")
const SETTLE := 24
const MAX_STEPS := 6000
const BODY_TOP := 34.0
const VIEW_SIZE := Vector2(1280, 686)
const PLAYS := 6

var out_dir: String = "user://b_ptf1_capture"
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
	print("b_ptf1_capture: ", name)


func _on_intent(m: String) -> void:
	gs.move(m)
	view.call("refresh", gs)


## Plays a heal, a defense and an attack on your wedge 0, then up to PLAYS others (first legal target each); then a
## corp wedge and one of yours that the turn damages are set to die, so the SEND IT shot has a gain and a loss.
func _play_some() -> void:
	var fs: TakeoverSession = gs.ss.fs
	for k in ["FIELDREPAIR", "BULKHEAD", "BURST"]:
		fs.s.deck.hand.insert(0, TakeoverCardState.make(900 + fs.s.deck.hand.size(), k, 0))
		fs.s.en = 9
		gs.move("play:0@0")
	_play_rest()
	view.call("refresh", gs)
	var fc: Dictionary = TakeoverForecast.of(fs.s, fs.C)
	var gained: bool = false
	var lost: bool = false
	for e in fc["trace"]:
		var t: int = int(e["target"])
		if t < 0 or String(e["kind"]) != "damage":
			continue
		if fs.s.segs[t].is_ours():
			fs.s.segs[t].hp = 1
			fs.s.guard.erase(t)
			fs.s.segs[t].st.clear()
			fs.s.bulwark = 0
			fs.s.cm.clear()
			fs.s.esc_d = 3
			lost = true
		elif not fs.s.segs[t].is_ours() and not gained:
			fs.s.segs[t].hp = int(e["amount"])
			gained = true
	view.call("_rebuild")
	var f: Dictionary = DefaceMarks.send_forecast(view.get("fc")["trace"], fs.s, view.get("fc")["state"])
	print("b_ptf1_capture: lose %s gain %s" % [str(f["lose"]), str(f["gain"])])
	for i in fs.s.segs.size():
		var a: TakeoverSegmentState = fs.s.segs[i]
		var b: TakeoverSegmentState = (view.get("fc")["state"] as TakeoverState).segs[i]
		print("b_ptf1_capture: seg %d %s hp %d -> %s hp %d guard %d" % [i, a.owner, a.hp, b.owner, b.hp, int(fs.s.guard.get(i, 0))])
	for e in (view.get("fc")["trace"] as Array):
		print("b_ptf1_capture: tr %s" % str(e))


func _play_rest() -> void:
	var fs: TakeoverSession = gs.ss.fs
	var done: int = 0
	var guard: int = 0
	while done < PLAYS and guard < 40:
		guard += 1
		var played: bool = false
		for hi in fs.s.deck.hand.size():
			var c: TakeoverCardState = fs.s.deck.hand[hi]
			if not fs.why_not(c).is_empty():
				continue
			var d: BCardData = fs.C.card(c.k)
			var mv: String = ""
			if TakeoverSession.TARGETED.has(d.target):
				for seg in fs.s.segs.size():
					if fs.can_target(c, seg):
						mv = "play:%d@%d" % [hi, seg]
						break
			elif d.target != TakeoverSession.T_DIR:
				mv = "play:%d" % hi
			if mv != "" and bool(gs.move(mv)["ok"]):
				done += 1
				played = true
				break
		if not played:
			break
	view.call("refresh", gs)


func _run() -> void:
	gs = BCampaignSession.new_campaign(campaign_seed)
	for n in MAX_STEPS:
		if gs.c.screen == BCampaignState.SCREEN_FIGHT and gs.c.fight.outcome == "":
			break
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m)["ok"]):
			break
	if gs.c.screen != BCampaignState.SCREEN_FIGHT:
		print("b_ptf1_capture: no fight reached")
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
	await _frames(30)
	_play_some()
	var fs: TakeoverSession = gs.ss.fs
	var fc: Dictionary = view.get("fc")
	await _shot("1_idle")
	# the wedge with the most distinct effect categories, then the most effects
	var best: int = 0
	var best_score: int = -1
	for i in fs.s.segs.size():
		var marks: Array[Dictionary] = DefaceMarks.hover_forecast(fc["trace"], fs.s, fc["state"], i, fs.C)
		var cats: Dictionary = {}
		for m in marks:
			cats[m["cat"]] = true
		var score: int = cats.size() * 100 + marks.size()
		print("b_ptf1_capture: wedge %d marks %d cats %s" % [i, marks.size(), str(cats.keys())])
		if score > best_score:
			best_score = score
			best = i
	view.call("set_hover", best)
	await _shot("2_segment")
	view.call("set_hover", -1)
	# no wedge of yours is lost in this turn's real forecast: the loss hatch is drawn from a doctored copy of the forecast's end
	# board (wedge 1 flipped to the corp) so the sheet shows the red hatch on the same code path; the unit test covers the rule
	var end_board: TakeoverState = view.get("fc")["state"]
	end_board.segs[1].owner = TakeoverSegmentState.OWNER_CORP
	view.call("_set_send_hot", true)
	view._pencil_dirty = true
	await _shot("3_send")
	view.call("_set_send_hot", false)
	var sh: int = 0
	for i in fs.s.segs.size():
		if i != best:
			sh = i
			break
	fs.s.guard[sh] = 2
	view.call("_rebuild")
	view.call("set_hover", best)
	await _shot("4_shield")
	await _frames(5)
	get_tree().quit()
