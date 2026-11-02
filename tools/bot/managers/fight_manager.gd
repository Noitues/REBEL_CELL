class_name FightManager
extends BotManager
## BOT2: the fight layer. Plays standalone Shifting Waves fights (no scenes, no campaign) with the profile's fight worker: each fight
## is a WavesSession from the class's starting deck and tower; the manager lists the legal plays and END TURNs as moves (ids are the
## action keys, as the fight screen lists them), asks the registry's fight worker, and acts the listed move on the session. Each seed
## plays every (kind, tier) in FIGHTS once, so the layer reports win rate by kind and tier, HP lost and turns per profile.

## The fights a seed plays: [kind, tier id]. Tool knobs.
const FIGHTS: Array[Array] = [["router", &"t1"], ["router", &"t2"], ["elite", &"t1"], ["elite", &"t2"], ["rack", &"t1"], ["rack", &"t2"],
	["rack_l4", &"t2"], ["rack_l4", &"t3"]]
## The Adjuster is in every ADJUSTER_EVERY-th fight (as the bot tests do).
const ADJUSTER_EVERY := 3

## The fights a seed plays (FIGHTS unless a caller narrows it, as the flow test does).
var fights_to_play: Array = FIGHTS
## Actions one fight may take before it is called a cap (a loop finding).
const ACTION_CAP := 400
const STREAM_MUL := 7919
const STREAM_ADD := 13


## Plays seed `sd`; returns the seed's record in the campaign records' shape (fights only).
func play_seed(sd: int, profile: String) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	var ctx := BotContext.make(sd, profile, null, null)
	ctx.rng.seed = sd * STREAM_MUL + STREAM_ADD
	var fights: Array = []
	var idx := 0
	var total_actions := 0
	for row in fights_to_play:
		var rules := WavesRules.load_default(WavesRules.DEFAULT_CLASS_PATH, row[1])
		var fs := RandomNumberGenerator.new()
		fs.seed = sd * 1000 + idx
		var run_hp := rules.class_data.run_hp
		var sess := WavesSession.start(rules, StringName(row[0]), (sd + idx) % ADJUSTER_EVERY == 0, run_hp, fs)
		ctx.fight = sess
		ctx.scratch = {"fight_kind": String(row[0])}
		var plays := 0
		var actions := 0
		var turns_seen := 0
		while not sess.is_over() and actions < ACTION_CAP:
			var acts := sess.legal_actions()
			var listing := {"screen": "fight", "moves": []}
			for a in acts:
				(listing["moves"] as Array).append({"id": a.key()})
			if acts.is_empty():
				ctx.move_index = actions
				ctx.note("dead_end", {"kind": row[0], "tier": String(row[1])})
				break
			ctx.move_index = actions
			var pick := ask("fight", listing, ctx)
			var chosen: WavesAction = null
			for a in acts:
				if a.key() == String(pick.get("id", "")):
					chosen = a
			if chosen == null or not sess.act(chosen):
				ctx.note("act_refused", {"kind": row[0], "id": String(pick.get("id", ""))})
				break
			actions += 1
			total_actions += 1
			if not chosen.is_end():
				plays += 1
			turns_seen = sess.state.turn
		var st := sess.status()
		if not sess.is_over():
			ctx.note("cap_hit", {"kind": row[0], "tier": String(row[1]), "actions": actions})
		fights.append({"kind": String(row[0]), "tier": String(row[1]), "result": "won" if st == WavesResolver.Status.WIN else ("lost" if st == WavesResolver.Status.LOSE else "ongoing"),
			"hp_start": run_hp, "hp": sess.state.run_hp, "hp_lost": maxi(0, run_hp - sess.state.run_hp), "turns": turns_seen, "plays": plays, "hash": sess.state.state_hash()})
		idx += 1
	var counts: Dictionary = {}
	var found: Array = []
	for f: Dictionary in ctx.bot_log.findings:
		counts[f["kind"]] = int(counts.get(f["kind"], 0)) + 1
		found.append({"kind": f["kind"], "seed": sd, "move": f["move"], "screen": "fight", "detail": JSON.stringify(f["data"]).left(300)})
	return {"seed": sd, "policy": profile, "fights": fights, "netruns": [], "raids": [], "heat": [], "findings": found, "finding_counts": counts,
		"end": {"result": "fights", "cause": "all fights played"}, "moves": total_actions, "wall_sec": snappedf(float(Time.get_ticks_msec() - t0) / 1000.0, 0.1)}
