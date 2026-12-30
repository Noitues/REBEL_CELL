class_name WorldCityLayerData
extends Resource
## What the drawn city adds to the browser's city file, which is the rules' and never touched: higher front houses along the streets of the runs, free
## ground for their HQ, and which street a site's run takes. Made by `tools/world/make_city_layer.gd`; laid on once, for every view.

const CONFIG_PATH := "res://content/config/world_city_layer.tres"

## How many houses the city has that this was made for: laid on no other.
@export var of_houses: int = 0
## House number -> its height (the file's own unit, metres).
@export var heights: Dictionary[int, float] = {}
## Houses that are not drawn.
@export var gone: PackedInt32Array = []
## Site -> (street, 1: its other side is looked at).
@export var streets: Dictionary[int, Vector2i] = {}
## Site -> where its run begins along the street, in run lengths past the site; a site that is not named begins as all do (`WorldStreetPlan.START`).
@export var starts: Dictionary[int, float] = {}


## Lays this on `city`, which must be the drawing's own copy.
func lay_on(city: RaidBoardCity) -> void:
	if city.footprints.size() != of_houses:
		return
	for i in heights:
		city.heights[i] = maxf(city.heights[i], heights[i])
	for i in gone:
		city.footprints[i] = PackedVector2Array()


## The street of the run at `site`, which stands at `at` (metres), in `city` with this layer on it.
func plan_of(city: RaidBoardCity, site: int, at: Vector2, long: float, metre: float) -> WorldStreetPlan:
	var which := streets[site]
	return WorldStreetPlan.of(city, which.x, at, long, metre, which.y == 1, starts.get(site, WorldStreetPlan.START))


## What is wrong with it, by name (empty when all is well).
func validate() -> Array[String]:
	var out: Array[String] = []
	for i: int in heights:
		if i < 0 or i >= of_houses or heights[i] <= 0.0:
			out.append("heights: no such house or height: %d" % i)
	for i in gone:
		if i < 0 or i >= of_houses:
			out.append("gone: no such house: %d" % i)
	for site: int in starts:
		if not streets.has(site):
			out.append("starts: site %d has no street" % site)
	return out
