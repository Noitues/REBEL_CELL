extends Node
## PTK2 capture pack: the hover forecast v2 (CB30), the nudge arcs (CB29) and the hub (CB31). Seed 7's first fight, a few
## programs played so the turn has something to forecast. Shots: `1_idle` (hub), `2_segment` (the wedge with the most effects), `3_block` (a guarded wedge hovered), `4_send` (SEND IT: X and circle), `5_nudge` (arcs), `6_nudged` (the wheel turned). Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_ptk2_capture.tscn -- --out=<dir> [--seed=N]`.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const VIEW := preload("res://scripts/ui/b/b_fight_view.gd")
const SETTLE := 20
const MAX_STEPS := 6000
const BODY_TOP := 34.0
const VIEW_SIZE := Vector2(1280, 686)
const PLAYS := 6

var out_dir: String = "user://b_ptk2_capture"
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
	print("b_ptk2_capture: ", name)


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
	print("b_ptk2_capture: lose %s gain %s" % [str(f["lose"]), str(f["gain"])])
	for i in fs.s.segs.size():
		var a: TakeoverSegmentState = fs.s.segs[i]
		var b: TakeoverSegmentState = (view.get("fc")["state"] as TakeoverState).segs[i]
		print("b_ptk2_capture: seg %d %s hp %d -> %s hp %d guard %d" % [i, a.owner, a.hp, b.owner, b.hp, int(fs.s.guard.get(i, 0))])
	for e in (view.get("fc")["trace"] as Array):
		print("b_ptk2_capture: tr %s" % str(e))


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
		print("b_ptk2_capture: no fight reached")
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
	Settings.reduce_effects = true  # pencil is written whole at once: the shots show finished marks
	view.connect("intent", _on_intent)
	view.call("refresh", gs)
	await _frames(30)
	_play_some()
	var fs: TakeoverSession = gs.ss.fs
	for hc in fs.s.deck.hand:  # PTK2: upgraded stickers carry the UPGRADE tag
		hc.up = 1
	view.call("_rebuild")
	var fc: Dictionary = view.get("fc")
	await _shot("1_idle")
	var best: int = 0
	var best_score: int = -1
	for i in fs.s.segs.size():
		var marks: Array[Dictionary] = DefaceMarks.hover_forecast(fc["trace"], fs.s, fc["state"], i, fs.C)
		var cats: Dictionary = {}
		for m in marks:
			cats[m["cat"]] = true
		var score: int = cats.size() * 100 + marks.size()
		if score > best_score:
			best_score = score
			best = i
	view.call("set_hover", best)
	await _shot("2_segment")
	# a guarded wedge that the turn hits: its BLOCK line
	var tgt: int = -1
	for e in (fc["trace"] as Array):
		if int(e["target"]) > 0 and int(e["src_seg"]) >= 0 and int(e["src_seg"]) != int(e["target"]):
			tgt = int(e["target"])
			break
	if tgt < 0:
		tgt = 6
	if tgt >= 0:
		fs.s.guard[tgt] = 3
		view.call("_rebuild")
		view.call("set_hover", tgt)
		await _shot("3_block")
	view.call("set_hover", -1)
	var end_board: TakeoverState = view.get("fc")["state"]
	end_board.segs[1].owner = TakeoverSegmentState.OWNER_CORP
	view.call("_set_send_hot", true)
	view._pencil_dirty = true
	await _shot("4_send")
	view.call("_set_send_hot", false)
	# NUDGE: the arcs while it is carried, then the wheel turned at once
	var k: String = "NUDGE"
	fs.s.deck.hand[0] = TakeoverCardState.make(950, k, 1)  # PTK2: upgraded, so the UPGRADE tag shows
	fs.s.en = 9
	view.call("_rebuild")
	view.call("begin_carry", 0)
	await _shot("5_nudge")
	view.call("nudge", 1)
	await _shot("6_nudged")
	await _frames(5)
	get_tree().quit()
