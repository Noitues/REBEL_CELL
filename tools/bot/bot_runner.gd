extends Node
## BOT1: plays whole v2 campaigns from the title through the game-move API only (GameMoves.read + PlaytestBridge.act, the path
## the Claude playtesters use) and records what a player meets. Fights follow a WavesBot policy mapped onto the listed `play:` /
## `end:` moves; every other screen follows a plain stated heuristic (the constants below: tool knobs, not game tuning).
## Deterministic per seed and policy: the bot's own streams are seeded from the campaign seed. No LLM. Not game code.
##
## Started by tools/bot/campaign_bot.gd. Scene changes are off; this node mounts each scene the game asks for (as MovesWalk does).

# --- tool knobs (not game tuning) ---------------------------------------------------------------------------------------
const TITLE_SCENE := "res://scenes/menu/title_scene.tscn"
const SCREEN := Vector2(1280, 720)
const DEFAULT_SEEDS := "1-5"
const DEFAULT_POLICY := "greedy"
## Caps. A capped seed is reported with its last screen and moves.
const MAX_MOVES := 4000
const MAX_NETRUNS := 15
const SEED_WALL_SEC := 900.0
## Fight moves are acted without the bridge's screen settle (the list comes from the session, not the Control tree): this many
## frames pass after each. false = every move settles as the testers' moves do (slower).
const FAST_FIGHT_ACTS := true
const FAST_FIGHT_FRAMES := 2
## Frames a screen may say it is waiting before the seed gives up on it.
const WAIT_CAP := 600
## The same move on the same listing this many times in a row is a screen loop.
const LOOP_REPEAT := 8
## Findings kept per seed (the count of each kind is always kept).
const FINDINGS_KEPT := 40
## Route: room types in order of liking; a REST jumps to the front when HP is at or under ROUTE_REST_HP_PCT of max; an elite
## room is passed over for a plain one when HP is at or under ROUTE_ELITE_HP_PCT.
const ROUTE_PREF: Array[String] = ["REST", "WORKSHOP", "TERMINAL", "CACHE", "ROUTER", "MAINFRAME", "SERVER_RACK"]
const ROUTE_REST_HP_PCT := 60
const ROUTE_ELITE_HP_PCT := 50
## Loot: take a card unless the deck is over this many cards (then SKIP); other loot kinds are always taken (option 0).
const DECK_CAP := 22
## Events: when HP is at or under this percent of max, the first option costing no HP; otherwise the first option.
const EVENT_LOW_HP_PCT := 50
## Records a finding when an event leaves only wheel-opening choices (the screens have no wheel to turn).
const EVENT_WHEEL_BLOCKS := true
## REST: PATCH when HP is under max, else LEAVE. WORKSHOP: buy the first purchase listed (true) or leave (false).
const WORKSHOP_BUY := true
## HQ: claim a district whenever one is affordable (true), keep the defenses repaired (true).
const HQ_CLAIM := true
const HQ_MAINTAIN := true
## The profile and slots a seed fills are wiped before it starts, so a seed does not depend on the one before.
const SLOT_IDS: Array[String] = ["1", "2", "3"]

var policy_name: String = DEFAULT_POLICY
var seeds: Array[int] = []
var out_path: String = ""
var max_moves: int = MAX_MOVES
var max_netruns: int = MAX_NETRUNS
var seed_wall: float = SEED_WALL_SEC

## false: the owner calls setup() and play_seed() itself (the flow test).
var auto_run: bool = true
## true: a seed wipes campaign slots 1-3 and the profile first (the command line, in its own user directory).
var wipe_user_data: bool = true
var _empty_slots_at_start: Array[String] = []

var holder: Control
var current: Node = null
var bridge: PlaytestBridge
var _pending_scene: String = ""

# --- per seed state -----------------------------------------------------------------------------------------------------
var _rec: Dictionary = {}
var _move: int = 0
var _bot: WavesBot = null
var _plan: Array = []
var _plan_turn: int = -1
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
const CONTAMINATED := "contaminated start"
## A seed whose new campaign does not come up fresh is replayed up to this many times.
const START_TRIES := 3
var _start_checked: bool = false
var _event_dead: Dictionary = {}
var _wheel_seen: RunState = null


func _ready() -> void:
	if auto_run:
		_run.call_deferred()


func _run() -> void:
	_parse_args()
	setup()
	var results: Array = []
	for sd in seeds:
		var rec := await play_seed(sd)
		var tries := 1
		while String(rec["end"]["cause"]) == CONTAMINATED and tries < START_TRIES:
			# the new campaign did not start fresh (a campaign from before came up): wipe again and replay the seed
			print("seed %d: start was not a fresh campaign, replaying" % sd)
			tries += 1
			await _frames(30)
			rec = await play_seed(sd)
		rec["start_tries"] = tries
		results.append(rec)
		_write(results)
		print("seed %d: %s in %d moves, %.1fs" % [sd, rec["end"]["result"], rec["moves"], rec["wall_sec"]])
	_wipe()
	get_tree().quit(0)


## The holder, the bridge and the game's switches (the command line runs this; the flow test calls it with `auto_run` false).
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


func _parse_args() -> void:
	var a := OS.get_cmdline_user_args()
	var seed_text := DEFAULT_SEEDS
	var i := 0
	while i < a.size():
		var k := a[i]
		var v := a[i + 1] if i + 1 < a.size() else ""
		match k:
			"--seeds":
				seed_text = v
			"--policy":
				policy_name = v
			"--out":
				out_path = v
			"--max-moves":
				max_moves = int(v)
			"--max-netruns":
				max_netruns = int(v)
			"--seed-wall":
				seed_wall = float(v)
		i += 2
	for part in seed_text.split(","):
		if part.contains("-"):
			var lh := part.split("-")
			for s in range(int(lh[0]), int(lh[1]) + 1):
				seeds.append(s)
		elif part != "":
			seeds.append(int(part))


func _write(results: Array) -> void:
	if out_path == "":
		return
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f == null:
		push_error("bot: cannot write %s" % out_path)
		return
	f.store_string(JSON.stringify({"policy": policy_name, "max_moves": max_moves, "max_netruns": max_netruns, "seeds": results}, " "))
	f.close()


func _policy() -> WavesBot.Policy:
	match policy_name:
		"lookahead":
			return WavesBot.Policy.LOOKAHEAD
		"novice":
			return WavesBot.Policy.NOVICE
	return WavesBot.Policy.GREEDY


# --- one seed -----------------------------------------------------------------------------------------------------------

func _wipe() -> void:
	if current != null and is_instance_valid(current):
		holder.remove_child(current)
		current.queue_free()
		current = null
	if wipe_user_data:
		for slot in SLOT_IDS:
			RunManager.save_slot = slot
			RunManager.delete_slot(slot)
		RunManager.save_slot = RunManager.DEFAULT_SLOT
		DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.reset()


## Without `wipe_user_data` (the flow test, in a user directory that may be a player's): deletes only the slots this seed filled.
func _delete_filled_slots() -> void:
	if wipe_user_data:
		return
	for slot in SLOT_IDS:
		if _empty_slots_at_start.has(slot) and not RunManager.slot_summary(slot).is_empty():
			RunManager.delete_slot(slot)


func _mount(path: String) -> void:
	if current != null and is_instance_valid(current):
		holder.remove_child(current)
		current.queue_free()
	current = (load(path) as PackedScene).instantiate()
	holder.add_child(current)
	if current is Control:
		(current as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Plays one campaign from the title and returns its record.
func play_seed(sd: int) -> Dictionary:
	_wipe()
	_empty_slots_at_start.clear()
	_event_dead.clear()
	_start_checked = false
	for slot in SLOT_IDS:
		if RunManager.slot_summary(slot).is_empty():
			_empty_slots_at_start.append(slot)
	_t0 = Time.get_ticks_msec()
	_move = 0
	_plan = []
	_plan_turn = -1
	_fight = {}
	_fight_session = null
	_netrun = {}
	_netrun_ref = null
	_raid = {}
	_last_heat = -1
	_loop_key = ""
	_loop_n = 0
	_screens = []
	var stream := RandomNumberGenerator.new()
	stream.seed = sd * 7919 + 13
	_bot = null
	_stream_for_bot = stream
	_rec = {"seed": sd, "policy": policy_name, "fights": [], "netruns": [], "raids": [], "heat": [], "findings": [], "finding_counts": {},
		"end": {}, "moves": 0, "wall_sec": 0.0, "screens": {}, "ms_by_screen": {}}
	_mount(TITLE_SCENE)
	await _frames(3)
	var waited := 0
	var result := ""
	var cause := ""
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
		_rec["screens"][screen] = int(_rec["screens"].get(screen, 0)) + 1
		if screen == "hq" and not _start_checked:
			_start_checked = true
			var c0 := RunManager.campaign
			if c0 == null or c0.heat != 0 or c0.runs_completed != 0 or c0.runs_started != 0:
				_find("contaminated_start", screen, "the new campaign came up with heat %d, %d runs" % [c0.heat if c0 != null else -1, c0.runs_started if c0 != null else -1])
				result = "cap"
				cause = CONTAMINATED
				break
		_track_raid(screen)
		_track_heat()
		if screen == "event" and RunManager.netrun != null and not RunManager.netrun.run.event_wheel.is_empty() and _wheel_seen != RunManager.netrun.run:
			_wheel_seen = RunManager.netrun.run
			_find("event_wheel_no_moves", screen, "an event wheel is open and the listing has no wheel move (%s)" % str(_ids({"moves": listing.get("moves", [])})))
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
		if c != null and c.is_over() and screen in ["campaign_end", "end_lock", "end"]:
			if screen == "campaign_end":
				break
		var t_choose := Time.get_ticks_msec()
		var pick := _choose(screen, listing)
		var tc: Dictionary = _rec["ms_by_screen"]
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
		var tb: Dictionary = _rec["ms_by_screen"]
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
	_rec["end"] = {"result": result, "cause": cause if cause != "" else _end_cause(c2), "last_screens": _screens.duplicate()}
	if c2 != null:
		_rec["end"].merge({"heat": c2.heat, "schematics": c2.schematics, "runs_started": c2.runs_started, "runs_completed": c2.runs_completed,
			"deaths": c2.deaths, "raids_won": c2.raids_won, "raids_lost": c2.raids_lost, "roster": c2.living_operatives().size(),
			"pending_raids": c2.pending_raids.size()})
	_delete_filled_slots()
	_rec["moves"] = _move
	_rec["wall_sec"] = snappedf(float(Time.get_ticks_msec() - _t0) / 1000.0, 0.1)
	return _rec


var _stream_for_bot: RandomNumberGenerator = null


func _end_cause(c: CampaignState) -> String:
	if c == null:
		return "no campaign"
	if not c.is_over():
		return "campaign still running"
	var raid_text := ""
	if not c.last_raid.is_empty():
		raid_text = "; last raid %s" % str(c.last_raid).left(160)
	return "outcome %s%s" % [CampaignState.Outcome.keys()[c.outcome], raid_text]


func _find(kind: String, screen: String, detail: String) -> void:
	var counts: Dictionary = _rec["finding_counts"]
	counts[kind] = int(counts.get(kind, 0)) + 1
	if (_rec["findings"] as Array).size() < FINDINGS_KEPT:
		_rec["findings"].append({"kind": kind, "seed": _rec["seed"], "move": _move, "screen": screen, "detail": detail})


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
	var res: Dictionary
	if screen == "fight" and FAST_FIGHT_ACTS and (id.begins_with("play:") or id.begins_with("end:")):
		# A fight move's listing is read from the session (synchronous), so it needs no screen settle: the motion is completed by
		# the next act, as a player's next press completes it. `changed` is worked out here.
		var before_sig := GameMoves.signature(listing) + GameMoves.state_signature()
		res = await bridge.act(id, pick.get("args", {}), false)
		await _frames(FAST_FIGHT_FRAMES)
		if bool(res.get("ok", false)):
			res["changed"] = GameMoves.signature(GameMoves.read(get_tree().root)) + GameMoves.state_signature() != before_sig
	else:
		res = await bridge.act(id, pick.get("args", {}))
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
			_event_dead["%s/%s" % [RunManager.netrun.current_event().id, id]] = true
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


## What a finding should name besides the move: the event's id and its choice's words on an event screen.
func _context(screen: String) -> String:
	var s := RunManager.netrun
	if screen == "event" and s != null and s.current_event() != null:
		var ev := s.current_event()
		return " (event %s, hp %d/%d, choices %d)" % [String(ev.id), s.run.operative.hp, s.run.operative.max_hp, ev.choices.size()]
	return ""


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
	_fight["netrun"] = (_rec["netruns"] as Array).size()
	_rec["fights"].append(_fight)
	_fight = {}
	_fight_session = null
	_plan = []
	_plan_turn = -1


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
	_rec["netruns"].append(_netrun)
	_netrun = {}
	_netrun_ref = null


func _track_heat() -> void:
	var c := RunManager.campaign
	if c != null and c.heat != _last_heat:
		_last_heat = c.heat
		_rec["heat"].append([_move, c.heat, c.runs_completed])


func _track_raid(screen: String) -> void:
	var in_raid := screen.begins_with("raid")
	var c := RunManager.campaign
	if in_raid and _raid.is_empty() and c != null:
		_raid = {"move": _move, "screen": screen, "heat": c.heat, "won_before": c.raids_won, "lost_before": c.raids_lost,
			"runs_completed": c.runs_completed, "pending": c.pending_raids.size(), "cadence": str(c.pending_raids[0].get("cadence", c.pending_raids[0].get("source", ""))) if c.pending_raids.size() > 0 else ""}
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
	_raid["end_move"] = _move
	_raid.erase("won_before")
	_raid.erase("lost_before")
	_rec["raids"].append(_raid)
	_raid = {}


# --- the heuristics -----------------------------------------------------------------------------------------------------

func _ids(listing: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for m: Dictionary in listing["moves"]:
		out.append(String(m["id"]))
	return out


func _first(ids: Array[String], prefix: String) -> String:
	for id in ids:
		if id.begins_with(prefix):
			return id
	return ""


## The first non-pause move (the last resort), or "" when only the pause menu is listed.
func _any(ids: Array[String]) -> Dictionary:
	for id in ids:
		if id != "pause":
			return {"id": id}
	return {}


func _choose(screen: String, listing: Dictionary) -> Dictionary:
	var ids := _ids(listing)
	var s := RunManager.netrun
	match screen:
		"title":
			return {"id": "new_campaign"} if ids.has("new_campaign") else _any(ids)
		"title_slots":
			var n := _first(ids, "new:")
			return {"id": n if n != "" else "back"}
		"start":
			_set_seed_spin(int(_rec["seed"]))
			return {"id": "start", "args": {"corporation": "solace", "seed": int(_rec["seed"])}}
		"dialog":
			return {"id": "yes" if ids.has("yes") else ids[0]}
		"pause":
			return {"id": "resume" if ids.has("resume") else ids[0]}
		"hq":
			return _hq(ids)
		"rank_pick":
			return {"id": ids[0]}
		"raid":
			return {"id": "start_defense" if ids.has("start_defense") else ids[0]}
		"raid_summary", "run_end", "campaign_end":
			return {"id": "continue" if ids.has("continue") else ids[0]}
		"end_lock":
			return {"id": "continue"}
		"fight":
			return {"id": _fight_move(ids)}
		"route":
			return {"id": _route_move(ids, s)}
		"rewards":
			var o := _first(ids, "open:")
			return {"id": o if o != "" else "proceed"}
		"loot":
			return {"id": _loot_move(ids, s)}
		"event":
			return {"id": _event_move(ids, s)}
		"rest":
			var hurt := s != null and s.run.operative.hp < s.run.operative.max_hp
			return {"id": "patch" if ids.has("patch") and hurt else "leave"}
		"workshop":
			var b := _first(ids, "buy:")
			return {"id": b if b != "" and WORKSHOP_BUY else "leave"}
		"mainframe":
			return {"id": "leave"}
		"gate":
			return {"id": "breach"}
		"raid_setup":
			return {"id": "start_defense"}
		"raid_tide":
			return {"id": _tide_move(ids)}
	for want in ["continue", "commit", "yes", "proceed", "leave"]:
		if ids.has(want):
			return {"id": want}
	return _any(ids)


## The SeedSpin on the new-campaign page lists the next ten seeds as `start`'s legal values; the bot sets the spin to its seed.
func _set_seed_spin(sd: int) -> void:
	if current == null:
		return
	var spin := current.find_child("SeedSpin", true, false) as SpinBox
	if spin != null:
		spin.value = sd


func _hq(ids: Array[String]) -> Dictionary:
	var c := RunManager.campaign
	if ids.has("resume"):
		return {"id": "resume"}
	var rec := _first(ids, "recover:")
	if rec != "":
		return {"id": rec}
	if HQ_MAINTAIN:
		for verb in ["repair:", "patch:"]:
			var v := _first(ids, verb)
			if v != "":
				return {"id": v}
	if HQ_CLAIM:
		var cl := _first(ids, "claim:")
		if cl != "":
			return {"id": cl}
	var j := _first(ids, "jack_in:")
	if j != "":
		if (_rec["netruns"] as Array).size() + (0 if _netrun.is_empty() else 1) >= max_netruns:
			return {"stop": "netrun cap (%d)" % max_netruns}
		return {"id": j}
	var r := _first(ids, "runner:")
	if r != "":
		return {"id": r}
	var h := _first(ids, "hire:")
	if h != "":
		return {"id": h}
	var rc := _first(ids, "recall:")
	if rc != "":
		return {"id": rc}
	_find("hq_nothing_to_do", "hq", "no JACK IN, runner, hire or recall listed (schematics %d, heat %d)" % [c.schematics if c != null else -1, c.heat if c != null else -1])
	return _any(ids)


func _route_move(ids: Array[String], s: NetrunSession) -> String:
	var go: Array[String] = []
	for id in ids:
		if id.begins_with("go:"):
			go.append(id)
	if go.is_empty() or s == null:
		return "jack_out" if ids.has("jack_out") else _first(ids, "meet_raid") if ids.has("meet_raid") else ids[0]
	var op := s.run.operative
	var hp_pct := 100 * op.hp / maxi(1, op.max_hp)
	var best := go[0]
	var best_rank := 1 << 30
	for id in go:
		var node := s.run.map.get_node(StringName(id.trim_prefix("go:")))
		if node.is_empty():
			continue
		var t: String = RC.InfilNodeType.keys()[int(node["type"])]
		var rank := ROUTE_PREF.find(t)
		if rank < 0:
			rank = ROUTE_PREF.size()
		if t == "REST" and hp_pct > ROUTE_REST_HP_PCT:
			rank = ROUTE_PREF.size() - 1  # a REST is not worth a visit while healthy
		if t == "REST" and hp_pct <= ROUTE_REST_HP_PCT:
			rank = -1
		if bool(node.get("elite", false)) and t != "SERVER_RACK" and hp_pct <= ROUTE_ELITE_HP_PCT:
			rank += ROUTE_PREF.size()
		if rank < best_rank:
			best_rank = rank
			best = id
	return best


func _loot_move(ids: Array[String], s: NetrunSession) -> String:
	var take := _first(ids, "take:")
	if take == "":
		return "skip"
	if s != null and s.run.operative.deck.size() > DECK_CAP:
		var oi := 0
		var offer := s.run.pending_rewards[oi] if not s.run.pending_rewards.is_empty() else {}
		if String(offer.get("kind", "")) == "card":
			return "skip"
	return take


func _event_move(ids: Array[String], s: NetrunSession) -> String:
	var choices: Array[String] = []
	for id in ids:
		if id.begins_with("choose:"):
			choices.append(id)
	if choices.is_empty():
		return ids[0]
	if s == null:
		return choices[0]
	var live: Array[String] = []
	for id in choices:
		if not _event_dead.has("%s/%s" % [s.current_event().id, id]):
			live.append(id)
	if not live.is_empty():
		choices = live
	# A choice that opens an event wheel leaves the run on a wheel no move can turn (a finding): taken only when nothing else is legal.
	var no_wheel: Array[String] = []
	var ev0 := s.current_event()
	for id in choices:
		var idx0 := int(id.trim_prefix("choose:"))
		if idx0 < ev0.choices.size() and ev0.choices[idx0].event_wheel == null:
			no_wheel.append(id)
	if not no_wheel.is_empty():
		choices = no_wheel
	elif EVENT_WHEEL_BLOCKS:
		_find("event_wheel_only", "event", "every legal choice opens a wheel (event %s)" % String(ev0.id))
	var op := s.run.operative
	if 100 * op.hp / maxi(1, op.max_hp) <= EVENT_LOW_HP_PCT:
		var ev := s.current_event()
		if ev != null:
			for id in choices:
				var idx := int(id.trim_prefix("choose:"))
				if idx < ev.choices.size() and s.choice_hp_loss(ev.choices[idx]) <= 0:
					return id
	return choices[0]


## The tide raid: CONTINUE through the beats; PLAN: the first card on the first district, FORECAST, LAUNCH; the first RESPONSE,
## COMMIT; the HQ step's first plan.
func _tide_move(ids: Array[String]) -> String:
	for want in ["continue", "city_falls", "launch", "commit"]:
		if ids.has(want):
			return want
	if ids.has("forecast"):
		return "forecast"
	for pre in ["place:", "name:", "card:", "respond:", "hq:"]:
		var m := _first(ids, pre)
		if m != "":
			return m
	return ids[0]


## The fight: WavesBot's line for this turn, mapped onto the listed moves. The plan is made once per turn (from a fork of the
## live session, so the bot's choice is its policy's, and its stream is consumed once) and followed move by move; a planned move
## that is not listed re-plans.
func _fight_move(ids: Array[String]) -> String:
	var s := RunManager.netrun.waves if RunManager.netrun != null else null
	if s == null or ids.has("continue"):
		return "continue" if ids.has("continue") else ids[0]
	if _bot == null:
		_bot = WavesBot.make(s.rules, _policy(), _stream_for_bot)
	if _plan.is_empty() or _plan_turn != s.state.turn or not ids.has((_plan[0] as WavesAction).key()):
		var probe := s.fork()
		var done := _bot.play_turn(probe)
		_plan = Array(done)
		_plan_turn = s.state.turn
		if _plan.is_empty() or not ids.has((_plan[0] as WavesAction).key()):
			_plan = []
			var fallback := _first(ids, "end:")
			return fallback if fallback != "" else ids[0]
	var a: WavesAction = _plan[0]
	# Dropped from the plan once the state moved (an END TURN that only arms the lose-confirm stays and is pressed again).
	_plan.pop_front()
	if a.is_end():
		_plan.push_front(a)
	return a.key()
