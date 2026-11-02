extends Node
## RQ1 runner: plays the v2 game with MovesWalk's policy (game moves only, seeded), and at each quiz point saves a 1280x720 PNG and
## writes the questions whose answers the game knows exactly (from the move listing and the state) to quiz_items.jsonl. Each question
## is multiple choice (letters shuffled by a stream seeded from the seed and item number) or a number. Questions the game has no exact
## truth for are logged to quiz_skipped.json. Windowed only (a real renderer). Not game code.

const SLOT := "rq1_capture"
const MAX_STEPS := 1200
const WAIT_CAP := 600
const SETTLE := 50
const LETTERS := "ABCDEFGH"

var out_dir := "D:/rc_tmp/rq1/capture"
var items: Array[Dictionary] = []
var skipped: Array[String] = []
var _seed := 0
var _rng := RandomNumberGenerator.new()
var _shots := 0
var _last_screen := ""
var _seen: Dictionary = {}
var _route_visits := 0
var _fights := 0
var _fight_turns_done: Dictionary = {}


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	var seeds: Array = [1, 2, 3, 4]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seeds = []
			for p in a.trim_prefix("--seeds=").split(","):
				seeds.append(int(p))
		elif a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out_dir)
	RunManager.save_slot = SLOT
	RunManager.scene_switching_enabled = false
	RunManager.focus_corp_override = &"solace"
	AudioDirector.muted = true
	DisplayServer.window_set_size(Vector2i(1280, 720))
	for sd in seeds:
		await _play_seed(int(sd))
		_write()
	_write()
	print("rq1: %d items, %d skipped" % [items.size(), skipped.size()])
	RunManager.delete_save()
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	get_tree().quit(0)


## (Re)writes the items and the skip log (after every seed, so a crash keeps what was captured).
func _write() -> void:
	var f := FileAccess.open(out_dir.path_join("quiz_items.jsonl"), FileAccess.WRITE)
	for it in items:
		f.store_line(JSON.stringify(it))
	f.close()
	var g := FileAccess.open(out_dir.path_join("quiz_skipped.json"), FileAccess.WRITE)
	g.store_string(JSON.stringify(skipped, " "))
	g.close()


func _play_seed(sd: int) -> void:
	_seed = sd
	_shots = 0
	_last_screen = ""
	_seen = {}
	_route_visits = 0
	_fights = 0
	_fight_turns_done = {}
	RunManager.delete_save()
	RunManager.reset()
	var walk := MovesWalk.new()
	walk.goal = "raid"
	add_child(walk)
	await walk.start()
	var waited := 0
	for i in MAX_STEPS:
		if walk._pending_scene != "":
			var p: String = walk._pending_scene
			walk._pending_scene = ""
			walk.mount(p)
			await _frames(4)
		var listing := GameMoves.read(get_tree().root)
		var screen := String(listing.get("screen", ""))
		if listing.has("waiting"):
			waited += 1
			if waited > WAIT_CAP:
				skipped.append("seed %d: stuck waiting on %s" % [sd, screen])
				break
			await _frames(2)
			continue
		waited = 0
		var moves: Array = listing.get("moves", [])
		if moves.is_empty() or walk._finished(screen):
			break
		await _quiz_point(screen, listing)
		_last_screen = screen
		var pick: Dictionary
		if screen == "start":
			pick = {"id": "start", "args": {"corporation": String(RunManager.DEFAULT_CORPORATION), "seed": sd}}
		else:
			pick = walk._choose(screen, listing)
		var res: Dictionary = await walk.bridge.act(String(pick["id"]), pick.get("args", {}))
		if not bool(res["ok"]):
			skipped.append("seed %d: act %s refused on %s" % [sd, pick["id"], screen])
			break
		walk._count(screen, String(pick["id"]))
	walk.finish()
	walk.queue_free()
	RunManager.delete_save()
	await _frames(3)


func _ids(listing: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for m: Dictionary in listing.get("moves", []):
		out.append(String(m["id"]))
	return out


func _has(ids: Array[String], prefix: String) -> bool:
	for id in ids:
		if id.begins_with(prefix):
			return true
	return false


func _skip(why: String) -> void:
	skipped.append("seed %d: %s" % [_seed, why])


## Saves the screen as a PNG after it settles; returns the file name (relative to the out dir).
func _shot(tag: String) -> String:
	for k in 300:
		if not Fx.transitioning():
			break
		await get_tree().process_frame
	await _frames(SETTLE)
	_shots += 1
	var name := "s%d_%s_%d.png" % [_seed, tag, _shots]
	var img := get_viewport().get_texture().get_image()
	if img.get_size() != Vector2i(1280, 720):
		img.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	img.save_png(out_dir.path_join(name))
	return name


func _quiz_point(screen: String, listing: Dictionary) -> void:
	var ids := _ids(listing)
	var root := get_tree().root
	match screen:
		"hq":
			if _seen.has("hq") or not _has(ids, "jack_in:"):
				return
			_seen["hq"] = true
			await _hq(listing)
		"route":
			if _last_screen != "route":
				_route_visits += 1
			if _route_visits > 2 or _seen.has("route%d" % _route_visits):
				return
			_seen["route%d" % _route_visits] = true
			await _route(listing)
		"fight":
			await _fight(root)
		"rewards":
			if _seen.has("rewards"):
				return
			_seen["rewards"] = true
			var img := await _shot("rewards")
			var n := 0
			for id in ids:
				if id.begins_with("open:"):
					n += 1
			_number(img, "rewards", "rewards_count", "How many reward picks on this screen are still waiting for you to take (not marked TAKEN)?", n, 0, "count of open: moves")
		"loot":
			if int(_seen.get("loot", 0)) >= 2:
				return
			_seen["loot"] = int(_seen.get("loot", 0)) + 1
			await _loot(root)
		"event":
			if _seen.has("event"):
				return
			_seen["event"] = true
			var img := await _shot("event")
			var n := 0
			for id in ids:
				if id.begins_with("choose:"):
					n += 1
			_number(img, "event", "event_choices", "How many choices can you pick from on this screen right now (greyed-out ones do not count)?", n, 0, "legal choose: moves")
		"rest":
			if _seen.has("rest") or not ids.has("patch"):
				return
			_seen["rest"] = true
			var img := await _shot("rest")
			var pv := RunManager.netrun.rest_patch_preview()
			_number(img, "rest", "rest_patch_heal", "If you press PATCH, how much HP do you heal?", int(pv["heal"]), 0, "rest_patch_preview.heal")
		"run_end":
			if _seen.has("run_end"):
				return
			_seen["run_end"] = true
			await _run_end()
		"raid_tide":
			await _raid(root, ids)


# --- HQ ----------------------------------------------------------------------------------------------------------------

func _hq(listing: Dictionary) -> void:
	var img := await _shot("hq")
	var correct := ""
	var others: Array = []
	for m: Dictionary in listing["moves"]:
		var id := String(m["id"])
		if id.begins_with("jack_in:"):
			if correct == "":
				correct = String(m["name"])
		elif id != "resume":
			others.append(String(m["name"]))
	if correct == "" or others.size() < 2:
		_skip("hq which_action: fewer than 2 distractor moves listed")
	else:
		others = _pick_n(others, 3)
		_choice(img, "hq", "hq_start_netrun", "Which action starts a netrun?", [correct] + others, [correct], "HQ move list: jack_in:* vs the other listed moves")
	var c := RunManager.campaign
	var d := RaidCountdown.describe(c, RunManager.config())
	if d.is_empty():
		_skip("hq next_raid: RaidCountdown.describe is empty (a raid is already queued or none ahead)")
		return
	var args: Array = d["args"]
	var words := String(TranslationServer.translate(String(d["words"])))
	var truth := words % args if not args.is_empty() else words
	var away := int(d["away"])
	var pool: Array = ["No raid is coming", "RAID in %d Heat" % (away + 7), "RAID in %d Heat, or in 2 netruns" % (away + 3), "A raid is happening right now"]
	pool = pool.filter(func(s: String) -> bool: return s != truth)
	_choice(img, "hq", "hq_next_raid", "When is the next raid?", [truth] + _pick_n(pool, 3), [truth], "RaidCountdown.describe (the Heat gauge's words)")


# --- route -------------------------------------------------------------------------------------------------------------

func _route(listing: Dictionary) -> void:
	var img := await _shot("route")
	var tags: Array = []
	var fights: Array = []
	for m: Dictionary in listing["moves"]:
		if String(m["id"]).begins_with("go:"):
			var t := String(m["name"]).trim_prefix("Go to ")
			tags.append(t)
			if t.to_lower().contains("fight"):
				fights.append(t)
	_number(img, "route", "route_count", "How many rooms can you enter next from here?", tags.size(), 0, "count of go: moves")
	if tags.size() >= 2 and not fights.is_empty() and fights.size() < tags.size():
		_choice(img, "route", "route_fight", "Which of these rooms, all enterable next, is a fight?", tags, fights, "street tags of the go: moves")
	else:
		_skip("route which_fight: %d enterable rooms, %d fights (no usable distractor)" % [tags.size(), fights.size()])


# --- fight -------------------------------------------------------------------------------------------------------------

func _fight(root: Node) -> void:
	var ws := GameMoves._scene(root, GameMoves.WAVES_SCRIPT)
	if ws == null:
		return
	var f: WavesFight = ws.get("fight") as WavesFight
	if f == null or f.session == null or f.session.is_over():
		return
	var s := f.session
	if _last_screen != "fight":
		_fights += 1
	var turn: int = s.state.turn
	var key := "%d_%d" % [_fights, turn]
	if not s.turn_actions().is_empty() or _fight_turns_done.has(key) or turn > 2 or _fights > 3 or (_fights >= 2 and turn > 1):
		return
	_fight_turns_done[key] = true
	for k in 900:  # the END TURN replay of the turn before must be over: the screen shows this turn's state
		if f.motion == null or not f.motion.playing():
			break
		await get_tree().process_frame
	var tag := "fight_f%d_t%d" % [_fights, turn]
	var img := await _shot(tag)
	# END TURN with no card played: the picked soak / SET option's HP loss.
	var hp: int = s.state.run_hp
	var lost := -1
	for e: Dictionary in s.end_previews():
		var a: WavesAction = e["action"]
		if Array(a.soak) == Array(f.end_soak) and a.set_step == f.end_set:
			lost = maxi(0, hp - int((e["preview"]["state"] as WavesState).run_hp))
	if lost < 0:
		_skip("%s end_turn_hp: the picked soak/SET option not found in end_previews" % tag)
	else:
		_number(img, "fight", tag + "_end_hp", "If you press END TURN now without playing any card, how much HP do you lose?", lost, 0, "end_previews of the picked soak/SET option")
	_number(img, "fight", tag + "_ram", "How much RAM do you have to spend this turn?", int(s.state.ram), 0, "state.ram")
	var names: Array = []
	var ok: Array = []
	var seen := {}
	for id in s.state.hand:
		if seen.has(id):
			continue
		seen[id] = true
		var nm := WavesHand.card_name(id)
		names.append(nm)
		if s.rules.card(id).ram <= s.state.ram:
			ok.append(nm)
	if names.size() >= 2 and not ok.is_empty() and ok.size() < names.size():
		_choice(img, "fight", tag + "_afford", "Which of your cards can you afford to play right now (it costs no more RAM than you have)? Pick one.", names, ok, "card.ram <= state.ram")
	else:
		_skip("%s afford: %d card kinds, %d affordable (no distractor or none affordable)" % [tag, names.size(), ok.size()])
	var cheap: Array = []
	var least := 1 << 30
	var most := -1
	for id in seen.keys():
		least = mini(least, int(s.rules.card(id).ram))
		most = maxi(most, int(s.rules.card(id).ram))
	for id in seen.keys():
		if int(s.rules.card(id).ram) == least:
			cheap.append(WavesHand.card_name(id))
	if least < most and names.size() >= 3:
		_choice(img, "fight", tag + "_cheapest", "Which of your cards costs the least RAM? Pick one.", names, cheap, "min card.ram over the hand")
	else:
		_skip("%s cheapest: all hand cards cost the same RAM" % tag)
	var plays := s.legal_plays()
	if plays.is_empty():
		_skip("%s after_play: no legal play" % tag)
	else:
		var p: WavesAction = plays[0]
		var slot := f.slot_kinds().find(p.card)
		var after := WavesFight.hp_after(hp, int(f.end_after(p)["end"]["run_hp_lost"]))
		_number(img, "fight", tag + "_after_play", "Suppose you play card %d (%s) and then press END TURN. What will your HP be afterwards?" % [slot + 1, f.describe(p)], after, 0,
			"WavesFight.hp_after(end_after(play))")
	_skip("%s enemy_first: no single exact 'reaches you first' value is listed by the game moves" % tag)


# --- loot, run end -----------------------------------------------------------------------------------------------------

func _loot(root: Node) -> void:
	var ns := GameMoves._scene(root, GameMoves.NETRUN_SCRIPT)
	var s := RunManager.netrun
	var img := await _shot("loot")
	if ns == null or s == null:
		return
	var offer := s.reward_at(int(ns.call("_offer_index")))
	if offer.is_empty():
		return
	var labels: Array = []
	for o in offer["options"]:
		labels.append(MovesNetrun._offer_name(s, String(offer["kind"]), StringName(String(o))))
	var uniq := {}
	for l in labels:
		uniq[l] = true
	if labels.size() < 2 or uniq.size() != labels.size():
		_skip("loot first_item: %d options (%d distinct)" % [labels.size(), uniq.size()])
		return
	_choice(img, "loot", "loot_first_item", "Which of these items is the first one offered on this screen (leftmost or topmost)?", labels, [labels[0]], "reward offer option 0 (name and effect)", false)


func _run_end() -> void:
	var s := RunManager.netrun
	var img := await _shot("run_end")
	if s == null:
		return
	var texts := {RunState.Outcome.COMPLETED: "You reached the end and completed the netrun", RunState.Outcome.DIED: "Your HP ran out and you died",
		RunState.Outcome.JACKED_OUT: "You chose to jack out early", RunState.Outcome.ABORTED: "The campaign ended during the run"}
	var oc: int = s.run.outcome
	if not texts.has(oc):
		_skip("run_end why: outcome %d has no text" % oc)
		return
	_choice(img, "run_end", "run_end_why", "Why did the netrun end?", texts.values(), [texts[oc]], "run.outcome", false)


# --- tide raid ---------------------------------------------------------------------------------------------------------

func _raid(root: Node, ids: Array[String]) -> void:
	var ts := GameMoves.visible_of(root, func(n: Node) -> bool: return n is TideRaidScreen) as TideRaidScreen
	if ts == null or ts.flow == null:
		return
	var flow := ts.flow
	if _has(ids, "card:") or _has(ids, "place:"):
		if _seen.has("plan"):
			return
		_seen["plan"] = true
		var img := await _shot("raid_plan")
		var on: Array = []
		var on_ids := {}
		for sid in flow.placeable_sites():
			on.append(flow.site_name(sid))
			on_ids[sid] = true
		var off: Array = []
		for sd in flow.corp.city_grid.sites:
			if sd != null and not on_ids.has(sd.id) and sd.id != flow.board().home:
				off.append(flow.site_name(sd.id))
		if on.is_empty() or off.size() < 2:
			_skip("raid_plan which_site: %d sites on the lines, %d off" % [on.size(), off.size()])
		else:
			_choice(img, "raid_plan", "raid_plan_site", "Which of these Sites lies on one of the raid's lines (a guard can stand there)?", [on[0]] + _pick_n(off, 3), [on[0]], "flow.placeable_sites vs the other Sites")
		_number(img, "raid_plan", "raid_plan_count", "How many districts can you place a guard on right now?", on.size(), 0, "flow.placeable_sites().size()")
	elif _has(ids, "respond:"):
		if _seen.has("response"):
			return
		_seen["response"] = true
		var img := await _shot("raid_response")
		_number(img, "raid_response", "raid_response_count", "How many different responses are listed for you to choose between?", flow.groups.size(), 0, "flow.groups.size()")
		var labels: Array = []
		for g in flow.groups:
			labels.append(flow.resp_label_long(g["members"][0]["resp"]))
		var uniq := {}
		for l in labels:
			uniq[l] = true
		if labels.size() >= 2 and uniq.size() == labels.size():
			_choice(img, "raid_response", "raid_response_first", "Which of these responses is listed first (topmost)?", labels, [labels[0]], "flow.groups[0] first member label", false)
		else:
			_skip("raid_response first: labels not distinct")


# --- item building -----------------------------------------------------------------------------------------------------

func _pick_n(arr: Array, n: int) -> Array:
	var a := arr.duplicate()
	var r := _rng_for("pick")
	for i in range(a.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t
	return a.slice(0, n)


func _rng_for(tag: String) -> RandomNumberGenerator:
	_rng.seed = hash("%d|%d|%s" % [_seed, items.size() + skipped.size(), tag])
	return _rng


func _base(img: String, screen: String, qid: String, question: String, source: String) -> Dictionary:
	return {"id": "%s__%s" % [img.get_basename(), qid], "seed": _seed, "screen": screen, "qid": qid, "image": img, "question": question, "truth_source": source}


func _number(img: String, screen: String, qid: String, question: String, truth: int, tol: int, source: String) -> void:
	var it := _base(img, screen, qid, question, source)
	it["kind"] = "number"
	it["truth"] = truth
	it["tolerance"] = tol
	items.append(it)


## Multiple choice: the options (deduplicated) shuffled by a seeded stream; `correct` = the option texts that count as right.
func _choice(img: String, screen: String, qid: String, question: String, options: Array, correct: Array, source: String, shuffle: bool = true) -> void:
	var opts: Array = []
	for o in options:
		if not opts.has(o):
			opts.append(o)
	if shuffle:
		var r := _rng_for("shuffle")
		for i in range(opts.size() - 1, 0, -1):
			var j := r.randi_range(0, i)
			var t = opts[i]
			opts[i] = opts[j]
			opts[j] = t
	var it := _base(img, screen, qid, question, source)
	it["kind"] = "choice"
	var rows: Array = []
	var right: Array = []
	for i in opts.size():
		rows.append({"letter": LETTERS[i], "text": String(opts[i])})
		if correct.has(opts[i]):
			right.append(LETTERS[i])
	it["options"] = rows
	it["truth"] = right
	items.append(it)
