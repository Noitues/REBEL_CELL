extends SceneTree
## Makes `content/config/world_city_layer.tres` from the browser's city: a good street for the run of every site, its front houses high enough for three
## lanes, and free ground for their HQ. The city file is only read. The same file gives the same layer.
##   godot --headless --path . -s tools/world/make_city_layer.gd

const CITY := "res://content/city/city.json"
const SITES := "res://content/city/districts.json"
const THEIRS := CityViewModel.THEIRS
## The street of the run at their HQ: the one that runs straight at the Core from the south (`HqPose`), whatever its worth.
const AT_THEM := Vector2i(1426, 1)
## Its run ends before the gate (run lengths past the Core).
const AT_THEM_START := -1.48
## Metres: how far a street may be from its site, how long the run is, half the width of their HQ's plinth and what is kept free round it.
const AWAY := 260.0
const RUN := 420.0
const PLINTH := 118.0
const METRE := 0.1
const STEPS := 8.0
const GOOD := 12.0
## Metres a house needs for its shop and four rooms above each other; what the longest run asks of its steps (the rules' own most).
const LOW := 60.0
const NEED: Array[int] = [4, 4, 4, 4, 4, 4, 2]
## Streets a place has for the sites that share it, and how much of a front two of them may have in common.
const STRETCHES := 3
const SHARED := 0.15


func _init() -> void:
	var city := RaidBoardCity.read(CITY)
	var layer := WorldCityLayerData.new()
	layer.of_houses = city.footprints.size()
	var sites: Array = (JSON.parse_string(FileAccess.get_file_as_string(SITES)) as Dictionary)["sites"]
	for s: Dictionary in sites:  # their ground first: no run leads past what is gone
		if int(s["id"]) == THEIRS:
			var at := Vector2(s["x"], s["y"])
			for i in city.footprints.size():
				var foot := city.footprints[i]
				if foot.size() > 2 and absf(CityViewMesher._area(foot)) < CityViewMesher.GREAT and PencilShapes.bounds(foot).intersects(Rect2(at - Vector2.ONE * PLINTH, Vector2.ONE * PLINTH * 2.0)):
					layer.gone.append(i)
	for i in layer.gone:
		city.footprints[i] = PackedVector2Array()
	var taken := {}  # houses that are the front of a run already
	for stretch in STRETCHES:  # every site its best street first, then the others that share the place
		for s: Dictionary in sites:
			if stretch > 0 and int(s["id"]) in [CityViewModel.HOME, THEIRS]:
				continue
			var at := Vector2(s["x"], s["y"])
			var best := _best(city, at, taken if stretch > 0 else {})
			if int(s["id"]) == THEIRS:
				best = AT_THEM
				layer.starts[THEIRS] = AT_THEM_START
			if best.x < 0:
				print("NO STREET ", s["name"], " ", stretch)
				continue
			if stretch == 0:
				layer.streets[int(s["id"])] = best
			else:
				layer.others[Vector2i(int(s["id"]), stretch)] = best
			var plan := layer.plan_of(city, int(s["id"]), at, RUN, METRE, stretch)
			var raised := 0
			for h in plan.row:
				if float(h["u"]) < plan.from_u - 160.0 or float(h["u"]) > plan.to_u + 160.0:
					continue
				if int(s["id"]) == THEIRS:  # the Core is looked at over their roofs
					break
				var up := _height(int(h["i"]), float(h["wide"]))
				if up > float(h["high"]):
					layer.heights[int(h["i"])] = maxf(up, layer.heights.get(int(h["i"]), 0.0))
					raised += 1
			for h in _front(plan):
				taken[int(h["i"])] = true
			print("%-20s %d street %5d side %d worth %.1f places %d raised %d %.0f m off" % [s["name"], stretch, best.x, best.y, _worth(plan), plan.places().size(), raised, plan.at.distance_to(at)])
	print("raised ", layer.heights.size(), " gone ", layer.gone.size(), " saved ", ResourceSaver.save(layer, WorldCityLayerData.CONFIG_PATH))
	quit()


## The best street near `at` (metres) whose front is not `taken` for the most part; (-1, 0) when there is none.
func _best(city: RaidBoardCity, at: Vector2, taken: Dictionary) -> Vector2i:
	var best := Vector2i(-1, 0)
	var most := -1e9
	for reach: float in [AWAY, AWAY * 2.0, AWAY * 3.0]:  # farther off only when there is nothing good near
		if most >= GOOD:
			break
		for i in city.courses.size():
			var line := city.courses[i]
			if line[0].distance_to(line[line.size() - 1]) < 60.0:
				continue
			var way := at.distance_to(Geometry2D.get_closest_point_to_segment(at, line[0], line[line.size() - 1]))
			if way > reach:
				continue
			for other in 2:
				var plan := WorldStreetPlan.of(city, i, at, RUN, METRE, other == 1)
				var front := _front(plan)
				if front.filter(func(h: Dictionary) -> bool: return taken.has(int(h["i"]))).size() > front.size() * SHARED:
					continue
				if not _fits(plan):
					continue
				var worth := _worth(plan) - way / AWAY * 1.5
				if worth > most:
					most = worth
					best = Vector2i(i, other)
	return best


## Whether the longest run finds a house for every step here, once they are raised.
func _fits(plan: WorldStreetPlan) -> bool:
	for h in plan.row:
		h["was"] = h["high"]
		h["high"] = maxf(float(h["high"]), _height(int(h["i"]), float(h["wide"])))
	var can := plan.places()
	var out := not can.is_empty() and not WorldStreetPlan._pick(can, PackedInt32Array(NEED), StreetR2OneCity.floor_bu()).is_empty()
	for h in plan.row:
		h["high"] = h["was"]
	return out


## The houses a run along `plan` passes.
func _front(plan: WorldStreetPlan) -> Array[Dictionary]:
	return plan.row.filter(func(h: Dictionary) -> bool: return float(h["u"]) >= plan.from_u and float(h["u"]) <= plan.to_u)


## How good a street is for a run: its front without gaps, enough wide houses, and all of them in one line.
func _worth(plan: WorldStreetPlan) -> float:
	var bins := {}
	var off := 0.0
	for h in plan.row:
		var a := float(h["u"]) - float(h["wide"]) * 0.5
		var b := a + float(h["wide"])
		if b < plan.from_u - 40.0 or a > plan.to_u + 40.0:
			continue
		for k in range(floori(a / 10.0), ceili(b / 10.0)):
			if k * 10.0 >= plan.from_u - 40.0 and k * 10.0 <= plan.to_u + 40.0:
				bins[k] = true
		off += absf(float(h["v"]) - 15.0) * float(h["wide"]) / 100.0
	var gap := 0
	var most := 0
	for k in range(floori(plan.from_u / 10.0), ceili(plan.to_u / 10.0)):
		gap = 0 if bins.has(k) else gap + 1
		most = maxi(most, gap)
	off += 0.5 * maxi(0, most - 2) * 4.0  # a crossing is well, an open field in the middle of a run is not
	return 10.0 * bins.size() * 10.0 / (RUN + 80.0) + minf(plan.places().size(), STEPS) * 1.5 - off * 0.25


## High enough for a shop and the most rooms a step can have, some much higher; slender ones not.
func _height(i: int, wide: float) -> float:
	var luck := fposmod(i * 0.6180339887, 1.0)  # spread evenly over neighbours
	if wide < WorldStreetPlan.STEP_WIDE:
		return 30.0 + 20.0 * luck
	return lerpf(LOW, LOW + 14.0, luck * 2.0) if luck < 0.5 else (lerpf(84.0, 112.0, (luck - 0.5) * 4.0) if luck < 0.75 else lerpf(125.0, 180.0, (luck - 0.75) * 4.0))
