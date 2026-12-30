class_name CityLabCampaign
extends RefCounted
## Lab: a campaign small enough to try the city view by hand, with the browser build's numbers. The game's rules take its place later.

const CITY := "res://tools/raid_board_lab/fixtures/city.json"
const MAP := preload("res://tools/city_view_lab/districts.png")
const LINES: Array[int] = [25, 50, 75, 100]
## Heat of a run by tier; at a place that was lost it is `AGAIN`, and the run is a tier 1 run.
const ADDS := {1: 7, 2: 8, 3: 10}
const AGAIN := 12
const PULL := {1: 16, 2: 24, 3: 32}
const REPAIR := [15, 6]
const RECRUIT := [40, 25]
const HQ_MOST := 60
const NEAR := [2, 3, 4, 5, 6, 7, 8, 9, 11, 13, 15]
const TIERS := {6: 1, 7: 2, 9: 2, 10: 3, 11: 1, 12: 3, 13: 1, 14: 1, 15: 2, 16: 3, 17: 2}
## Which of the boss's powers a tier 3 place takes, as counted on their tower from the foot up.
const TAKES := {10: 2, 16: 3}
const GIVES := {"GARAGE": "ROADBLOCK", "HARBOR": "BOAT", "MARKET": "ROADBLOCK", "POWER": "+1 STEP", "RADIO": "+2 TRAPS", "FREIGHT": "CRANE"} # TR
const FRESH := [["ONYX", "HACKER"], ["MOTH", "GUNNER"], ["JAX", "SAPPER"]]

var sites: Dictionary = {}
var from := 0.0
var to := 0.0
var ours: Array[int] = [1, 2, 3, 4, 5, 8]
var free: Array[int] = [6, 7, 11]
var gone: Array[int] = []
var crew: Array[Dictionary] = [{"sign": "DRIFT", "cls": "GUNNER", "site": 4}, {"sign": "HEX", "cls": "HACKER", "site": 5},
	{"sign": "ROOK", "cls": "SAPPER", "site": CityViewModel.NOWHERE}, {"sign": "FLINT", "cls": "FIXER", "site": CityViewModel.NOWHERE}]
var heat := 14
var money := 60
var hq := 42
var powers: Array[bool] = [true, true, true, true, true]
## The next raid, known before the run: where it sets out and which place it wants.
var start := Vector2(1818, 2121)
var target := 8
var _way: PackedVector2Array = []


func _init() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/city_view_lab/districts.json"))
	from = d["from"]
	to = d["to"]
	for s: Dictionary in d["sites"]:
		sites[int(s["id"])] = {"name": s["name"], "kind": s["kind"], "at": Vector2(s["x"], s["y"]), "gives": GIVES.get(s["kind"], "")}


## The facts as the city view wants them.
func model() -> CityViewModel:
	var m := CityViewModel.new()
	m.sites = sites
	m.ours = ours.duplicate()
	m.gone = gone.duplicate()
	m.near.assign(NEAR)
	m.crew = crew.duplicate(true)
	for p in m.crew:
		if int(p["site"]) != CityViewModel.NOWHERE:
			p["pull_out"] = PULL[_act()]
	m.heat = heat
	m.lines = LINES
	m.money = money
	m.health = ceili(hq * 10.0 / HQ_MOST)
	m.open = 12 in free
	m.powers = powers.duplicate()
	for id in free:
		var tier: int = 1 if id in gone else TIERS.get(id, 1)
		var add: int = _heat_of(id)
		var gives: Array = ["place", "level"] if tier < 2 else ["place", "level", "upgrade"]
		if tier == 3 and TAKES.has(id):
			gives.append("boss")
		m.free[id] = {"tier": tier, "heat": add, "gives": gives, "raid": {"to": target, "way": _route()} if heat + add >= m.next_line() else {}}
		if gives.has("boss"):
			m.free[id]["power"] = TAKES[id]
	m.goods = [{"do": "repair", "price": REPAIR[0], "can": hq < HQ_MOST}, {"do": "recruit", "price": RECRUIT[0], "can": crew.size() < 5}]
	return m


func _heat_of(id: int) -> int:
	return AGAIN if id in gone else int(ADDS[TIERS.get(id, 1)])


func _act() -> int:
	return clampi(heat / 34 + 1, 1, 3)


func buy(kind: String) -> void:
	var cost: Array = REPAIR if kind == "repair" else RECRUIT
	if money < int(cost[0]):
		return
	money -= int(cost[0])
	if kind == "repair":
		hq = mini(hq + int(cost[1]), HQ_MOST)
	else:
		var f: Array = FRESH[crew.size() % FRESH.size()]
		crew.append({"sign": f[0], "cls": f[1], "site": CityViewModel.NOWHERE})


## The run at `site` is won by crew member `i`.
func win(site: int, i: int) -> void:
	heat = mini(heat + _heat_of(site), 100)
	if TAKES.has(site) and not site in gone:
		powers[TAKES[site]] = false
	free.erase(site)
	gone.erase(site)
	ours.append(site)
	crew[i]["site"] = site
	money += 20
	for id: int in [13, 14, 15, 9, 10, 17]:
		if free.size() < 3 and not id in free and not id in ours:
			free.append(id)


func pull_out(i: int) -> void:
	heat = mini(heat + int(PULL[_act()]), 100)
	crew[i]["site"] = CityViewModel.NOWHERE


## The way along the streets from where they start to what they want.
func _route() -> PackedVector2Array:
	if not _way.is_empty():
		return _way
	var city := CityMeshes.of_session().borrow_far().city
	var net := AStar2D.new()
	net.reserve_space(city.corners.size())
	for i in city.corners.size():
		net.add_point(i, city.corners[i])
	var course := {}
	for i in city.ends.size():
		var e := city.ends[i]
		if city.kinds[i] != RaidBoardCity.Kind.ALLEY:
			net.connect_points(e.x, e.y)
			course[e] = i
	var goal: Vector2 = sites[target]["at"]
	var ids := net.get_id_path(net.get_closest_point(start), net.get_closest_point(goal), true)
	for k in range(1, ids.size()):
		var e := Vector2i(ids[k - 1], ids[k])
		var line := city.courses[course[e]] if course.has(e) else city.courses[course[Vector2i(e.y, e.x)]].duplicate()
		if not course.has(e):
			line.reverse()
		_way.append_array(line)
	_way.append(goal)
	return _way
