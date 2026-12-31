class_name RaidBCampaign
extends RefCounted
## The campaign as it is played (`BCampaignState`), told to the raid: how it stands now, as `RaidBNext` needs it. It reads the campaign and changes
## nothing of it. What only the raids know (what still stands in the streets, whom they came for, how many there were) comes from the stand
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
