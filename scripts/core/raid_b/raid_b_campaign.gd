class_name RaidBCampaign
extends RefCounted
## The campaign as it is played (`BCampaignState`), told to the raid: how it stands now, as `RaidBNext` needs it (`stand`), and what
## a finished raid did to it (`take`). What only the raids know (what still stands in the streets, whom they came for, how many there were) comes from the stand
## that the raid before left.

const CLAIMED := "claimed"
## Lost to them again.
const TAKEN := "taken"
## Share of our HQ's health that is all of it.
const WHOLE := 100

## Where a site of the campaign lies: `func(site_id: String) -> int`, the number of its district. Two sites can share one.
var district_of: Callable


func _init(where: Callable) -> void:
	district_of = where


## How campaign `c` stands. `kept`: as the last raid left it (`RaidBAftermath.stand`), null before the first one. Neither is changed.
func stand(c: BCampaignState, kept: RaidBStand = null) -> RaidBStand:
	var s := kept.copy() if kept != null else RaidBStand.new()
	s.campaign_seed = c.seed
	s.held = held(c, s.held)
	var ours := s.held
	s.open = PackedInt32Array(Array(s.open).filter(func(d: int) -> bool: return not ours.has(d)))
	s.hq = share(c.hq_hp, c.hq_max)
	s.crew = []
	s.talents = {}
	s.locks = {}
	s.pack = false
	for o in c.crew:
		if o.id in c.bench:
			continue
		s.crew.append(RaidBPerson.new(o.cs, o.cls))
		s.talents[o.cs] = o.tal.duplicate()
		s.pack = s.pack or o.tal.has(StreetSession.PACK_RAT)
		var at := c.station_of(o.id)
		if at != BCampaignState.HQ and ours.has(int(district_of.call(at))):
			s.locks[o.cs] = int(district_of.call(at))
	s.scorched = c.doc_on(BCellDoctrine.PID_SCORCHED)
	s.early = c.doc_on(BCellDoctrine.PID_EARLY_WARNING)
	return s


## The kind of raid that is due in the campaign of `gs` now, or -1: the one of the oldest Heat mark crossed; with none, after a fight lost against the boss,
## `last_kind`, which comes for our HQ. The same order as `BCampaignSession.maybe_raid`. Whether it can begin right now, the campaign says there.
func kind_due(gs: BCampaignSession, last_kind: int) -> int:
	var c := gs.c
	if c.screen == BCampaignState.SCREEN_END:
		return -1
	if not c.raid_q.is_empty():
		return gs.raid.thr_list().find(c.raid_q[0])
	return last_kind if bool(c.boss_retry.get("pend", false)) else -1


## The districts that are ours: one of its sites at least is claimed and none was lost again. In the order they came; those of `before` stay first.
func held(c: BCampaignState, before: PackedInt32Array = []) -> PackedInt32Array:
	var since: Dictionary[int, int] = {}
	var gone: Dictionary[int, bool] = {}
	for site: Dictionary in c.sites:
		if String(site["id"]) == BCampaignState.HQ:
			continue
		var d := int(district_of.call(String(site["id"])))
		if String(site["state"]) == CLAIMED:
			since[d] = mini(since.get(d, int(site["claimedAt"])), int(site["claimedAt"]))
		elif String(site["state"]) == TAKEN:
			gone[d] = true
	var out := PackedInt32Array()
	for d in before:
		if since.has(d) and not gone.has(d):
			out.append(d)
	var fresh: Array[int] = []
	for d in since:
		if not gone.has(d) and not out.has(d):
			fresh.append(d)
	fresh.sort_custom(func(a: int, b: int) -> bool: return since[a] < since[b] or since[a] == since[b] and a < b)
	out.append_array(PackedInt32Array(fresh))
	return out


## `hp` of `most` in hundredths; what is left of our HQ is never told as nothing.
static func share(hp: int, most: int) -> int:
	return ceili(clampi(hp, 0, most) * float(WHOLE) / maxi(1, most))


## The campaign of `gs` after a raid that found it as `before` and left it as `after`: ground, people, credits, our HQ, and the end when that is lost or
## nobody is left. What only the raids know is kept in `BCampaignState.raid_b`. Heat stays: a raid of this kind moves none.
func take(gs: BCampaignSession, before: RaidBStand, after: RaidBAftermath) -> void:
	var c := gs.c
	for site: Dictionary in c.sites:
		if String(site["id"]) != BCampaignState.HQ and String(site["state"]) == CLAIMED and after.lost.has(int(district_of.call(String(site["id"])))):
			gs.raid._take(site, false)
	for sign in after.people:
		_lose(gs, sign)
	c.credits += after.credits
	var most := maxi(1, c.hq_max)
	if after.is_over():
		c.hq_hp = 0
	else:
		c.hq_hp = clampi(c.hq_hp + roundi((after.stand.hq - before.hq) * most / float(WHOLE)), 1, most)
	gs.raid.stn_after_raid()
	c.raid_b = after.stand.copy()
	if after.is_over() or c.crew.is_empty():
		c.result = "lost"
		c.end_kind = "hq" if after.is_over() else "cell"
		c.screen = BCampaignState.SCREEN_END


## Whoever has this call sign is gone, as after a lost run: their weapons stay with us, their class can come again.
func _lose(gs: BCampaignSession, sign: String) -> void:
	var c := gs.c
	for o in c.crew:
		if o.cs != sign:
			continue
		StreetSession.stash_locker(c, gs.K, gs.RK, o)
		c.crew.erase(o)
		c.bench.erase(o.id)
		if c.ops.has(o.cls):
			c.ops.remove_at(c.ops.find(o.cls))
		c.lost_ops.append(sign)
		return
