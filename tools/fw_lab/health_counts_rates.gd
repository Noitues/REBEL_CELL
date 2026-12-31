extends SceneTree
## How often the bot takes a site when full health is another number, or a lost wedge costs more of it, by class and level: numbers for a choice, no rule.
## Somebody of level N has N - 1 netruns behind them (their fights won by the dev move, the rewards and levels taken as offered); then the same street
## is played with the same dice in every way of `WAYS`, by two players: one that looks one move ahead and holds a wedge and its health dear, and one that
## spends health: while enough is left it hurts the corp first and lets its own wedges take the hits.
##   godot --headless --path . -s tools/fw_lab/health_counts_rates.gd -- --from=1 --to=40 --out=<file> [--slow=1]
## One line of JSON for each street: {seed, cls, lv, tier, <player>: {<way>: [won, integrity left, full, who fell by health]}}. `--slow`: no choice is remembered.

const PILOT := "res://tests/integration/test_fwb9_street_run.gd"
const SEAM := "res://content/config/fw_seam_config.tres"
const LEVELS := 5
const MOST_MOVES := 4000
const PICKS := 3
## Where a talent goes: where there is room, else over the first ones (`TalentWheel2.placement`).
const PLACES: Array[String] = ["", "@034", "@156", "@278"]
## Way -> [the even full health (0: as shipped, the switch off), what a lost wedge costs].
const WAYS: Dictionary[String, Array] = {"today": [0, 1], "nine": [9, 1], "dear": [15, 2]}
## What a class has more than the even one; every way that counts health is played with each, whoever plays it.
const APART: Dictionary[String, int] = {"HACKER": -1, "GUNNER": 0, "SAPPER": 0, "FIXER": 1}
const PLAYERS: Array[String] = ["careful", "spender"]
## The spender stops spending when no more wedges than this may be lost.
const RESERVE := 3
const WEDGE := 100
const HEALTH := 40
const SHIELD := 20
const OVER := 100000
const DIGEST_INTEGRITY := 15

var _pilot: GDScript
var _slow := false
var _known: Dictionary = {}


func _initialize() -> void:
	await process_frame  # the autoloads
	_pilot = load(PILOT)
	BJumpDriver.enable()
	var told := {}
	for a in OS.get_cmdline_user_args():
		told[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_slow = told.has("--slow")
	var out := FileAccess.open(told["--out"], FileAccess.WRITE)
	for n in range(int(told["--from"]), int(told["--to"]) + 1):
		var first := BCampaignSession.new_campaign(n)
		for o: BOperativeState in first.c.cand:
			_career(n, o.cls, out)
	quit()


func _career(n: int, cls: String, out: FileAccess) -> void:
	var gs := BCampaignSession.new_campaign(n)
	gs.guided_first = false
	gs.move("op:" + cls)
	gs.move("start")
	for level in range(1, LEVELS + 1):
		var row := {"seed": n, "cls": cls, "lv": gs.c.crew[0].lv}
		_known.clear()
		for who in PLAYERS:
			var ends := {}
			for way: String in WAYS:
				var even: int = WAYS[way][0]
				if even == 0:
					ends[way] = _played(gs, n, _seam(0), WAYS[way][1], who, row)
					continue
				for apart in [-1, 0, 1]:
					ends["%s%+d" % [way, apart]] = _played(gs, n, _seam(even + apart - APART[cls]), WAYS[way][1], who, row)
				ends[way] = ends["%s%+d" % [way, APART[cls]]]
			row[who] = ends
		out.store_line(JSON.stringify(row))
		out.flush()
		if level == LEVELS or not _past(gs):
			return


## The seam with the switch on and `even` for the even one; 0: as shipped.
func _seam(even: int) -> FwSeamConfigData:
	var seam: FwSeamConfigData = (load(SEAM) as FwSeamConfigData).duplicate()
	seam.health_counts = even > 0
	if even > 0:
		seam.integrity_scale = even
	return seam


## The next street of the campaign `gs`, played by `who` in a copy of it: a lost wedge costs `cost`.
func _played(gs: BCampaignSession, n: int, seam: FwSeamConfigData, cost: int, who: String, row: Dictionary) -> Array:
	var copy := BCampaignSession.new_campaign(n)
	copy.guided_first = false
	for m: Variant in gs.inputs:
		copy.apply_input(m)
	copy.fw_seam = seam
	var d := BJumpDriver.new()
	d.gs = copy
	var left := {}
	var fell := 0
	var street: StreetState = null
	for i in MOST_MOVES:
		if copy.c.street != null:
			street = copy.c.street
			left = copy.run_health()
			row["tier"] = street.d_st
		elif street != null:
			break
		if copy.c.screen == BCampaignState.SCREEN_END:
			break
		var fight: FwStreetAdapter = copy.ss.fw if copy.ss != null else null
		if fight != null and not fight.is_over():
			var had := fight.state.integrity
			copy.move(_choice(fight, cost, who))
			_pay(fight.state, had, cost, fight.content)
			if fight.is_over() and copy.c.fturns == 0:
				copy.c.fturns = fight.state.turn
			fell = int(fight.state.down)
			continue
		var m: String = _reward(copy)
		if m == "":
			m = _pilot.call("next_move", d)
		if m == "":
			break
		copy.move(m)
	return [1 if street != null and street.done and not street.dead else 0, left.get("hp", 0), left.get("max", 0), fell]


## What the wedges lost in a move cost beyond the 1 each that the rules took.
func _pay(s: FwState, had: int, cost: int, content: FwContent) -> void:
	var lost := had - s.integrity
	if cost == 1 or lost <= 0:
		return
	s.integrity -= lost * (cost - 1)
	if s.integrity <= 0:
		s.down = true
		FwFight.settle(s, content)


## The move whose turn looks best when it is sent at once. A choice is remembered with the most health any move of it would cost: whoever has more than
## that chooses the same.
func _choice(a: FwStreetAdapter, cost: int, who: String) -> String:
	var spends := who == PLAYERS[1] and a.state.integrity > RESERVE * cost
	var told := FwFight.digest(a.state)
	told[DIGEST_INTEGRITY] = 0
	var key := var_to_str([told, a.enemy_id, cost, spends])
	if not _slow and _known.has(key) and a.state.integrity > int(_known[key][1]):
		return _known[key][0]
	var had := a.state.integrity
	var most := 0
	var best := -OVER * 2
	var pick := FwStreetAdapter.MOVE_SEND
	var tries: Array = [{}]
	tries.append_array(FwPlay.moves(a.state, a.content))
	for mv: Dictionary in tries:
		var t: FwState = a.state.copy()
		if not mv.is_empty() and not FwPlay.play(t, a.content, int(mv["h"]), int(mv["i"])):
			continue
		if t.outcome == "":
			FwResolver.end_turn(t, a.content)
		_pay(t, had, cost, a.content)
		most = maxi(most, had - t.integrity)
		var v := _worth(t, spends)
		if v > best:
			best = v
			pick = FwStreetAdapter.MOVE_SEND if mv.is_empty() else FwStreetAdapter.play_move(int(mv["h"]), int(mv["i"]))
	if had > most:
		_known[key] = [pick, most]
	return pick


func _worth(s: FwState, spends: bool) -> int:
	if s.outcome == "win":
		return OVER - s.turn
	if s.outcome == "lose":
		return -OVER
	var v := WEDGE * (s.owned(FwFight.OWNER_PLAYER) - s.owned(FwFight.OWNER_CORP)) + (0 if spends else HEALTH * s.integrity + SHIELD * s.integrity_shields)
	for w in s.wedges:
		if w.o == FwFight.OWNER_CORP:
			v -= w.hp * (2 if spends else 1)
		elif not spends:
			v += w.hp
	return v


## One more netrun behind them, and the level it gives. False when the campaign has come to an end.
func _past(gs: BCampaignSession) -> bool:
	var d := BJumpDriver.new()
	d.gs = gs
	var been := false
	for i in MOST_MOVES:
		if gs.c.street != null:
			been = true
		elif been and gs.c.screen == BCampaignState.SCREEN_MAP:
			break
		var m := _reward(gs)
		if m == "":
			m = d.next_move(BJumpDriver.HQ_READY)
		if m == "" or gs.c.screen == BCampaignState.SCREEN_END:
			return false
		gs.move(m)
	var o: BOperativeState = gs.c.crew[0]
	var had := o.lv
	for pick in PICKS:
		for place: String in PLACES:
			if o.lv == had:
				gs.move("talent:%d@%d%s" % [o.id, pick, place])
	return o.lv > had


## Takes the first card and the first implant of a reward; "": there is none to take.
func _reward(gs: BCampaignSession) -> String:
	if gs.c.screen != BCampaignState.SCREEN_REWARD:
		return ""
	var o: StreetOfferState = gs.c.offer
	if not o.card_taken and not o.cards.is_empty():
		return "card:" + o.cards[0]
	if not o.imp_taken and not o.imps.is_empty():
		return "imp:" + o.imps[0]
	return ""
