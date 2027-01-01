class_name RaidOfCampaign
extends Control
## The raid that waits in the campaign, played from the city's page and back to it (`RaidFromCity`). It reads the campaign and changes nothing in it: at the
## end it hands up what the player did as one move of the session (`intent`), and the rules play the same raid again from that.

## The campaign's move for a raid that is over: "raid_b:" and what was done in it (RaidBInput) as JSON.
signal intent(id: String)
## Its streets are found: `line` has their way now.
signal known
## What the campaign must keep of the raid in case the player leaves in the middle of it (`RaidLive.left_off`).
signal noted(left: Dictionary)
## A raid has shown something for the first time in this campaign; `seen`: all it has seen by now.
signal saw(seen: Array[String])
## The board stands with a hand of its own.
signal at_the_posts
## The city is the player's again, or, `lost`, the campaign is over with our HQ.
signal ended(lost: bool)

const GROUND: RaidBGroundData = preload("res://content/config/raid_b_ground.tres")
const RULES: RaidBData = preload("res://content/config/raid_b.tres")
const BOOK := RaidBoardBook.PATH

var gs: BCampaignSession
var trip: RaidFromCity
var _looked_at := -1  # with so many moves the campaign was asked what comes of it
var waits: RaidBWaiting
var _page: BCityPage
var _panels: RaidPanels
var _reads := RaidBCampaign.in_the_city()
var _scout: RaidBScout
var _goes := false
## It was left in the middle, and goes on from there.
var _resumes := false
var _hand: Dictionary = {}  # see `hand`; `_hand_bag`: as `_bag`, when it was counted
var _hand_bag: Array = []
var _bag: Array = []  # what of the MARKET, and which upgrades, are in the raid as it is made now


## The raid that waits in the campaign of `page`; its streets are looked for at once.
func _init(page: BCityPage) -> void:
	name = "RaidOfCampaign"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page = page
	gs = page.gs
	_resumes = not gs.raid_left.is_empty()
	waits = _reads.waiting(gs, GROUND.last_kind)
	if waits == null:
		set_process(false)
		return
	var ground := RaidBFought.ground()
	_scout = RaidBScout.new(ground, RaidBFought.city())
	_scout.ask(waits.stand, waits.kind, waits.hard)


static func _map() -> RaidBoardCity:
	var meshes := CityMeshes.of_session()
	meshes.open((load(TitleCityLook.CONFIG_PATH) as TitleCityLook).city, RaidBoardView.LOOK)
	return meshes.borrow_far().city


## The player takes it up: it is announced as soon as its streets are found.
func play() -> void:
	_goes = true
	waits = _reads.waiting(gs, GROUND.last_kind)  # the player may have been to the MARKET or chosen an upgrade since; the streets stay as they are
	if trip != null and _bag != _bag_of(waits.stand):
		trip.queue_free()
		trip = null
		_prepare()
	if trip != null:
		set_process(not _may_go())
		if not is_processing():
			_announce()


## Where they go, and once that is found by which way, as the map shows a raid (CityViewModel.raid).
func line() -> Dictionary:
	return trip.line() if trip != null else {"to": to_of(gs), "way": PackedVector2Array()}


## What the traps do in the raid that waits, by kind; empty until its streets are found.
func trap_words() -> Dictionary:
	return trip.live.model.data.get("trap_words", {}) if trip != null else {}


## What the board's cards say at first, by kind (`RaidBShop.ROADBLOCK` and the traps), with what is bought and chosen by now; empty until its streets are found.
func hand() -> Dictionary:
	if trip == null:
		return {}
	var now := _reads.waiting(gs, GROUND.last_kind)
	if now != null and (_hand.is_empty() or _hand_bag != _bag_of(now.stand)):
		_hand_bag = _bag_of(now.stand)
		var order := _scout.order().copy()
		RaidBShop.hand_over(now.stand, order)
		var s := RaidB.open(order, _scout.next.ground, RULES).state
		var f := {"phase": RaidBPicture.PHASES[s.phase], "stock": {"roadblocks": RaidBPlacing.left(s), "traps": s.kit}, "used_up": {"roadblock": false, "trap": false}}
		var corners := RaidBLaying.corners_by_kind(s)
		if not corners.is_empty():
			f["trap_corners"] = corners
		_hand = {}
		for c: Array in RaidBoardView.CARDS:
			_hand[c[0]] = RaidBoardHands.count(f, c[0])
	return _hand


## The place the next raid on the campaign of `session` comes for.
static func to_of(session: BCampaignSession) -> int:
	var ground := RaidBFought.ground()
	return RaidBNext.new(ground).aim(RaidBFought.city(), RaidBCampaign.in_the_city().stand(session.c, session.c.raid_b))


static func _bag_of(stand: RaidBStand) -> Array:
	return [stand.bag_blocks, Array(stand.bag_traps), Array(stand.upgrades)]


func _process(_delta: float) -> void:
	if trip == null and _scout.ready():
		_prepare()
	if trip != null and not _goes:
		set_process(false)
	elif trip != null and _may_go():
		set_process(false)
		_announce()


## A raid that was left waits until all of it is done again and the camera has come from the title.
func _may_go() -> bool:
	return not _resumes or trip.live.is_caught_up() and RunBridge.under_way() == null


func _prepare() -> void:
	var order := _scout.order()
	if order == null:
		push_error("RaidOfCampaign: no way leads to us")
		ended.emit(false)
		return
	RaidBShop.hand_over(waits.stand, order)
	_make(order)
	if _resumes and not trip.live.take_up(gs.raid_left):
		push_warning("RaidOfCampaign: the raid that was left cannot be done again; it begins anew")
		trip.free()
		_resumes = false
		_make(order)
	known.emit()


func _make(order: RaidBOrder) -> void:
	_bag = _bag_of(waits.stand)
	trip = RaidFromCity.new(_page.round, _city_after)
	add_child(trip)
	trip.prepare(_scout.next.ground, order, RULES, waits.stand, _comes, _map(), RaidBoardBook.read(BOOK), [], waits.is_extra)


func _announce() -> void:
	var model := _page.round.view.model
	trip.over.connect(_over)
	trip.at_the_posts.connect(_at_the_posts)
	trip.live.noted.connect(func() -> void: noted.emit(trip.live.left_off()))
	trip.live.noted.connect(_look_ahead)
	trip.live.finished.connect(_look_ahead)
	trip.seen = gs.raid_seen.duplicate()
	trip.live.saw.connect(saw.emit)
	_page.round.free.connect(ended.emit.bind(false), CONNECT_ONE_SHOT)
	_page.round.hq_fell.connect(func(_r: RaidOverRecord) -> void: ended.emit(true), CONNECT_ONE_SHOT)
	if _resumes:
		trip.resume(model, waits.stand.raids == 0)
	else:
		trip.play(model, model.heat, waits.stand.raids == 0)


## The board is the player's: PAUSE, HQ and CREW say what the raid says, and the campaign knows that it has begun.
func _at_the_posts() -> void:
	var book := trip.live.model.book
	_panels = RaidPanels.mount(trip, trip.board, func(_mode: StringName) -> PanelFacts: return RaidPanelFacts.of(gs, _page.facts, book))
	noted.emit(trip.live.left_off())
	_look_ahead()
	at_the_posts.emit()


## The raid is over while its board still stands: the campaign works out meanwhile what comes of it.
func _look_ahead() -> void:
	if trip.live.raid.state.phase == RaidBState.Phase.DONE and trip.live.moves.size() != _looked_at:
		_looked_at = trip.live.moves.size()
		RaidBFought.look_ahead(gs, RaidBFought.moves_of(JSON.stringify(trip.live.moves)))  # as they will be handed over


## [kind, hard] of the raid after this one.
func _comes(_then: RaidBStand) -> Array:
	var next := _reads.following(gs, GROUND.last_kind)
	return [next.kind, next.hard]


func _over(_a: RaidBAftermath) -> void:
	_panels.queue_free()  # the board goes: the city has the screen again
	intent.emit(RaidBFought.MOVE + ":" + JSON.stringify(trip.live.moves))


## The rules have answered: the city as the campaign has it now.
func _city_after(_record: RaidOverRecord) -> CityViewModel:
	return BCityPage.facts_of(gs).model
