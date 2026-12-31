class_name FwSenditPlayback
extends RefCounted
## FWB8 (B3c): one SEND IT as the view plays it. Made from the core's resolve: the turn-start state, the event list, the state after
## each event (FwState.trace, FwResolver.emit) and the state after the turn; it holds the timeline (FwSenditTimeline: when each event
## plays) and the wheel model of every board (turn start, each event, after the spin). Every number shown comes from the core's own
## states; this class only reads them (who changed owner between two boards, which wedge is a THREAT at the turn start).

## Board keys in `models` besides the event indices.
const START := -1
const END := -2

var timeline: FwSenditTimeline = null
## The timeline's input events (FwSenditTimeline.build).
var events: Array = []
## Board key (event index, START, END) -> wheel model (FwWheelModel).
var models: Dictionary = {}


## Builds the playback of one SEND IT. `s0` = the state before it, `core_events` = FwResolver's [kind, slot, owner, late] list, `snaps` =
## the state after each event (same length), `s1` = the state after the turn (the wheel turned when the fight goes on).
static func of_turn(s0: FwState, core_events: Array, snaps: Array[FwState], s1: FwState, c: FwContent) -> FwSenditPlayback:
	var pb := FwSenditPlayback.new()
	var m0: Dictionary = FwWheelModel.from_fight(s0, c)
	pb.models[START] = m0
	pb.events = events_of(s0, m0, core_events, snaps)
	for n in snaps.size():
		pb.models[n] = FwWheelModel.from_board(snaps[n], c)
	pb.models[END] = FwWheelModel.from_fight(s1, c)
	var k: int = (posmod(s1.rot - s0.rot, c.cfg.wedges) + c.cfg.wedges / 2) % c.cfg.wedges - c.cfg.wedges / 2
	pb.timeline = FwSenditTimeline.build(pb.events, s0.rot, k)
	return pb


## The timeline's events from the core's: each event's type is its wedge's at the turn start, a corp THREAT is a corp wedge the turn-start
## model marks "threat", and the flips are the owners that differ between the board before and after the event.
static func events_of(s0: FwState, m0: Dictionary, core_events: Array, snaps: Array[FwState]) -> Array:
	var out: Array = []
	for n in core_events.size():
		var e: Array = core_events[n]
		var i: int = int(e[1])
		var prev: FwState = snaps[n - 1] if n > 0 else s0
		var now: FwState = snaps[n] if n < snaps.size() else prev
		var flips: Array = []
		for j in now.wedges.size():
			if now.wedges[j].o != prev.wedges[j].o:
				flips.append({"j": j, "to": now.wedges[j].o})
		var ty: String = s0.wedges[i].t if i >= 0 else ""
		var enh: bool = i >= 0 and String(e[2]) == FwResolver.C and bool((m0["wedges"][i] as Dictionary).get("threat", false))
		out.append({"k": String(e[0]), "i": i, "o": String(e[2]), "late": int(e[3]) == 1, "type": ty, "enh": enh, "flips": flips})
	return out


## The model of the board shown at time t.
func model_at(t: float) -> Dictionary:
	return models.get(timeline.board_at(t), models[START])


## The last model (the core's end state).
func end_model() -> Dictionary:
	return models[END]
