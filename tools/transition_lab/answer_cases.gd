class_name AnswerCases
extends RefCounted
## Lab: the runs whose end is shown, as the city stood before and as it stands after, with the browser rules' numbers.
## won = ROOK takes PISTON GARAGE, tier 1. lost = ROOK is lost there. raid = FLINT takes COIL STATION, tier 3: a power of the boss,
## something to choose, a recruit, and Heat crosses 75. all = the same without a raid. none = a visit.

const ONYX := {"sign": "ONYX", "cls": "HACKER", "site": 0}
const LATE: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 13]
const EARLY: Array[int] = [1, 2, 3, 4, 5, 8]

## The run's place and person (its place in the crew); lost: they did not come back.
var site := 0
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
			c._run(6, 2, EARLY, [6, 7, 11], 14, 21, [7, 11, 9] if key == "won" else [6, 7, 11], key == "lost")
		"raid":
			c._run(10, 3, LATE, [17, 16, 12, 10], 68, 78, [17, 16, 12], false)
			c.now.raid_due = true
			c._late()
		"all":
			c._run(10, 3, LATE, [17, 16, 12, 10], 53, 63, [17, 16, 12, 24], false)
			c._late()
		"none":
			c._run(0, 0, EARLY, [6, 7, 11], 21, 21, [6, 7, 11], false)
	return c


func _run(p_site: int, p_runner: int, ours: Array[int], free: Array, heat: int, to: int, then: Array, p_lost: bool) -> void:
	site = p_site
	runner = p_runner
	lost = p_lost
	campaign.crew[2]["cls"] = "GUNNER"
	campaign.crew[0]["cls"] = "SAPPER"
	if 9 in ours:
		campaign.crew[2]["site"] = 9
	campaign.ours = ours.duplicate()
	campaign.free.assign(free)
	campaign.heat = heat
	campaign.crew[runner]["lost"] = lost
	before = campaign.model()
	_note(was)
	campaign.free.assign(then)
	campaign.heat = to
	if site != 0 and not lost:
		campaign.ours.append(site)
		campaign.crew[runner]["site"] = site
		now.levels.append(StringName(campaign.crew[runner]["sign"]))
	after = campaign.model()
	_note(now)


## The bar of light of the boss's power `power`: the first stands highest.
static func _bar(power: int) -> int:
	return CityViewTower.BARS - 1 - power


## What a tier 3 win gives besides.
func _late() -> void:
	after.crew.append(ONYX.duplicate())
	now.crew.append(&"ONYX")
	now.powers_lost.append(0)
	now.choices = 1
	after.powers[_bar(now.powers_lost[0])] = false
	for id: int in [16, 24, 10]:
		for m: CityViewModel in [before, after]:
			if m.free.has(id):
				m.free[id]["tier"] = 3
	for m: CityViewModel in [before, after]:
		m.near.append_array([9, 10, 16, 17] + ([24] if m == after else []))


func _note(s: CityShown) -> void:
	for id in campaign.ours:
		s.ours.append(StringName(str(id)))
	for id in campaign.free:
		s.free.append(StringName(str(id)))
	for p in campaign.crew:
		if not p.get("lost", false):
			s.crew.append(StringName(p["sign"]))
			if int(p["site"]) != 0:
				s.locked[StringName(p["sign"])] = StringName(str(p["site"]))
	s.heat = campaign.heat
