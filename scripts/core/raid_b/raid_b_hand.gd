class_name RaidBHand
extends RefCounted
## What may be done by hand now, for the board: where a piece may not go and by which sign that is shown, where each
## roadblock may be moved, and what else is in hand. It changes nothing.

const Phase := RaidBState.Phase
## The signs of the board, and the words of the rules that mean them; the first that fits. Whatever else: too near to them.
const _SIGNS: Array[Array] = [
	["closed", ["closed", "for good", "container"]], ["taken", ["GATE"]], ["corp", ["Corp ground"]],
	["full", ["No more in the DMZ"]], ["site", ["itself"]], ["seal", ["seals", "no way"]],
]
## Something stands there already.
const _HERE := "here."
const _TRAP_HERE := "A trap is here."


## {no_streets, no_corners: {number: sign}, moves: [[roadblock, its streets]], placed, extras}.
static func of(s: RaidBState) -> Dictionary:
	var on := s.phase == Phase.PLAN or s.phase == Phase.RUN
	var no_streets := {}
	var no_corners := {}
	if on:
		for e in s.map.ends.size():
			_refuse(no_streets, e, RaidBPlacing.no_room(s, e))
		for n in s.map.zone.size():
			_refuse(no_corners, n, _TRAP_HERE if RaidBTraps.at(s, n) != null else RaidBLaying.no_trap(s, n, "FOAM"))
	return {
		"no_streets": no_streets, "no_corners": no_corners, "moves": _moves(s) if s.phase == Phase.RUN else [],
		"placed": {"roadblocks": Array(s.placed_blocks) if on else [], "traps": s.placed_traps.map(func(t: RaidBTrap) -> int: return t.corner) if on else []},
		"extras": _extras(s, on),
	}


static func _refuse(out: Dictionary, i: int, why: String) -> void:
	if why == "":
		return
	if why.ends_with(_HERE):
		out[str(i)] = "taken"
		return
	for q in _SIGNS:
		if q[1].any(func(w: String) -> bool: return why.contains(w)):
			out[str(i)] = q[0]
			return
	out[str(i)] = "near"


static func _moves(s: RaidBState) -> Array:
	var out := []
	var far := RaidBPlacing.drive_far(s)
	for e in s.blocks:
		if RaidBPlacing.no_move(s, e) != "":
			continue
		var to := range(s.map.ends.size()).filter(func(x: int) -> bool: return RaidBPlacing.apart(s.map, e, x) <= far and RaidBPlacing.no_drive(s, e, x) == "")
		if not to.is_empty():
			out.append([e, to])
	return out


## DOUBLE UP and TRIPWIRES (left, and the traps they may go on), a container of the FREIGHT YARD (its streets, and which roadblock has to go for one that would leave no way), REROUTE (each trap and where it may go), traps a FIXER can set again, cards, steps that burn double.
static func _extras(s: RaidBState, on: bool) -> Dictionary:
	var run := s.phase == Phase.RUN
	var again := RaidBLaying.sprung(s) if run and RaidBLaying.can_mend(s) else PackedInt32Array()
	var streets := []
	var instead := []
	for e in s.map.ends.size() if run and s.yard > 0 else 0:
		var opens := RaidBTargets.openers(s, e) if RaidBTargets.in_yard(s, e) else PackedInt32Array()
		var can := RaidBTargets.why(s, RaidBUse.yard(e)) == ""
		if can or not opens.is_empty():
			streets.append(e)
		if not can and not opens.is_empty():
			instead.append([e, Array(opens)])
	return {
		"double": {"left": s.twins if on else 0, "corners": _may(s, RaidBLaying.twin) if on and s.twins > 0 else []},
		"wire": {"left": s.wires if on else 0, "corners": _may(s, RaidBLaying.wire) if on and s.wires > 0 else []},
		"yard": {"left": s.yard, "streets": streets, "instead": instead},
		"reroute": {"left": s.rewire, "from": _reroutes(s) if run and s.rewire > 0 else []},
		"again": Array(again).map(func(n: int) -> Array: return [n, _kind_at(s, n)]),
		"cards": Array(s.cards) if run and not s.card_played else [], "fast": s.fast, "radio": {"left": s.radio if on else 0},
	}


## The corners of the traps on which `act` could be done, tried on a copy.
static func _may(s: RaidBState, act: Callable) -> Array:
	return s.traps.filter(func(t: RaidBTrap) -> bool: return act.call(s.copy(), t.corner) == "").map(func(t: RaidBTrap) -> int: return t.corner)


## The side streets a GHOST can choose from: [[the corner of its FALSE ORDERS, where they send them now, all they could]]. The browser's frames do not say it.
static func side_streets(s: RaidBState) -> Array:
	var out := []
	if s.phase != Phase.PLAN and s.phase != Phase.RUN:
		return out
	for t in s.traps:
		var now := RaidBShapes.side(s, t) if not t.cool else -1
		var can := RaidBShapes.sides(s, t.corner) if now >= 0 else PackedInt32Array()
		if can.size() > 1:
			out.append([t.corner, now, Array(can)])
	return out


static func _reroutes(s: RaidBState) -> Array:
	var out := []
	for t in s.traps:
		var to := range(s.map.zone.size()).filter(func(n: int) -> bool: return RaidBLaying.no_rewire(s, t.corner, n) == "") if not t.cool else []
		if not to.is_empty():
			out.append([t.corner, to])
	return out


## The kind of the trap on corner `n`, or of the last one that sprang there.
static func _kind_at(s: RaidBState, n: int) -> String:
	var t := RaidBTraps.at(s, n)
	if t != null:
		return t.kind
	var kind := ""
	for q in s.fired:
		if q.corner == n:
			kind = q.kind
	return kind
