class_name RaidBFate
extends RefCounted
## Evidence: how much there is to burn, and what it means when some of it is left.

const ALL_BURNED := 5


## Evidence at the start.
static func evidence(s: RaidBState) -> int:
	var o := s.order
	var walk := s.rules.per_block * o.streets.outside + o.more
	if s.is_last():
		return s.rules.last_evidence + walk
	return s.rules.evidence[o.raid] + (s.rules.hard_evidence[o.raid] if o.hard else 0) + walk


## The most that may be left for each band, worst band first.
static func bands(s: RaidBState) -> PackedInt32Array:
	var out := PackedInt32Array()
	for b in s.rules.bands:
		out.append(floori(s.start * (1.0 - b) + 1e-6))
	return out


## The band this much left falls in: 0 too little burned, 5 all of it.
static func band(s: RaidBState, left: int) -> int:
	if left <= 0:
		return ALL_BURNED
	var out := 0
	var marks := bands(s)
	for i in marks.size():
		if left <= marks[i]:
			out = i + 1
	return out


## Health our HQ loses with this much left, in percent: straight between the marks of the bar, at least 1.
static func cost(s: RaidBState, left: int) -> int:
	if left <= 0:
		return 0
	var share := s.rules.band_cost
	var marks := PackedInt32Array([s.start])
	marks.append_array(bands(s))
	marks.append(0)
	var n := mini(left, s.start)
	var i := 0
	while i < marks.size() - 2 and n <= marks[i + 1]:
		i += 1
	var wide := marks[i] - marks[i + 1]
	var part := float(share[i + 1])
	if wide > 0:
		part += float((share[i] - share[i + 1]) * (n - marks[i + 1])) / wide
	return maxi(1, ProtoNum.js_round(s.rules.full[s.order.raid] * part / 100.0))


## What happens with this much left.
static func of(s: RaidBState, left: int) -> RaidBResult:
	var r := RaidBResult.new()
	var hard := s.order.hard
	var last := s.order.raid >= s.rules.evidence.size() - 1
	r.left = left
	r.band = band(s, left)
	r.cost = cost(s, left)
	var all := r.band == ALL_BURNED
	if not last:
		r.up = (2 if hard else 1) if all else 1 if hard and r.band == ALL_BURNED - 1 else 0
		r.works = 2 if hard and all else 1
		r.drop = 1 if hard and r.band == 1 and not s.order.upgrades.is_empty() else 0
	r.back = s.rules.clean_back if hard and all else 0
	r.gone = r.band == 0 and hard and (not s.who.is_empty() or (not s.is_last() or s.phase == RaidBState.Phase.CREW) and _somebody_free(s))
	return r


## The same when the one who holds the site stays behind: it burns more, but they are caught, and it pays nothing.
static func of_staying(s: RaidBState, left: int) -> RaidBResult:
	var r := of(s, left)
	r.gone = true
	r.up = 0
	r.works = 1
	r.back = 0
	return r


## What staying behind burns.
static func stay_burns(s: RaidBState) -> int:
	return ceili(s.start * s.rules.stay)


## Whether there is anything to ask when they stand at the site: somebody would get out, and staying would change what is lost.
static func may_stay(s: RaidBState) -> bool:
	if s.who.is_empty() or s.evidence <= 0:
		return false
	if s.is_last():
		return true
	var leave := of(s, s.evidence)
	var remain := of_staying(s, maxi(0, s.evidence - stay_burns(s)))
	if s.order.raid >= s.rules.evidence.size() - 1:
		return s.order.hq <= leave.cost and s.order.hq > remain.cost
	return not leave.gone and not (remain.band == leave.band and remain.cost == leave.cost)


static func _somebody_free(s: RaidBState) -> bool:
	for q in s.crew:
		if not s.locks.has(q.sign):
			return true
	return false
