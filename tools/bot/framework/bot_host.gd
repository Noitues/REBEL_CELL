class_name BotHost
extends Node
## BOT2: the engine-facing half of a bot layer. It mounts the scenes the game asks for (scene changes are off, as MovesWalk does), reads
## the screen's moves (GameMoves.read), asks its manager for one, acts it through the game-move API (PlaytestBridge.act, the testers'
## path) and records what a player meets: fights, netruns, raids, the Heat curve, findings with seed + move index. State is only read.
## Deterministic per seed and profile: the bot's stream is seeded from the campaign seed. No LLM. Not game code.
##
## Tool-side speed knobs (no rules change): `time_scale` (Engine.time_scale, so tweens and timers finish in fewer frames), a short
## settle after each move (`settle_frames`, then until no transition runs and the screen is not waiting), and MotionSkip.complete_all
## before each act (as a player's next press does). Each process saves under its own folder (`save_slot`), so processes share one tree.

const TITLE_SCENE := "res://scenes/menu/title_scene.tscn"
const SCREEN := Vector2(1280, 720)
## Where a process's saves go: res://saves/<SAVE_DIR_PREFIX><slot> (res://saves is git-ignored).
const SAVE_DIR_PREFIX := "bot2_"
## BOT1's stream seed (seed * 7919 + 13), kept so a seed plays as it did in BOT1.
const STREAM_MUL := 7919
const STREAM_ADD := 13
## Frames a screen may say it is waiting before the seed gives up on it.
const WAIT_CAP := 600
## The same move on the same listing this many times in a row is a screen loop.
const LOOP_REPEAT := 8
## The longest a settle waits for a transition / a waiting screen (frames).
const SETTLE_MAX_FRAMES := 240

# --- options (the entry points set them) ---------------------------------------------------------------------------------
var profile: String = "greedy"
var manager: BotManager = null
var max_moves: int = 20000
var seed_wall: float = 3600.0
var time_scale: float = 1.0
var settle_frames: int = 3
var fight_settle_frames: int = 2
## "": saves stay where the process puts them (the flow test, which runs in GUT's own save folder). Else this process's folder.
var save_slot: String = ""
## true: the seed's save folder and profile are wiped first.
var wipe_user_data: bool = true
var keep_move_lines: bool = false
## Layer cap: fights / netruns are not the host's business; the manager's `layer_done` ends a seed early.

var holder: Control
var current: Node = null
var bridge: PlaytestBridge
var ctx: BotContext = null
var _pending_scene: String = ""
var _save_dir: String = ""

# --- per seed state -----------------------------------------------------------------------------------------------------
var rec: Dictionary = {}
var _move: int = 0
var _fight: Dictionary = {}
var _fight_session: WavesSession = null
var _netrun: Dictionary = {}
var _netrun_ref: NetrunSession = null
var _raid: Dictionary = {}
var _last_heat: int = -1
var _loop_key: String = ""
var _loop_n: int = 0
var _screens: Array[String] = []
var _t0: int = 0
var _wheel_seen: RunState = null
var _digest: int = 0
var _all_lines: PackedStringArray = PackedStringArray()


## The holder, the bridge and the game's switches.
func setup() -> void:
	holder = Control.new()
	holder.name = "BotHolder"
	holder.size = SCREEN
	add_child(holder)
	bridge = PlaytestBridge.new()
	bridge.name = "BotBridge"
	add_child(bridge)
	SignalBus.scene_change_requested.connect(func(path: String) -> void: _pending_scene = path)
	AudioDirector.muted = true
	RunManager.scene_switching_enabled = false
	RunManager.focus_corp_override = &"solace"
	get_window().size = Vector2i(SCREEN)
	Engine.time_scale = time_scale
	if save_slot != "":
		_save_dir = "res://saves/%s%s" % [SAVE_DIR_PREFIX, save_slot]
		SaveService.ensure_dir(_save_dir)
		SaveService.save_dir = _save_dir


## Restores the engine switches the setup changed (the flow test).
func teardown() -> void:
	Engine.time_scale = 1.0
	_unmount()


func _wipe() -> void:
	_unmount()
	if wipe_user_data and _save_dir != "":
		var dir := DirAccess.open(_save_dir)
		if dir != null:
			for f in dir.get_files():
				DirAccess.remove_absolute(_save_dir.path_join(f))
	RunManager.reset()


func _unmount() -> void:
	if current != null and is_instance_valid(current):
		holder.remove_child(current)
		current.queue_free()
	current = null


func _mount(path: String) -> void:
	_unmount()
	current = (load(path) as PackedScene).instantiate()
	holder.add_child(current)
	if current is Control:
		(current as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _find(kind: String, screen: String, detail: String) -> void:
	ctx.move_index = _move
	ctx.note(kind, {"screen": screen, "detail": detail})


# --- one seed -----------------------------------------------------------------------------------------------------------

## Plays one seed from the title and returns its record.
func play_seed(sd: int) -> Dictionary:
	_wipe()
	_t0 = Time.get_ticks_msec()
	_move = 0
	_fight = {}
	_fight_session = null
	_netrun = {}
	_netrun_ref = null
	_raid = {}
	_last_heat = -1
	_loop_key = ""
	_loop_n = 0
	_screens = []
	_digest = 0
	_all_lines = PackedStringArray()
	ctx = BotContext.make(sd, profile, get_tree().root, RunManager)
	ctx.rng.seed = sd * STREAM_MUL + STREAM_ADD
	ctx.scratch["netruns_started"] = 0
	ctx.scratch["event_dead"] = {}
	rec = {"seed": sd, "policy": profile, "fights": [], "netruns": [], "raids": [], "heat": [], "findings": [], "finding_counts": {},
		"end": {}, "timeline": [], "moves": 0, "wall_sec": 0.0, "screens": {}, "ms_by_screen": {}, "frames_by_screen": {}}
	_mount(TITLE_SCENE)
	await _frames(3)
	var waited := 0
	var result := ""
	var cause := ""
	var start_checked := false
	while true:
		if _pending_scene != "":
			var p := _pending_scene
			_pending_scene = ""
			_mount(p)
			await _frames(4)
		if _move >= max_moves:
			result = "cap"
			cause = "moves"
			break
		if float(Time.get_ticks_msec() - _t0) / 1000.0 > seed_wall:
			result = "cap"
			cause = "wall_clock"
			break
		var listing := GameMoves.read(get_tree().root)
		var screen := String(listing.get("screen", ""))
		_rec_screen(screen)
		if screen == "hq" and not start_checked:
			start_checked = true
			var c0 := RunManager.campaign
			if c0 == null or c0.heat != 0 or c0.runs_completed != 0 or c0.runs_started != 0:
				_find("contaminated_start", screen, "the new campaign came up with heat %d, %d runs" % [c0.heat if c0 != null else -1, c0.runs_started if c0 != null else -1])
		_track_raid(screen)
		_track_heat()
		if screen == "event" and RunManager.netrun != null and not RunManager.netrun.run.event_wheel.is_empty() and _wheel_seen != RunManager.netrun.run:
			_wheel_seen = RunManager.netrun.run
			_find("event_wheel_no_moves", screen, "an event wheel is open and the listing has no wheel move (%s)" % str(BotWorker.ids_of(listing)))
		if listing.has("waiting"):
			waited += 1
			if waited > WAIT_CAP:
				_find("stuck_waiting", screen, "%s: %s" % [screen, listing["waiting"]])
				result = "cap"
				cause = "stuck waiting on %s" % screen
				break
			if screen == "fight":
				MotionSkip.complete_all(get_tree().root)  # the result's motion: a player's press skips it
			await _frames(2)
			continue
		waited = 0
		var moves: Array = listing.get("moves", [])
		if moves.is_empty():
			_find("dead_end", screen, "no move listed and not waiting")
			result = "cap"
			cause = "dead end on %s" % screen
			break
		var c := RunManager.campaign
		if c != null and c.is_over() and screen == "campaign_end":
			break
		var done := manager.layer_done(screen, ctx)
		if done != "":
			result = "layer_done"
			cause = done
			break
		ctx.move_index = _move
		var t_choose := Time.get_ticks_msec()
		var pick := manager.decide(screen, listing, ctx)
		var tc: Dictionary = rec["ms_by_screen"]
		tc["choose:" + screen] = int(tc.get("choose:" + screen, 0)) + Time.get_ticks_msec() - t_choose
		if pick.has("stop"):
			result = "cap"
			cause = String(pick["stop"])
			break
		if pick.is_empty():
			_find("no_choice", screen, "only the pause move is listed")
			result = "cap"
			cause = "nothing to do on %s" % screen
			break
		if screen == "hq" and String(pick["id"]).begins_with("jack_in:"):
			(rec["timeline"] as Array).append(BotTimeline.snapshot("jack_in", _move, {"site": String(pick["id"]).trim_prefix("jack_in:")}))
		var key := "%s|%s|%s" % [screen, pick["id"], GameMoves.signature(listing)]
		_loop_n = _loop_n + 1 if key == _loop_key else 1
		_loop_key = key
		if _loop_n >= LOOP_REPEAT:
			_find("screen_loop", screen, "%s x%d on %s" % [pick["id"], _loop_n, screen])
			result = "cap"
			cause = "loop on %s (%s)" % [screen, pick["id"]]
			break
		var t_act := Time.get_ticks_msec()
		await _act(screen, pick, listing)
		var tb: Dictionary = rec["ms_by_screen"]
		tb[screen] = int(tb.get(screen, 0)) + Time.get_ticks_msec() - t_act
	_finish_fight()
	_finish_netrun()
	_close_raid()
	var c2 := RunManager.campaign
	if result == "":
		if c2 != null and c2.is_over():
			result = "win" if c2.outcome == CampaignState.Outcome.WON else ("loss" if c2.outcome == CampaignState.Outcome.LOST else "abandoned")
		else:
			result = "ended"
	rec["end"] = {"result": result, "cause": cause if cause != "" else _end_cause(c2), "last_screens": _screens.duplicate()}
	if c2 != null:
		rec["end"].merge({"heat": c2.heat, "schematics": c2.schematics, "runs_started": c2.runs_started, "runs_completed": c2.runs_completed,
			"deaths": c2.deaths, "raids_won": c2.raids_won, "raids_lost": c2.raids_lost, "roster": c2.living_operatives().size(),
			"pending_raids": c2.pending_raids.size()})
	if c2 != null:
		rec["end"]["why"] = BotTimeline.end_reason(c2)
		(rec["timeline"] as Array).append(BotTimeline.snapshot("end", _move))
	_collect_findings()
	rec["moves"] = _move
	rec["digest"] = _digest
	rec["wall_sec"] = snappedf(float(Time.get_ticks_msec() - _t0) / 1000.0, 0.1)
	if keep_move_lines:
		rec["move_lines"] = Array(_all_lines)
	return rec


func _rec_screen(screen: String) -> void:
	var sc: Dictionary = rec["screens"]
	sc[screen] = int(sc.get(screen, 0)) + 1


func _end_cause(c: CampaignState) -> String:
	if c == null:
		return "no campaign"
	if not c.is_over():
		return "campaign still running"
	var raid_text := ""
	if not c.last_raid.is_empty():
		raid_text = "; last raid %s" % str(c.last_raid).left(160)
	return "outcome %s%s" % [CampaignState.Outcome.keys()[c.outcome], raid_text]


## The context's findings in the report's shape: {kind, seed, move, screen, detail} and the count of each kind.
func _collect_findings() -> void:
	var counts: Dictionary = {}
	var kept: Array = []
	for f: Dictionary in ctx.bot_log.findings:
		var data: Dictionary = f["data"]
		var detail := String(data.get("detail", data.get("choice", "")))
		if detail == "":
			detail = JSON.stringify(data).left(300)
		kept.append({"kind": f["kind"], "seed": f["seed"], "move": f["move"], "screen": String(data.get("screen", "")), "detail": detail})
	for f: Dictionary in kept:
		counts[f["kind"]] = int(counts.get(f["kind"], 0)) + 1
	rec["findings"] = kept
	rec["finding_counts"] = counts


# --- acting -------------------------------------------------------------------------------------------------------------

func _act(screen: String, pick: Dictionary, listing: Dictionary) -> void:
	var id := String(pick["id"])
	var ws := RunManager.netrun.waves if RunManager.netrun != null else null
	var fight_node: Node = GameMoves._scene(get_tree().root, GameMoves.WAVES_SCRIPT) if screen == "fight" else null
	var fx: WavesFight = fight_node.get("fight") as WavesFight if fight_node != null else null
	var mism_before := fx.preview_mismatches if fx != null else 0
	var end_pv: Dictionary = {}
	var turn_before := ws.state.turn if ws != null else 0
	if screen == "fight" and ws != null and id.begins_with("end:"):
		for e: Dictionary in ws.end_previews():
			if (e["action"] as WavesAction).key() == id:
				end_pv = e["preview"]
	_begin_tracking(screen)
	var sig := GameMoves.signature(listing)
	var before_sig := sig + GameMoves.state_signature()
	_pending_scene = ""
	var line := "%d|%s|%s|%d" % [_move, screen, id, hash(sig)]
	_digest = hash("%d|%s" % [_digest, line])
	if keep_move_lines:
		_all_lines.append(line)
	var t_call := Time.get_ticks_msec()
	var res: Dictionary = await bridge.act(id, pick.get("args", {}), false)
	var tcall: Dictionary = rec["ms_by_screen"]
	tcall["call:" + screen] = int(tcall.get("call:" + screen, 0)) + Time.get_ticks_msec() - t_call
	if bool(res.get("ok", false)):
		var fr := await _settle(screen)
		var fb: Dictionary = rec["frames_by_screen"]
		fb[screen] = int(fb.get(screen, 0)) + fr
		res["changed"] = _pending_scene != "" or GameMoves.signature(GameMoves.read(get_tree().root)) + GameMoves.state_signature() != before_sig
	ctx.bot_log.move(screen, str(hash(sig)), id, pick.get("args", {}), res)
	_move += 1
	_screens.append("%s:%s" % [screen, id])
	if _screens.size() > 12:
		_screens.pop_front()
	if not bool(res.get("ok", false)):
		_find("act_refused", screen, "%s refused: %s" % [id, res.get("reason", "")])
	elif not bool(res.get("changed", false)):
		_find("changed_nothing", screen, "%s changed nothing%s" % [id, _context(screen)])
		if screen == "event" and RunManager.netrun != null and RunManager.netrun.current_event() != null:
			# the bot goes round a choice that does nothing (the finding is recorded; the campaign goes on)
			(ctx.scratch["event_dead"] as Dictionary)["%s/%s" % [RunManager.netrun.current_event().id, id]] = true
	if screen == "fight" and ws != null:
		var ps: WavesState = ws.state
		if id.begins_with("play:"):
			_fight["plays"] = int(_fight.get("plays", 0)) + 1
		if fx != null and is_instance_valid(fx) and fx.preview_mismatches > mism_before:
			_find("preview_mismatch", screen, "%s: the screen's own check saw preview != result (turn %d)" % [id, ps.turn])
		if not end_pv.is_empty() and bool(res.get("ok", false)):
			var pst: WavesState = end_pv["state"]
			# the next draw only touches hand, piles and RAM: HP, board and tower are the preview's (as WavesFight checks)
			var same := pst.run_hp == ps.run_hp and str(pst.to_dict()["rings"]) == str(ps.to_dict()["rings"]) \
				and str(pst.to_dict()["tower"]) == str(ps.to_dict()["tower"])
			# an END TURN that only armed the lose-confirm has not ended the turn: the state is the old one
			if not same and ps.turn != turn_before:
				_find("preview_mismatch", screen, "%s: row preview != result (HP %d vs %d)" % [id, pst.run_hp, ps.run_hp])
		_snap_fight(ws)
	_snap_netrun()


## The short settle: a few frames, then until no transition runs, no scene change waits to be mounted and the screen is not waiting.
func _settle(screen: String) -> int:
	var min_frames := fight_settle_frames if screen == "fight" else settle_frames
	var frames := 0
	while true:
		await get_tree().process_frame
		frames += 1
		if _pending_scene != "":
			return frames  # the main loop mounts it
		if frames < min_frames:
			continue
		var waiting := Fx.transitioning() or GameMoves.read(get_tree().root).has("waiting")
		if not waiting or frames >= SETTLE_MAX_FRAMES:
			return frames
		if frames % 4 == 0:
			MotionSkip.complete_all(get_tree().root)
	return frames


## What a finding should name besides the move: the event's id and its choice's words on an event screen.
func _context(screen: String) -> String:
	var s := RunManager.netrun
	if screen == "event" and s != null and s.current_event() != null:
		var ev := s.current_event()
		return " (event %s, hp %d/%d, choices %d)" % [String(ev.id), s.run.operative.hp, s.run.operative.max_hp, ev.choices.size()]
	return ""


# --- records ------------------------------------------------------------------------------------------------------------

func _begin_tracking(screen: String) -> void:
	var s := RunManager.netrun
	if screen == "fight" and s != null and s.waves != null and s.waves != _fight_session:
		_finish_fight()
		_fight_session = s.waves
		var kind := String((s.run.v2.get("fight", {}) as Dictionary).get("kind", ""))
		var node := s.run.current_node()
		_fight = {"kind": kind, "tier": s.run.tier, "room_type": _room_name(node), "room_index": s.run.visited.size(),
			"hp_start": s.waves.state.run_hp_start, "plays": 0, "turns": 0, "hp": s.waves.state.run_hp, "result": "ongoing",
			"netrun": 0}
	if s != null and s != _netrun_ref:
		_finish_netrun()
		_netrun_ref = s
		ctx.scratch["netruns_started"] = int(ctx.scratch["netruns_started"]) + 1
		_netrun = {"site": String(s.run.site_id), "tier": s.run.tier, "kind": s.run.kind, "rooms": 0, "fights_won": 0, "outcome": "active",
			"hp_start": s.run.operative.hp, "hp_max": s.run.operative.max_hp, "started_at_move": _move}


func _room_name(node: Dictionary) -> String:
	if node.is_empty():
		return "none"
	var t: String = RC.InfilNodeType.keys()[int(node["type"])]
	return t + (" (elite)" if bool(node.get("elite", false)) and t != "SERVER_RACK" else "")


func _snap_fight(ws: WavesSession) -> void:
	if _fight.is_empty() or ws != _fight_session:
		return
	var st := ws.state
	_fight["turns"] = st.turn
	_fight["hp"] = st.run_hp
	var status := ws.status()
	_fight["result"] = "won" if status == WavesResolver.Status.WIN else ("lost" if status == WavesResolver.Status.LOSE else "ongoing")


func _finish_fight() -> void:
	if _fight.is_empty():
		return
	if _fight_session != null:
		_snap_fight(_fight_session)
	_fight["hp_lost"] = maxi(0, int(_fight["hp_start"]) - int(_fight["hp"]))
	_fight["netrun"] = (rec["netruns"] as Array).size()
	rec["fights"].append(_fight)
	_fight = {}
	_fight_session = null


func _snap_netrun() -> void:
	var s := _netrun_ref
	if s == null or _netrun.is_empty():
		return
	var r := s.run
	_netrun["rooms"] = r.visited.size()
	_netrun["fights_won"] = r.combats_won
	_netrun["hp_end"] = r.operative.hp
	_netrun["cycles"] = r.cycles
	_netrun["heat_gained"] = r.heat_gained
	_netrun["last_room"] = _room_name(r.current_node())
	_netrun["outcome"] = _outcome_name(r.outcome)


func _outcome_name(o: int) -> String:
	match o:
		RunState.Outcome.COMPLETED:
			return "completed"
		RunState.Outcome.DIED:
			return "died"
		RunState.Outcome.JACKED_OUT:
			return "jacked_out"
		RunState.Outcome.ABORTED:
			return "aborted"
	return "active"


func _finish_netrun() -> void:
	if _netrun.is_empty():
		return
	_snap_netrun()
	if _netrun["outcome"] == "died":
		_netrun["death_room_index"] = _netrun["rooms"]
		_netrun["death_room_type"] = _netrun["last_room"]
	_netrun["ended_at_move"] = _move
	rec["netruns"].append(_netrun)
	_netrun = {}
	_netrun_ref = null


func _track_heat() -> void:
	var c := RunManager.campaign
	if c != null and c.heat != _last_heat:
		_last_heat = c.heat
		rec["heat"].append([_move, c.heat, c.runs_completed])


func _track_raid(screen: String) -> void:
	var in_raid := screen.begins_with("raid")
	var c := RunManager.campaign
	if in_raid and _raid.is_empty() and c != null:
		_raid = {"move": _move, "screen": screen, "heat": c.heat, "won_before": c.raids_won, "lost_before": c.raids_lost,
			"runs_completed": c.runs_completed, "pending": c.pending_raids.size(), "cadence": str(c.pending_raids[0].get("cadence", c.pending_raids[0].get("source", ""))) if c.pending_raids.size() > 0 else ""}
		(rec["timeline"] as Array).append(BotTimeline.snapshot("raid_start", _move, {"cadence": _raid["cadence"]}))
	elif not in_raid and not _raid.is_empty() and screen != "dialog" and screen != "transition" and screen != "pause":
		_close_raid()


func _close_raid() -> void:
	if _raid.is_empty():
		return
	var c := RunManager.campaign
	if c != null:
		_raid["won"] = c.raids_won - int(_raid["won_before"])
		_raid["lost"] = c.raids_lost - int(_raid["lost_before"])
		_raid["campaign_over"] = c.is_over()
		_raid["outcome"] = "won" if int(_raid["won"]) > 0 else ("lost" if int(_raid["lost"]) > 0 or c.is_over() else "unresolved")
		if not c.last_raid.is_empty():
			_raid["tier"] = String(c.last_raid.get("tier", ""))
			_raid["result"] = BotTimeline.raid_summary(c.last_raid)
	_raid["end_move"] = _move
	_raid.erase("won_before")
	_raid.erase("lost_before")
	rec["raids"].append(_raid)
	_raid = {}
