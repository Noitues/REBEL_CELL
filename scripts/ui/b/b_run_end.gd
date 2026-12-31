class_name BRunEnd
extends Control
## How a run of the campaign ends in the picture (storyboards D3, D4): it lays `RunEndStage` over the room the run ended in, waits for the player, asks for the
## move that goes on, and hands photo and Heat line to the city (`BCityPage.brings`). `BGame` asks it before it shows any page (`takes`). It reads the rules
## and changes nothing of them. The lost fight, or the last room just won, is still under it when it begins.

## A campaign move: the player goes on.
signal intent(move: String)
## The state on show has to be shown once more: this has let go of the screen.
signal over
## The lost fight has fallen: its page and its lock go.
signal fell

const CONTINUE := "continue"
## The ring's empty middle as a share of its radius: the photo comes out of it.
const HUB := 0.56

## What is on show now; null: no end.
var stage: RunEndStage = null
## The city stands behind a stage that is gone, for a camera that still looks at the street: called once nobody sees it any more.
var _take_down := Callable()
var _edge := &""
var _fight: FwFightScreen = null
## The last room's page: it drops away as TAKEN begins.
var _sheet: Control = null
## It has the screen: the player has not gone on yet.
var _holds := false
## The run has a reward: its page comes over TAKEN.
var _pays := false
## The rules wait on their page of a lost room.
var _lost_page := false


func _init() -> void:
	name = "RunEnd"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)


## How the run in `room` has ended in `gs` (`RunEndStage`'s edges); empty: it goes on, or it was left.
static func edge_of(gs: BCampaignSession, room: BStage) -> StringName:
	var c := gs.c
	if c.screen == BCampaignState.SCREEN_REWARD and c.offer != null and c.offer.kind == StreetOfferState.K_LOST:
		return RunEndStage.NET if c.offer.saved else RunEndStage.DOWN
	if c.screen == BCampaignState.SCREEN_END and c.end_kind == "cell":
		return RunEndStage.DOWN
	if c.street == null and room.run != null and String(c.site(room.run.site).get("state", "")) == "claimed":
		return RunEndStage.TAKEN
	return &""


## Shows the end of the run of `gs`, whose last room `room` still shows; `page` is the page over it. True while it has the screen; false: the caller shows its page
## (over the stage, when there is one: a run's reward comes over TAKEN).
func takes(gs: BCampaignSession, room: BStage, page: Control) -> bool:
	if stage != null:
		return _holds
	if room.view == null or room.run == null or not room.view.rig.is_prepared():
		return false  # their HQ has no street, or the game was loaded here: the page says it
	_edge = edge_of(gs, room)
	if _edge == &"":
		return false
	_fight = page as FwFightScreen
	_sheet = page if _edge == RunEndStage.TAKEN else null
	_lost_page = gs.c.screen == BCampaignState.SCREEN_REWARD
	_pays = gs.c.screen == BCampaignState.SCREEN_NRWARD
	_holds = true
	_begin(gs, room)
	return true


## Whether the page that comes now lies over the stage: a run's reward, over TAKEN.
func lies_under() -> bool:
	return stage != null and not _holds and _pays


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
	if stage != null and not _holds:
		stage.leave(1.0)
		stage.queue_free()
		stage = null


func _begin(gs: BCampaignSession, room: BStage) -> void:
	var before := BCityPage.stood()
	var c := gs.c
	var from := before.heat if before != null else c.heat
	stage = RunEndStage.new()
	add_child(stage)
	if _sheet != null:
		for part in _sheet.get_children():
			if part is GlassScrim:
				(part as GlassScrim).visible = false  # it darkened the room for reading
		_sheet.reparent(stage)
	stage.setup(_edge, _place(room), {"class_id": room.run.who.get("class_id", &""), "id": StringName(String(room.run.who.get("name", ""))), "name": room.run.who.get("name", "")},
		{"from": mini(from, c.heat), "to": c.heat, "max": gs.K.lv("heatMax"), "marks": before.lines if before != null else ([] as Array[int])}, c.corp, _sheet)
	stage.photo_due.connect(_lay_fight.bind(room))
	stage.verb_pressed.connect(_go_on)
	stage.rested.connect(_rested)
	stage.fell.connect(func() -> void:
		room.lock_falls()
		fell.emit())
	set_process(true)


## The last turn is still played on the ring: the end comes after it.
func _process(_delta: float) -> void:
	if is_instance_valid(_fight) and _fight.view.is_playing():
		return
	set_process(false)
	if stage != null:  # none yet: this has just come into the tree
		stage.play()


func _place(room: BStage) -> EndPlace:
	var view := room.view
	var node := room.run.current
	view.stand_behind(view.modulate.r)
	var lift := EndWorld.fight_lifts(view)
	if _edge != RunEndStage.TAKEN:  # the rules count a room as walked when it is entered: this one is not ours
		view.ground().set_room_walked(node, 0.0)
		view.ground().set_room_door(node, 0.0)
	var place := EndWorld.new(view.ground().world, String((view.data.rooms()[node] as Dictionary)["bay"]), view.room_now)
	place.lift = lift
	return place


func _lay_fight(room: BStage) -> void:
	if not is_instance_valid(_fight):
		return
	var hub := Rect2()
	if room.lock != null:
		var ring := room.lock.ring_px()
		var wide := Vector2.ONE * float(ring["radius"]) * HUB
		hub = Rect2((ring["center"] as Vector2) - wide * 0.5, wide)
	stage.lay_fight(_fight, _picture(), hub)


## The screen as it stands (null: there is none).
func _picture() -> Texture2D:
	if DisplayServer.get_name() == "headless":
		return null
	return ImageTexture.create_from_image(get_viewport().get_texture().get_image())


## TAKEN is at rest: what the run brings lies over it now, and its own moves go on from here.
func _rested() -> void:
	if _pays:
		stage.verb.hide()
		_holds = false
		over.emit.call_deferred()


func _go_on() -> void:
	_holds = false
	if _edge != RunEndStage.TAKEN and _lost_page:
		intent.emit(CONTINUE)
	else:
		over.emit()
