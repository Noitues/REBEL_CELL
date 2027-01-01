class_name RunWorld
extends RefCounted
## Brings the `World` to a run: the city open, the street of the run's site asked for, the run's route laid on it. Until the city view opens the World itself
## (WORLD.md, moving over, step 1) the first run of a session does it here.


## Tests and labs: played on the World whatever the look data says.
static var forced := false
## Tests of the old street: it stays, whatever the look data says. It goes with that street.
static var refused := false


## True when runs are played on the World (`StreetRouteConfigData.world.on`).
static func is_on() -> bool:
	return not refused and (forced or bool(StreetRouteConfigData.shipped().world["on"]))


## The route of `run` on the World's street, or up THE GENOME CORE when it is the run at their HQ (`HelixRouteData`), seen on a screen of `size`; `error` is set
## when it cannot stand there.
static func route(run: RunOnStreet, size: Vector2) -> WorldRouteData:
	var world := World.of_session()
	_open(world, size)
	if run.at_their_hq:
		world.prepare_street(CityViewModel.THEIRS, HqEdge.ART)  # the way to their gate shows the same houses
		return HelixRouteData.of_ladder(world, run.graph, run.corp)
	world.prepare_street(run.place.x, hash(run.site), WorldRouteData.kinds_of(run.graph), run.place.y)
	return WorldRouteData.of_graph(world, run.place.x, run.graph, run.corp, run.place.y)


## While the title stands: starts what the first run of a session would wait for, the city's far picture and the first uses of the World's shaders.
static func prepare() -> void:
	if is_on():
		CityMeshes.of_session().open(String(StreetRouteConfigData.shipped().world["city"]), RaidBoardView.LOOK)
		World.of_session().warm_up()


## True when `open_ahead` would wait for nothing.
static func is_prepared() -> bool:
	return is_on() and CityMeshes.of_session().is_far_ready() and World.of_session().is_warm()


## Opens the World for a screen of `size` px before the first run asks for it, and draws the city once, unseen.
static func open_ahead(size: Vector2) -> void:
	var world := World.of_session()
	if world.is_open():
		return
	_open(world, size)
	world.stand(world.rest(_model()))
	world.draw_unseen()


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
