class_name FightTake
extends RefCounted
## The order and timing of a turn: `at(t)` says what every part of the fight shows at the second `t`. No node, no look, no rule: the order
## is the recording's. Everything before the press on SEND IT is the player's own time and only as long as a hand would need.

const LIFT := 0.7 ## the first card is taken; each further one CARD later
const CARD := 0.5
const FLY := 0.24
const HOLD := 0.8 ## the last one is held over its wedge
const LAY := 0.16
const THINK := 0.7
const PRESS := 0.2 ## stamp, hand drops, plan lines go
## How long each action has: one that changes nothing (jammed, no status, nothing to heal), a help or a status, a hit, the same wedge once more;
## and what a fall, health lost and the change from our side to theirs get on top.
const QUIET := 0.05
const HELP := 0.12
const HIT := 0.16
const AGAIN := 0.1
const FALL := 0.3
const HURT := 0.25
const OVER_TO_THEM := 0.16
const MOST := 2.4 ## all actions together never take longer: they shrink by one share
const REST := 0.22 ## after the last: the ring as it stands now
const TURN := 0.36 ## the wheel turns
const LAND := 0.26 ## their wedges under a needle: THREAT, all at once
const DEAL := 0.3 ## the new hand; from LAND on the player can press
const TAIL := 0.9
const TAKEN_HP := 4 ## RULES.md: a wedge that falls changes sides with 4 health
const FADE := 0.4 ## a line and a jumped number stay this long after their action

var rec: FightRecord
var starts: Array[float] = [] ## of each action, counted from the end of PRESS; the last entry is the end of them all
var send: float ## the press on SEND IT
var played: Array[Dictionary] = [] ## the cards that go on a wedge: hand index, place


func _init(record: FightRecord) -> void:
	rec = record
	var left: Array = (rec.turn["hand"] as Array).duplicate()
	for c: Dictionary in rec.turn["cards"]:
		if c.has("card") and c["on"] != null and left.has(c["card"]):
			var i := left.find(c["card"])
			left[i] = null
			played.append({"hand": i, "on": rec.place_of[int(c["on"])]})
	for p in played:
		p["takes"] = rec.falls_after[p["on"]] and not _falls_in_play(p["on"])
	send = LIFT + CARD * maxi(played.size() - 1, 0) + FLY + HOLD + LAY + THINK
	var t := 0.0
	var lens: Array[float] = []
	for k in range(rec.acts.size()):
		lens.append(_length(k))
		t += lens[k]
	var share := minf(1.0, MOST / maxf(t, 0.001))
	t = 0.0
	for l in lens:
		starts.append(t)
		t += l * share
	starts.append(t)


## Wedge `i` changes sides during SEND IT. One that the preview has ours and that does not was taken by a "now" card (SPIKE), as it was laid.
func _falls_in_play(i: int) -> bool:
	for e in rec.acts:
		for x: Dictionary in e["changes"]:
			if x["id"] == i and x.has("side"):
				return true
	return false


func _length(k: int) -> float:
	var e: Dictionary = rec.acts[k]
	var s := QUIET
	if not (e["changes"] as Array).is_empty():
		var again: bool = k > 0 and rec.acts[k - 1]["from"] == e["from"] and e["type"] == "act"
		s = AGAIN if again else (HIT if _harms(e) else HELP)
	for x: Dictionary in e["changes"]:
		if x.has("side"):
			s += FALL
			break
	if int(e["health_lost"]) > 0:
		s += HURT
	if k > 0 and e["side"] == "corp" and rec.acts[k - 1]["side"] == "yours":
		s += OVER_TO_THEM
	return s


static func _harms(e: Dictionary) -> bool:
	for x: Dictionary in e["targets"]:
		if x["what"] in ["damage", "virus", "status", "heal_turned_to_damage"]:
			return true
	return false


func acting_s() -> float:
	return starts[-1]


## From the press on SEND IT to the moment the next press plays.
func turn_s() -> float:
	return PRESS + acting_s() + REST + (TURN + LAND if rec.steps != 0 else 0.0)


func total() -> float:
	return send + turn_s() + DEAL + TAIL


## How far the span from `t0` for `d` seconds has run at `t`, eased.
static func run(t: float, t0: float, d: float) -> float:
	var k := clampf((t - t0) / d, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


func at(t: float) -> Dictionary:
	var zero := send + PRESS
	var turn0 := zero + acting_s() + REST
	var land0 := turn0 + TURN
	var last0 := LIFT + CARD * maxi(played.size() - 1, 0)
	var held := not played.is_empty() and t >= last0 + FLY * 0.7
	var laid := t >= last0 + FLY + HOLD
	var acting := t >= zero and t < zero + acting_s()
	var wedges: Array[Dictionary] = []
	for i in range(12):
		var w := rec.wedges[i]
		wedges.append({"us": w["side"] == "yours", "kind": String(w["kind"]).to_lower(), "hp": int(w["health"]), "after": rec.after[i] if held else rec.before[i],
			"falls": rec.falls_after[i] if held else rec.falls_before[i], "amount": int(w["amount"]), "times": int(w["acts"]), "block": int(w["block"]),
			"statuses": (w["statuses"] as Dictionary).duplicate(), "plan": t < send, "hot": 0.0, "dim": 0.0, "turned": 0.0, "hit": 0.0, "carded": false, "ring": 0.0, "threat": 0.0, "fell": false,
			"id": int(w["id"]), "asleep": bool(w["sleeping"]), "tags": (w["buffs"] as Array).map(func(b: Variant) -> String: return String(b)) if t < zero + acting_s() else []})
	var cards: Array[Dictionary] = []
	for k in range(played.size()):
		var t0 := LIFT + CARD * k
		var hold := HOLD if k == played.size() - 1 else 0.0
		cards.append({"hand": played[k]["hand"], "on": played[k]["on"], "fly": run(t, t0, FLY), "laid": run(t, t0 + FLY + hold, LAY)})
		var on := wedges[played[k]["on"]]
		if t >= t0 and t < t0 + FLY + hold + LAY:
			on["ring"] = 1.0
		if bool(played[k]["takes"]) and t >= t0 + FLY + hold:
			on["turned"] = run(t, t0 + FLY + hold, 0.24)
			on["hp"] = TAKEN_HP
			on["amount"] = 1
			on["times"] = 1
			on["plan"] = false
			on["falls"] = false
		if t >= t0 + FLY + hold and t < zero + acting_s() and not bool(played[k]["takes"]):
			(on["tags"] as Array).append(String((rec.turn["hand"] as Array)[played[k]["hand"]]))
		on["carded"] = bool(on["carded"]) or (t >= t0 + FLY and t < zero + acting_s())
	var lines: Array[Dictionary] = []
	if held and t < last0 + FLY + HOLD + 0.5:
		var from: int = played[-1]["on"]
		for id: Variant in rec.wedges[from]["reach"]:
			lines.append({"from": from, "to": rec.place_of[int(id)], "harm": true, "k": 1.0, "alpha": 0.95})
	var health := int(rec.turn["you"]["health"])
	for k in range(rec.acts.size()):
		var s := t - zero - starts[k]
		if s < 0.0:
			break
		_play(k, s, wedges, lines)
		health -= int(rec.acts[k]["health_lost"])
	if t >= zero + acting_s():
		for w in wedges:
			w["times"] = 1
	var turned := t >= turn0 + TURN * 0.5 and rec.steps != 0
	var next := t >= land0 and not rec.next.is_empty()
	for i in range(12):
		var w := wedges[i]
		if acting:
			w["dim"] = 0.36 * (1.0 - float(w["hot"])) * (1.0 - float(w["hit"])) * minf(1.0, (t - zero) / 0.1)
		if turned and not rec.next.is_empty():
			_take_next(w, int(rec.wedges[i]["id"]), next)
		var place := posmod(i + (rec.steps if turned else 0), 12)
		if not shown_ours(w) and place in FightRecord.NEEDLES:
			w["threat"] = 1.0 if t < turn0 else (run(t, land0, 0.1) if t >= land0 else 0.0)
	var ours := 0
	for w in wedges:
		ours += 1 if shown_ours(w) else 0
	return {"wedges": wedges, "lines": lines, "spin": run(t, turn0, TURN) * rec.steps, "ours": ours, "turn": int(rec.next["turn"]) if next else int(rec.turn["turn"]),
		"energy": int(rec.next["energy"]) if next else (int(rec.turn["energy_left"]) if laid else int(rec.turn["energy"])), "cards": cards,
		"hand": rec.next["hand"] if next else rec.turn["hand"], "press": clampf(1.0 - absf(t - send - 0.08) / 0.1, 0.0, 1.0),
		"gone": run(t, send, 0.2) * (1.0 - run(t, land0 + 0.1, DEAL)), "new_hand": next, "live": 1.0 - run(t, send, 0.2) + run(t, land0, 0.2),
		"land": clampf(1.0 - (t - land0) / 0.35, 0.0, 1.0) if next else 0.0, "health": health, "enemy": rec.enemy, "rule": rec.rule, "helpers": rec.turn["helpers"],
		"shields": int(rec.turn["you"]["shields"]), "energy_max": int(rec.next["energy"]) if next else int(rec.turn["energy"]), "signature": rec.signature, "asleep": "SEALED" if rec.rule.contains("sealed") else "ASLEEP"}


static func shown_ours(w: Dictionary) -> bool:
	return bool(w["us"]) != (float(w["turned"]) > 0.5)


## The wedge as the recording has it at the start of the next turn (block cleared, kinds and amounts new); its plan once the hand is there.
func _take_next(w: Dictionary, id: int, plan: bool) -> void:
	for n: Dictionary in rec.next["ring"]:
		if int(n["id"]) == id:
			w["us"] = n["side"] == "yours"
			w["turned"] = 0.0
			w["kind"] = String(n["kind"]).to_lower()
			w["hp"] = int(n["health"])
			w["block"] = int(n["block"])
			w["amount"] = int(n["amount"])
			w["times"] = int(n["acts"])
			w["statuses"] = n["statuses"]
			w["asleep"] = bool(n["sleeping"])
			w["plan"] = plan
			w["after"] = int(rec.next["preview_before_cards"]["wedge_health"][id])
			w["falls"] = rec.next["preview_before_cards"]["sides"][id] != n["side"]


## What action `k` has done `s` seconds after its start.
func _play(k: int, s: float, wedges: Array[Dictionary], lines: Array[Dictionary]) -> void:
	var e := rec.acts[k]
	var len := starts[k + 1] - starts[k]
	var harm := _harms(e)
	var fade := clampf(1.0 - (s - len) / FADE, 0.0, 1.0)
	var from: int = e["from"]
	if from >= 0:
		wedges[from]["hot"] = maxf(wedges[from]["hot"], 1.0 - clampf((s - len) / 0.1, 0.0, 1.0))
		if fade > 0.0 and not (e["changes"] as Array).is_empty():
			for x: Dictionary in e["targets"]:
				if int(x["to"]) != from:
					lines.append({"from": from, "to": x["to"], "harm": harm, "k": clampf(s / 0.08, 0.0, 1.0), "alpha": fade})
	if s < minf(0.07, len * 0.6):
		return
	for x: Dictionary in e["changes"]:
		var on := wedges[x["id"]]
		if x.has("block"):
			on["block"] = int(x["block"][1])
		if x.has("statuses"):
			for st: String in x["statuses"]:
				on["statuses"][st] = int(x["statuses"][st][1])
		if x.has("side"):
			on["turned"] = run(s, 0.1, 0.24)
			on["hit"] = maxf(on["hit"], clampf(1.0 - (s - 0.1) / 0.45, 0.0, 1.0))
			on["hp"] = int(x["health"][1]) if s > 0.22 and x.has("health") else 0
			on["amount"] = 1
			on["times"] = 1
		elif x.has("health"):
			on["hit"] = maxf(on["hit"], fade)
			on["hp"] = int(x["health"][1])
			on["good"] = int(x["health"][1]) > int(x["health"][0])


## The recording's end: all twelve ours.
static func all_ours(end: Dictionary) -> Dictionary:
	var d := end.duplicate(true)
	for w: Dictionary in d["wedges"]:
		w["us"] = shown_ours(w)
		w["turned"] = 0.0
		for key: String in ["hot", "dim", "hit", "threat"]:
			w[key] = 0.0
	d["lines"] = []
	return d
