class_name TakeoverForecast
extends RefCounted
## The exact END TURN forecast of a Takeover fight (preview == result, CLAUDE.md rule 6; PORT_SPEC 13.1): the real
## END TURN (TakeoverResolver.end_turn) run on a COPY of the fight and of its stream, never a second implementation,
## so it cannot differ from what END TURN then does, thrown-out turns included. It returns the per-segment
## contribution trace (TakeoverEvent.trace: resolution number "A3 step.order", source, acting segment, target, kind,
## amount, in resolution order) and the totals the HUD shows. The screen (wedge marks, HUD totals, hover arrows and
## the step list) reads only this.

const KIND_DAMAGE := "damage"
const KIND_HEAL := "heal"
const KIND_VIRUS := "virus"
const KIND_FLIP := "flip"
const KIND_HEALTH := "health"


## The forecast of END TURN from fight `s` (left untouched; the intents the copy generates are kept, as on the page):
## {state (the fight after END TURN), ev, trace, owned_before, owned_after, hp_before, hp_after, taken, lost, thrown,
## outcome}. `taken` = corp segments that are yours after it; `lost` = segments that cost health (A5.1).
static func of(s: TakeoverState, C: TakeoverContent) -> Dictionary:
	var t: TakeoverState = s.copy()
	var before: Array = []
	for g in s.segs:
		before.append(g.owner)
	var ev: TakeoverEvent = TakeoverResolver.end_turn(t, C)
	TakeoverResolver.keep_intents(s, t)
	var taken: int = 0
	for i in t.segs.size():
		if String(before[i]) == TakeoverSegmentState.OWNER_CORP and t.segs[i].is_ours():
			taken += 1
	return {"state": t, "ev": ev, "trace": ev.trace, "owned_before": s.owned(), "owned_after": t.owned(), "hp_before": s.rhp,
		"hp_after": t.rhp, "taken": taken, "lost": ev.hp_lost, "thrown": ev.thrown, "outcome": t.outcome}


## Applies a trace to a copy of `s` (the state before END TURN) and returns the board it gives: per segment
## [owner, hp, virus] and the runner's health. Equal to the forecast's end board by construction (the trace test).
static func replay_trace(s: TakeoverState, trace: Array) -> Dictionary:
	var owners: Array = []
	var hp: Array = []
	var virus: Array = []
	for g in s.segs:
		owners.append(g.owner)
		hp.append(g.hp)
		virus.append(g.virus)
	var rhp: int = s.rhp
	for e in trace:
		var i: int = int(e["target"])
		var a: int = int(e["amount"])
		match String(e["kind"]):
			KIND_FLIP: owners[i] = TakeoverSegmentState.OWNER_US if a == 1 else TakeoverSegmentState.OWNER_CORP
			KIND_DAMAGE: hp[i] = int(hp[i]) - a
			KIND_HEAL: hp[i] = int(hp[i]) + a
			KIND_VIRUS: virus[i] = int(virus[i]) + a
			KIND_HEALTH: rhp += a
	return {"owners": owners, "hp": hp, "virus": virus, "rhp": rhp}


## The board of a fight in replay_trace's form.
static func board_of(s: TakeoverState) -> Dictionary:
	var owners: Array = []
	var hp: Array = []
	var virus: Array = []
	for g in s.segs:
		owners.append(g.owner)
		hp.append(g.hp)
		virus.append(g.virus)
	return {"owners": owners, "hp": hp, "virus": virus, "rhp": s.rhp}
