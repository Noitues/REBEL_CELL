class_name RaidBCampaign
extends RefCounted
## The campaign as it is played (`BCampaignState`), told to the raid: how it stands now, as `RaidBNext` needs it (`stand`), and what
## a finished raid did to it (`take`). What only the raids know (what still stands in the streets, whom they came for, how many there were) comes from the stand
## that the raid before left.

## Chain of sites -> for each tier [district, which stretch of its street].
const PLACES := "res://content/city/port_places.json"
const NOWHERE := -1
const CLAIMED := "claimed"
## Lost to them again.
const TAKEN := "taken"
## Share of our HQ's health that is all of it.
const WHOLE := 100

## Where a site of the campaign lies: `func(site_id: String) -> int`, the number of its district. Two sites can share one.
var district_of: Callable


func _init(where: Callable) -> void:
	district_of = where


## With the places the campaign's sites have in the one city.
static func in_the_city() -> RaidBCampaign:
	var chains: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PLACES))
	return RaidBCampaign.new(func(id: String) -> int:
		var chain: Array = chains.get(id.left(1), [])
		var tier := id.substr(1).to_int()
		return int(chain[tier - 1][0]) if tier >= 1 and tier <= chain.size() else NOWHERE)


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
		s.talents[o.cs] = talents_of(o) if c.raids_now else o.tal.duplicate()
		s.pack = s.pack or o.tal.has(StreetSession.PACK_RAT)
		var at := c.station_of(o.id)
		if at != BCampaignState.HQ and ours.has(int(district_of.call(at))):
			s.locks[o.cs] = int(district_of.call(at))
	s.scorched = c.doc_on(BCellDoctrine.PID_SCORCHED)
	s.early = c.doc_on(BCellDoctrine.PID_EARLY_WARNING)
	s.as_before = not c.raids_now
	return s


## The talents of `o` that a raid asks for: the signature they were drafted with, which only their wheel knows, and what they took since.
static func talents_of(o: BOperativeState) -> PackedStringArray:
	var out := o.tal.duplicate()
	var signature := String(o.wheel.get("core", ""))
	if signature != "" and not out.has(signature):
		out.insert(0, signature)
	return out


## The raid that waits for the player in the campaign of `gs`, or null. The campaign has called it already (`BCampaignRaid.begin_raid`): the one of a Heat
## mark, or after a fight lost against the boss the last kind, which comes for our HQ.
func waiting(gs: BCampaignSession, last_kind: int) -> RaidBWaiting:
	if gs.c.screen != BCampaignState.SCREEN_BRIEF or gs.c.rctx.is_empty():
		return null
	var kind := gs.raid.thr_list().find(int(gs.c.rctx["thr"]))
	return RaidBWaiting.new(kind, kind == last_kind, stand(gs.c, gs.c.raid_b))


## The raid that comes after the one at hand if nothing else happens: one that is called already, else that of the next Heat mark, else the last kind again.
func following(gs: BCampaignSession, last_kind: int) -> RaidBWaiting:
	var c := gs.c
	var kind := last_kind
	if not c.raid_q.is_empty():
		kind = gs.raid.thr_list().find(c.raid_q[0])
	elif not bool(c.boss_retry.get("pend", false)) and not gs.raid.next_thr().is_empty():
		kind = int(gs.raid.next_thr()["idx"])
	return RaidBWaiting.new(kind, kind == last_kind)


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
	var gone: Array[String] = []
	for site: Dictionary in c.sites:
		if String(site["id"]) != BCampaignState.HQ and String(site["state"]) == CLAIMED and after.lost.has(int(district_of.call(String(site["id"])))):
			gs.raid._take(site, false)
			gone.append(String(site["id"]))
	for sign in after.people:
		_lose(gs, sign)
	c.credits += after.credits
	var most := maxi(1, c.hq_max)
	var hp := c.hq_hp
	if after.is_over():
		c.hq_hp = 0
	else:
		c.hq_hp = clampi(c.hq_hp + roundi((after.stand.hq - before.hq) * most / float(WHOLE)), 1, most)
	gs.raid.stn_after_raid()
	c.raid_b = after.stand.copy()
	_record(gs, after, hp, gone, before.held.has(after.site))
	if after.is_over() or c.crew.is_empty():
		c.result = "lost"
		c.end_kind = "hq" if after.is_over() else "cell"
		c.screen = BCampaignState.SCREEN_END


## The raid in the campaign's list of raids, with what the armory, the end page and the log read of it, and what every raid does to our doctrines.
## `hp`: our HQ before it; `gone`: the sites it took; `for_site`: they came for a site, not for our HQ.
func _record(gs: BCampaignSession, after: RaidBAftermath, hp: int, gone: Array[String], for_site: bool) -> void:
	var c := gs.c
	var grade := grade_of(after)
	var rec := {"dist": c.rctx.get("name", ""), "thr": c.rctx.get("thr", 0), "st": c.rctx.get("st", 1), "purge": c.rctx.get("purge", false), "grade": grade, "heat": c.heat,
		"heatAfter": c.heat, "dh": 0, "hq0": hp, "hqDmg": maxi(0, hp - c.hq_hp), "hqAfter": c.hq_hp, "taken": null if gone.is_empty() else gone[0], "retaken": null,
		"sitesLost": gone, "credNow": c.credits}
	var there: Array = c.crew.filter(func(o: BOperativeState) -> bool: return not c.bench.has(o.id)).map(func(o: BOperativeState) -> int: return o.id)
	rec["cell"] = gs.cell.after_raid(for_site, grade == BCampaignRaid.GRADE_HELD, not gone.is_empty(), {}, there)
	c.raids.append(rec)
	c.done.append({"st": rec["st"], "name": rec["dist"], "grade": grade})


## Held: all evidence burned in time (the site they came for is lost in every raid, so that says nothing). Overrun: our HQ fell. Else they got what they came for.
static func grade_of(after: RaidBAftermath) -> String:
	if after.is_over():
		return BCampaignRaid.GRADE_OVERRUN
	return BCampaignRaid.GRADE_HELD if after.result.clean else BCampaignRaid.GRADE_REACHED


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
