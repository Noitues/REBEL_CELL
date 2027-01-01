class_name BRunEnd
extends Control
## How a run of the campaign ends in the picture (storyboards D3, D4): it lays `RunEndStage` over the room the run ended in, waits for the player, asks for the
## move that goes on, and hands photo and Heat line to the city (`BCityPage.brings`). `BGame` asks it before it shows any page (`takes`). It reads the rules
## and changes nothing of them. The lost fight, or the last room just won, is still under it when it begins.

## A campaign move: the player goes on.
signal intent(move: String)
## The state on show has to be shown once more: this has let go of the screen.
signal over
## No page is under it any more.
signal fell
## The top bar comes and goes with the page that lies over the end, 0 .. 1.
signal bar(k: float)

const CONTINUE := "continue"

## What is on show now; null: no end.
var stage: RunEndStage = null
## False: every page comes as the port has it (tests of the street alone).
var on := true
## The city stands behind a stage that is gone, for a camera that still looks at the street: called once nobody sees it any more.
var _take_down := Callable()
var _edge := &""
## The last room's page: it drops away as TAKEN begins.
var _sheet: Control = null
## It has the screen: the player has not gone on yet.
var _holds := false
## The run has a reward: its page comes over TAKEN.
var _pays := false
var _loot: BLootOver = null
## The Heat line has so much of the picture's top: it is not in the photo.
const HEAT_LINE := 0.13
## The house as it stood when TAKEN came to rest (`_shoot`).
var _site: Texture2D = null
## The rules wait on their page of a lost room.
var _lost_page := false


func _init() -> void:
	name = "RunEnd"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## How the run in `room` has ended in `gs` (`RunEndStage`'s edges); empty: it goes on, or it was left.
static func edge_of(gs: BCampaignSession, room: BStage) -> StringName:
	var c := gs.c
	if c.screen == BCampaignState.SCREEN_REWARD and c.offer != null and c.offer.kind == StreetOfferState.K_LOST:
		return RunEndStage.NET if c.offer.saved else _down(room)
	if c.screen == BCampaignState.SCREEN_END and c.end_kind == "cell":
		return _down(room)
	if c.street == null and room.run != null and String(c.site(room.run.site).get("state", "")) == "claimed":
		return RunEndStage.TAKEN
	return &""


## Lost in a fight, which falls, or without one.
static func _down(room: BStage) -> StringName:
	return RunEndStage.DOWN if room.lock != null else RunEndStage.DOWN_STREET


## Shows the end of the run of `gs`, whose last room `room` still shows; `page` is the page over it. True while it has the screen; false: the caller shows its page
## (over the stage, when there is one: a run's reward comes over TAKEN).
func takes(gs: BCampaignSession, room: BStage, page: Control) -> bool:
	if stage != null:
		if _loot != null and not _holds and gs.c.screen != BCampaignState.SCREEN_NRWARD:
			_loot_goes()
		return _holds
	if not on or room.view == null or room.run == null or not room.view.rig.is_prepared():
		return false  # the game was loaded here: the page says it
	_edge = edge_of(gs, room)
	if _edge == &"" or (_edge == RunEndStage.TAKEN and room.run.at_their_hq):  # their HQ taken is the campaign's end
		return false
	_sheet = page if _edge == RunEndStage.TAKEN else null
	_lost_page = gs.c.screen == BCampaignState.SCREEN_REWARD
	_pays = gs.c.screen == BCampaignState.SCREEN_NRWARD
	_holds = true
	_begin(gs, room)
	return true


## Whether the page that comes now lies over the stage: a run's reward, over TAKEN.
func lies_under() -> bool:
	return stage != null and not _holds and _pays


## The run's reward `page` lies over the street now.
func lay_loot(page: BNetrunRewardView) -> void:
	page.show_site(_site)
	_site = null
	_loot = BLootOver.new(page, stage)
	_loot.moved.connect(bar.emit)
	_loot.gone.connect(_loot_gone)
	add_child(_loot)


## The Heat to show while the campaign's is `heat`: a run's end keeps the one the city last showed, for the city counts from there.
func heat_told(heat: int) -> int:
	return stage.heat_before() if stage != null else heat


## The papers are on their way out.
func pays_out() -> bool:
	return _loot != null and _holds


func _loot_goes() -> void:
	_holds = true
	_loot.page.reparent(self)
	_loot.page.set_anchors_preset(Control.PRESET_TOP_LEFT)  # it stays as large as it was
	_loot.leave.call_deferred()


func _loot_gone() -> void:
	_loot.page.queue_free()
	_loot.queue_free()
	_loot = null
	_holds = false
	bar.emit(1.0)
	over.emit()


## The city takes over what is on show in `room`, or null when nothing is. The street stays under the camera until `let_go`; all else of the run goes.
func hand_over(room: BStage) -> RunEndStage:
	var out := stage
	stage = null
	if out != null and room.view != null:
		_take_down = room.view.ground().leave_standing()
		room.leave(true)
	return out


## Nobody sees the street any more.
func let_go() -> void:
	if _take_down.is_valid():
		_take_down.call()
	_take_down = Callable()


## No city comes: what is on show goes at once.
func drop() -> void:
	if _loot != null and not _holds:
		_loot.queue_free()
		_loot = null
		bar.emit(1.0)
	if stage != null and not _holds:
		stage.leave(1.0)
		stage.queue_free()
		stage = null


## The campaign is left: nothing of the run's end stays, wherever it was. What comes next may be another campaign.
func forget() -> void:
	if _loot != null:
		if is_instance_valid(_loot.page) and is_ancestor_of(_loot.page):
			_loot.page.queue_free()
		_loot.queue_free()
		_loot = null
	if stage != null:
		stage.queue_free()
		stage = null
	_sheet = null
	_site = null
	_holds = false
	_pays = false
	_lost_page = false
	let_go()


func _begin(gs: BCampaignSession, room: BStage) -> void:
	var before := BCityPage.stood()
	var c := gs.c
	var from := before.heat if before != null else c.heat
	stage = RunEndStage.new()
	stage.again = gs.streets_started > 1
	add_child(stage)
	if _edge == RunEndStage.TAKEN and room.lock != null:
		room.lock.on_glass = false  # the camera leaves by the window: the ring is on the door
	if _sheet != null:
		for part in _sheet.get_children():
			if part is GlassScrim:
				(part as GlassScrim).visible = false  # it darkened the room for reading
		_sheet.reparent(stage)
	stage.setup(_edge, _place(room), {"class_id": room.run.who.get("class_id", &""), "id": StringName(String(room.run.who.get("name", ""))), "name": room.run.who.get("name", "")},
		{"from": mini(from, c.heat), "to": c.heat, "max": gs.K.lv("heatMax"), "marks": before.lines if before != null else ([] as Array[int])}, c.corp, _sheet)
	stage.page_next = _pays
	WorldPanels.left(stage)  # PAUSE, HQ and CREW stay the game's own: it knows this campaign and where it stands
	stage.verb_pressed.connect(_go_on)
	stage.rested.connect(_rested)
	stage.fell.connect(fell.emit)
	if _edge in RunEndStage.FROM_FIGHT and room.lock != null:  # the port's own CONTINUE is the look back at the lost fight: no second one
		stage.has_read()
		room.end_of_run = func(_gs: BCampaignSession) -> RunEndStage:
			room.losing.drained.connect(stage.play)
			return stage
		room.lose(gs)
		room.end_of_run = Callable()
	else:
		if _edge != RunEndStage.TAKEN:
			fell.emit()  # no fight that falls: the page goes at once
		stage.play.call_deferred()


func _place(room: BStage) -> EndPlace:
	var view := room.view
	if view is HelixRouteView:
		view.stand_behind(view.modulate.r)
		view.ground().set_room_walked(room.run.current, 0.0)
		(view as HelixRouteView).powers.hide()  # what the boss has left is no news any more
		var core := EndCore.new(view.ground().world, view.room_now(), (view as HelixRouteView).last_room)
		core.lift = EndWorld.fight_lifts(view)
		return core
	var node := room.run.current
	view.stand_behind(view.modulate.r)
	var lift := EndWorld.fight_lifts(view)
	if _edge != RunEndStage.TAKEN:  # the rules count a room as walked when it is entered: this one is not ours
		view.ground().set_room_walked(node, 0.0)
		view.ground().set_room_door(node, 0.0)
	var place := EndWorld.new(view.ground().world, String((view.data.rooms()[node] as Dictionary)["bay"]), view.room_now)
	place.lift = lift
	return place


## TAKEN is at rest: what the run brings lies over it now, and its own moves go on from here.
func _rested() -> void:
	if _pays:
		_site = _shoot()
		_holds = false
		over.emit.call_deferred()


## The house just taken, as it stands on the screen with our mark on it, for the report; null where it does not show.
func _shoot() -> Texture2D:
	var mark := stage.mark_box()
	var on := stage.size
	if not mark.has_area() or not Rect2(Vector2.ZERO, on).encloses(mark) or DisplayServer.get_name() == "headless":
		return null
	var seen := stage.get_viewport().get_texture().get_image()
	if seen == null or seen.is_empty():
		return null
	var k := Vector2(seen.get_size()) / on
	var free := stage.beside_photo(Rect2(0.0, on.y * HEAT_LINE, on.x, on.y * (1.0 - HEAT_LINE)), mark)
	var part := SitePhoto.cut(mark, free, BNetrunRewardView.SITE_SIZE)
	return ImageTexture.create_from_image(seen.get_region(Rect2i(part.position * k, part.size * k)))


func _go_on() -> void:
	_holds = false
	if _edge != RunEndStage.TAKEN and _lost_page:
		intent.emit(CONTINUE)
	else:
		over.emit()
