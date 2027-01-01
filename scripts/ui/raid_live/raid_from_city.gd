class_name RaidFromCity
extends Control
## A raid of the campaign from the city map and back to it, one camera all the way: it comes to hand over the city (RaidAtHandCity), the
## map tips down to the posts (RaidToPosts), it is played by its rules (RaidLive), and the round takes the camera back up (CityRound).
## It works out no rule and changes no campaign: `over` hands up what the raid did, and the owner answers with the city after it.

## The order is there and waits for the player.
signal ready_to_go
## The board is the player's.
signal at_the_posts
## The player leaves the board: the campaign as the raid leaves it. Before the camera moves.
signal over(aftermath: RaidBAftermath)

var live := RaidLive.new()
var coming: RaidAtHandCity
var board: RaidBoardView
var posts: RaidToPosts
var _round: CityRound
## func(record: RaidOverRecord) -> CityViewModel: the city after the raid (CityRound.raid_on).
var _city_after: Callable
var _id := ""
var _site := 0
var _sites: Array[int] = []
var _ways: Array[PackedVector2Array] = []
var _near: CityNear = null  # the raid's own city, from `_set_up` to `_down`
var _houses: RaidHousesAhead  # made while the city is in the picture
var _first := false  # the campaign has had no raid before
## What the campaign has seen in raids before (`BCampaignSession.raid_seen`).
var seen: Array[String] = []


func _init(round_: CityRound, city_after: Callable) -> void:
	name = "RaidFromCity"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_round = round_
	_city_after = city_after
	add_child(live)
	live.left.connect(_leave)


## `prepare` and `play` in one.
func announce(ground: RaidBGround, order: RaidBOrder, rules: RaidBData, stand: RaidBStand, comes: Callable, city: CityViewModel, map: RaidBoardCity, book: RaidBoardBook,
		heat: float, first: bool, won: int = CityViewModel.NOWHERE, known: PackedStringArray = [], extra: bool = false) -> void:
	prepare(ground, order, rules, stand, comes, map, book, known, extra)
	play(city, heat, first, won)


## Makes the raid of `order`, before anything of it is shown. `stand`: the campaign it was made from; `comes`: see RaidLiveAfter.
func prepare(ground: RaidBGround, order: RaidBOrder, rules: RaidBData, stand: RaidBStand, comes: Callable, map: RaidBoardCity, book: RaidBoardBook,
		known: PackedStringArray = [], extra: bool = false) -> void:
	live.after = RaidLiveAfter.new(ground, stand, comes, extra)
	live.prepare(RaidB.open(order, ground, rules), map, book, known)
	var model := live.model
	_id = "live %d %d" % [stand.raids, order.seed_number]
	CityMeshes.of_session().prepare_near(_id, model)
	_houses = RaidHousesAhead.new(model, RaidBoardView.LOOK)
	set_process(true)
	var sites: Array[int] = []
	for g: Dictionary in model.data["targets"]:
		sites.append(int(g["id"]))
	_sites = sites
	_site = sites.back()
	_ways = []
	if _sites.size() > 1:
		var stage: CityViewGround = _round.view.stage
		var goals: Array[Vector2] = []
		goals.assign(_sites.map(stage.at))
		var signs: Array[Vector2] = []
		signs.assign(_round.view.model.ours.map(stage.at))
		_ways = RaidWays.apart(map, model.corners[int(model.data["entry"])], goals, stage.at(CityViewModel.HOME), signs, _round.view.look.ways_clear)
		return
	for way: Array in model.frames[0]["routes"]:
		_ways.append(model.path(way))


func _process(_delta: float) -> void:
	set_process(_houses != null and not _houses.step())


## Where they go and how, as the map shows a raid (CityViewModel.raid).
func line() -> Dictionary:
	var out := {"to": _site, "way": _ways.back() if _ways.size() == _sites.size() else PackedVector2Array()}
	if _sites.size() > 1:
		out["all"] = range(_sites.size()).map(func(i: int) -> Dictionary: return {"to": _sites[i], "way": _ways[i]})
	return out


## The prepared raid is announced. `city`: how the map shows the campaign now; `heat`: before what brought the raid; `first`: the campaign's first;
## `won`: what a run has just won, if it brought it.
func play(city: CityViewModel, heat: float, first: bool, won: int = CityViewModel.NOWHERE) -> void:
	var model := live.model
	_first = first
	coming = RaidAtHandCity.new(_round.view)
	add_child(coming)
	coming.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	coming.hand.said = won == CityViewModel.NOWHERE and heat >= city.heat
	coming.set_raid(city, model.corners[int(model.data["entry"])], _sites, _ways, _paper(model))
	coming.ready_to_go.connect(ready_to_go.emit)
	coming.to_the_posts.connect(_to_the_posts, CONNECT_ONE_SHOT)
	coming.play(first, heat, won)


## The prepared raid was begun before (`RaidLive.take_up`): the board stands at once where it was left, and no scene is shown again.
func resume(city: CityViewModel, first: bool) -> void:
	play(city, city.heat, first)
	coming.hand.complete_motion()
	if board == null:
		coming.to_the_posts.emit()
	_down()
	posts.complete_motion()


## The board is set up, and a picture later the map tips until it is the raid's table: both in one are a picture that waits.
func _to_the_posts() -> void:
	_set_up()
	if not Motion.animating():
		_down()
		return
	board.hide()
	board.process_mode = Node.PROCESS_MODE_DISABLED
	get_tree().process_frame.connect(_down, CONNECT_ONE_SHOT)


func _set_up() -> void:
	board = RaidBoardView.new()
	board.first_raid = _first
	add_child(board)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var opening := RaidBoardOpening.new()
	opening.from_city = live.moves.is_empty()
	board.join(opening)
	var press := RaidBoardPress.new()
	press.learns = _first
	board.join(press)
	for p in board.parts():
		if p is RaidBoardEndings:
			(p as RaidBoardEndings).ahead = _houses
	_houses = null
	_near = CityMeshes.of_session().borrow_near(_id)
	if not _first and not seen.has(String(RaidBoardOpening.OPENING)):  # only the campaign's first raid is laid out slowly, though an older save does not say so
		seen.append(String(RaidBoardOpening.OPENING))
	live.show_on(board, _near, seen)


## The map tips until it is the raid's table.
func _down() -> void:
	if posts != null:
		return  # somebody was quicker (`resume`)
	board.show()
	posts = RaidToPosts.new()
	add_child(posts)
	posts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	posts.ended.connect(at_the_posts.emit)
	posts.play(coming, board, _near, _round.view.stage.at(_site))
	_near = null


## The city gets its own back when the board has gone, not before: both look through one camera, and the board still has the picture.
func _leave() -> void:
	over.emit(live.after.aftermath)
	_round.free.connect(queue_free, CONNECT_ONE_SHOT)
	var give_back := coming.let_go.bind(_round.view.model)
	if CityRound.fallen(RaidOverRecord.of(board.model, {})):  # this board is not left
		give_back.call()
	else:
		board.left.connect(func(_record: RaidOverRecord) -> void: give_back.call(), CONNECT_ONE_SHOT)  # before the round hears it
	_round.raid_on(board, _id, _city_after, not _first)
	live.let_go()
	board.go_pressed.emit()


## Their order, without its stamp: of several places it names all, as on the board.
func _paper(model: RaidBoardModel) -> RaidPaper:
	var targets: Array = model.data["targets"]
	var paper := RaidPaper.new(RaidBoardView.LOOK.corporation, RaidBoardView.ORDER if targets.size() > 1 else String(targets.back()["name"]))
	paper.custom_minimum_size = Vector2(RaidBoardView.PAPER_W, 0)
	paper.add_row("FROM", model.data["start"])
	if targets.size() > 1:
		for g: Dictionary in targets:
			paper.add_row(g["name"], "")
	var column := RaidBoardColumn.new(RaidBoardView.LOOK)
	paper.body.add_child(column)
	column.show_units(model.frames[0]["units"], 0)
	column.show_known(model.frames[0].get("groups_known", []))  # black here is black on the board
	return paper
