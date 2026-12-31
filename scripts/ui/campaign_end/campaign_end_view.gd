class_name CampaignEndView
extends Control
## The campaign is over, in the city it was fought for: from wherever the camera is it rises over all of it while the last light goes out or comes on
## (`TitleCity.end_light`), and there the case file comes down (H6, `HqCaseFile`). It is told everything and changes nothing; the way on is the caller's
## (`RunBridge.home_from_end`).

signal main_menu_pressed
signal new_campaign_pressed
## The camera is over the whole city: what stood where it came from is not seen any more.
signal is_up

## So many frames the World is drawn before the camera leaves: a picture that was not on the screen yet is empty at first.
const WARM := 3
## So far from the edge of the screen a photo's middle stays, as a share of its height.
const EDGE := 0.2

var city := TitleCity.new()
## The file, once the camera is up there.
var file: HqCaseFile
var _end := HqCaseFile.End.LOST
var _facts: HqFacts
var told: DossierFacts
var _prints := Callable()
var _run: CameraRun
var _was_over := false
var _warm := 0
## What the end showed before this (`BCampaignEnd`), or null: the camera is over the city by then, and its light is told.
var before: Control
var _stage: RunEndStage  # the end of the run that led here: its house keeps that light while the camera sees it


func _init() -> void:
	name = "CampaignEndView"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	WorldPanels.here(self, &"over")


## Opens on the city as `model` has it, with its size already given; the camera stays where it is until `go`. `facts`, `p_told`: see `HqCaseFile`. `prints`:
## `func(shot: Image, points: Array) -> Array[Dictionary]`, the photos in the file out of the city's last picture (null: none was drawn).
func open(end: HqCaseFile.End, model: CityViewModel, facts: HqFacts, p_told: DossierFacts, prints: Callable) -> void:
	_end = end
	_facts = facts
	told = p_told
	_prints = prints
	var bridge := RunBridge.under_way()
	if bridge != null and bridge.ending != TitleCity.Ending.NONE:  # it was over before: the title had its light
		_was_over = true
		city.ending = bridge.ending
		city.home_light = bridge.last_light
	if before != null:
		_was_over = true
		city.ending = TitleCity.Ending.WON if end == HqCaseFile.End.WON else TitleCity.Ending.LOST
		city.home_light = 1.0 if end == HqCaseFile.End.WON else 0.0
		before.reparent(self)
	city.open(self, model, World.of_session().shown() != null)
	city.world.set_fires([])
	if bridge != null:
		bridge.glows_after = false
		bridge.keeper = _keep
		bridge.there.connect(go, CONNECT_ONE_SHOT)
	else:
		_warm = WARM if before == null else 1


## The camera sets off.
func go() -> void:
	if _run != null:
		return
	var won := _end == HqCaseFile.End.WON
	if won and not _was_over:
		city.world.tint_front(HqEdge.LOOK.front_light)
		city.world.glow_front(true)
	if before != null and city.world.shown().same_as(city.far()):
		_up(false)
		return
	_run = CameraRun.start(self, city.to_far(), _show)
	_run.ended.connect(_up, CONNECT_ONE_SHOT)


func _keep(end: RunEndStage) -> void:
	end.carry_to(self)
	_stage = end
	if _run == null or not _run.running():
		_let_go()


## The run that ended the campaign is still in the picture (`end`): its words fall off, its place stays until the camera is up.
func take_over(end: RunEndStage) -> void:
	end.carry_to(self)
	end.fall_off()
	_stage = end


func _let_go() -> void:
	if is_instance_valid(_stage):
		_stage.leave(1.0)
		_stage.queue_free()
	_stage = null


func _process(_delta: float) -> void:
	if _warm > 0:
		_warm -= 1
		if _warm == 0:
			go()


func _show(p: WorldPose) -> void:
	city.world.show_from(p)
	if not _was_over:
		city.end_light(TitleCity.Ending.WON if _end == HqCaseFile.End.WON else TitleCity.Ending.LOST, 1.0 if p.same_as(city.far()) else _run.share() if _run != null else 0.0)


func _up(_skipped: bool) -> void:
	_let_go()
	is_up.emit()
	city.world.tint_front()
	city.world.glow_front(false)
	var shot: Image = null
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		if not is_inside_tree():
			return
		shot = get_viewport().get_texture().get_image()
	file = HqCaseFile.new()
	file.main_menu_pressed.connect(main_menu_pressed.emit)
	file.new_campaign_pressed.connect(new_campaign_pressed.emit)
	file.with_file(_end, told, _prints.call(shot, points()))
	if _end == HqCaseFile.End.WON:
		file.leaving = before
	elif before != null:
		before.queue_free()
	add_child(file)
	file.setup(city.world, _facts)
	if _end != HqCaseFile.End.WON:  # our last light is for the way home
		city.world.drop_fronts([])  # nobody's ground stays as it was on the way up
		city.world.set_front(CityViewModel.HOME, city.world.at(CityViewModel.HOME), city.home_light)
	file.play()


## What the photos are of, on the screen now: [{at, home}]. Our HQ, as far inside as a photo of it needs, and their Core at the other end of the city.
func points() -> Array:
	var world := city.world
	var room := Rect2(Vector2.ZERO, size).grow(-size.y * EDGE)
	var home := world.pixel(world.at(CityViewModel.HOME)).clamp(room.position, room.end)
	return [{"at": home, "home": true}, {"at": world.pixel(GenomeCore.SITE).clamp(room.position, room.end), "home": false}]
