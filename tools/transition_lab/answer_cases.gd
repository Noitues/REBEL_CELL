class_name AnswerCases
extends CityTurn
## Lab: the runs whose end is shown, as the city stood before and as it stands after, with the browser rules' numbers.
## won = ROOK takes PISTON GARAGE, tier 2. lost = ROOK is lost there. raid = FLINT takes COIL STATION, tier 3: a power of the boss,
## something to choose, a recruit, and Heat crosses 75. all = the same without a raid. lamps = ROOK takes RAVEN MAST and new ground
## opens. none = a visit. tier2 = the same with the tier told (G3). hq = FLINT takes the third tier 2 place: tier 3 opens and their HQ.
## port = the same as the port's campaign tells it: nobody is locked, the level can go to anybody, the boss's abilities have its names.

const ONYX := {"sign": "ONYX", "cls": "HACKER", "site": CityViewModel.NOWHERE}
const LATE: Array[int] = [0, 1, 2, 3, 4, 6, 8, 11, 12]
const EARLY: Array[int] = [0, 2, 3, 8, 11, 12]
const FIRST: Array[int] = [0, 2, 3, 8, 12]

var campaign := CityLabCampaign.new()
var _due := false


static func named(key: String) -> AnswerCases:
	var c := AnswerCases.new()
	match key:
		"won", "lost":
			c._run(4, 2, EARLY, [1, 4, 6], 14, 22, [1, 6] if key == "won" else [1, 4, 6], key == "lost")
		"lamps":
			c._run(11, 2, FIRST, [11], 7, 14, [1, 4, 6], false)
		"raid":
			c._due = true
			c._run(7, 3, LATE, [5, 7, 9, 10, 13, CityViewModel.THEIRS], 68, 78, [5, 9, 10, 13, CityViewModel.THEIRS], false)
			c._late()
		"all":
			c._run(7, 3, LATE, [5, 7, 9, 10, 13, CityViewModel.THEIRS], 53, 63, [5, 9, 10, 13, CityViewModel.THEIRS], false)
			c._late()
		"tier2":
			c._run(11, 2, FIRST, [11], 7, 14, [1, 4, 6], false, 2)
		"hq":
			c._run(4, 3, [0, 1, 2, 3, 6, 8, 11, 12] as Array[int], [4], 28, 36, [5, 7, 9, 10, 13, CityViewModel.THEIRS], false, 3)
		"port":
			c._run(4, 3, [0, 1, 2, 3, 6, 8, 11, 12] as Array[int], [4], 28, 36, [5, 7, 9, 10, 13, CityViewModel.THEIRS], false, 3)
			c._port()
		"none":
			c._run(CityViewModel.NOWHERE, 0, EARLY, [1, 4, 6], 21, 21, [1, 4, 6], false)
	return c


func _run(p_site: int, p_runner: int, ours: Array[int], free: Array, heat: int, to: int, then: Array, p_lost: bool, opens: int = 0, p_caught: bool = false) -> void:
	site = p_site
	runner = p_runner
	lost = p_lost
	caught = p_caught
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
	campaign.ours = ours.duplicate()
	campaign.free.assign(free)
	campaign.heat = heat
	campaign.crew[runner]["lost"] = lost
	before = campaign.model()
	before.tier = maxi(opens - 1, 0)
	campaign.free.assign(then)
	campaign.heat = to
	campaign.raid_due = _due
	if 1 in then:
		campaign.tier_open = maxi(campaign.tier_open, 2)
	campaign.tier_open = maxi(campaign.tier_open, opens)
	if won():
		campaign.ours.append(site)
		campaign.crew[runner]["site"] = site
		campaign.crew[runner]["level"] = true
	after = campaign.model()
	after.tier = opens


## What a tier 3 win gives besides.
func _late() -> void:
	after.crew.append(ONYX.duplicate())
	after.choices = 1
	after.powers[campaign.takes[site]] = false


func _port() -> void:
	before.power_names = ["SECOND BARRIER", "LONG SEALS", "REGROWTH", "FAST MENDING", "DEFUSING BARRIER"]
	after.power_names = before.power_names
	for m: CityViewModel in [before, after]:
		for i in m.crew.size():
			if i != runner:
				m.crew[i]["site"] = CityViewModel.NOWHERE
			m.crew[i]["level"] = m == after
	after.crew[runner]["asked"] = true


## Opens the city in `view` as it stood before the run, ready to tell it.
func open_in(view: AnswerView) -> void:
	view.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, before)
	view.answer(self)
