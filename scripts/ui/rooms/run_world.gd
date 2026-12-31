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
	return not refused and (forced or CityCampaignMap.is_on() or bool(StreetRouteConfigData.shipped().world["on"]))


## The route of `session`'s run on the World's street, seen on a screen of `size`; `error` is set when it cannot stand there.
static func route(session: NetrunSession, corp: CorporationData, size: Vector2) -> WorldRouteData:
	var world := World.of_session()
	_open(world, size)
	var place := place_of(corp, session.run.site_id)
	var graph := NetrunArtExport.run_graph_json(session.run.map, NetrunArtExport.run_id(session.run))
	world.prepare_street(place.x, hash(String(session.run.site_id)), WorldRouteData.kinds_of(graph), place.y)
	return WorldRouteData.of_graph(world, place.x, graph, String(corp.id), place.y)


## The climb of `session`'s run at their HQ, on THE GENOME CORE; the street that runs at its gate is asked for with it. `error` as in `route`.
static func climb(session: NetrunSession, corp: CorporationData, size: Vector2) -> HelixRouteData:
	var world := World.of_session()
	_open(world, size)
	world.prepare_street(CityViewModel.THEIRS, HqEdge.ART)
	return HelixRouteData.of_ladder(world, NetrunArtExport.run_graph_json(session.run.map, NetrunArtExport.run_id(session.run)), String(corp.id),
		HqLadderWords.kind_overrides(session.run.map))


## Where campaign site `id` of `corp` lies in the city: (the city's place, which stretch of its street, from 0). By its district: a place of its own tier, or the
## nearest tier that has any; the sites of a tier go round its places in the order of their ids, so two in one district take different stretches.
static func place_of(corp: CorporationData, id: StringName) -> Vector2i:
	var mine := corp.city_grid.get_site(id)
	var places := {}  # tier of the campaign -> the city's places
	for s: Dictionary in _districts()["sites"]:
		if not int(s["id"]) in [CityViewModel.HOME, CityViewModel.THEIRS]:
			var tier := maxi(1, int(s["tier"]))  # the city counts from 0, its first two are the first ring
			if not places.has(tier):
				places[tier] = []
			(places[tier] as Array).append(int(s["id"]))
	var tier := clampi(mine.tier if mine != null else 1, 1, int(places.keys().max()))
	var here: Array = places[tier]
	IdSort.sort_ids(here)
	var ids: Array = []
	for s in corp.city_grid.sites:
		if mine != null and s.tier == mine.tier:
			ids.append(String(s.id))
	IdSort.sort_ids(ids)
	var i := maxi(0, ids.find(String(id)))
	return Vector2i(here[i % here.size()], i / here.size())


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
