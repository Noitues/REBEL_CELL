class_name RunWorld
extends RefCounted
## Brings the `World` to a run: the city open, the street of the run's site asked for, the run's route laid on it. Until the city view opens the World itself
## (WORLD.md, moving over, step 1) the first run of a session does it here.


## Tests and labs: played on the World whatever the look data says.
static var forced := false
static var _kinds: Dictionary = {}


## True when runs are played on the World (`StreetRouteConfigData.world.on`).
static func is_on() -> bool:
	return forced or bool(StreetRouteConfigData.shipped().world["on"])


## The route of `session`'s run on the World's street, seen on a screen of `size`; `error` is set when it cannot stand there.
static func route(session: NetrunSession, corp: CorporationData, size: Vector2) -> WorldRouteData:
	var world := World.of_session()
	_open(world, size)
	var site := WorldRouteData.site_of(world, corp, session.run.site_id)
	var graph := NetrunArtExport.run_graph_json(session.run.map, NetrunArtExport.run_id(session.run))
	var kinds := WorldRouteData.kinds_of(graph)
	if world.street != null and _kinds != kinds:
		world.drop_street()  # another run at the same place has other rooms
	_kinds = kinds
	world.prepare_street(site, hash(String(session.run.site_id)), kinds)
	return WorldRouteData.of_graph(world, site, graph, String(corp.id))


static func _open(world: World, size: Vector2) -> void:
	if world.is_open():
		return
	var look: Dictionary = StreetRouteConfigData.shipped().world
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(String(look["districts"])))
	world.open(String(look["city"]), load(String(look["map"])), d["from"], d["to"], size)
	var model := CityViewModel.new()
	for s: Dictionary in d["sites"]:
		model.sites[int(s["id"])] = {"name": s["name"], "kind": s["kind"], "at": Vector2(s["x"], s["y"])}
	world.set_places(model)
