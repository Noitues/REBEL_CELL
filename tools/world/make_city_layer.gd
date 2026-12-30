extends SceneTree
## Makes `content/config/world_city_layer.tres` from the browser's city: a good street for the run of every site, its front houses high enough for three
## lanes, and free ground for their HQ. The city file is only read. The same file gives the same layer.
##   godot --headless --path . -s tools/world/make_city_layer.gd

const CITY := "res://tools/raid_board_lab/fixtures/city.json"
const SITES := "res://tools/city_view_lab/districts.json"
const THEIRS := CityViewModel.THEIRS
## Metres: how far a street may be from its site, how long the run is, half the width of their HQ's plinth and what is kept free round it.
const AWAY := 260.0
const RUN := 420.0
const PLINTH := 118.0
const METRE := 0.1
const STEPS := 8.0
const GOOD := 10.0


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
	for s: Dictionary in sites:
		var at := Vector2(s["x"], s["y"])
		var best := Vector2i(-1, 0)
		var most := -1e9
		for reach: float in [AWAY, AWAY * 2.0]:  # farther off only when there is nothing good near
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
					var worth := _worth(WorldStreetPlan.of(city, i, at, RUN, METRE, other == 1)) - way / AWAY * 1.5
					if worth > most:
						most = worth
						best = Vector2i(i, other)
		if best.x < 0:
			print("NO STREET ", s["name"])
			continue
		layer.streets[int(s["id"])] = best
		var plan := WorldStreetPlan.of(city, best.x, at, RUN, METRE, best.y == 1)
		var raised := 0
		for h in plan.row:
			if float(h["u"]) < plan.from_u - 160.0 or float(h["u"]) > plan.to_u + 160.0:
				continue
			var up := _height(int(h["i"]), float(h["wide"]))
			if up > float(h["high"]):
				layer.heights[int(h["i"])] = maxf(up, layer.heights.get(int(h["i"]), 0.0))
				raised += 1
		var deep := INF
		for q in plan.places():
			deep = minf(deep, float((q["house"] as Dictionary)["deep"]))
		print("least depth %.0f m, places %d  " % [deep, plan.places().size()])
		print("%-20s street %5d side %d worth %.1f houses %d raised %d" % [s["name"], best.x, best.y, most, plan.row.size(), raised])
	print("raised ", layer.heights.size(), " gone ", layer.gone.size(), " saved ", ResourceSaver.save(layer, WorldCityLayerData.CONFIG_PATH))
	quit()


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


## High enough for a shop and three lanes, some much higher; slender ones not.
func _height(i: int, wide: float) -> float:
	var luck := fposmod(i * 0.6180339887, 1.0)  # spread evenly over neighbours
	if wide < 14.0:
		return 30.0 + 20.0 * luck
	return lerpf(52.0, 68.0, luck * 2.0) if luck < 0.5 else (lerpf(84.0, 112.0, (luck - 0.5) * 4.0) if luck < 0.75 else lerpf(125.0, 180.0, (luck - 0.75) * 4.0))
