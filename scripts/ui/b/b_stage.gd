class_name BStage
extends Control
## Where a run is seen: the street and the rooms of the one `World` behind the game's pages (docs/handoff/raid_reintegration/JOIN_PLAN.md, slice 1). `BGame`
## shows it every state after a move (`show_run`); it moves the camera, says when a page may lie over the room (`page_due`) and when one goes (`page_leaves`), and
## tells which room was chosen (`intent`). It changes nothing of the game. Without a picture (headless) every way ends at once.

## A campaign move: the chosen room.
signal intent(move: String)
## The page of the screen on show may be laid over the room now.
signal page_due
## The page on show goes: whoever has it hands it over as `RoomPassage.carry` takes it, or puts it away (`carried` false).
signal page_leaves(carried: bool)
## The bar and everything else of the street's page: `k` of it there.
signal ui_changed(k: float)
## The page of a won fight fades off the lock: `k` of it is there.
signal page_fades(k: float)
## The page over the street slides in: `k` of its way (`RoomPassage.page_slides`).
signal page_slides(k: float)
## The state on show has to be shown once more: the street it waited for stands.
signal stands

## The pages whose things stay lying in the room when we leave it.
const LEFT_IN_ROOM: Array[String] = [BCampaignState.SCREEN_REWARD, BCampaignState.SCREEN_SAFE]
## The signs of the street come in once it stands (s).
const SIGNS_S := 0.2
## What an elite is, in a line at its window, until one was fought (its pay: `FwSeamConfigData.elite_win_credits`, an implant with the reward).
const ELITE_NOTE := "Harder. More credits and an implant."

var view: WorldRouteView = null
var passage: RoomPassage = null
## The lock on the door of the room of a fight, and its opening while and after that is won.
var lock: RoomLock = null
var opening: LockOpening = null
## What a lost fight leaves on the door: the ring, all of it theirs, and an empty hub.
var losing: LockLosing = null
## The page going off a door that stays shut.
var staying: LockStays = null
## `func(gs: BCampaignSession) -> RunEndStage`: makes the picture a run ends with, already played, when its fight was just lost; null: the page of the screen comes
## instead. Empty until the run's end is joined (slice 5).
var end_of_run := Callable()
## The run as it was shown last; null in no run.
var run: RunOnStreet = null
## The page of the fight we are on our way to.
var page_ahead := FightPageAhead.new()

var _key := ""
## A street stands in the World that is ours to take down.
var _kept := false
var _screen := ""
var _in_room := false
var _wheel: Dictionary = {}
var _print: RingPicture = null
var _fight: FwFightScreen = null
var _pick := ""
var _left_screen := ""
var _held: PictureHold = null


func _init() -> void:
	name = "Stage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(page_ahead)


## True where runs are played on the World: it can be seen, or a test wants it.
static func is_on() -> bool:
	return RunWorld.forced or RunWorld.is_on() and CityView3D.can_render()


## Shows the run of `gs` as it is now. False: this is no run in a street of the World, the caller shows its screen by itself.
func show_run(gs: BCampaignSession) -> bool:
	var now := RunOnStreet.of(gs) if is_on() and gs.c.screen in BCampaignSession.STREET_SCREENS else null
	if not RunBridge.takes(now):
		leave(BCityPage.awaits(gs) or gs.c.screen == BCampaignState.SCREEN_END and BEndPage.is_on())
		return false
	var key := "%d %s %d" % [gs.c.seed, now.site, gs.c.street.street_no]
	if key != _key:
		leave()
		if not _open(now, key):
			return false
	run = now
	view.new_to_player({CityMapOverlay.KIND_ELITE: ELITE_NOTE} if now.elite_new else {})
	view.ask_again(now.room_new)
	_left_screen = _screen
	_screen = gs.c.screen
	if not run.in_room:
		_to_street()
	elif not view.rig.is_prepared():
		return true  # taken up again in a room: the street has to stand first, then `_stands` goes on
	else:
		_to_room(gs)
	return true


## The run is over or put away: the street goes. `keep`: it stays standing in the World, because the city takes the camera up out of it (`BCityPage`).
func leave(keep: bool = false) -> void:
	page_ahead.drop()
	_let_go()
	_drop_passage()
	_shut()
	if view != null:
		view.queue_free()
		view = null
		_kept = true
	if _kept and not keep:
		var bridge := RunBridge.under_way()
		if bridge == null:
			_drop_kept()
		else:
			bridge.tree_exited.connect(_drop_kept, CONNECT_ONE_SHOT)  # its picture still shows the street
	run = null
	_key = ""
	_in_room = false


func _drop_kept() -> void:
	if _kept:
		_kept = false
		World.of_session().drop_street()


## The fight on show is `fight`: it stands in the room and its ring is the lock.
func stage_fight(fight: FwFightScreen) -> void:
	fight.view.wheel.clear = true
	if _print != null:
		_print.queue_free()
		_print = null
	_wheel = fight.view.wheel.painted_model()
	_fight = fight


## The ring as the fight shows it now: its last turn has been played since the page was laid. Another ring than that under the fight's name would take the
## fight's own picture away while it fades.
func _ring_now() -> Dictionary:
	return _fight.view.wheel.painted_model() if is_instance_valid(_fight) else _wheel


## True once the room's lock has been broken.
func is_open() -> bool:
	return opening != null


## True when the picture of the run can be seen: its street stands.
func is_ready() -> bool:
	return view == null or view.rig.is_prepared()


## The lock on show; it is not the stage's any more.
func give_lock() -> RoomLock:
	var out := lock
	lock = null
	return out


## The ring of the fight on show as it stands, for the one who takes it into the tree; null: there was none.
func ring_picture() -> RingPicture:
	return null if _wheel.is_empty() else RingPicture.of(_wheel, "live")


## The picture of that ring for a page that tells of the fight (null: none). It is the stage's until the next fight.
func ring_print() -> Texture2D:
	if _print == null and not _wheel.is_empty():
		_wheel = _ring_now()
		_print = RingPicture.of(_wheel, "live")
		_print.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE  # it outlives the page; unseen it must cost nothing
		add_child(_print)
	return _print.get_texture() if _print != null else null


## The hub of that ring on the screen (px).
func hub_box() -> Rect2:
	if lock == null or _wheel.is_empty():
		return Rect2()
	var at := lock.ring_px()
	var r := float(at["radius"]) * float(_wheel["geometry"]["R0"]) / float(_wheel["geometry"]["R1"])
	return Rect2((at["center"] as Vector2) - Vector2(r, r), Vector2(r, r) * 2.0)


## True while the camera is on its way into a room or out of it.
func moving() -> bool:
	return passage != null and passage.playing


# --- The street -------------------------------------------------------------------------------

func _open(now: RunOnStreet, key: String) -> bool:
	var route := RunWorld.route(now, size)
	if route.error != "":
		push_warning("BStage: the street of %s does not stand in the World (%s)" % [now.site, route.error])
		return false
	_key = key
	_kept = false
	view = HelixRouteView.new() if route is HelixRouteData else WorldRouteView.new()
	view.name = "Street"
	add_child(view)
	view.setup(route, null, now.current, now.visited, now.options)
	if view is WorldRouteView:
		(view as WorldRouteView).name_enemies(now.enemies)
	if view is HelixRouteView:
		(view as HelixRouteView).tell(now.facts())
	view.node_selected.connect(_on_selected)
	view.node_confirmed.connect(_go)
	view.ready_to_show.connect(_stands)
	if not view.rig.is_prepared():
		view.fade_signs(0.0)  # no frames and no pencil on bare walls
		_held = PictureHold.over(self)
	return true


## The street stands now: a run that was taken up again in a room goes in there.
func _stands() -> void:
	_let_go()
	if Motion.animating() and run != null and not run.in_room:
		view.create_tween().tween_method(view.fade_signs, 0.0, 1.0, SIGNS_S)
	else:
		view.fade_signs(1.0)
	if run != null and run.in_room and not _in_room:
		stands.emit()


func _let_go() -> void:
	if is_instance_valid(_held):
		_held.let_go()
	_held = null


func _on_selected(id: String) -> void:
	if id == _pick:
		_go(id)
	else:
		_pick = id


func _go(id: String) -> void:
	_pick = ""
	if run != null and id in run.options:
		intent.emit("go:" + id)


func _to_street() -> void:
	page_ahead.drop()
	_pick = ""
	if _in_room:
		if staying != null or opening != null and opening.playing:
			pass  # it goes out when the page is off the door
		elif _left_screen == BCampaignState.SCREEN_FIGHT and lock != null and opening == null:
			_off_the_door()
		else:
			_go_out()
	elif not moving():
		page_leaves.emit(false)
		view.set_run_state(run.current, run.visited, run.options)


func _go_out() -> void:
	_in_room = false
	_begin(RoomPassage.OUT)


## A fight that pays nothing is over (the guided one): won, its ring breaks as any other; else the page goes and the ring stays on the door. Then out.
func _off_the_door() -> void:
	if is_instance_valid(_fight) and _fight.controller.state.outcome == "win":
		_open_lock(_go_out)
		return
	staying = LockStays.new()
	staying.page_fades.connect(func(k: float) -> void: page_fades.emit(k))
	staying.gone.connect(_go_out)
	add_child(staying)
	staying.start(lock, _ring_now())


# --- The rooms --------------------------------------------------------------------------------

func _to_room(gs: BCampaignSession) -> void:
	var fight := _screen == BCampaignState.SCREEN_FIGHT
	if not _in_room:
		_in_room = true
		var fresh: bool = passage == null and view.run_state()["current"] != run.current  # else it was taken up again here
		# The rules count a room as walked when it is entered; to be seen it is ours when it is won.
		var ours := run.visited.filter(func(id: String) -> bool: return id != run.current or _screen == BCampaignState.SCREEN_REWARD)
		view.set_run_state(run.current, ours, [], false)
		var way := _way_in(fight, fresh)
		if fight:
			_hang_lock(way)
		_begin(way)
		if fight and lock == null and view is HelixRouteView:
			lock = (view as HelixRouteView).last_lock()
		if fight:
			_bake_hand(gs)  # the lock is there by now, the last room's too: its ring hangs on it
	elif fight and not view.has_room() and not is_instance_valid(lock):  # their HQ's last room is no hall of the street: its ring says that we are in it
		_hang_lock("in_fight")
		_bake_hand(gs)
		_begin("in_fight")  # a terminal's page turned into a fight: now the camera goes in
	elif moving() and passage.way == RoomPassage.Way.IN:
		pass  # its page comes with the camera, as it is then
	elif opening != null and opening.playing or losing != null:
		pass  # its page lies over the open store; a lost fight's comes when all of the ring is theirs
	elif _left_screen == BCampaignState.SCREEN_FIGHT and _screen == BCampaignState.SCREEN_REWARD and lock != null:
		if gs.c.offer != null and gs.c.offer.kind == StreetOfferState.K_LOST:
			lose(gs)
		else:
			_open_lock()
			if gs.c.offer != null and not gs.c.offer.loot.is_empty():
				_bake_faces(Array(gs.c.offer.cards), gs.ss.four_wedge())  # while the lock opens
	else:
		if fight and is_open():
			_shut()  # the next one waits in the same room
			_hang_lock("in_fight")
		page_due.emit()


## The ring hangs on the door before there is a page. The faces of the first hand are drawn while the camera is on its way: the fight begins with its stickers, not with plain plates.
func _bake_hand(gs: BCampaignSession) -> void:
	var fw: FwStreetAdapter = gs.ss.fw if gs.ss != null else null
	if fw == null:
		return
	var ring := FwWheelModel.from_fight(fw.state, fw.content)
	FwWedgeStore.ahead([ring])
	# one thing in a frame, the ring first
	if lock != null and Motion.animating():
		await _hang_ring(ring)
		if not is_inside_tree():
			return
	await get_tree().process_frame
	FwFightUi.operative_look()  # the plate
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if is_inside_tree():
		_bake_faces(fw.state.hand + fw.state.draw_pile, fw.content)  # the cards of the next turns too
		if moving() and passage.way == RoomPassage.Way.IN and not passage.has_sent_page():
			page_ahead.body = get_parent().get_node_or_null(^"Body") as Control  # the game's frame for its pages
			page_ahead.start(fw.state, fw.content)


## The ring comes on the door as soon as it is painted: the camera is still far away.
func _hang_ring(ring: Dictionary) -> void:
	var on := lock
	var painted := false
	while not painted:
		await get_tree().process_frame
		if not is_inside_tree() or not is_instance_valid(on) or lock != on:
			return
		painted = FwWedgeStore.is_ready(ring)
	var picture := RingPicture.of(ring, "door")
	on.add_child(picture)
	on.face = picture.get_texture()


func _bake_faces(ids: Array, of: FwContent) -> void:
	for id: String in ids:
		if not is_inside_tree():
			return
		if FwCardView.has_art(id):
			FwCardView.baked_texture(self, id, of.cards.get(id) as FwCardData)  # all at once: they share out the time of the frames themselves


func _hang_lock(way: String) -> void:
	_shut()
	lock = RoomLock.hang(view, run.current, StreetRouteConfigData.shipped().passages[way])


func _open_lock(then: Callable = page_due.emit) -> void:
	opening = LockOpening.new()
	opening.page_fades.connect(func(k: float) -> void: page_fades.emit(k))
	opening.opened.connect(then)
	add_child(opening)
	opening.start(lock, _ring_now())


## What was ours on the ring goes, the room turns dark, the door stays shut. Then the run's end has the picture, if there is one, else the page of the screen.
func lose(gs: BCampaignSession) -> void:
	losing = LockLosing.new()
	losing.page_fades.connect(func(k: float) -> void: page_fades.emit(k))
	add_child(losing)
	var end: RunEndStage = end_of_run.call(gs) if end_of_run.is_valid() else null
	if end == null:
		losing.drained.connect(func() -> void: page_due.emit())
	else:
		end.photo_due.connect(func() -> void: end.lay_fight(losing, losing.picture(), losing.hub_box()))
		end.fell.connect(_shut.bind(true))
	losing.start(lock, _ring_now())


## The lock and what is left of the ring go. `ended`: the run is lost; the door of their HQ's last room keeps its lock then, for it opens on the way out (`EndCore`).
func _shut(ended: bool = false) -> void:
	if opening != null:
		opening.queue_free()
		opening = null
	if losing != null:
		losing.queue_free()
		losing = null
	if staying != null:
		staying.queue_free()
		staying = null
	if is_instance_valid(lock):
		if ended and view is HelixRouteView and (view as HelixRouteView).last_lock() == lock:
			lock.face = null
		elif not lock.stays:
			lock.take_down()
	lock = null


func _way_in(fight: bool, fresh: bool) -> String:
	if fight and view is HelixRouteView and (view as HelixRouteView).climb().is_crown(run.current):
		return "in_fight"  # the last room keeps its light: no elite's heartbeat in the dark
	var room: Dictionary = view.data.rooms()[run.current]
	var way := RoomPassage.way_in_of(String(room["kind"]), bool(room["elite"]) and fresh, true)
	if fight:
		return way if way in ["in_fight", "in_elite", "in_rack"] else "in_fight"
	return way if way in ["in_shop", "in_page"] else "in_still"


func _begin(way: String) -> void:
	_drop_passage()
	passage = RoomPassage.new()
	passage.options_source = func() -> Array: return run.options if run != null else []
	passage.page_due.connect(_on_page_due)
	passage.ui_changed.connect(func(k: float) -> void: ui_changed.emit(k))
	passage.door_shuts.connect(func(k: float) -> void:
		if lock != null:
			lock.shut(k))
	passage.beats.connect(func(k: float) -> void:
		if lock != null:
			lock.beat(k))
	passage.page_shows.connect(func(k: float) -> void: page_fades.emit(k))
	passage.page_slides.connect(func(k: float) -> void: page_slides.emit(k))
	passage.ended.connect(func(_skipped: bool) -> void:
		if passage.way == RoomPassage.Way.OUT:
			_shut()
		passage = null
		ui_changed.emit(1.0))
	add_child(passage)
	if way == RoomPassage.OUT and is_instance_valid(lock):
		lock.on_glass = false  # from the street the ring is seen through the window only
	passage.start(view, run.current, way)


func _on_page_due() -> void:
	if passage.way == RoomPassage.Way.IN:
		page_due.emit()
		return
	page_leaves.emit(passage.playing and _left_screen in LEFT_IN_ROOM and passage.view.passage_wall().has_area())
	view.set_run_state(run.current, run.visited, run.options)


func _drop_passage() -> void:
	if passage != null and is_instance_valid(passage):
		passage.drop()
	passage = null
