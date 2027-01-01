class_name RaidBTold
extends RefCounted
## A raid in the words of the judge (`told` in tools/raid_b/raid_record.js): {field: value}, a unit a field of its own.
## What is false or nothing is left out. The only place that knows the browser's names.


## The raid as it is now.
static func of(s: RaidBState) -> Dictionary:
	var o := {
		"asks": s.asks.map(func(a: RaidBAsk) -> Dictionary: return {"i": a.place, "who": a.who, "lost": a.lost}),
		"at": s.at, "bag": s.bag.map(func(p: RaidBPiece) -> Dictionary: return _some({"kind": p.kind, "who": p.who}, {"from": p.place})),
		"blocks": s.blocks, "brickAt": s.brick_at, "bricks": s.bricks, "burnt8": 1 if s.card_played else 0, "sacrificed": s.card_played, "rearmed": s.rearmed, "foamed": s.foamed, "wrong": null if s.wrong.x < 0 else {"run": s.wrong.x, "e": s.wrong.y}, "cards": s.cards, "chained": -1,
		"closedE": s.shut_streets, "closedN": s.shut_corners, "combo": s.combos.map(_combo), "could": s.could,
		"crew": s.crew.map(func(q: RaidBPerson) -> Dictionary: return {"sign": q.sign, "kind": q.kind}),
		"dark": s.dark.map(_zone.bind(true)), "did": s.did.map(_deed), "doors": s.doors.map(_zone.bind(false)), "dropped": s.dropped, "drops": s.drops, "due": s.due, "ev": s.evidence, "fast": s.fast,
		"fired": s.fired.map(_trap.bind(true)), "fires": s.fires.map(_zone.bind(false)), "foams": s.foams.map(_zone.bind(false)), "fuses": s.fuses.map(func(z: RaidBFuse) -> Dictionary: return {"t": _trap(z.trap), "left": z.left, "id": z.spring}),
		"gates": s.gates.map(func(g: RaidBGate) -> Dictionary: return {"es": g.streets, "open": g.open, "opens": g.opens, "shuts": g.shuts}),
		"giftAt": {}, "gifts": [], "goals": null, "gone": s.cards_burned, "gunned": s.gunned, "jams": s.jams.map(_zone.bind(false)), "kit": s.kit, "spare": s.spare_blocks, "spareT": s.spare_traps, "hired": s.hired, "haggled": s.haggled if s.haggled else null,
		"left": s.stayed.map(func(q: RaidBLeft) -> Dictionary: return {"sign": q.sign, "kind": q.kind, "i": q.place}),
		"lines": _places(s.lines) if s.talented else null, "live": {"block": s.live_block, "trap": s.live_trap, "hand": s.live_hand if s.live_hand else null, "refit": s.live_refit}, "load": s.load, "locks": s.locks, "market": s.market, "marks": s.marks, "mended": s.mended, "moved": s.moved,
		"outside": s.outside, "own": s.own if s.is_last() else null, "paid": s.paid, "phase": ["crew", "plan", "run", "stay", "done"][s.phase],
		"placed": {"blocks": s.placed_blocks, "traps": s.placed_traps.map(func(t: RaidBTrap) -> Dictionary: return {"n": t.corner, "kind": t.kind})}, "plays": s.plays.map(_play), "radio": s.radio, "result": _result(s.result), "rewire": s.rewire,
		"round": s.round, "safe": s.safe, "shut": s.shut, "sites": s.sites, "skill": s.skill, "small": _places(s.small), "springs": s.springs,
		"start": s.start, "steps": s.steps, "sticky": s.sticky.map(_zone.bind(false)), "stock": {"blocks": s.hand_blocks, "traps": s.hand_traps}, "t": s.time,
		"tails": s.tails.map(func(z: Vector2i) -> Dictionary: return {"u": z.x, "n": z.y}), "thrown": s.thrown, "traps": s.traps.map(_trap), "twin": s.twins, "used": s.used, "wave": s.wave, "who": s.who, "wires": s.wires,
		"wrecks": s.wrecks, "yard": s.yard, "ahead": null,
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


static func _zone(z: RaidBZone, is_dark: bool) -> Dictionary:
	var o := {"n": z.corner, "area": z.area, "len": z.length, "es": z.streets if not z.streets.is_empty() else null}
	if z.spring:
		o["id"] = z.spring
	if z.pin:
		o.merge({"pin": z.pin, "firm": z.firm})
	if z.with != RaidBZone.STILL:
		o.merge({"u": z.with, "shape": {"r": z.reach, "line": z.line}, "fix": z.fixed if not z.fixed.is_empty() else null})
	if is_dark:
		o.merge({"age": z.age, "every": z.every, "skip": z.skip, "mute": z.mute})
	return o


static func _trap(t: RaidBTrap, is_fired: bool = false) -> Dictionary:
	if is_fired:
		return _some({"n": t.corner, "kind": t.kind, "who": t.who, "twin": t.twin, "buy": t.bought, "id": t.spring}, {"from": t.place})
	return _some({"free": t.free, "boom": t.returned, "n": t.corner, "kind": t.kind, "who": t.who, "found": t.found, "cool": t.cool, "twin": t.twin, "wired": t.wired, "live": t.live, "sprung": t.sprung, "over": t.over, "buy": t.bought, "wide": t.wide if not t.wide.is_empty() else null}, {"from": t.place, "side": t.side})


static func _combo(c: RaidBCombo) -> Dictionary:
	return _some({"back": c.back, "bridge": c.bridge, "trap": c.trap, "kind": c.kind, "id": c.spring, "step": c.step, "round": c.round, "us": c.units}, {"n": c.corner, "e": c.street, "len": c.length, "corners": c.corners, "up": c.up})


## Per talent the corners where it works, each with how much.
static func _places(all: Dictionary) -> Dictionary:
	var o := {}
	for k: String in all:
		var l := []
		for n: int in all[k].size():
			if all[k][n]:
				l.append([n, all[k][n]])
		o[k] = l
	return o


static func _deed(d: RaidBDeed) -> Dictionary:
	var o := _some({"id": d.id, "step": d.step, "who": d.who, "twin": d.twin, "buy": d.bought}, {"trap": d.corner, "from": d.place})
	match d.piece:
		"WALL":
			o["wall"] = d.wall
		"BOX":
			o["yard" if d.wall == "yard" else "box"] = true
		"BRIDGE":
			o["bridge"] = d.street
		"GATE":
			o["gate"] = d.street
		_:
			o["kind"] = d.piece
	return o


static func _play(p: RaidBPlay) -> Dictionary:
	var o := _some({"bought": p.bought, "crowd": p.crowd, "us": p.units, "round": p.round, "step": p.step}, {"n": p.corner, "e": p.street})
	if p.piece == RaidBPlay.CARD:
		o["out"] = p.out
	elif p.piece != "":
		o.merge({"piece": p.piece, "who": p.who, "lost": p.lost, "out": p.out})
	if RaidBState.TRAPS.has(p.piece):
		o.merge({"door": p.door, "next": p.next})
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


## What the board draws, numbers with a point as thousandths; the known combos belong to the campaign, and what would be in hand
## after a post (test_raid_last_hand) is ours alone.
static func board(o: Dictionary) -> Dictionary:
	o.erase("known")
	o.erase("would")
	return plain(_fine(o))


static func _fine(v: Variant) -> Variant:
	if v is Dictionary:
		var o := {}
		for k: Variant in v:
			o[k] = _fine(v[k])
		return o
	if v is Array:
		return (v as Array).map(_fine)
	return "x%d" % roundi(v * 1000.0) if v is float and v != roundf(v) else v


## The words of an act: [line, news, spared, bought], or null.
static func report(r: RaidBReport) -> Variant:
	return null if r == null else plain([r.line, r.news, r.spared, r.bought])


## What talents did: [which, whose, the words, step, corner, street], or null.
static func worked(list: Array[RaidBWorked]) -> Variant:
	return null if list.is_empty() else plain(list.map(func(w: RaidBWorked) -> Array: return [w.id, w.who, w.text, w.step, w.corner, w.street]))


## What RUN stops for: [what, where, the words]; a combo's words belong to the report.
static func stops(list: Array[RaidBStop]) -> Array:
	var out := []
	for w in list:
		var x := {}
		if w.use != null:
			x[["trap", "feature", "yard"][w.use.what]] = w.use.number
		elif w.corner >= 0:
			x["trap"] = w.corner
		else:
			x["street"] = w.street
		out.append([RaidBStop.What.find_key(w.what), x, w.text])
	return plain(out)
