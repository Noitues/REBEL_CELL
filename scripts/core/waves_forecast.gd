class_name WavesForecast
extends RefCounted
## The exact previews of Shifting Waves (GDD 2.9): a card play, each END TURN option, and every unit's print ("shot
## dead" / "lands T+k for N") if the player plays nothing more. Every preview runs the resolver's own code on a copy of
## the state, so a preview is the result (rule 6); the state passed in is never changed.

## A unit's fate in its print.
enum Fate { LANDS, SHOT_DEAD, WAITS }


## The preview of `action` (a card play or END TURN) from `state`: see preview_play / preview_end.
static func preview(state: WavesState, rules: WavesRules, action: WavesAction) -> Dictionary:
	return preview_end(state, rules, action) if action.is_end() else preview_play(state, rules, action)


## A card play's preview: {legal, state (the state after it), events (its log: a Trigger's hits and refund), ram (RAM
## left), run_hp_lost (a Trigger's tower hits), dealt (pips dealt by it), refund (true when it pays the kill refund)}.
## An illegal play previews as no change.
static func preview_play(state: WavesState, rules: WavesRules, action: WavesAction) -> Dictionary:
	var s := state.duplicate_state()
	var legal := WavesResolver.is_legal(s, rules, action)
	var events := WavesResolver.apply(s, rules, action)
	var refund := false
	for e in events:
		if e["type"] == "refund":
			refund = true
	return {"legal": legal, "state": s, "events": events, "ram": s.ram, "run_hp_lost": state.run_hp - s.run_hp,
		"dealt": s.dealt - state.dealt, "refund": refund}


## An END TURN option's preview: {state, events (the END TURN log), run_hp_lost, dealt, kills, raw (landing pips before
## blocks), slice_pips_lost (tower HP lost net of REPAIR), adjuster_hp, status (WavesResolver.Status after it)}.
static func preview_end(state: WavesState, rules: WavesRules, action: WavesAction) -> Dictionary:
	var s := state.duplicate_state()
	var events := WavesResolver.end_turn(s, rules, action.soak, action.set_step)
	return {"state": s, "events": events, "run_hp_lost": state.run_hp - s.run_hp, "dealt": s.dealt - state.dealt,
		"kills": s.kills - state.kills, "raw": s.raw - state.raw, "slice_pips_lost": tower_pips(state) - tower_pips(s),
		"adjuster_hp": s.adjuster.hp, "status": WavesResolver.status(s)}


## Every END TURN option (WavesResolver.end_options order) with its preview: [{action: WavesAction, preview}].
static func end_previews(state: WavesState, rules: WavesRules) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for o in WavesResolver.end_options(state, rules):
		var a := WavesAction.end(o["soak"], int(o["set"]))
		out.append({"action": a, "preview": preview_end(state, rules, a)})
	return out


## Each board unit's print if the player plays nothing more this turn and the next (`turns` END TURNs, default the ring
## count; plain END TURNs, no soak, printed steps): unit id -> {fate: Fate, turns_ahead (0 = this END TURN; -1 for
## WAITS), run_hp (pips it costs, after blocks), hits: [{sector, slice, hit, to_hp}]}. Run HP never runs out in the
## forecast. The Adjuster is not a board unit.
static func unit_fates(state: WavesState, rules: WavesRules, turns: int = -1) -> Dictionary:
	var n := rules.config.rings if turns < 0 else turns
	var s := state.duplicate_state()
	var hp_floor := maxi(state.run_hp, 1)
	if s.done:
		_advance(s, rules)
	var res := {}
	for k in n:
		s.run_hp = hp_floor
		if WavesResolver.status(s) != WavesResolver.Status.ONGOING:
			break
		var before := _ids(s)
		var events := WavesResolver.end_turn(s, rules, PackedInt32Array(), -1)
		var after := _ids(s)
		for uid in before:
			if after.has(uid) or res.has(uid):
				continue
			var hits: Array[Dictionary] = []
			var lost := 0
			for e in events:
				if e["type"] == "land" and int(e["unit_id"]) == uid:
					hits.append({"sector": e["sector"], "slice": e["slice"], "hit": e["hit"], "to_hp": e["to_hp"]})
					lost += int(e["to_hp"])
			var fate := Fate.LANDS if not hits.is_empty() else Fate.SHOT_DEAD
			res[uid] = {"fate": fate, "turns_ahead": k, "run_hp": lost, "hits": hits}
		_advance(s, rules)
	for p in WavesGeometry.board_units(state):
		var uid: int = p[1].id
		if not res.has(uid):
			res[uid] = {"fate": Fate.WAITS, "turns_ahead": -1, "run_hp": 0, "hits": []}
	return res


## The `land` events of the next plain END TURN if nothing more is played (from a state at the end of its turn the
## following turn; from a live turn, this one): the sim's `landing`, guns firing first, the Adjuster's lash included.
## The state passed in is never changed.
static func next_landings(state: WavesState, rules: WavesRules) -> Array[Dictionary]:
	var s := state.duplicate_state()
	if s.done:
		_advance(s, rules)
	var out: Array[Dictionary] = []
	if WavesResolver.status(s) != WavesResolver.Status.ONGOING:
		return out
	for e in WavesResolver.end_turn(s, rules, PackedInt32Array(), -1):
		if e["type"] == "land":
			out.append(e)
	return out


## v2 V1b (R9 B3): the END TURN result after a card play, for the hover / armed readout (GDD 9.2 "card hover shows the
## end-turn result"). `soak` / `set_step` are the player's current END TURN choice; when the play makes that choice
## illegal (a soaked slice is gone) it falls back to the same SET without soak, then to the printed END TURN. Returns
## {play (preview_play), now (preview_end of the current state with its own fitted choice), end_action (the choice
## used after the play), end (preview_end after the play), broken (slice indices alive now and broken by the play's
## END TURN)}. The state passed in is never changed.
static func end_after_play(state: WavesState, rules: WavesRules, play: WavesAction, soak: PackedInt32Array,
		set_step: int) -> Dictionary:
	var pv := preview_play(state, rules, play)
	var after: WavesState = pv["state"]
	var now_action := fit_end(state, rules, soak, set_step)
	var end_action := fit_end(after, rules, soak, set_step)
	var end := preview_end(after, rules, end_action)
	return {"play": pv, "now": preview_end(state, rules, now_action), "end_action": end_action, "end": end,
		"broken": broken_slices(state, end["state"])}


## The END TURN action of `soak` / `set_step` made legal for `state`: the same SET without soak, then the printed END
## TURN, when the choice is not offered.
static func fit_end(state: WavesState, rules: WavesRules, soak: PackedInt32Array, set_step: int) -> WavesAction:
	var opts := WavesResolver.end_options(state, rules)
	for o in opts:
		if int(o["set"]) == set_step and _same_slices(o["soak"], soak):
			return WavesAction.end(o["soak"], set_step)
	for o in opts:
		if int(o["set"]) == set_step and o["soak"].is_empty():
			return WavesAction.end(PackedInt32Array(), set_step)
	return WavesAction.end()


static func _same_slices(a: PackedInt32Array, b: PackedInt32Array) -> bool:
	if a.size() != b.size():
		return false
	for x in a:
		if not b.has(x):
			return false
	return true


## The slice indices alive in `before` and broken (0 HP) in `after`.
static func broken_slices(before: WavesState, after: WavesState) -> Array[int]:
	var out: Array[int] = []
	for i in before.tower.size():
		if before.tower[i].hp > 0 and after.tower[i].hp <= 0:
			out.append(i)
	return out


## v2 V1b (R9 change 1): what an END TURN option costs one turn out. The option is resolved on a copy; then the next
## turn's printed landings (plain END TURN, nothing played, the lineup already printed) hit the tower it leaves, so
## slices the option broke let their landings through. Returns {over (the option ends the fight), broken (slice
## indices this END TURN breaks), this_hp (run HP lost by this END TURN), next_hp (run HP lost by the next plain END
## TURN), total_hp, next_landings (its `land` events)}. Pure; `state` is never changed.
static func next_price(state: WavesState, rules: WavesRules, end_action: WavesAction) -> Dictionary:
	var pv := preview_end(state, rules, end_action)
	var s: WavesState = pv["state"]
	var res := {"over": WavesResolver.status(s) != WavesResolver.Status.ONGOING, "broken": broken_slices(state, s),
		"this_hp": pv["run_hp_lost"], "next_hp": 0, "total_hp": pv["run_hp_lost"], "next_landings": []}
	if res["over"]:
		return res
	_advance(s, rules)
	var hp0 := s.run_hp
	var lands: Array[Dictionary] = []
	for e in WavesResolver.end_turn(s, rules, PackedInt32Array(), -1):
		if e["type"] == "land":
			lands.append(e)
	res["next_hp"] = hp0 - s.run_hp
	res["total_hp"] = int(res["this_hp"]) + int(res["next_hp"])
	res["next_landings"] = lands
	return res


## v2 V1k (designer 2026-10-30): where the landings that SET moves fall. END TURN steps rings +1 / +2 inward by THIS
## turn's step; SET names the step of the END TURN after (it turns ring +1 into ring NOW), so it never moves next turn's
## landing: it moves the turn AFTER next's. `soak` / `set_step` are fitted like fit_end; the result is the `land` events
## of the second plain END TURN after this one (nothing played, the lineup already printed): sector, slice kind, HP
## through. Empty when the fight ends before it. Pure; `state` is never changed.
static func set_landings(state: WavesState, rules: WavesRules, soak: PackedInt32Array, set_step: int) -> Array[Dictionary]:
	var s: WavesState = preview_end(state, rules, fit_end(state, rules, soak, set_step))["state"]
	var out: Array[Dictionary] = []
	for _turn in rules.config.rings - 1:  # the outermost ring reaches NOW after rings - 1 plain END TURNs: SET acts that far out
		if WavesResolver.status(s) != WavesResolver.Status.ONGOING:
			return []
		_advance(s, rules)
		out = []
		for e in WavesResolver.end_turn(s, rules, PackedInt32Array(), -1):
			if e["type"] == "land":
				out.append(e)
	return out


## The tower's HP left over all slices.
static func tower_pips(state: WavesState) -> int:
	var n := 0
	for sl in state.tower:
		n += sl.hp
	return n


## The next turn of a forecast copy with an empty hand (the player plays nothing more; no draw).
static func _advance(s: WavesState, rules: WavesRules) -> void:
	s.hand.clear()
	s.done = false
	s.events = []
	s.dealt = 0; s.taken = 0; s.kills = 0; s.raw = 0
	s.brace = PackedInt32Array()
	s.brace.resize(rules.config.sectors)
	s.brace.fill(0)
	s.turn_rider = false
	s.adjuster_pulled = false
	s.refunds = 0
	s.refund_kinds = []
	rules.build.on_turn_start(s)


static func _ids(s: WavesState) -> Dictionary:
	var out := {}
	for p in WavesGeometry.board_units(s):
		out[p[1].id] = true
	return out
