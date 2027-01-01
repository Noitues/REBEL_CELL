class_name RaidBCrew
extends RefCounted
## Who is where, and what that brings: the packs, the sites with somebody there, what every planning adds. Posts can
## change until the first piece is placed. Every move returns "" when it is done, or why not.

const NOT_NOW := "Not now."
const Phase := RaidBState.Phase


## Puts together what the raid begins with, from who is where. Done again whenever a post changes, before anything is placed. `told`: as the player is told
## it while posts still change (`in_hand`).
static func outfit(s: RaidBState, told: bool = false) -> void:
	RaidBTalents.settle(s)
	s.kit = {}
	for k in RaidBState.TRAPS:
		s.kit[k] = 0
	s.hand_blocks = 0
	s.hand_traps = 0
	s.skill = ""
	s.sites = staffed_sites(s)
	var last := s.is_last()
	if last:
		s.own = []
		s.bricks = []
		for i in s.goals.size() + 1:
			s.own.append(_none())
			s.bricks.append(0)
		s.brick_at = {}
		s.mended = []
	s.bag = []
	for q in s.crew:
		var i := place_of(s, q) if last else 0
		# somebody away at a post of their own brings nothing, once posts are settled
		if i < 0 and (s.phase != Phase.CREW or told and s.at.has(q.sign)):
			continue
		for k in q.traps:
			_add(s, k, q.sign, i if last else -1)
		s.hand_blocks += q.roadblocks
	_add_spares(s)
	s.drops = 1 + (s.rules.lift_drops if s.has_upgrade("LIFT") else 0)
	s.yard = s.rules.freight * int(s.sites.get("FREIGHT", 0))
	s.radio = 0
	s.spare_blocks = 0
	s.spare_traps = {}
	s.hired = []
	supply(s)
	for k in s.order.bought_traps:
		s.kit[k] += 1
		s.hand_traps += 1
		s.spare_traps[k] = int(s.spare_traps.get(k, 0)) + 1
	s.spare_blocks = s.order.bought_blocks
	s.hand_blocks += s.spare_blocks
	if last:
		for q in s.crew:
			var i := place_of(s, q)
			if i >= 0 and q.kind == "HACKER":
				_add(s, "ORDERS", q.sign, i)
		return
	var holder := s.person(s.who)
	if holder != null:
		s.skill = holder.kind
		if holder.kind == "SAPPER":
			s.hand_blocks += s.rules.holder_blocks
		if holder.kind == "HACKER":
			_add(s, "ORDERS", holder.sign, -1)


## How many pieces are in hand, as the player is told: {roadblocks, traps: {kind: how many}}. While posts still change, whoever has gone to a post away from
## the places they come for brings nothing any more, as it will be once posts are settled; who has no post yet may still bring all they have.
static func in_hand(s: RaidBState) -> Dictionary:
	if s.phase == Phase.CREW and s.is_last():
		s = s.copy()
		outfit(s, true)
	return {"roadblocks": RaidBPlacing.left(s), "traps": s.kit.duplicate()}


## What every planning brings on top of what is still in hand.
static func supply(s: RaidBState) -> void:
	var r := s.rules
	# what was bought does not count towards what may be held
	s.spare_blocks = mini(s.spare_blocks, s.hand_blocks)
	var had := s.hand_blocks - s.spare_blocks
	var more := r.garage * int(s.sites.get("GARAGE", 0)) + (r.minute_more if s.has_upgrade("MINUTE") else 0)
	s.hand_blocks = s.spare_blocks + maxi(had, mini(r.roadblocks_held + more, had + r.roadblocks + more + (r.holder_blocks if s.skill == "SAPPER" else 0)))
	if s.is_last():
		s.gunned = []
		var bricks := s.bricks.duplicate()
		for q in s.crew:
			var i := _post_number(s, s.at.get(q.sign, RaidBMap.NONE))
			if q.kind == "SAPPER" and i >= 0 and i < bricks.size():
				bricks[i] += r.holder_blocks
		s.bricks = bricks
	s.radio += r.radio * int(s.sites.get("RADIO", 0))
	s.market = r.market * int(s.sites.get("MARKET", 0))
	var gates: Array[RaidBGate] = []
	for g in s.gates:
		gates.append(RaidBGate.new(g.streets, g.open, r.gate_opens, r.gate_shuts))
	s.gates = gates
	s.placed_blocks = []
	s.placed_traps = []
	if s.sites.has("HARBOR"):
		s.used = PackedInt32Array(Array(s.used).filter(func(i: int) -> bool: return s.map.kinds[s.map.spans[i]] != RaidBoardCity.Kind.BRIDGE))
	s.twins = r.at_rank(r.twins, s.rank("DOUBLE")) if s.has_upgrade("DOUBLE") else 0
	s.moved = 0
	s.live_block = false
	s.live_trap = false
	s.live_hand = 0
	s.live_refit = false
	s.undo = []


## The kinds of trap the crew brings, in their order.
static func kinds(s: RaidBState) -> Array[String]:
	return RaidBState.TRAPS.filter(func(k: String) -> bool:
		return s.crew.any(func(q: RaidBPerson) -> bool: return s.rules.class_of(q.kind).brings.has(k)))


## The sites with somebody there now: {kind: how many}. One that has fallen brings nothing.
static func staffed_sites(s: RaidBState) -> Dictionary[String, int]:
	var out: Dictionary[String, int] = {}
	for p in s.posts:
		if p.kind.is_empty() or s.posted(p.district).is_empty() or _fallen(s, p.district):
			continue
		out[p.kind] = mini(s.rules.site_most, int(out.get(p.kind, 0)) + 1)
	return out


## The last raid: the place somebody is at now: 0 and 1 the sites, 2 our HQ; -1 when away at a post off this map. The people of a fallen site are at our HQ.
static func place_of(s: RaidBState, q: RaidBPerson) -> int:
	var i := _post_number(s, s.at.get(q.sign, RaidBMap.NONE))
	if i < 0 or i > s.goals.size():
		return -1
	return place_now(s, i)


## What place `i` of the last raid counts as now: the people of a fallen site are at our HQ.
static func place_now(s: RaidBState, i: int) -> int:
	return s.goals.size() if i < s.goals.size() and s.goals[i].fell else i


## The place whose streets corner `n` belongs to: the nearest of those that stand. Always 0 in other raids.
static func place_at(s: RaidBState, n: int) -> int:
	var best := s.goals.size()
	var v := s.map.hop(s.map.exit)[n]
	for i in s.goals.size():
		if s.goals[i].fell:
			continue
		var h := s.map.hop(s.goals[i].corner)[n]
		if h < v or h == v and best == s.goals.size():
			v = h
			best = i
	return best


## The places street `e` belongs to: those of its two ends.
static func places_at(s: RaidBState, e: int) -> PackedInt32Array:
	var a := place_at(s, s.map.ends[e].x)
	var b := place_at(s, s.map.ends[e].y)
	return PackedInt32Array([a]) if a == b else PackedInt32Array([a, b])


## The last raid: those of a class whose ability works in the streets of `places` (empty: of any).
static func on_duty(s: RaidBState, kind: String, places: PackedInt32Array = []) -> Array[RaidBPerson]:
	return s.crew.filter(func(q: RaidBPerson) -> bool:
		if q.kind != kind:
			return false
		var i := place_of(s, q)
		return i >= 0 and (places.is_empty() or places.has(i)))


## Whether posts can still change.
static func can_post(s: RaidBState) -> bool:
	if s.crew.is_empty() or _all_locked(s):
		return false
	return s.steps == 0 and (s.phase == Phase.CREW or s.phase == Phase.PLAN and s.round == 0 and s.undo.is_empty())


## Who holds the site under attack, in the last raid our HQ.
static func guard(s: RaidBState, sign: String) -> String:
	if not can_post(s):
		return NOT_NOW
	if s.person(sign) == null:
		return "Choose who holds the site."
	return post(s, s.posts[s.goals.size()].district, sign)


## Posts somebody at district `d`. "": the first one without a post, or, where somebody is, takes that one away. Two change places.
static func post(s: RaidBState, d: int, sign: String) -> String:
	if not can_post(s):
		return NOT_NOW
	var number := _post_number(s, d)
	if number < 0:
		return "No site of yours."
	var one := s.posted(d)
	var was := one
	# our HQ takes more than one, once every place they want has somebody
	if s.is_last() and number == s.goals.size() and sign != "" and one != sign and s.crew.size() > s.goals.size() + 1 and _wanted(s, s.at).is_empty():
		was = ""
	if sign != "" and s.person(sign) == null:
		return "Nobody of that name."
	if sign != "" and s.locks.get(sign, d) != d:
		return bound(s, sign)
	if _is_locked(s, d) and sign != one:
		return "%s holds this post until the raid is over." % one
	var at := s.at.duplicate()
	if sign.is_empty():
		if was != "":
			at.erase(was)
			s.at = at
			s.who = s.posted(s.posts[s.goals.size()].district)
			s.phase = Phase.CREW
			outfit(s)
			return ""
		var free := _unposted(s)
		if free.is_empty():
			return "Nobody is free. Click a post to take somebody away from it."
		sign = free[0].sign
	var from: int = at.get(sign, RaidBMap.NONE)
	if was != "" and was != sign:
		if from == RaidBMap.NONE:
			at.erase(was)
		else:
			at[was] = from
	at[sign] = d
	if s.is_last() and _too_early(s, at):
		return "First somebody for each place they come for."
	s.at = at
	return fill(s)


## After every change of a post: whoever is left over is posted by themselves where only one choice is left; the raid can be planned once nobody who could take a post is without one.
static func fill(s: RaidBState) -> String:
	var free := _unposted(s)
	var hq := s.goals.size()
	if s.is_last():
		var open := _wanted(s, s.at)
		if free.size() == 1 and open.size() == 1 and s.crew.size() > hq:
			_put(s, free[0], open[0])
		s.who = s.posted(s.posts[hq].district)
		s.phase = Phase.PLAN if _unposted(s).is_empty() else Phase.CREW
		outfit(s)
		return ""
	s.who = s.posted(s.posts[0].district)
	var open := _open_posts(s)
	if s.who != "" and free.size() >= open.size():
		for i in open.size():
			_put(s, free[i], open[i])
	var ready := (s.who != "" or _all_locked(s)) and (_unposted(s).is_empty() or _open_posts(s).is_empty())
	s.phase = Phase.PLAN if ready else Phase.CREW
	outfit(s)
	return ""


## The traps of place `i` of the last raid that are not laid yet: {kind: how many}.
static func unlaid(s: RaidBState, i: int) -> Dictionary[String, int]:
	var out: Dictionary[String, int] = {}
	for k in RaidBState.TRAPS:
		if s.own[i][k]:
			out[k] = s.own[i][k]
	return out


## Place `i` has fallen: what its site gave is gone, and the traps its operative had not laid.
static func lose_place(s: RaidBState, i: int) -> void:
	var r := s.rules
	var was := s.sites
	s.sites = staffed_sites(s)
	var now := s.sites
	if int(was.get("FREIGHT", 0)) > int(now.get("FREIGHT", 0)):
		s.yard = mini(s.yard, r.freight * int(now.get("FREIGHT", 0)))
	if int(was.get("MARKET", 0)) > int(now.get("MARKET", 0)):
		s.market = mini(s.market, r.market * int(now.get("MARKET", 0)))
	if int(was.get("RADIO", 0)) > int(now.get("RADIO", 0)):
		s.radio = mini(s.radio, r.radio * int(now["RADIO"]) * (s.round + 1)) if now.has("RADIO") else 0
	var lost := unlaid(s, i)
	if lost.is_empty():
		return
	for k in lost:
		s.kit[k] -= lost[k]
		s.hand_traps -= lost[k]
	var own := s.own.duplicate()
	own[i] = _none()
	s.own = own
	s.bag = s.bag.filter(func(p: RaidBPiece) -> bool: return p.place != i)


## The traps upgrades add: nobody's.
static func _add_spares(s: RaidBState) -> void:
	var r := s.rules
	var have := kinds(s)
	var more: Array = []
	for family in r.family_gives:
		if not s.has_upgrade(family):
			continue
		var gives := Array(r.family_gives[family])
		var ours := gives.filter(func(k: String) -> bool: return have.has(k))
		more.append(gives[0] if ours.is_empty() else ours[0])
	if s.has_upgrade("MINUTE"):
		var l: Array = have if not have.is_empty() else ["JAM"]
		more.append_array(RaidBDice.new(s.order.seed_number * 47 + 5).deal(l + l + l, r.at_rank(r.minute_traps, s.rank("MINUTE"))))
	for k: String in more:
		s.kit[k] += 1
		s.hand_traps += 1


static func _add(s: RaidBState, kind: String, sign: String, place: int) -> void:
	s.kit[kind] += 1
	s.hand_traps += 1
	s.bag.append(RaidBPiece.new(kind, sign, place))
	if place >= 0:
		s.own[place][kind] += 1


static func _none() -> Dictionary[String, int]:
	var out: Dictionary[String, int] = {}
	for k in RaidBState.TRAPS:
		out[k] = 0
	return out


static func _put(s: RaidBState, q: RaidBPerson, p: RaidBPost) -> void:
	s.at = s.at.duplicate()
	s.at[q.sign] = p.district


static func _post_number(s: RaidBState, d: int) -> int:
	for i in s.posts.size():
		if s.posts[i].district == d:
			return i
	return -1


static func _fallen(s: RaidBState, d: int) -> bool:
	for g in s.goals:
		if g.district == d and g.fell:
			return true
	return false


static func _unposted(s: RaidBState) -> Array[RaidBPerson]:
	return s.crew.filter(func(q: RaidBPerson) -> bool: return not s.at.has(q.sign))


static func _open_posts(s: RaidBState) -> Array[RaidBPost]:
	return s.posts.filter(func(p: RaidBPost) -> bool: return s.posted(p.district).is_empty())


## The places they come for that have nobody in `at`.
static func _wanted(s: RaidBState, at: Dictionary[String, int]) -> Array[RaidBPost]:
	var taken := at.values()
	return s.posts.filter(func(p: RaidBPost) -> bool: return p.must and not taken.has(p.district))


## Somebody would be at a post of their own, or two at one place, while a place they come for has nobody.
static func _too_early(s: RaidBState, at: Dictionary[String, int]) -> bool:
	if _wanted(s, at).is_empty():
		return false
	var there: Array[int] = []
	var placed := 0
	for sign in at:
		if s.locks.has(sign):
			continue
		placed += 1
		var i := _post_number(s, at[sign])
		if s.posts[i].must and not there.has(at[sign]):
			there.append(at[sign])
	return placed > there.size()


## Why `sign` can go to no other post in this raid; "" when they can.
static func bound(s: RaidBState, sign: String) -> String:
	return "%s stays at the %s until this raid is over." % [sign, RaidBNames.site(s.rules, s.order.world, s.locks[sign])] if s.locks.has(sign) else ""


static func _is_locked(s: RaidBState, d: int) -> bool:
	return s.locks.values().has(d)


static func _all_locked(s: RaidBState) -> bool:
	for q in s.crew:
		if not s.locks.has(q.sign):
			return false
	return true

