extends Node
## FX1a lab (ART-FX1): the four key combat events on the real fight (the real BFightView, its wheel and its hand
## stickers, a real seeded campaign's first fight): attack, hit, shield, shatter as one SEND IT beat each on the frozen
## board (BFightPlay, as the PSA1 demo plays them; nothing lands), then a card play through the view's own
## press_card / click_wedge. Each is filmed on a fixed clock into <out>/<mode>/<event>/f_NNNN.jpg. Run it on a clean
## tree for `--mode=today`, and with docs/handoff/art_fx1/FX1a_seams.patch applied for `--mode=fx1a` / `fx1b` (the patch
## routes those beats and the card play through FxKit; fx1a runs the FX1a kit checked out in a throwaway state).
## tools/art_pipeline/fx_lab/fx_capture.py does the runs and the sheets.
## Windowed only, `--fixed-fps 30`:
##   python tools/run_windowed.py --log <log> --timeout 600 -- --resolution 1280x720 --fixed-fps 30 \
##       res://tools/art_pipeline/fx_lab/fx_lab.tscn -- --out=<dir> --mode=today [--seed=7]
## Dev tooling: no player text.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const FPS := 30.0
const PAD_PRE := 4
const PAD_POST := 8
const MAP_SETTLE := 120
const LOAD_FRAMES := 3600
## The beats filmed (FX1b: "shatter_ours" is the shatter on one of our wedges: paper and ink, not holo).
const BEATS: Array[String] = ["attack", "hit", "shield", "shatter", "shatter_ours"]
const CARD_SECONDS := &"card_slap_ring"

var out_dir: String = "user://fx_lab"
var mode: String = "today"
var campaign_seed: int = 7
var game: BGame = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--mode="):
			mode = a.substr(7)
		elif a.begins_with("--seed="):
			campaign_seed = int(a.substr(7))
	DirAccess.make_dir_recursive_absolute(out_dir.path_join(mode))
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Films `step`: `trigger` after PAD_PRE frames, then `seconds` of frames and PAD_POST more.
func _film(step: String, seconds: float, trigger: Callable) -> void:
	var dir: String = out_dir.path_join(mode).path_join(step)
	DirAccess.make_dir_recursive_absolute(dir)
	var n: int = PAD_PRE + ceili(seconds * FPS) + PAD_POST
	for i in n:
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if i == PAD_PRE:
			trigger.call()
		get_viewport().get_texture().get_image().save_jpg(dir.path_join("f_%04d.jpg" % i), 0.9)
	print("FX_LAB %s %s frames=%d" % [mode, step, n])


func _settle() -> void:
	for i in 600:
		await get_tree().process_frame
		var busy: bool = game.jacking or (game.jack != null and game.jack.playing()) or (game.fx != null and game.fx.playing())
		var v: Control = game.view
		var cine: Variant = v.get_node_or_null("FightCine") if v != null and is_instance_valid(v) else null
		if cine != null:
			(cine as BFightCine).complete_motion()
		if i > 10 and not busy and cine == null:
			return


func _first_launchable(gs: BCampaignSession) -> Dictionary:
	for s in gs.c.sites:
		for o in gs.c.crew:
			if gs.site_why(String(s["id"]), o.id).is_empty():
				return {"site": String(s["id"]), "op": o.id}
	return {}


## One SEND IT beat of `kind` from `src` to `tgt` on the frozen board (nothing lands), at its own seconds.
func _beat(kind: String, src: int, tgt: int) -> void:
	var v: Control = game.view
	var fs: TakeoverSession = v.get("fs")
	var p := BFightPlay.new()
	var rp := DefaceReplay.make(fs.s, [])
	p.play(v, rp, fs.s.copy(), TakeoverEvent.new(), fs.C)  # an empty turn: false, but the playback's fields are set
	p.set("_k", (v.get_script() as Script).get_script_constant_map())
	p.name = "FightPlay"
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	MotionSkip.register(p)
	v.add_child(p)
	v.set("replay", rp)
	v.set("play", p)
	var b: Dictionary = {"kind": kind, "src": src, "tgt": tgt, "amt": 1, "k": -1, "id": "", "word": "", "edge": false,
		"apply": {}, "t0": 0.0, "dur": 0.0}
	var list: Array[Dictionary] = [b]
	p.beats = list
	p.total = BFightPlay.schedule(list, BFightPlay.secs_now(), 0.0, 0.0)
	p.set("_next", list.size())
	p.set_process(true)


## Plays the hand card of move `m` ("play:<hi>[@<tgt>]") through the view, as a click would.
func _card(m: String) -> void:
	var v: Control = game.view
	var body: String = m.substr(5)
	var hi: int = int(body.get_slice("@", 0))
	var tgt: int = int(body.get_slice("@", 1)) if body.contains("@") else -1
	v.call("press_card", hi)
	if tgt >= 0 and int(v.get("held")) == hi:
		v.call("click_wedge", tgt)


func _run() -> void:
	game.new_campaign(campaign_seed)
	for i in LOAD_FRAMES:
		if game.gs != null:
			break
		await get_tree().process_frame
	await _frames(10)
	var gs: BCampaignSession = game.gs
	for step in 400:
		if gs.c.screen == BCampaignState.SCREEN_MAP:
			break
		var m0: String = Driver.next_move(gs)
		if m0 == "" or not bool(gs.move(m0)["ok"]):
			break
	game.refresh()
	await _frames(MAP_SETTLE)
	var pick: Dictionary = _first_launchable(gs)
	if pick.is_empty():
		print("FX_LAB no launchable site")
		get_tree().quit(1)
		return
	game.apply_intent("site:%s@%d" % [pick["site"], pick["op"]])
	await _settle()
	game.apply_intent(Driver.next_move(gs))  # the street's first room opens its fight
	await _settle()
	await _frames(30)
	if gs.c.screen != BCampaignState.SCREEN_FIGHT:
		print("FX_LAB no fight")
		get_tree().quit(1)
		return
	var fs: TakeoverSession = game.view.get("fs")
	var ours: int = -1
	var corp: int = -1
	for i in fs.s.segs.size():
		if fs.s.segs[i].is_ours() and ours < 0:
			ours = i
		elif not fs.s.segs[i].is_ours() and corp < 0:
			corp = i
	# FX5 (#1): the attacker a few wedges off ours (within a third of the wheel), so its swing round the wheel shows
	var far_corp: int = corp
	var bd: int = 0
	for i in fs.s.segs.size():
		var dd: int = mini(absi(i - ours), fs.s.segs.size() - absi(i - ours))
		if not fs.s.segs[i].is_ours() and dd <= fs.s.segs.size() / 3 and dd > bd:
			bd = dd
			far_corp = i
	var secs: Dictionary = BFightPlay.secs_now()
	for step in BEATS:
		var kind: String = "shatter" if step == "shatter_ours" else step
		var src: int = far_corp if kind == "attack" else -1
		var tgt: int = corp if step in ["shield", "shatter"] else ours
		await _film(step, float(secs[kind]), _beat.bind(kind, src, tgt))
		await _frames(10)
	for i in 40:
		var m: String = Driver.next_move(gs)
		if m.begins_with("play:"):
			await _film("card_play", Motion.seconds(CARD_SECONDS), _card.bind(m))
			break
		if m == "" or m == TakeoverSession.MOVE_END:
			break
		game.apply_intent(m)
		await _frames(4)
	print("FX_LAB done")
	await _frames(5)
	get_tree().quit()
