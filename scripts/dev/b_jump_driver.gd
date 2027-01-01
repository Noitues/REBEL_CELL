class_name BJumpDriver
extends RefCounted
## JS1 (designer 2026-11-25, "jump-in saves"): reaches a named campaign state from a fixed seed by playing the CURRENT rules
## through the session's moves, so no stored move list rots. Fights are passed with the dev-only `dev:win` move and queued raids
## are dropped with `dev:calm` (both ordinary inputs in the input log, refused unless BCampaignSession.dev_allowed). The states:
##   raid_incoming = the city map's raid brief, a corp raid announced and not fought (WEAPON ORDER usable);
##   netrun_boss   = the first fight of the last room of a tier 3 street, at its start;
##   campaign_boss = the Corp HQ street's boss fight, at its start;
##   hq_ready      = the city map with the Corp HQ netrun open to launch.
## A jump start writes the state as a normal save in its own slot (`slot_path`). Seeds, slots and the predicates live here.

const RAID_INCOMING := "raid_incoming"
const NETRUN_BOSS := "netrun_boss"
const CAMPAIGN_BOSS := "campaign_boss"
const HQ_READY := "hq_ready"
const STATES: Array[String] = [RAID_INCOMING, NETRUN_BOSS, CAMPAIGN_BOSS, HQ_READY]
const SEEDS: Dictionary = {RAID_INCOMING: 2, NETRUN_BOSS: 2, CAMPAIGN_BOSS: 2, HQ_READY: 2}
const SLOT_PREFIX := "user://jump_"
const SLOT_SUFFIX := ".save"
## The tier of the street whose last room netrun_boss starts at.
const NETRUN_BOSS_TIER := 3
## A pilot gives up after this many moves (a stuck pilot is a failure to fix, never an endless loop).
const MAX_MOVES := 6000
## Sites claimed before raid_incoming's raid is announced (the raid then has a claimed site to run on).
const RAID_CLAIMS := 1
const CMD_ARG := "--jump="
const DEV_WIN := "dev:win"
const DEV_CALM := "dev:calm"
const DEV_LOSE := "dev:lose"
const MOVE_CONTINUE := "continue"

var gs: BCampaignSession = null
## "" while the run is fine, else why the pilot stopped.
var failure: String = ""
## The netrun fight of the campaign `run` makes ("" = the shipped switch).
var fight: String = ""


## The slot a jump state is written to.
static func slot_path(state: String) -> String:
	return SLOT_PREFIX + state + SLOT_SUFFIX


## The state named by a command line (`--jump=<state>` among `args`), or "".
static func state_of_args(args: PackedStringArray) -> String:
	for a in args:
		if a.begins_with(CMD_ARG):
			return a.substr(CMD_ARG.length())
	return ""


## Turns the dev moves on for this process (a jump start or a test; never a normal run).
static func enable() -> void:
	BCampaignSession.dev_allowed = true


## A new campaign of `state`'s seed driven to `state`; the session, or null (use `run` on a driver to read `failure`).
## `fight` = the netrun fight of the new campaign ("" = the shipped switch; FwSeamConfigData.FIGHT_TAKEOVER for the Takeover rules).
static func reach(state: String, city_maker: Callable = Callable(), fight: String = "") -> BCampaignSession:
	var d := BJumpDriver.new()
	d.fight = fight
	return d.run(state, city_maker)


## Drives a new campaign to `state`. Returns the session at the state, or null with `failure` set.
func run(state: String, city_maker: Callable = Callable()) -> BCampaignSession:
	if not SEEDS.has(state):
		failure = "unknown jump state '%s'" % state
		return null
	enable()
	gs = BCampaignSession.new_campaign(int(SEEDS[state]), null, null, city_maker, true, fight)
	var n: int = 0
	while n < MAX_MOVES:
		if is_state(state):
			return gs
		var m: String = next_move(state)
		if m == "":
			if failure == "":
				failure = "no move on screen '%s'" % gs.c.screen
			return null
		var r: Dictionary = gs.move(m)
		if not bool(r["ok"]):
			failure = "move '%s' refused on '%s': %s" % [m, gs.c.screen, str(r)]
			return null
		n += 1
	failure = "move limit reached on screen '%s'" % gs.c.screen
	return null


## True when the session is at `state`.
func is_state(state: String) -> bool:
	var c: BCampaignState = gs.c
	match state:
		RAID_INCOMING:
			return c.screen == BCampaignState.SCREEN_BRIEF and not c.rctx.is_empty()
		NETRUN_BOSS:
			var n: StreetNodeState = _fight_node()
			return n != null and n.type == StreetNodeState.T_RACK and n.layer == c.street.depth and c.street.d_st == NETRUN_BOSS_TIER and not c.street.boss
		CAMPAIGN_BOSS:
			var b: StreetNodeState = _fight_node()
			return b != null and b.type == StreetNodeState.T_BOSS and c.street.boss
		HQ_READY:
			return c.screen == BCampaignState.SCREEN_MAP and c.adv.is_empty() and c.rctx.is_empty() and c.street == null \
				and gs.site_state(c.site(BCampaignState.HQ)) == "open"
	return false


## True while the fight on screen (Takeover or four-wedge) has no outcome.
func _fight_on() -> bool:
	if gs.ss != null and gs.ss.fw != null:
		return not gs.ss.fw.is_over()
	return gs.c.fight != null and gs.c.fight.outcome == ""


## The street node of the fight on screen before any move in it, else null.
func _fight_node() -> StreetNodeState:
	var c: BCampaignState = gs.c
	if c.screen != BCampaignState.SCREEN_FIGHT or c.street == null or not _fight_on():
		return null
	return c.street.node(c.street.cur)


## The pilot's next move for `state`, or "" when it has none (failure is set when that is a stuck pilot).
func next_move(state: String) -> String:
	var c: BCampaignState = gs.c
	if state != RAID_INCOMING and not c.raid_q.is_empty() and c.screen != BCampaignState.SCREEN_BRIEF:
		return DEV_CALM
	match c.screen:
		BCampaignState.SCREEN_OPS:
			return _ops_move()
		BCampaignState.SCREEN_MAP:
			return _map_move(state)
		BCampaignState.SCREEN_NETRUN:
			return _netrun_move()
		BCampaignState.SCREEN_FIGHT:
			return DEV_WIN if _fight_on() else MOVE_CONTINUE
		BCampaignState.SCREEN_REWARD:
			return _reward_move()
		BCampaignState.SCREEN_SAFE:
			return "leave"
		BCampaignState.SCREEN_EVENT:
			return _event_move()
		BCampaignState.SCREEN_NRWARD:
			return "nr:skip"  # PRS1: the pilot takes nothing from the netrun-complete page
	failure = "the pilot does not play screen '%s'" % c.screen
	return ""


func _ops_move() -> String:
	var c: BCampaignState = gs.c
	if c.pick.size() < gs.pick_n():
		for o in c.cand:
			if not c.pick.has(o.cls):
				return "op:" + o.cls
	return "start"


func _netrun_move() -> String:
	var best: StreetNodeState = null
	var best_rank: int = 99
	for n in gs.c.street.next_nodes():
		var rank: int = 1 if n.type == StreetNodeState.T_ELITE else 0
		if best == null or rank < best_rank or (rank == best_rank and n.id < best.id):
			best = n
			best_rank = rank
	if best == null:
		failure = "the street has no next node"
		return ""
	return "go:%d" % best.id


func _reward_move() -> String:
	var o: StreetOfferState = gs.c.offer
	if not o.card_taken:
		return "card:skip"
	if not o.imps.is_empty() and not o.imp_taken:
		return "imp:skip"
	if not o.uq.is_empty() and not bool(o.uq["done"]):
		return "uniq:skip"
	failure = "a reward with nothing to settle"
	return ""


func _event_move() -> String:
	var c: BCampaignState = gs.c
	if c.offer.ev_new:
		return "ev:%s" % EventRules.LEAVE  # SY32 (C8): a data event is left (BCampaignBot plays its options)
	if c.street.hp < c.street.max_hp:
		return "heal"
	if c.offer.imp != "":
		return "implant"
	var targets: Array = gs.ss.upgrade_targets(gs.ss.runner())  # PTU1 ST2: the stash's UPGRADE sticker goes on the first un-upgraded sticker
	if targets.is_empty():
		return "leave"  # SLV1: a stash with nothing to take (full health, no implant, every sticker upgraded) is left
	return "upgrade:%d" % (targets[0] as TakeoverCardState).id


## The map: settle an advance, then (raid_incoming after its claims) announce the raid, else launch the next site or move a
## cell to where it can.
func _map_move(state: String) -> String:
	var c: BCampaignState = gs.c
	if not c.adv.is_empty():
		return "advance:yes"
	if state == RAID_INCOMING and gs.claimed_ids().size() >= RAID_CLAIMS:
		return "dev:heat:%d" % _heat_to_next_mark()
	var targets: Array = _targets(state)
	for t in targets:
		for o in c.crew:
			if gs.site_why(String(t["id"]), o.id).is_empty():
				return "site:%s@%d" % [t["id"], o.id]
	for t in targets:
		var mv: String = _station_for(t)
		if mv != "":
			return mv
	failure = "no launchable site and no cell that can reach one"
	return ""


## Open sites in launch order: the highest tier first (a chain is followed to its hack), then id.
func _targets(_state: String) -> Array:
	var out: Array = []
	for s in gs.c.sites:
		if gs.site_state(s) == "open":
			out.append(s)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["tier"]) != int(b["tier"]):
			return int(a["tier"]) > int(b["tier"])
		return String(a["id"]) < String(b["id"]))
	return out


## A restation move that lets a cell reach site `t` (free, then credits, then Heat), or "".
func _station_for(t: Dictionary) -> String:
	var c: BCampaignState = gs.c
	var dests: Array = [BCampaignState.HQ]
	dests.append_array(gs.claimed_ids())
	for pay in ["free", "cr", "heat"]:
		for o in c.crew:
			for dest in dests:
				if not gs.nbr_ids(String(dest)).has(t["id"]):
					continue
				if gs.station_why(o, String(dest), String(pay)).is_empty():
					return "station:%d@%s:%s" % [o.id, dest, pay]
	return ""


## Heat that crosses the first raid mark not fired yet.
func _heat_to_next_mark() -> int:
	var c: BCampaignState = gs.c
	var best: int = -1
	for lever in gs.cr.heat_mark_levers:
		var t: int = gs.K.lv(lever)
		if t > c.heat and not c.fired.has(t) and (best < 0 or t < best):
			best = t
	return maxi(1, best - c.heat) if best >= 0 else 1
