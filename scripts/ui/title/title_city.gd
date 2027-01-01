class_name TitleCity
extends RefCounted
## The title's stand in the World: which city, where the camera stands, and the campaign's light on the way up. It holds no picture of its own:
## the World is under every screen, and what comes after the title goes on from the same stand.

var look: TitleCityLook = load(TitleCityLook.CONFIG_PATH)
var world: World
var title: WorldPose
var over: WorldPose
var core: WorldPose
var rest: WorldPose
## How the last campaign ended: the city keeps it until another one is played. NONE: one is running, or there never was one.
const HQ: HqEdgeLookData = preload("res://content/config/hq_edge_look.tres")
enum Ending { NONE, WON, LOST }
var ending := Ending.NONE
## After a loss: how much of our last light still burns, 1 all of it (`FileLeaves` puts it out).
var home_light := 1.0
## A campaign is played from here: the city's light comes with the camera, away from what the last one left.
var begins := false
var _back := 0.0  # how far it has come
var _least := 1.0  # the least of the city's light on the way up: from there it goes on coming on the way down
var _model: CityViewModel
var _lit := -1.0


## The city from the title's stand (made by tools/transition_lab/splash_shot.tscn).
const SPLASH := "res://assets/title/boot_splash.png"
## Tests: taken without a screen too (the camera moves, nothing is drawn).
static var forced := false


## True when the city can be drawn here and its files are in the build.
static func takes() -> bool:
	var l := load(TitleCityLook.CONFIG_PATH) as TitleCityLook
	return (forced or DisplayServer.get_name() != "headless") and FileAccess.file_exists(l.city) and FileAccess.file_exists(l.places) and ResourceLoader.exists(l.districts)


## What the `result` of the campaign played last leaves of the city ("": it runs, or there is none).
static func ending_after(result: String) -> Ending:
	match result:
		"":
			return Ending.NONE
		"won":
			return Ending.WON
	return Ending.LOST


## True when the city can be drawn here and somebody has opened it already: a page may lie over it.
static func stands() -> bool:
	return takes() and World.of_session().shown() != null


## The places of the city as facts for the World: nobody's ground yet but our HQ's.
static func places(path: String) -> Dictionary:
	var out := {}
	for s: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string(path)) as Dictionary)["sites"]:
		out[int(s["id"])] = {"name": s["name"], "kind": s["kind"], "at": Vector2(s["x"], s["y"])}
	return out


func _init() -> void:
	title = framed(look.title_eye, look.title_on)
	over = framed(look.over_eye, look.over_on)
	core = framed(look.core_eye, look.core_on)


## A stand that looks from `eye` (metres, y up) and has the Core at `on` of the screen (0 to 1).
func framed(eye: Vector3, on: Vector2) -> WorldPose:
	var m := (load(CityViewLookData.CONFIG_PATH) as CityViewLookData).metre
	var k := tan(deg_to_rad(look.lens) * 0.5)
	var d := look.core - eye
	var yaw := atan2(-d.z, d.x) + atan((on.x - 0.5) * 2.0 * k)
	var pitch := asin(-d.y / d.length()) + atan((0.5 - on.y) * 2.0 * k * 9.0 / 16.0)
	var way := Vector3(cos(yaw) * cos(pitch), -sin(pitch), -sin(yaw) * cos(pitch))
	return WorldPose.new((eye + way * d.length()) * m, rad_to_deg(yaw), rad_to_deg(pitch), 2.0 * d.length() * k * m, look.lens)


## Opens the city under `screen` at the title's stand. `model`: the campaign that is saved (null: none yet).
## `stay`: the camera is on its way here (`RunBridge`) and stands where it is.
func open(screen: Control, model: CityViewModel = null, stay: bool = false) -> void:
	world = World.of_session()
	world.lend(screen)
	if not stay and world.shown() == null and ResourceLoader.exists(SPLASH):
		world.show_before(load(SPLASH) as Texture2D)  # the engine has shown this very picture since the program started
	var now := world.shown() if stay else title  # opening it moves the camera
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(look.places))
	world.open(look.city, load(look.districts) as Texture2D, d["from"], d["to"], screen.size if screen.size.y > 0.0 else screen.get_viewport_rect().size)  # a page that is put up with the game has no size yet
	take(model)
	world.build_house().set_light(home_light if ending == Ending.LOST else 1.0)  # it stands there before anybody flies to it
	show_from(now)


## The ground of `model` from now on (null: nobody's yet but our HQ's), and the stand of the city view that belongs to it. The camera
## stays where it is.
func take(model: CityViewModel) -> void:
	_model = model
	if _model == null:
		_model = CityViewModel.new()
		_model.sites = places(look.places)
		_model.ours.append(CityViewModel.HOME)
	world.set_places(_model)
	world.keep_home(world.at(CityViewModel.HOME))
	world.finish_home()
	world.set_spots([])
	world.end_of_lights(1.0 if ending == Ending.LOST else 0.0)
	world.core.set_gate(0.0 if ending == Ending.NONE else 1.0)
	_core(1.0 if ending == Ending.NONE else 0.0)
	if ending == Ending.NONE:
		world.drop_fronts([])  # nobody's ground has no light of its own
	world.glow_front(false)  # the light follows the camera; that is not power that comes
	var stood := world.shown()
	var r := world.rest(_model)  # it moves the camera to measure
	rest = WorldPose.new(Vector3(r.x, 0, r.y) * world.look.metre, world.look.yaw_deg, world.look.pitch_deg, r.z * world.look.metre, 0.0)
	_lit = -1.0
	if stood != null:
		show_from(stood)


## Whose ground it shows.
func model() -> CityViewModel:
	return _model


## The camera stands at `pose`, and the city has the light that belongs to it.
func show_from(pose: WorldPose) -> void:
	# the climb is slow, fast, slow; turned back, the lights go out evenly in time
	var climbed := clampf(inverse_lerp(look.out_from, lerpf(look.out_from, rest.pitch, look.out_by), pose.pitch), 0.0, 1.0)
	_light(0.0 if climbed >= 1.0 else 0.5 + sin(asin(1.0 - 2.0 * climbed) / 3.0))
	world.show_from(pose)


## Seen from our roof every window burns. Higher up it is a map: theirs goes dark from the edge inward until only our ground is lit.
## `share`: how far from home it still burns, 1 all of it. It follows the camera, so the way back lights the city again.
func _light(share: float) -> void:
	if ending != Ending.NONE and not begins:
		share = 1.0  # it is as it was left, wherever the camera goes
	if share == _lit:
		return
	_lit = share
	if begins:
		_least = minf(_least, share)
		_back = maxf(_back, 1.0 - _least + _least * (share - _least) / maxf(1.0 - _least, 0.001))
	if ending == Ending.WON:
		_core(_back)
		if _back < 1.0:
			world.set_wide_front(HqFacts.everywhere(), GenomeCore.SITE, HQ.city_far * (1.0 - _back))
		else:
			world.drop_fronts(HqFacts.everywhere())
	elif ending == Ending.LOST:
		world.drop_fronts(HqFacts.everywhere())
		if begins:
			world.end_of_lights(1.0 - _back)
	var home := world.at(CityViewModel.HOME)
	var most := 0.0
	for id: int in _model.sites:
		most = maxf(most, world.reach(id, home))
	var ground := {}
	for id: int in _model.sites:
		var ours := id in _model.ours
		var left := clampf(pow(share, look.out_slow) * most / maxf(world.reach(id, home), 1.0), 0.0, 1.0)
		var near := ours or id in _model.near or _model.near.is_empty()
		ground[id] = Vector4(0.0 if ending == Ending.LOST else 1.0, 1.0 if id in _model.free and ending == Ending.NONE else 0.0, 0.0 if near else 1.0 - smoothstep(0.0, 0.2, left), 0.0)
		var lit := 1.0 if ours else left
		if ending == Ending.LOST:
			lit = minf(lit, _back) if begins or id != CityViewModel.HOME else home_light
		world.set_front(id, home, lit)
	world.set_ground(ground)


## The Core: 0 it is ours after a win, 1 theirs, as ever.
func _core(theirs: float) -> void:
	var won := ending == Ending.WON
	world.core.set_ours(1.0 - minf(1.0, theirs * 2.0) if won else 0.0, 1.0 - minf(1.0, theirs * 2.0) if won else 0.0)
	var levels: Array[float] = []
	for on: bool in _model.powers:
		levels.append((maxf(0.0, theirs * 2.0 - 1.0) if won else 1.0) if on else 0.0)
	world.core.set_levels(levels)


## The campaign is over and the camera rises to where its file comes down. `k`, 0 to 1. Lost: our light goes out from the edges home, and ours alone is
## left. Won: the Core becomes ours, and its light runs out over all the city.
func end_light(p_ending: Ending, k: float) -> void:
	if k >= 1.0:
		ending = p_ending
		_lit = -1.0
		_light(1.0)
		if ending == Ending.WON:
			_core(0.0)
		return
	var home := world.at(CityViewModel.HOME)
	if p_ending == Ending.LOST:
		for id: int in _model.sites:
			if id in _model.ours and id != CityViewModel.HOME:
				world.set_front(id, home, 1.0 - k)
			elif id != CityViewModel.HOME:
				world.set_front(id, home, (1.0 - k) * maxf(0.0, _lit))
		return
	world.core.set_levels(GenomeCore.even(1.0 - minf(1.0, k * 3.0)))
	world.core.set_ours(clampf(k * 3.0 - 1.0, 0.0, 1.0), clampf(k * 3.0 - 2.0, 0.0, 1.0))
	if _lit < 1.0:  # from the street everything burns already
		var theirs := HqFacts.everywhere().filter(func(id: int) -> bool: return not id in _model.ours)
		world.set_wide_front(theirs, GenomeCore.SITE, HQ.city_far * k)


## Up to the stand over the whole city; from the title and out of a street by way of the air over it.
func to_far() -> CameraPath:
	var path := CameraPath.new(world.shown())
	var now := world.shown()
	if now.same_as(title):  # houses stand before it: over our roofs first
		return path.to(over, look.to_over, &"fall").to(far(), look.to_far, &"land")
	var high := look.run_wide * world.look.metre
	if now.wide < high:
		path.to(WorldPose.new(now.target, now.yaw, look.run_pitch, high, look.lens), look.run_up, &"fall")
	return path.to(far(), look.to_far, &"land" if now.wide < high else &"travel")


## Where the case file comes down (`HqCaseFile`).
func far() -> WorldPose:
	return HqPose.far().world_pose(world.look.metre)


## The lights go out for good: the Core, then everything from there to our feet, our own last. `share`: 0 all lit, 1 all dark.
func go_dark(share: float) -> void:
	world.core.set_levels(GenomeCore.even(0.0 if ending == Ending.WON else 1.0 - smoothstep(0.0, look.quit_core, share)))
	if ending == Ending.WON:
		var ours := 1.0 - smoothstep(0.0, look.quit_core, share)
		world.core.set_ours(ours, ours)
	elif ending == Ending.LOST:
		return  # nothing else burns any more
	var gone := smoothstep(look.quit_core, 1.0, share)
	world.build_house().set_light(1.0 - gone)
	world.build_house().set_dark(gone)
	world.end_of_lights()
	var home := world.at(CityViewModel.HOME)
	var left := home.distance_to(GenomeCore.SITE) * pow(1.0 - share, 1.0 / look.out_slow)
	if ending == Ending.WON:  # it burns everywhere, on nobody's ground too
		world.set_wide_front(HqFacts.everywhere(), home, 0.0 if share >= 1.0 else left)
	for id: int in _model.sites:
		world.set_front(id, home, 0.0 if share >= 1.0 else clampf(left / maxf(world.reach(id, home), 1.0), 0.0, 1.0))


## From our roofs to the one we are going to overthrow, in one go.
func to_core() -> CameraPath:
	return CameraPath.new(world.shown()).to(over, look.to_over, &"fall").to(core, CameraPath.land_seconds(title, over, look.to_over, over, core), &"land")


## Up to the city view's own stand.
func to_rest() -> CameraPath:
	return CameraPath.new(world.shown()).to(rest, look.to_rest)


## Home again, from wherever the camera is.
func to_title() -> CameraPath:
	return CameraPath.new(world.shown()).to(title, look.from_rest if world.shown().pitch > look.out_from else look.from_core)


## Down to `goal` in the street of the run at `site`: past the city view, high over the street for a moment, and there.
func to_run(site: int, goal: WorldPose) -> CameraPath:
	return CameraPath.new(world.shown()).to(_high(site, goal), look.run_fall, &"fall").to(goal, look.run_land, &"land")


## Up out of the street of `site` and home.
func from_run(site: int) -> CameraPath:
	return CameraPath.new(world.shown()).to(_high(site, world.shown()), look.run_up, &"fall").to(title, look.run_home, &"land")


## Up out of the street of `site` to the stand of the city view.
func run_to_rest(site: int) -> CameraPath:
	return CameraPath.new(world.shown()).to(_high(site, world.shown()), look.run_up, &"fall").to(rest, look.run_home, &"land")


func _high(site: int, turned: CityPose) -> WorldPose:
	var at := world.at(site) * world.look.metre
	return WorldPose.new(Vector3(at.x, 0.0, at.y), turned.yaw, look.run_pitch, look.run_wide * world.look.metre, look.lens)


## The title's stand as the end of a campaign knows stands (`HqPose`): the same picture.
func stand() -> HqPose:
	var yaw := deg_to_rad(title.yaw)
	var pitch := deg_to_rad(title.pitch)
	return HqPose.new(look.title_eye, Vector3(cos(yaw) * cos(pitch), -sin(pitch), -sin(yaw) * cos(pitch)), look.lens, look.title_eye.distance_to(look.core))
