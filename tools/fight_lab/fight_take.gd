class_name FightTake
extends RefCounted
## The order and timing of a turn: `at(t)` says what every part of the fight shows at the second `t`. Pure: no node, no look, no rule. Data
## from FightExample. Seconds are of the film; everything before SEND is the player's own time and only as long as a hand would need.

const LIFT := 0.7 ## the card is taken
const OVER_PASS := 1.15 ## it is held over a wedge that is not meant
const OVER_ON := 1.75 ## and over the one that is
const LAID := 2.5 ## it is laid on
const SEND := 3.3 ## the press on SEND IT
const PRESS := 0.2 ## stamp, hand drops, plan lines go
## How long each action has: one that does nothing, one that helps, one that harms, one under a needle, and what a change of side gets on top.
const QUIET := 0.06
const HELP := 0.13
const HARM := 0.17
const TWICE := 0.27
const FLIP := 0.34
const REST := 0.22 ## after the last: the ring as it stands now
const TURN := 0.36 ## the wheel turns
const LAND := 0.26 ## their new wedges under a needle: THREAT, all at once
const DEAL := 0.3 ## the new hand; from LAND on the player can press
const TAIL := 0.9
const FADE := 0.4 ## a line and a struck number stay this long after their action


## Start of each of the twelve actions, and at the end that of the rest.
static func starts() -> Array[float]:
	var out: Array[float] = []
	var t := SEND + PRESS
	for e: Array in FightExample.EVENTS:
		out.append(t)
		t += length(e)
	out.append(t)
	return out


static func length(e: Array) -> float:
	var w: Array = FightExample.WEDGES[e[0]]
	if (e[1] as Array).is_empty():
		return QUIET
	var s := HARM if w[1] == "attack" else HELP
	if int(w[4]) > 1:
		s = TWICE
	for hit: Array in e[1]:
		if hit[1] == "flip":
			s += FLIP
	return s


static func total() -> float:
	return starts()[12] + REST + TURN + LAND + DEAL + TAIL


## How far the span from `t0` for `d` seconds has run at `t`, eased.
static func run(t: float, t0: float, d: float) -> float:
	var k := clampf((t - t0) / d, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


static func at(t: float) -> Dictionary:
	var start := starts()
	var turn0 := start[12] + REST
	var land0 := turn0 + TURN
	var over := -1
	if t >= OVER_PASS and t < OVER_PASS + 0.35:
		over = FightExample.CARD_PASS
	elif t >= OVER_ON:
		over = FightExample.CARD_ON
	var after := FightExample.after(over)
	var acting := t >= SEND + PRESS and t < start[12]
	var wedges: Array[Dictionary] = []
	for i in range(12):
		var w: Array = FightExample.WEDGES[i]
		var d := {"us": w[0] == "us", "kind": w[1], "hp": w[2], "after": after[i], "amount": w[3], "times": w[4], "block": w[5], "jam": w[6],
			"plan": t < SEND, "hot": 0.0, "dim": 0.0, "turned": 0.0, "hit": 0.0, "was": -1, "carded": false, "ring": 0.0, "threat": 0.0}
		if over == i and t < LAID + 0.2:
			d["ring"] = 1.0
		if i == over and t >= OVER_PASS and int(w[3]) > 0:
			d["amount"] = int(w[3]) + 1
			d["carded"] = true
		wedges.append(d)
	var lines: Array[Dictionary] = []
	if over >= 0 and t < LAID + 0.45:
		for hit: Array in FightExample.EVENTS[over][1]:
			lines.append({"from": over, "to": hit[0], "harm": true, "k": 1.0, "alpha": 0.95})
	for i in range(12):
		var e: Array = FightExample.EVENTS[i]
		var who: Dictionary = wedges[e[0]]
		var s := t - start[i]
		if s < 0.0:
			break
		var len := length(e)
		who["hot"] = 1.0 - clampf((s - len) / 0.1, 0.0, 1.0)
		who["done"] = true
		if int(who["jam"]) > 0:
			who["jam"] = int(who["jam"]) - int(who["times"])
		var harm: bool = who["kind"] == "attack"
		for hit: Array in e[1]:
			var fade := clampf(1.0 - (s - len) / FADE, 0.0, 1.0)
			if fade > 0.0:
				lines.append({"from": e[0], "to": hit[0], "harm": harm, "k": clampf(s / 0.09, 0.0, 1.0), "alpha": fade})
			if s < 0.08:
				continue
			var on: Dictionary = wedges[hit[0]]
			match String(hit[1]):
				"block":
					on["block"] = hit[2]
				"flip":
					on["turned"] = run(s, 0.12, 0.26)
					if s > 0.25:
						on["was"] = -1
						on["hp"] = hit[2]
						on["amount"] = 1
					else:
						on["was"] = on["hp"]
						on["hp"] = 0
					on["hit"] = clampf(1.0 - (s - 0.12) / 0.45, 0.0, 1.0)
				_:
					if fade > 0.0:
						on["was"] = on["hp"]
					on["hp"] = hit[2]
					on["hit"] = fade
					on["good"] = not harm
	var spin := run(t, turn0, TURN) * FightExample.WHEEL_STEP
	for i in range(12):
		var w := wedges[i]
		if acting:
			w["dim"] = 0.34 * (1.0 - float(w["hot"])) * (1.0 - float(w["hit"])) * minf(1.0, (t - SEND - PRESS) / 0.1)
		if t >= turn0 + TURN * 0.5:
			w["times"] = 2 if (i + FightExample.WHEEL_STEP) % 12 in FightExample.NEEDLES else 1
			w["carded"] = false
			if i == FightExample.CARD_ON:
				w["amount"] = 1
		var place := (i + (FightExample.WHEEL_STEP if t >= turn0 + TURN * 0.5 else 0)) % 12
		var us: bool = bool(w["us"]) != (float(w["turned"]) > 0.5)
		if not us and place in FightExample.NEEDLES:
			if t < turn0:
				w["threat"] = 1.0
			elif t >= land0:
				w["threat"] = run(t, land0, 0.1)
	var ours := 0
	for w in wedges:
		if bool(w["us"]) != (float(w["turned"]) > 0.5):
			ours += 1
	var next := t >= land0
	return {"wedges": wedges, "lines": lines, "spin": spin, "ours": ours, "turn": 5 if next else 4, "energy": 4 if next else (3 if t >= LAID else 4),
		"over": over, "lift": run(t, LIFT, 0.12), "to_pass": run(t, LIFT + 0.15, 0.28), "to_on": run(t, OVER_ON - 0.22, 0.22), "laid": run(t, LAID, 0.16),
		"press": clampf(1.0 - absf(t - SEND - 0.08) / 0.1, 0.0, 1.0), "gone": run(t, SEND, 0.2) * (1.0 - run(t, land0 + 0.1, DEAL)), "new_hand": next,
		"live": 1.0 - run(t, SEND, 0.2) + run(t, land0, 0.2), "land": clampf(1.0 - (t - land0) / 0.35, 0.0, 1.0) if next else 0.0, "acting": acting, "t": t}
