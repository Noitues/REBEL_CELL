class_name BCampaignEnd
extends Control
## What the end of a campaign shows before its file (`BEndPage`): their boss beaten in the last room (storyboard H3, `HqWon`), nobody left (H5,
## `LastLightsStage`), or our HQ fallen in a raid (`HqLost`, on the city's page). It begins in the picture the last fight left and ends over the city, where the file goes on from it. `BGame` asks it before it shows
## any page (`takes`). It reads the rules and changes nothing. A campaign that was over when it was loaded shows its file at once.

## The state on show has to be shown once more: the file may come.
signal over

## What is on show now; null: nothing.
var won: HqWon = null
var lights: LastLightsStage = null
## Our HQ fell: the camera is up over the city and its light is told. Nothing lies there.
var fallen: Control = null
var _holds := false


func _init() -> void:
	name = "CampaignEnd"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Shows the end of the campaign `gs`, whose last room `room` still shows, with `page` over it. True while it has the screen; false: the caller shows its page.
func takes(gs: BCampaignSession, room: BStage, run_end: BRunEnd, page: Control) -> bool:
	if _holds:
		return true
	if showing() != null or gs.c.screen != BCampaignState.SCREEN_END or not BEndPage.is_on():
		return false
	var city := page as BCityPage
	if city != null and city.round.waits_at_hq():
		_holds = true
		_fall(gs, city)
		return true
	if room.view == null and city == null:  # it was over when it was loaded
		return false
	match EndCampaign.at(gs):
		EndCampaign.At.WON:
			var crown := room.view as HelixRouteView
			if crown == null or crown.last_room == null or room.lock == null:
				return false
			_win(gs, room, crown, page as FwFightScreen)
		EndCampaign.At.NOBODY_LEFT:
			_last_lights(gs, room, run_end)
		_:
			return false
	_holds = true
	return true


## What lies over the city now, or null.
func showing() -> Control:
	return won if won != null else lights if lights != null else fallen


## The file takes over what still lies over the city; null: nothing does.
func hand_over() -> Control:
	var out := showing()
	won = null
	lights = null
	fallen = null
	return out


## Another screen comes: all of it goes at once.
func drop() -> void:
	_holds = false
	var out := hand_over()
	if out != null:
		out.queue_free()


## The boss's last fight becomes a picture: its ring stays on the door, its papers fall off it.
func _win(gs: BCampaignSession, room: BStage, crown: HelixRouteView, fight: FwFightScreen) -> void:
	won = HqWon.new()
	add_child(won)
	var world := crown.ground().world
	var hub := room.hub_box()
	var ring := room.ring_picture()
	var papers: SubViewport = null
	if ring != null:
		won.add_child(ring)
	if fight != null:
		papers = SubViewport.new()
		papers.size = Vector2i(size)
		papers.transparent_bg = true
		papers.disable_3d = true
		papers.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		won.add_child(papers)
		fight.reparent(papers)
		_bare(fight.view.wheel)
		fight.process_mode = Node.PROCESS_MODE_DISABLED
	won.in_room(crown.give_last_room())
	won.from_fight(ring.get_texture() if ring != null else null, papers.get_texture() if papers != null else null, hub)
	room.give_lock()
	world.lend(won)  # before the climb lets go of it
	crown.stand_behind(crown.modulate.r)
	won.lift = EndWorld.fight_lifts(crown)
	won.room_left.connect(room.leave.bind(true))
	won.setup(world, EndCampaign.hq(gs, BCityPage.places()))
	won.file_asked.connect(_go_on)
	won.play()


## The ring of the fight's page goes once the one on the door is drawn and as bright.
func _bare(wheel: CanvasItem) -> void:
	if DisplayServer.get_name() != "headless":
		while is_instance_valid(won) and not won.falls():
			await RenderingServer.frame_post_draw
	if is_instance_valid(wheel):
		wheel.hide()


## The photo of the last one stays where their run has left it; the others come to it.
func _last_lights(gs: BCampaignSession, room: BStage, run_end: BRunEnd) -> void:
	var told := run_end.hand_over(room)
	room.leave(true)
	lights = LastLightsStage.new()
	add_child(lights)
	lights.setup(LastLightsStage.LAST, LastGround.new(World.of_session(), BCityPage.facts_of(gs).model, RunEndLookData.shipped()), EndCampaign.lost(gs))
	if told != null:  # its house keeps the light it has as long as the camera sees it
		told.hand_over(false)
		told.carry_to(lights)
		lights.move_child(told, 0)
	lights.rested.connect(func() -> void:
		if told != null:
			told.leave(1.0)
			told.queue_free()
		run_end.let_go()
		_go_on.call_deferred())
	lights.play()


## The camera stands at the black door of our HQ, on the raid's board: up from there, and the city's page goes with the board.
func _fall(gs: BCampaignSession, city: BCityPage) -> void:
	city.round.rise_from_hq(EndCampaign.hq(gs, BCityPage.places()).ours, func() -> void:
		if not _holds:
			return
		fallen = Control.new()
		fallen.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(fallen)
		World.of_session().lend(fallen)  # before the page lets go of it
		_go_on.call_deferred())


func _go_on() -> void:
	if not _holds:
		return
	_holds = false
	over.emit()
