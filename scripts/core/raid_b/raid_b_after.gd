class_name RaidBAfter
extends RefCounted
## Takes a finished raid into the campaign (RAID_RULES.md 9 and 10; `closeRaid` of `tools/proto_web/joined2/raid_rules.js`
## and `HOOK.next` of `joined.js`). The site they came for is lost with everything that stands there; burned clean, its
## blocks lie open, else they are the corp's. What stands on ground we keep is there next time.


## The campaign after raid `s`, which was made from `s.order`. `is_extra`: this raid came on top of those the Heat bar draws.
static func close(next: RaidBNext, data: RaidBAfterData, stand: RaidBStand, s: RaidBState, is_extra: bool = false) -> RaidBAftermath:
	var out := RaidBAftermath.new()
	var then := stand.copy()
	var w := s.order.world
	out.stand = then
	out.result = s.result
	out.site = s.order.streets.target
	then.lasting = s.order.lasting.duplicate(true)
	then.hq = maxi(0, then.hq - s.result.cost)
	if then.hq > 0:
		then.hq = mini(data.whole, then.hq + s.result.back)
	_lose_ground(out, w, s)
	var hold := next.ground.hold(w, then.held, then.open)
	var had := then.lasting.size()
	then.lasting = RaidBBuild.left_on(then, hold)
	out.works = had - then.lasting.size()
	_leave_pieces(then, hold, s)
	_lose_people(out, s)
	then.burned = s.cards_burned.duplicate()
	for e in s.wrecks:
		out.wrecks.append(s.map.city_street[e])
	out.best = best_of(data, s)
	then.raids += 1
	if s.order.raid == next.rules.last_kind:
		then.late += 1
	elif is_extra:
		then.extra += 1
	out.credits = s.haggled
	then.locks = {}
	then.bag_blocks = 0
	then.bag_traps = PackedStringArray()
	if then.hq > 0:
		then.wanted = next.aim(w, then)
	return out


## Counts the plays that would leave a work of one of these `kinds`: a raid that was played again (`RaidBInput.replay`) left that for later.
static func count(data: RaidBAfterData, s: RaidBState, kinds: Array[String]) -> void:
	for p in s.plays:
		if p.piece in data.leaves and kinds.has(_kind(data, p)):
			RaidBPlaying.count_later(s.rules, p)


static func _kind(data: RaidBAfterData, p: RaidBPlay) -> String:
	return data.leaves_door if p.piece == "JAM" and p.door else data.leaves[p.piece]


## The plays of a raid that cost them something, best first.
static func best_of(data: RaidBAfterData, s: RaidBState) -> Array[RaidBOffer]:
	var out: Array[RaidBOffer] = []
	for p in s.plays:
		if not p.piece in data.leaves or p.lost < data.play_least and p.out == 0:
			continue
		var o := RaidBOffer.new()
		o.play = p
		o.kind = _kind(data, p)
		o.score = p.lost + data.play_out * p.out
		o.number = out.size()
		o.title = ("%s and " % _piece(data, s.rules, p.helper, p.helper_who) if p.helper != "" else "") + _piece(data, s.rules, p.piece, p.who)
		o.story = _story(o)
		if p.corner >= 0:
			o.corner = s.map.city_corner[p.corner]
			o.next = s.map.city_street[p.next] if p.next >= 0 else -1
		else:
			o.street = s.map.city_street[p.street]
		out.append(o)
	out.sort_custom(func(a: RaidBOffer, b: RaidBOffer) -> bool: return a.score > b.score or a.score == b.score and a.number < b.number)
	return out


## The site they came for, and in the last raid every one that fell. What they came for they have come for once.
static func _lose_ground(out: RaidBAftermath, w: RaidBWorld, s: RaidBState) -> void:
	var then := out.stand
	var fell := PackedInt32Array()
	for g in s.goals:
		if g.fell > 0:
			fell.append(g.district)
	then.hit.append(out.site)
	then.hit.append_array(fell)
	for d in fell if s.is_last() else PackedInt32Array([out.site]):
		if d == w.home:
			continue
		if then.held.has(d):
			then.held.remove_at(then.held.find(d))
			out.lost.append(d)
		if (s.result.clean or then.scorched) and not then.open.has(d):
			then.open.append(d)


## Roadblocks and traps nobody used, on ground we keep: those in the streets of this raid, and older ones elsewhere. What was bought for the raid is gone.
static func _leave_pieces(then: RaidBStand, hold: RaidBHold, s: RaidBState) -> void:
	var m := s.map
	var blocks := PackedInt32Array()
	for e in then.standing_blocks:
		if not m.city_street.has(e):
			blocks.append(e)
	for e in s.blocks:
		if not m.steel[e] and not s.hired.has(e):
			blocks.append(m.city_street[e])
	then.standing_blocks = PackedInt32Array(Array(blocks).filter(func(e: int) -> bool: return hold.streets[e] == RaidBHold.YOURS))
	var traps: Array[RaidBTrap] = then.standing_traps.filter(func(t: RaidBTrap) -> bool: return not m.city_corner.has(t.corner))
	for t in s.traps:
		if t.sprung or t.bought:
			continue
		var lies := RaidBTrap.new()
		lies.corner = m.city_corner[t.corner]
		lies.kind = t.kind
		lies.twin = t.twin
		lies.who = t.who
		traps.append(lies)
	then.standing_traps = traps.filter(func(t: RaidBTrap) -> bool: return hold.mine(t.corner))


## The newest rank of an upgrade; whoever held the site and was caught; whoever stayed behind.
static func _lose_people(out: RaidBAftermath, s: RaidBState) -> void:
	var then := out.stand
	if s.result.drop and not then.upgrades.is_empty():
		out.upgrade = then.upgrades[-1]
		out.rank = then.upgrades.count(out.upgrade)
		then.upgrades.remove_at(then.upgrades.size() - 1)
	for q in then.crew:
		if s.result.gone and q.sign == s.who or s.stayed.any(func(x: RaidBLeft) -> bool: return x.sign == q.sign):
			out.people.append(q.sign)
	then.crew = then.crew.filter(func(q: RaidBPerson) -> bool: return not out.people.has(q.sign))


static func _piece(data: RaidBAfterData, rules: RaidBData, piece: String, who: String) -> String:
	if not rules.trap_titles.has(piece):
		return data.piece_titles[piece]
	return ("%s's " % who if who != "" else "") + rules.trap_titles[piece]


## Round 2: ONYX's FOAM and a container, 4 units out, 3 units lose 61 steps between them.
static func _story(o: RaidBOffer) -> String:
	var p := o.play
	var parts := PackedStringArray([o.title])
	if p.out:
		parts.append(RaidBNames.people(p.out) + " out")
	if p.lost:
		parts.append("%s %s %s%s" % [RaidBNames.people(p.units), "lose" if p.units > 1 else "loses", RaidBNames.steps(p.lost), " between them" if p.units > 1 else ""])
	return "Round %d: %s." % [p.round + 1, ", ".join(parts)]
