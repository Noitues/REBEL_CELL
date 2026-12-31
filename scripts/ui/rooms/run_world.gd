class_name RunWorld
extends RefCounted
## Brings the `World` to a run: the city open, the street of the run's site asked for, the run's route laid on it. Until the city view opens the World itself
## (WORLD.md, moving over, step 1) the first run of a session does it here.


## Tests and labs: played on the World whatever the look data says.
static var forced := false
## Tests of the old street: it stays, whatever the look data says. It goes with that street.
static var refused := false


## True when runs are played on the World (`StreetRouteConfigData.world.on`), as they are when the campaign is.
static func is_on() -> bool:
	return not refused and (forced or BCityPage.is_on() or bool(StreetRouteConfigData.shipped().world["on"]))


## The route of `run` on the World's street, seen on a screen of `size`; `error` is set when it cannot stand there.
static func route(run: RunOnStreet, size: Vector2) -> WorldRouteData:
	var world := World.of_session()
	_open(world, size)
	var place := CityCampaign.place_of(run.site)
	world.prepare_street(place.x, hash(run.site), WorldRouteData.kinds_of(run.graph), place.y)
	return WorldRouteData.of_graph(world, place.x, run.graph, run.corp, place.y)


## Where the `order`th campaign site of `tier` lies in the city: (the city's place, which stretch of its street, from 0): a place of its own tier, or
## the outermost tier that has any; the sites of a tier go round its places, so two in one district take different stretches.
static func place_of(tier: int, order: int) -> Vector2i:
	var places := {}  # tier of the campaign -> the city's places
	for s: Dictionary in _districts()["sites"]:
		if not int(s["id"]) in [CityViewModel.HOME, CityViewModel.THEIRS]:
			var t := maxi(1, int(s["tier"]))  # the city counts from 0, its first two are the first ring
			if not places.has(t):
				places[t] = []
			(places[t] as Array).append(int(s["id"]))
	var here: Array = places[clampi(tier, 1, int(places.keys().max()))]
	IdSort.sort_ids(here)
	@warning_ignore("integer_division")
	return Vector2i(here[order % here.size()], order / here.size())


static func _districts() -> Dictionary:
	if _sites.is_empty():
		_sites = JSON.parse_string(FileAccess.get_file_as_string(String(StreetRouteConfigData.shipped().world["districts"])))
	return _sites


static var _sites: Dictionary = {}


static func _open(world: World, size: Vector2) -> void:
	if world.is_open():
		return
	var look: Dictionary = StreetRouteConfigData.shipped().world
	var d := _districts()
	world.open(String(look["city"]), load(String(look["map"])), d["from"], d["to"], size)
	world.set_places(_model())


## The places of the city, all of them.
static func _model() -> CityViewModel:
	var model := CityViewModel.new()
	for s: Dictionary in _districts()["sites"]:
		model.sites[int(s["id"])] = {"name": s["name"], "kind": s["kind"], "at": Vector2(s["x"], s["y"])}
	return model


## The run is over: the camera goes up out of the street to the city view's own stand.
static func up() -> CameraRun:
	var world := World.of_session()
	var now := world.shown()
	world.stand(world.rest(_model()))
	var over := world.shown()
	world.show_from(now)
	return world.ascend(over)
