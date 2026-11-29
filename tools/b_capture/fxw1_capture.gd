extends Node
## FXW1 capture (forked from fxw1_capture): one beat of each new hook on the board (stop / tick / expire / x2) and the HUD stickers.
## PSA1 capture (CB20, CB30.7: SEND IT's playback): films the real game on a fixed clock. The street's first room opens its fight
## (the entry is skipped), then the fight is played by the flow driver; each SEND IT (the view's own press) is filmed frame by frame
## into `turn_N/` until the playback has landed, and a last `demo/` films one beat of every effect kind on the board (for the kinds
## the seeded turns did not show; the board does not change in it). Each frame logs to <out>/frames.csv: step, frame, time and the
## beats playing (kind:target:share). Windowed only, `--fixed-fps 30`:
##   python tools/run_windowed.py --log <log> --timeout 900 -- --resolution 1280x720 --fixed-fps 30 \
##       res://tools/b_capture/fxw1_capture.tscn -- --out=<dir> [--seed=7] [--turns=6]

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const MAP_SETTLE := 120
const IDLE_FRAMES := 6
const HUD_FRAMES := 40
const STEP_CAP := 240
const LOAD_FRAMES := 3600
const TRIGGER_FRAME := 2
## The demo's beats: one of each kind on the wedges round the top (target slot offsets), with sources two slots off.
const DEMO: Array[String] = ["seal", "bulwark", "firewall", "tick", "expire", "double"]

var out_dir: String = "user://fxw1_capture"
var campaign_seed: int = 7
var turns: int = 0
var game: BGame = null
var _csv: PackedStringArray = PackedStringArray()
var _n: int = 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--seed="):
			campaign_seed = int(a.substr(7))
		elif a.begins_with("--turns="):
			turns = int(a.substr(8))
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _play() -> BFightPlay:
	var v: Control = game.view
	if v == null or not is_instance_valid(v):
		return null
	var p: Variant = v.get("play")
	return p as BFightPlay if p != null and is_instance_valid(p) else null


func _line(step: String, i: int) -> String:
	var p: BFightPlay = _play()
	var act: PackedStringArray = PackedStringArray()
	if p != null:
		for b in p.call("_active"):
			act.append("%s:%d:%.2f" % [String(b.get("demo", b["kind"])), int(b["tgt"]), float(p.call("_u", b))])
	return "%s,%d,%.3f,%s" % [step, i, float(_n) / 30.0, " ".join(act)]


## Films `step`: `trigger` at TRIGGER_FRAME, then every frame until the playback has ended (IDLE_FRAMES more), capped.
func _film(step: String, trigger: Callable) -> void:
	var dir: String = out_dir.path_join(step)
	DirAccess.make_dir_recursive_absolute(dir)
	var idle: int = 0
	var started: bool = false
	for i in STEP_CAP:
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if i == TRIGGER_FRAME:
			trigger.call()
		get_viewport().get_texture().get_image().save_jpg(dir.path_join("f_%04d.jpg" % i), 0.85)
		_csv.append(_line(step, i))
		_n += 1
		if _play() != null:
			started = true
			idle = 0
		elif started or i > TRIGGER_FRAME + 30:
			idle += 1
			if idle >= IDLE_FRAMES:
				break
	_flush()


func _flush() -> void:
	var f := FileAccess.open(out_dir.path_join("frames.csv"), FileAccess.WRITE)
	f.store_string("step,i,t,beats\n" + "\n".join(_csv) + "\n")
	f.close()


func _first_launchable(gs: BCampaignSession) -> Dictionary:
	for s in gs.c.sites:
		for o in gs.c.crew:
			if gs.site_why(String(s["id"]), o.id).is_empty():
				return {"site": String(s["id"]), "op": o.id}
	return {}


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


## A playback on the board with one beat of every effect kind (nothing lands: the board does not change).
func _demo() -> void:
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
	var ours: int = -1
	var corp: int = -1
	for i in fs.s.segs.size():
		if fs.s.segs[i].is_ours() and ours < 0:
			ours = i
		elif not fs.s.segs[i].is_ours() and corp < 0:
			corp = i
	var list: Array[Dictionary] = []
	for d in DEMO:
		var b: Dictionary = {"kind": BFightPlay.K_STOP, "src": -1, "tgt": corp, "amt": 2, "k": -1, "id": "", "word": "", "edge": false,
			"apply": {"why": d}, "t0": 0.0, "dur": 0.0, "demo": d}
		match d:
			"seal":
				b["word"] = BFightPlay._stop_word(TakeoverEvent.STOP_SEAL, 2)
			"bulwark":
				b["tgt"] = ours
				b["word"] = BFightPlay._stop_word(TakeoverEvent.STOP_BULWARK, 2)
			"firewall":
				b["word"] = BFightPlay._stop_word(TakeoverEvent.STOP_FIREWALL, 2)
				b["apply"] = {"why": TakeoverEvent.STOP_FIREWALL}
			"tick":
				b["kind"] = BFightPlay.K_TICK
				b["word"] = "2"
				b["apply"] = {}
			"expire":
				b["kind"] = BFightPlay.K_EXPIRE
				b["tgt"] = ours
				b["word"] = "BRITTLE"
				b["apply"] = {}
			"double":
				b["tgt"] = ours
				b["word"] = FxWords.twice()
				b["apply"] = {"why": TakeoverEvent.STOP_DOUBLE}
		list.append(b)
	# one at a time (no overlap), each at its own seconds, no budget; nothing lands (the board stays as it is)
	p.beats = list
	p.total = BFightPlay.schedule(list, BFightPlay.secs_now(), 0.0, 0.0)
	p.set("_next", list.size())
	p.set_process(true)



## One HUD change: `change` runs at TRIGGER_FRAME, then FRAMES frames are filmed; the log's token is hud_<item>:0:<share>.
func _film_hud(item: String, change: Callable) -> void:
	var dir: String = out_dir.path_join("hud_" + item)
	DirAccess.make_dir_recursive_absolute(dir)
	for i in HUD_FRAMES:
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if i == TRIGGER_FRAME:
			change.call()
		get_viewport().get_texture().get_image().save_jpg(dir.path_join("f_%04d.jpg" % i), 0.85)
		_csv.append("hud_%s,%d,%.3f,%s" % [item, i, float(_n) / 30.0, "hud_%s:0:%.2f" % [item, clampf(float(i - TRIGGER_FRAME) / float(HUD_FRAMES - TRIGGER_FRAME - 22), 0.0, 1.0)]])
		_n += 1
	_flush()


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
		print("fxw1_capture: no launchable site")
		get_tree().quit()
		return
	game.apply_intent("site:%s@%d" % [pick["site"], pick["op"]])
	await _settle()
	game.apply_intent(Driver.next_move(gs))  # the street's first room opens its fight
	await _settle()
	await _frames(30)
	print("fxw1_capture: screen ", gs.c.screen)
	var filmed: int = 0
	for i in 400:
		if gs.c.screen != BCampaignState.SCREEN_FIGHT or gs.c.fight.outcome != "" or filmed >= turns:
			break
		var m: String = Driver.next_move(gs)
		if m == "" or m == "continue":
			break
		if m == TakeoverSession.MOVE_END:
			filmed += 1
			var v: Control = game.view
			await _film("turn_%d" % filmed, func() -> void: v.call("_commit_pressed"))
			await _frames(20)
			continue
		game.apply_intent(m)
		await _frames(4)
	if gs.c.screen == BCampaignState.SCREEN_FIGHT and gs.c.fight.outcome == "":
		await _film("demo", _demo)
	var c: BCampaignState = gs.c
	await _film_hud("credits", func() -> void:
		c.credits += 7
		game.refresh())
	await _film_hud("crew", func() -> void:
		if c.crew.size() > 1:
			c.crew.pop_back()
		else:
			c.crew.append(c.crew[0])  # a one-member crew: show the +1 (the loss path is the same sticker)
		game.refresh())
	await _film_hud("heat", func() -> void:
		c.heat += 1
		game.refresh())
	print("fxw1_capture: done, turns ", filmed)
	await _frames(5)
	get_tree().quit()
