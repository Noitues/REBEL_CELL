class_name AnswerCases
extends RefCounted
## Lab: the runs whose end is shown, as the city stood before and as it stands after, with the browser rules' numbers.
## won = ROOK takes PISTON GARAGE, tier 2. lost = ROOK is lost there. raid = FLINT takes COIL STATION, tier 3: a power of the boss,
## something to choose, a recruit, and Heat crosses 75. all = the same without a raid. lamps = ROOK takes RAVEN MAST and new ground
## opens. none = a visit. tier2 = the same with the tier told (G3). hq = FLINT takes the third tier 2 place: tier 3 opens and their HQ.

const ONYX := {"sign": "ONYX", "cls": "HACKER", "site": CityViewModel.NOWHERE}
const LATE: Array[int] = [0, 1, 2, 3, 4, 6, 8, 11, 12]
const EARLY: Array[int] = [0, 2, 3, 8, 11, 12]
const FIRST: Array[int] = [0, 2, 3, 8, 12]

## The run's place and person (its place in the crew); lost: they did not come back.
var site := CityViewModel.NOWHERE
var runner := 0
var lost := false
## The city before and after, for the picture and for the news.
var before: CityViewModel
var after: CityViewModel
var was := CityShown.new()
var now := CityShown.new()
var campaign := CityLabCampaign.new()


static func of(key: String) -> AnswerCases:
	var c := AnswerCases.new()
	match key:
		"won", "lost":
			c._run(4, 2, EARLY, [1, 4, 6], 14, 22, [1, 6] if key == "won" else [1, 4, 6], key == "lost")
		"lamps":
			c._run(11, 2, FIRST, [11], 7, 14, [1, 4, 6], false)
		"raid":
			c.now.raid_due = true
			c._run(7, 3, LATE, [5, 7, 9, 10, 13, CityViewModel.THEIRS], 68, 78, [5, 9, 10, 13, CityViewModel.THEIRS], false)
			c._late()
		"all":
			c._run(7, 3, LATE, [5, 7, 9, 10, 13, CityViewModel.THEIRS], 53, 63, [5, 9, 10, 13, CityViewModel.THEIRS], false)
			c._late()
		"tier2":
			c._run(11, 2, FIRST, [11], 7, 14, [1, 4, 6], false, 2)
		"hq":
			c._run(4, 3, [0, 1, 2, 3, 6, 8, 11, 12] as Array[int], [4], 28, 36, [5, 7, 9, 10, 13, CityViewModel.THEIRS], false, 3)
		"none":
			c._run(CityViewModel.NOWHERE, 0, EARLY, [1, 4, 6], 21, 21, [1, 4, 6], false)
	return c


func _run(p_site: int, p_runner: int, ours: Array[int], free: Array, heat: int, to: int, then: Array, p_lost: bool, opens: int = 0) -> void:
	site = p_site
	runner = p_runner
	lost = p_lost
	campaign.crew[2]["cls"] = "GUNNER"
	campaign.crew[0]["cls"] = "SAPPER"
	if 4 in ours:
		campaign.crew[2]["site"] = 4
		campaign.tier_open = 3
	elif 6 in ours:
		campaign.crew[2]["site"] = 6
	elif not 11 in ours:
		campaign.crew[1]["site"] = 12
		campaign.tier_open = 1
	if opens > 0:  # this run opens tier `opens`
		campaign.tier_open = opens - 1
		was.tier = opens - 1
		now.tier = opens
		now.hq_open = CityViewModel.THEIRS in then
	campaign.ours = ours.duplicate()
	campaign.free.assign(free)
	campaign.heat = heat
	campaign.crew[runner]["lost"] = lost
	before = campaign.model()
	_note(was)
	campaign.free.assign(then)
	campaign.heat = to
	campaign.raid_due = now.raid_due
	if 1 in then:
		campaign.tier_open = maxi(campaign.tier_open, 2)
	campaign.tier_open = maxi(campaign.tier_open, opens)
	if site != CityViewModel.NOWHERE and not lost:
		campaign.ours.append(site)
		campaign.crew[runner]["site"] = site
		now.levels.append(StringName(campaign.crew[runner]["sign"]))
	after = campaign.model()
	_note(now)


## What a tier 3 win gives besides.
func _late() -> void:
	after.crew.append(ONYX.duplicate())
	now.crew.append(&"ONYX")
	now.powers_lost.append(campaign.takes[site])
	now.choices = 1
	after.powers[now.powers_lost[0]] = false


func _note(s: CityShown) -> void:
	for id in campaign.ours:
		s.ours.append(StringName(str(id)))
	for id in campaign.free:
		s.free.append(StringName(str(id)))
	for p in campaign.crew:
		if not p.get("lost", false):
			s.crew.append(StringName(p["sign"]))
			if int(p["site"]) != CityViewModel.NOWHERE:
				s.locked[StringName(p["sign"])] = StringName(str(p["site"]))
	s.heat = campaign.heat
