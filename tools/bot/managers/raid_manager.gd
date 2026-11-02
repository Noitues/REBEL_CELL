class_name RaidManager
extends Node
## RB1 raid bots (BOT_CONTRACT.md, managers): plays one queued Solace tide raid from the HQ through the game-move API only
## (GameMoves.read, the listed move's `run` through PlaytestBridge.act), asking the profile's raid workers (RaidProfiles) in order
## for each move; it reads state only to record and check. `setup` builds the campaign a raid waits in (the RA1 path: a new Solace
## campaign, `sites` ring districts claimed, the Heat set to a band, one netrun closed, so the story raid is queued); `play` mounts
## the HQ and plays the raid; `sweep` does seeds x profiles x variants and writes JSON. Scene changes are off: a scene the game asks
## for ends the raid's walk (the raid is over by then). Its own save slot. Tool code, not game code.

const HQ_SCENE := "res://scenes/hq/hq_scene.tscn"
const SCREEN := Vector2i(1280, 720)
## The save slot, one per process ("<SLOT_PREFIX><pid>"): a private slot (RunManager.is_private_slot, the "demo" prefix) has its own
## profile file, so two sweep processes never share a save or a profile (from a source tree both live in res://saves).
const SLOT_PREFIX := "demo_rb1_bot_"
## Moves one raid may take.
const MAX_MOVES := 200
## Frames waited on a screen that says it is waiting before the walk gives up.
const WAIT_CAP := 600
## Moves in a row that change nothing before the walk gives up (a "loop" finding).
const NO_CHANGE_CAP := 6
## The variants: claimed Sites x Heat level. Heat "low" keeps the new campaign's Heat; "mid" / "high" start at the second / third
## raid Heat level (CampaignConfigData.heat_band_levels: bands FLAGGED / HUNTED).
const SITES: Array[int] = [0, 1, 2]
## The node a variant's districts are claimed with (as the GA1 raid test claims them).
const CLAIM_NODE := &"relay"
const HEATS: Array[String] = ["low", "mid", "high"]
## Non-raid screens: the move that goes on (the raid's report, a confirm dialog, the HQ's raid page).
const FALLBACK: Array[String] = ["continue", "yes", "start_defense"]

var bridge: PlaytestBridge
var holder: Control
var current: Node = null
var _scene_asked: String = ""


func _ready() -> void:
	holder = Control.new()
	holder.name = "RaidBotHolder"
	holder.size = Vector2(SCREEN)
	add_child(holder)
	bridge = PlaytestBridge.new()
	bridge.name = "RaidBotBridge"
	add_child(bridge)
	SignalBus.scene_change_requested.connect(func(path: String) -> void: _scene_asked = path)


## Builds the campaign of variant (`sites` claimed ring districts, Heat `heat`) for `seed_n` with its story raid queued.
## Returns {sites, heat_level, heat, band, pending, source}.
func setup(seed_n: int, sites: int, heat: String) -> Dictionary:
	_fresh_slot()
	RunManager.reset()
	RunManager.new_campaign(seed_n, &"solace")
	var c := RunManager.campaign
	var corp := RunManager.corporation
	var cfg := RunManager.config()
	var ring: Array = []
	for l in corp.city_grid.get_site(corp.city_grid.home_site_id).links:
		ring.append(l)
	IdSort.sort_ids(ring)
	var granted := 0
	var refused: Array = []
	var relay := RunManager.lookup().get_content(CLAIM_NODE) as NetworkNodeData
	for id in ring.slice(0, sites):  # claimed districts, as after the first netruns (the GA1 raid test's setup)
		var run := RunState.new()
		run.site_id = id
		CampaignRules.on_run_completed(c, corp, cfg, run)
		if relay != null and c.schematics < relay.install_cost:  # the netruns that claimed them paid for the install
			granted += relay.install_cost - c.schematics
			c.schematics = relay.install_cost
		for e in CampaignRules.claim(c, corp, cfg, RunManager.lookup(), id, CLAIM_NODE):
			if String(e.get("type", "")) == "refused":
				refused.append("%s: %s" % [id, e.get("text", "")])
	var claimed := 0
	for id in ring:
		if c.grid.status_of(id) == GridState.SiteStatus.CLAIMED:
			claimed += 1
	var levels := cfg.heat_band_levels()
	match heat:
		"mid":
			c.heat = levels[1] if levels.size() > 1 else c.heat
		"high":
			c.heat = levels[2] if levels.size() > 2 else c.heat
	c.pending_raids.clear()
	c.runs_completed += 1  # the first netrun closes (RA1: the story raid queues whatever its outcome)
	SolaceTideCampaign.netrun_closed(c, corp, cfg, false)
	var p: Dictionary = c.pending_raids[0] if not c.pending_raids.is_empty() else {}
	return {"sites": sites, "claimed": claimed, "claim_refused": refused, "schematics_granted": granted, "heat_level": heat, "heat": c.heat, "band": SolaceTideRules.band(c.heat, cfg), "pending": c.pending_raids.size(),
		"source": int(p.get("source", -1)), "cadence": String(p.get("cadence", ""))}


## The slot's save and profile are deleted, so every raid starts from the same fresh profile (same seed = same raid).
func _fresh_slot() -> void:
	RunManager.delete_save()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RunManager.profile_path()))


func _mount(path: String) -> void:
	_unmount()
	current = (load(path) as PackedScene).instantiate()
	holder.add_child(current)
	if current is Control:
		(current as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _unmount() -> void:
	if current != null and is_instance_valid(current):
		holder.remove_child(current)
		current.queue_free()
	current = null


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## True once the queued raid has been fought (or the campaign ended).
func _raid_done() -> bool:
	var c := RunManager.campaign
	return c == null or c.pending_raids.is_empty() or c.is_over()


## Plays the queued raid from the HQ with `profile`'s workers. Returns the raid's record: {seed, profile, setup, outcome, findings,
## decisions, moves (count), log (when `keep_log`)}.
func play(seed_n: int, profile: String, setup_info: Dictionary, keep_log: bool = false) -> Dictionary:
	var t0 := Time.get_ticks_msec()  # wall time, reported beside the log (never in it: the log stays a pure function of seed + profile)
	var ctx := BotContext.make(seed_n, profile, get_tree().root, RunManager)
	var workers := RaidProfiles.workers(profile)
	var c := RunManager.campaign
	var before := SolaceTideCampaign.load_state(c, RunManager.corporation, RunManager.config())
	_scene_asked = ""
	_mount(HQ_SCENE)
	await _frames(4)
	var waited := 0
	var still := 0
	var checked := false
	var raid_seen := false
	var ended := ""
	for i in MAX_MOVES:
		ctx.move_index = ctx.bot_log.moves.size()
		if _scene_asked != "":
			ended = "scene:%s" % _scene_asked
			break
		var listing := GameMoves.read(get_tree().root)
		var screen := String(listing.get("screen", ""))
		var flow := RaidSearch.flow_of(get_tree().root)
		if flow != null:
			raid_seen = true
			if not checked and flow.phase >= TideRaidFlow.Phase.PLAYOUT and not flow.result.is_empty():
				checked = true
				_check_preview(flow, ctx)
		if listing.has("waiting"):
			waited += 1
			if waited > WAIT_CAP:
				ctx.note("dead_end", {"screen": screen, "waiting": String(listing["waiting"]), "tail": ctx.bot_log.tail()})
				ended = "stuck"
				break
			await _frames(2)
			continue
		waited = 0
		if screen != "raid_tide" and raid_seen and _raid_done():
			ended = "done"
			break
		var moves: Array = listing.get("moves", [])
		if moves.is_empty():
			ctx.note("dead_end", {"screen": screen, "tail": ctx.bot_log.tail()})
			ended = "dead_end"
			break
		var pick := {}
		if screen == "raid_tide":
			for w in workers:
				pick = w.choose(listing, ctx)
				if not pick.is_empty():
					break
			if pick.is_empty():
				ctx.note("worker_deferred", {"screen": screen, "phase": flow.phase if flow != null else -1, "listed": BotWorker.ids_of(listing)})
				pick = {"id": String(moves[0]["id"])}
		else:
			for want in FALLBACK:
				if BotWorker.listed(listing, want):
					pick = {"id": want}
					break
			if pick.is_empty():
				ctx.note("unexpected_screen", {"screen": screen, "listed": BotWorker.ids_of(listing)})
				ended = "unexpected:%s" % screen
				break
		var sig := GameMoves.signature(listing)
		var res: Dictionary = await bridge.act(String(pick["id"]), pick.get("args", {}))
		ctx.bot_log.move(screen, sig, String(pick["id"]), pick.get("args", {}), res)
		if not bool(res.get("ok", false)):
			ctx.note("refused", {"screen": screen, "id": pick["id"], "reason": String(res.get("reason", ""))})
			ended = "refused"
			break
		if not bool(res.get("changed", false)):
			ctx.note("no_change", {"screen": screen, "id": pick["id"]})
			still += 1
			if still >= NO_CHANGE_CAP:
				ctx.note("loop", {"screen": screen, "tail": ctx.bot_log.tail()})
				ended = "loop"
				break
		else:
			still = 0
	if ended == "":
		ended = "cap"
		ctx.note("cap_hit", {"tail": ctx.bot_log.tail()})
	var out := {"seed": seed_n, "profile": profile, "setup": setup_info, "ended": ended, "moves": ctx.bot_log.moves.size(),
		"outcome": _outcome(before), "findings": ctx.bot_log.findings, "decisions": ctx.bot_log.records_of("decision"),
		"move_ids": _ids(ctx.bot_log), "ms": Time.get_ticks_msec() - t0}
	if keep_log:
		out["log"] = ctx.bot_log.to_data()
	_unmount()
	await _frames(2)
	return out


func _ids(lg: BotLog) -> Array:
	var out: Array = []
	for m in lg.moves:
		out.append(String(m["id"]))
	return out


## preview == result: the forecast row of the real outcome (the real sealed A and hunter street, read here only to check) for the
## committed setup equals what the raid played.
func _check_preview(flow: TideRaidFlow, ctx: BotContext) -> void:
	var raid := flow.raid
	var a := int(raid.ctx.draw["real_a"])
	var h := int(raid.ctx.draw["hunter_real"])
	var played: SolaceTideState = flow.result["state"]
	for row: Dictionary in SolaceTideRules.forecast(raid.ctx, raid.st, raid.place, raid.resp):
		if int(row["a"]) == a and int(row["hunter"]) == h and int(row["b_slot"]) == 0:
			var fs: SolaceTideState = row["result"]["state"]
			if fs.home != played.home or fs.heat != played.heat or fs.wound_count() != played.wound_count() or str(fs.owned) != str(played.owned) \
					or String(row["tier"]) != String(flow.result["tier"]):
				ctx.note("preview_mismatch", {"forecast": {"home": fs.home, "heat": fs.heat, "inf": fs.wound_count(), "tier": row["tier"]},
					"played": {"home": played.home, "heat": played.heat, "inf": played.wound_count(), "tier": flow.result["tier"]}})
			return


## The raid's outcome: the campaign's last_raid plus the state after the HQ step, against `before`.
func _outcome(before: SolaceTideState) -> Dictionary:
	var c := RunManager.campaign
	if c == null:
		return {}
	var lr: Dictionary = c.last_raid
	var after := SolaceTideCampaign.load_state(c, RunManager.corporation, RunManager.config())
	var ok_b := 0
	var ok_a := 0
	for id in before.owned:
		if int(before.owned[id]) == SolaceTideState.Cond.OK:
			ok_b += 1
	for id in after.owned:
		if int(after.owned[id]) == SolaceTideState.Cond.OK:
			ok_a += 1
	return {"tier": String(lr.get("tier", "")), "won": bool(lr.get("won", false)), "campaign_lost": c.is_over() or bool(lr.get("campaign_lost", false)),
		"home_before": int(lr.get("home_before", before.home)), "home_after_raid": int(lr.get("home_after", after.home)), "home_after_hq": after.home,
		"home_lost": int(lr.get("home_before", before.home)) - int(lr.get("home_after", after.home)),
		"sites_down": (lr.get("down", []) as Array).size(), "sites_taken": (lr.get("taken", []) as Array).size(),
		"sites_ok_before": ok_b, "sites_ok_after": ok_a, "heat_before": before.heat, "heat_after": after.heat,
		"heat_delta": int(lr.get("heat_delta", 0)), "infected_after": after.wound_count(), "schematics_after": after.schematics,
		"score_after": RaidSearch.score(after), "score_before": RaidSearch.score(before), "pending_left": c.pending_raids.size()}


## RD1: sets config keys for the sweep (the lever runs): "key=value;key=value", a value "true"/"false", an int, or ints joined
## by "|" for a PackedInt32Array. Tool code: it writes the shared config Resource on purpose, as the config tests do; the sweep's
## process ends after it. Returns the keys set as {key: value} (pushes an error and returns {} on an unknown key).
func apply_overrides(spec: String) -> Dictionary:
	var cfg := RunManager.config()
	var done := {}
	for part in spec.split(";", false):
		var kv := part.split("=")
		var key := kv[0].strip_edges()
		var raw := kv[1].strip_edges() if kv.size() > 1 else ""
		if not key in cfg:
			push_error("raid bot: no config key %s" % key)
			return {}
		var cur: Variant = cfg.get(key)
		var val: Variant = raw
		if cur is bool:
			val = raw == "true"
		elif cur is int:
			val = int(raw)
		elif cur is PackedInt32Array:
			var arr := PackedInt32Array()
			for x in raw.split("|", false):
				arr.append(int(x))
			val = arr
		cfg.set(key, val)
		done[key] = str(cfg.get(key))
	return done


## Seeds x profiles x variants (`variants` = [[sites, heat], ...]); one JSON line per raid appended to `out`.
func sweep(seeds: Array, profiles: Array, variants: Array, out: String) -> int:
	RunManager.save_slot = SLOT_PREFIX + str(OS.get_process_id())
	RunManager.scene_switching_enabled = false
	RunManager.focus_corp_override = &"solace"
	AudioDirector.muted = true
	get_window().size = SCREEN
	var f := FileAccess.open(out, FileAccess.WRITE)
	if f == null:
		push_error("raid bot: cannot write %s" % out)
		return 1
	var bad := 0
	for s in seeds:
		for v: Array in variants:
			for p in profiles:
				var info := setup(int(s), int(v[0]), String(v[1]))
				if int(info["pending"]) != 1:
					f.store_line(JSON.stringify({"seed": s, "profile": p, "setup": info, "ended": "no_raid", "findings": [{"kind": "no_raid_queued", "seed": s}]}))
					bad += 1
					continue
				var rec := await play(int(s), String(p), info)
				if String(rec["ended"]) != "done":
					bad += 1
				f.store_line(JSON.stringify(rec))
				f.flush()
	f.close()
	_fresh_slot()
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	return 0 if bad == 0 else 2


## Every variant: [[sites, heat], ...] (SITES x HEATS).
static func all_variants() -> Array:
	var out: Array = []
	for s in SITES:
		for h in HEATS:
			out.append([s, h])
	return out
