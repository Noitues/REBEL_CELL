class_name RaidOfCampaign
extends Control
## The raid that waits in the campaign, played from the city's page and back to it (`RaidFromCity`). It reads the campaign and changes nothing in it: at the
## end it hands up what the player did as one move of the session (`intent`), and the rules play the same raid again from that.

## The campaign's move for a raid that is over: "raid_b:" and what was done in it (RaidBInput) as JSON.
signal intent(id: String)
## The city is the player's again, or, `lost`, the campaign is over with our HQ.
signal ended(lost: bool)

const MOVE := "raid_b:"
const GROUND: RaidBGroundData = preload("res://content/config/raid_b_ground.tres")
const RULES: RaidBData = preload("res://content/config/raid_b.tres")
const BOOK := "res://content/config/raid_board_book.json"

static var _ground: RaidBGround
static var _city := ""

var gs: BCampaignSession
var trip: RaidFromCity
var waits: RaidBWaiting
var _page: BCityPage
var _reads := RaidBCampaign.in_the_city()
var _scout: RaidBScout
var _goes := false


## The raid that waits in the campaign of `page`; its streets are looked for at once.
func _init(page: BCityPage) -> void:
	name = "RaidOfCampaign"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page = page
	gs = page.gs
	set_process(false)
	waits = _reads.waiting(gs, GROUND.last_kind)
	if waits == null:
		return
	var ground := the_ground()
	_scout = RaidBScout.new(ground, ground.the_city())
	_scout.ask(waits.stand, waits.kind, waits.hard)


## The city as the raid's rules see it: made once, from the city the campaign is played on.
static func the_ground() -> RaidBGround:
	var path := (load(TitleCityLook.CONFIG_PATH) as TitleCityLook).city
	if _ground == null or _city != path:
		_city = path
		_ground = RaidBGround.new(RaidBCity.new(_map(), GROUND), GROUND)
	return _ground


static func _map() -> RaidBoardCity:
	var meshes := CityMeshes.of_session()
	meshes.open((load(TitleCityLook.CONFIG_PATH) as TitleCityLook).city, RaidBoardView.LOOK)
	return meshes.borrow_far().city


## The player takes it up: it is announced as soon as its streets are found.
func play() -> void:
	_goes = true
	set_process(true)


func _process(_delta: float) -> void:
	if _goes and _scout.ready():
		_goes = false
		set_process(false)
		_announce()


func _announce() -> void:
	var order := _scout.order()
	if order == null:
		push_error("RaidOfCampaign: no way leads to us")
		ended.emit(false)
		return
	RaidBShop.hand_over(waits.stand, order)
	var model := _page.round.view.model
	trip = RaidFromCity.new(_page.round, _city_after)
	add_child(trip)
	trip.over.connect(_over)
	_page.round.free.connect(ended.emit.bind(false), CONNECT_ONE_SHOT)
	_page.round.hq_fell.connect(func(_r: RaidOverRecord) -> void: ended.emit(true), CONNECT_ONE_SHOT)
	trip.announce(_scout.next.ground, order, RULES, waits.stand, _comes, model, _map(), RaidBoardBook.read(BOOK), model.heat, gs.c.raid_b == null,
		CityViewModel.NOWHERE, [], waits.is_extra)


## [kind, hard] of the raid after this one.
func _comes(_then: RaidBStand) -> Array:
	var next := _reads.following(gs, GROUND.last_kind)
	return [next.kind, next.hard]


func _over(_a: RaidBAftermath) -> void:
	intent.emit(MOVE + JSON.stringify(trip.live.moves))


## The rules have answered: the city as the campaign has it now.
func _city_after(_record: RaidOverRecord) -> CityViewModel:
	return BCityPage.facts_of(gs).model
