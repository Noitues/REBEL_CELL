class_name RaidBTold
extends RefCounted
## A raid in the words of the judge (`told` in tools/raid_b/raid_record.js): {field: value}, a unit a field of its own.
## What is false or nothing is left out. The only place that knows the browser's names.


## The raid as it is now.
static func of(s: RaidBState) -> Dictionary:
	var o := {
		"asks": s.asks.map(func(a: RaidBAsk) -> Dictionary: return {"i": a.place, "who": a.who, "lost": a.lost}),
		"at": s.at, "bag": s.bag.map(func(p: RaidBPiece) -> Dictionary: return _some({"kind": p.kind, "who": p.who}, {"from": p.place})),
		"blocks": s.blocks, "brickAt": s.brick_at, "bricks": s.bricks, "burnt8": 0, "cards": s.cards, "chained": -1,
		"closedE": s.shut_streets, "closedN": s.shut_corners, "combo": s.combos.map(_combo), "could": s.could,
		"crew": s.crew.map(func(q: RaidBPerson) -> Dictionary: return {"sign": q.sign, "kind": q.kind}),
		"dark": [], "did": s.did.map(_deed), "doors": [], "dropped": 0, "drops": s.drops, "due": s.due, "ev": s.evidence, "fast": s.fast,
		"fired": [], "fires": [], "foams": [], "fuses": [],
		"gates": s.gates.map(func(g: RaidBGate) -> Dictionary: return {"es": g.streets, "open": g.open, "opens": g.opens, "shuts": g.shuts}),
		"giftAt": {}, "gifts": [], "goals": null, "gone": s.cards_burned, "gunned": s.gunned, "jams": [], "kit": s.kit,
		"left": s.stayed.map(func(q: RaidBLeft) -> Dictionary: return {"sign": q.sign, "kind": q.kind, "i": q.place}),
		"lines": null, "live": {"block": s.live_block, "trap": s.live_trap}, "load": 0, "locks": s.locks, "market": s.market, "marks": s.marks, "mended": s.mended, "moved": s.moved,
		"outside": s.outside, "own": s.own if s.is_last() else null, "paid": [], "phase": ["crew", "plan", "run", "stay", "done"][s.phase],
		"placed": {"blocks": s.placed_blocks, "traps": s.placed_traps.map(func(t: RaidBTrap) -> Dictionary: return {"n": t.corner, "kind": t.kind})}, "plays": s.plays.map(_play), "radio": s.radio, "result": _result(s.result), "rewire": 0,
		"round": s.round, "safe": s.safe, "shut": s.shut, "sites": s.sites, "skill": s.skill, "small": {}, "springs": s.springs,
		"start": s.start, "steps": s.steps, "sticky": [], "stock": {"blocks": s.hand_blocks, "traps": s.hand_traps}, "t": s.time,
		"tails": [], "thrown": s.thrown, "traps": s.traps.map(_trap), "twin": s.twins, "used": [], "wave": 0, "who": s.who, "wires": s.wires,
		"wrecks": [], "yard": s.yard, "ahead": null,
	}
	if s.is_last():
		o["goals"] = s.goals.map(func(g: RaidBGoal) -> Dictionary: return {"n": g.corner, "d": g.district, "kind": g.kind, "fell": g.fell})
	if s.phase != RaidBState.Phase.CREW and s.phase != RaidBState.Phase.DONE:
		o["ahead"] = _ahead(s)
	for u in s.units:
		o["u%d" % u.id] = _unit(u)
	return plain(o)


## A value with text for keys and whole numbers for numbers, without what is false or nothing: as the judge writes it.
static func plain(v: Variant) -> Variant:
	if v is Dictionary:
		var o := {}
		for k: Variant in v:
			var x: Variant = plain(v[k])
			if not _is_nothing(x):
				o[str(k)] = x
		return o
	if v is Array or v is PackedInt32Array or v is PackedStringArray:
		var l := []
		for x: Variant in v:
			l.append(plain(x))
		return l
	return int(v) if v is float else v


static func _is_nothing(v: Variant) -> bool:
	return v == null or v is bool and not v or v is String and v == ""


## `o` with those of `more` that are not -1.
static func _some(o: Dictionary, more: Dictionary) -> Dictionary:
	for k: String in more:
		if more[k] != -1:
			o[k] = more[k]
	return o


static func _trap(t: RaidBTrap) -> Dictionary:
	return _some({"n": t.corner, "kind": t.kind, "who": t.who, "found": t.found, "cool": t.cool, "twin": t.twin, "wired": t.wired, "live": t.live, "sprung": t.sprung}, {"from": t.place})


static func _combo(c: RaidBCombo) -> Dictionary:
	return _some({"kind": c.kind, "id": c.spring, "step": c.step, "round": c.round, "us": c.units}, {"n": c.corner, "e": c.street, "len": c.length})


static func _deed(d: RaidBDeed) -> Dictionary:
	var o := _some({"id": d.id, "step": d.step, "who": d.who, "wall": d.wall}, {"trap": d.corner})
	if d.piece == "GATE":
		o["gate"] = d.street
	return o


static func _play(p: RaidBPlay) -> Dictionary:
	var o := _some({"bought": p.bought, "crowd": p.crowd, "us": p.units, "round": p.round, "step": p.step}, {"n": p.corner, "e": p.street})
	if p.piece != "":
		o.merge({"piece": p.piece, "who": p.who, "lost": p.crowd, "out": p.out})
	if p.helper != "":
		o["two"] = {"piece": p.helper, "who": p.helper_who}
	return o


static func _unit(u: RaidBUnit) -> Dictionary:
	var trail := PackedInt32Array()
	var t := u.trail
	while t != null:
		trail.append(t.corner)
		t = t.before
	var o := _some({
		"id": u.id, "kind": RaidBUnit.NAMES[u.kind], "no": u.number, "from": u.group, "door": u.door, "out": u.out, "n": u.corner,
		"wait": u.wait, "hold": u.hold, "by": u.held_by, "firm": u.firm, "herd": u.herd, "lone": u.lone, "pass": u.passes, "run": u.run,
		"ram": u.ram, "turned": u.turned, "got": u.caught, "ran": u.ran_over, "back": u.back, "jam": u.jam, "turn": u.turn, "wave": u.wave,
		"cut": u.cut, "over": u.over, "span": u.span,
	}, {"to": u.goal, "last": u.last_street})
	if u.goo:
		o["goo"] = u.goo
	if u.trail != null:
		o["trail"] = RaidBGroundCheck.sum(trail)
	if u.smash_street >= 0:
		o["smash"] = {"e": u.smash_street, "left": u.smash_left, "climb": u.climbs}
	if u.aim_street >= 0:
		o["aim"] = {"e": u.aim_street, "n": u.aim_corner}
	return o


static func _result(r: RaidBResult) -> Variant:
	if r == null:
		return null
	return {"left": r.left, "band": r.band, "cost": r.cost, "back": r.back, "up": r.up, "leaves": r.works, "drop": r.drop, "gone": r.gone, "clean": r.clean, "late": r.late, "stayed": r.stayed}


static func _ahead(s: RaidBState) -> Dictionary:
	var at := {}
	var reach := RaidBAhead.arrivals(s)
	for i in reach.size():
		if reach[i] >= 0:
			at[i] = reach[i]
	var p := RaidBAhead.prospect(s)
	return {"at": at, "eta": p.eta, "falls": p.falls, "val": p.value, "burns": RaidBAhead.burn_time(s)}
