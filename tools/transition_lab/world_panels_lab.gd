extends Control
## Lab for the panels over the World (docs/storyboards/transitions/PW_one_mount.md): a runner is sent, HQ is opened in the middle of the dive into the
## street, closed, and the dive goes on. Prints the frames.
##   bash tools/cloud/render.sh out.avi 30 res://tools/transition_lab/world_panels_lab.tscn -- [--site=1] [--open=hq] [--at=0.45]

const FIXTURE := preload("res://tools/transition_lab/panels_fixture.gd")
## How long the panel is read (seconds).
const READ := 1.8

var world := World.of_session()
var campaign := CityLabCampaign.new()


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var site := 1
	var what := &"hq"
	var at := 0.45
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--site="):
			site = int(a.trim_prefix("--site="))
		elif a.begins_with("--open="):
			what = StringName(a.trim_prefix("--open="))
		elif a.begins_with("--at="):
			at = float(a.trim_prefix("--at="))
	await get_tree().process_frame
	if not site in campaign.free:
		campaign.free.append(site)
	campaign.ours.erase(site)
	var view := CityView.new(world)
	view.process_mode = PROCESS_MODE_PAUSABLE
	world.process_mode = PROCESS_MODE_PAUSABLE
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	view.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, campaign.model())
	WorldPanels.facts(view, FIXTURE.read)
	var way := CityRunWay.new(view, world, func(_site: int) -> int: return 7)
	way.process_mode = PROCESS_MODE_PAUSABLE
	add_child(way)
	view.jack_in.connect(func(id: int, _who: int, _photo: Rect2, _coin: Vector2) -> void: way.down(id))
	view.pick_site(site)
	while not world.has_street(site):
		await get_tree().process_frame
	await _wait(1.0)
	view.send_person(view.model.at_hand()[0])
	await _wait(1.4)
	print("PANELS cut from frame %d" % Engine.get_process_frames())
	await _wait(0.6)
	view.go()
	while WorldPanels.place().mode != &"moving":
		await get_tree().process_frame
	var top := log(world.shown().wide)
	var low := log(world.street_pose(world.numbers.first_stand).wide)
	while (top - log(world.shown().wide)) / (top - low) < at:
		await get_tree().process_frame
	var layer := WorldPanels.layer()
	var wide := world.shown().wide
	print("PANELS open at frame %d, %.0f m wide" % [Engine.get_process_frames(), wide / world.look.metre])
	layer.open(what)
	await _wait(READ)
	print("PANELS close at frame %d, still %s" % [Engine.get_process_frames(), is_equal_approx(wide, world.shown().wide)])
	layer.close()
	await way.arrived
	print("PANELS arrived at frame %d" % Engine.get_process_frames())
	await _wait(1.0)
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
