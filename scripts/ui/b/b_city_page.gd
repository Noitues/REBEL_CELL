class_name BCityPage
extends BView
## The city as the campaign's map (screens `map` and `brief`): it shows a `CityCampaign`, asks for moves in the rules' own words, and holds the way down
## into a run and the news of the one that is over.

## The camera stands in the street: the run's own page may come (`holds` is over).
signal in_street
## The raid at hand is to be played.
signal raid_requested
## The raid at hand has come so far: the campaign keeps it, should the player leave (`RaidLive.left_off`).
signal raid_noted(left: Dictionary)
## A raid has shown a combo or a trap for the first time in this campaign, which keeps `seen`.
signal raid_saw(seen: Array[String])
## A raid is over and told: the screen of the rules may come.
signal raid_done
signal workshop_requested(tab: String)
signal hq_requested
## The city tells what a run has brought (`on`), and is done with it.
signal telling(on: bool)

const DEFEND := "DEFEND"
const MOVE_IN := "MOVE IN"
const STARTS_HERE := "RUNS START HERE"
const BACK_TO := "BACK TO %s"
const FOR_THIS_RAID := "FOR THIS RAID"
const CREW := "CREW"
const HINT := "PUT SOMEONE ON A PLACE"
const OURS := "HQ"
const MARKET := "MARKET"

## Tests and labs: the city is the map whatever the look data says.
static var forced := false
## The run that is open, as the city stood when somebody went: it outlives this page.
static var _run: CityAnswer:
	set(value):
		_run = value
		if value != null and not _ends:
			_ends = true
			(Engine.get_main_loop() as SceneTree).root.tree_exiting.connect(func() -> void: _run = null, CONNECT_ONE_SHOT)
## `_run` is let go when the program ends: with a whole campaign still held by a script the engine released memory twice, and died at quitting.
static var _ends := false

## The last picture of the run that is over: the city takes its photo and Heat line over.
var brings: RunEndStage = null
var round: CityRound
var facts: CityCampaign
var _away := false
## The raid that waits, from when it is known until it is over.
var raid: RaidOfCampaign
var _telling := false
## The city is about to be the player's again: what is open says so.
var _calls := true
## The way to their HQ (storyboard H1) while it runs.
var _approach: HqApproach
## What MOVE IN changes, while it is pointed at.
var _says := Label.new()
## Over the city while a question is open: the rules take nothing else.
var _cover := Control.new()
var _pieces: RaidPieces
## Raid upgrades are being chosen (null: none is due).
var gains: RaidGainSheet
## The side of the place just won the answers hang at (`CityAnswerSpot`).
var _side := -1
var _signs: Dictionary[StringName, RaidSticker] = {}


## True when the campaign is played on the city.
static func is_on() -> bool:
	return forced or (load(CityViewLookData.CONFIG_PATH) as CityViewLookData).on and TitleCity.takes()


## Campaign `rules` as the city shows it.
static func facts_of(rules: BCampaignSession) -> CityCampaign:
	var out := CityAnswer.city(rules, places(), _way)
	if rules.c.screen == BCampaignState.SCREEN_BRIEF:  # the hand sells what a raid needs
		out.model.goods = RaidPieces.goods(rules)
	var asks := out.asks()
	if not asks.is_empty():  # they stand at the place until it is said where they stay
		out.model.crew[asks["person"]]["site"] = asks["place"]
		out.model.crew[asks["person"]]["asked"] = true
	return out


## The places of the city the campaign is drawn in, by their number.
static func places() -> Dictionary:
	return TitleCity.places((load(TitleCityLook.CONFIG_PATH) as TitleCityLook).places)


static func _way(from: Vector2, to: Vector2) -> PackedVector2Array:
	var meshes := CityMeshes.of_session()
	meshes.open((load(TitleCityLook.CONFIG_PATH) as TitleCityLook).city, RaidBoardView.LOOK)
	return CityWays.along(meshes.borrow_far().city, from, to)


## The run that is open in `rules` belongs to this city, though nobody went from it here (a loaded game): what it brings is told from the save on.
static func remember(rules: BCampaignSession) -> void:
	if is_on() and rules.c.street != null and (_run == null or not _run.of_campaign(rules)):
		_run = CityAnswer.leaving(rules, places(), _way)


## The city as it stood when the open run began; null when that is not known.
static func stood() -> CityViewModel:
	return _run.before.model if _run != null else null


## The run just left is still to be told by the city of campaign `rules`: its street stays until then.
static func awaits(rules: BCampaignSession) -> bool:
	return is_on() and _run != null and _run.of_campaign(rules) and rules.c.screen != BCampaignState.SCREEN_END


func _init() -> void:
	name = "BCityPage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	round = CityRound.new(func(site: int) -> int: return hash(String(facts.runs.get(site, ""))))
	round.way.run_of = _street_of
	round.may_go = _go
	round.stand_of = _stand
	round.in_street.connect(_arrived)
	round.free.connect(_told)
	round.view.hand.only_people = true
	round.view.market_pressed.connect(_to_market)
	round.view.waiting_pressed.connect(func(site: int) -> void:
		if _away:
			return  # a raid or a run has the screen, though its places can still be pressed
		if site == CityViewModel.HOME:
			hq_requested.emit()
		else:
			_open_person(round.view.model.crew.find_custom(func(p: Dictionary) -> bool: return int(p.get("site", CityViewModel.NOWHERE)) == site), true))
	round.view.level_pressed.connect(_open_person.bind(true))
	round.view.person_opened.connect(_open_person.bind(false))
	add_child(round)
	_pieces = RaidPieces.new(round.view)
	_pieces.intent.connect(intent.emit)
	_pieces.words = func() -> Dictionary: return raid.trap_words() if raid != null else {}
	_pieces.brings = func() -> Dictionary: return raid.hand() if raid != null else {}
	round.view.bought.connect(func(what: String) -> void:
		_pieces.fly(what)
		intent.emit(what))
	add_child(_pieces)
	_pieces.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_STOP
	_cover.hide()
	add_child(_cover)
	_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_says.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_says.add_theme_font_override(&"font", Palette.display())
	_says.add_theme_font_size_override(&"font_size", round.view.look.text_name)
	_says.add_theme_color_override(&"font_color", Palette.STICKER_SAFE)
	_says.add_theme_color_override(&"font_outline_color", Palette.VINYL_EXTRUDE)
	_says.add_theme_constant_override(&"outline_size", 7)
	_says.hide()
	add_child(_says)
	round.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## CREW at `person` of the model; `level`: with the level that waits laid open.
func _open_person(person: int, level: bool) -> void:
	if _away:
		return
	LevelWay.open(round.view, person, facts.people[person], level)


func _to_market() -> void:
	if _away:
		return
	workshop_requested.emit(BWorkshopScreen.TAB_WEAPONS)


## The city view says to the panels that it has the screen, with facts of J2.12: here the game itself says it, with those of this campaign.
func _no_tabs() -> void:
	var p := WorldPanels.place()
	while p != null and p.mode != &"raid" and is_ancestor_of(p.node):  # the board of a raid has facts of its own
		WorldPanels.left(p.node)
		p = WorldPanels.place()


func _ready() -> void:
	_no_tabs()


func _process(_delta: float) -> void:
	_no_tabs()
	_scorch()
	if _telling and _signs.is_empty() and round.view.stands() and not facts.asks().is_empty():
		_ask(facts.asks())  # with the photo at its place, not when all else is told
	if sign_of(&"back") != null:
		_put_answers()


## While our HQ burns so does the word that leads into it: scorched, and lit by the same fire in the same beat as its sign on the map.
func _scorch() -> void:
	var door := sign_of(&"hq")
	if door != null:
		var marks := round.view.marks
		door.vinyl.scorch(round.view.look.door_soot if marks.hurt() else 0.0, round.view.look.door_lit if marks.home_red else round.view.look.door_burnt)


## Something else lies over the city (HQ) and has the keys, or is gone.
func hears(on: bool) -> void:
	round.view.set_process_unhandled_key_input(on)


## The page keeps the screen although the rules are further already: somebody is on the way down.
func holds() -> bool:
	return _away


func _rebuild() -> void:
	if _away or gs.c.screen == BCampaignState.SCREEN_END:
		return
	var before := facts
	facts = _facts()
	if before == null:
		_open()
	elif not _telling:
		round.view.show_model(facts.model, "repair" if facts.model.health > before.model.health and facts.model.money < before.model.money else "")
		_deal()


func _open() -> void:
	var look := load(TitleCityLook.CONFIG_PATH) as TitleCityLook
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(look.places))
	var turn: CityTurn = null
	if _run != null and _run.of_campaign(gs) and _run.ready():
		turn = _run.turn(places(), _way)
		if not turn.after.raid.is_empty():  # which place they want is known; how they come its rules have still to find (`_facts`)
			turn.after.raid["way"] = PackedVector2Array()
	_run = null
	var world := World.of_session()
	var stands := world.shown()
	round.view.open(look.city, load(look.districts) as Texture2D, d["from"], d["to"], facts.model if turn == null else turn.before)
	world.core.set_alarm([])  # a run at their HQ left it red
	if turn == null:
		if brings != null:
			brings.leave(1.0)
			brings.queue_free()
			brings = null
		var night := FirstNight.under_way(round)
		if night != null and night.motion_running():
			night.ended.connect(func(_skipped: bool) -> void: _deal(), CONNECT_ONE_SHOT)
		else:
			_deal()
		return
	_telling = true
	telling.emit(true)
	round.view.sleep()
	if stands != null:
		world.show_from(stands)
	round.view.again = gs.streets_started > 1
	round.view.answer(turn)
	round.view.take_over(brings)
	brings = null
	round.view.show_at(0.0)  # else the first picture still has the hand and the names of the city at rest
	round.view.play()


## Campaign and raid as they are now. The way of a raid is the one its rules have found; until then none is drawn.
func _facts() -> CityCampaign:
	var out := facts_of(gs)
	if not out.model.raid.is_empty():
		var waits: bool = out.model.raid.get("waits", false)
		out.model.raid = raid.line() if raid != null and raid.waits != null else {"to": RaidOfCampaign.to_of(gs), "way": PackedVector2Array()}
		out.model.raid["waits"] = waits
	return out


func _raid_known() -> void:
	facts.model.raid = raid.line()
	round.view.draw_way_again()
	_pieces.show_pile(gs, gs.c.screen == BCampaignState.SCREEN_BRIEF and not _away and not _telling)


## The raid at hand has the city from now on: what else is open goes, and the page keeps the screen until it is told (`raid_done`).
func play_raid() -> void:
	if _away or raid == null or raid.waits == null:
		return
	_away = true
	_deal()
	round.view.signs.hide()  # whose level waits is no matter of the raid
	raid.intent.connect(intent.emit)
	raid.noted.connect(raid_noted.emit)
	raid.saw.connect(raid_saw.emit)
	raid.ended.connect(_raid_over, CONNECT_ONE_SHOT)
	raid.at_the_posts.connect(_pieces.hide)  # what was bought is in the board's hand now
	raid.play()


func _raid_over(lost: bool) -> void:
	_away = false
	round.view.signs.show()
	_calls = true
	if not lost:
		raid.queue_free()
		raid = null
		facts = _facts()
		round.view.show_model(facts.model)
		_deal()
	raid_done.emit()


func _told() -> void:
	if raid != null and _away:
		return
	_telling = false
	telling.emit(false)
	facts = _facts()
	round.view.show_model(facts.model)
	_deal()


# --- Down -----------------------------------------------------------------------------------------

func _go(site: int, person: int) -> bool:
	if not facts.runs.has(site):
		return false
	var run := CityAnswer.leaving(gs, places(), _way, facts.runs[site], facts.people[person])
	_away = true
	_run = run
	intent.emit(facts.run_move(site, person))
	if gs.c.street == null:
		_away = false
		_run = null
	if _away:
		_deal()
	if _away and site == CityViewModel.THEIRS:
		_to_their_hq(facts.people[person])
		return false  # its camera is led by the approach
	return _away


## At THE GENOME CORE instead of down into a street: up its lengths, to the gate, and on to the first rooms of the run (H1).
func _to_their_hq(op: int) -> void:
	var stand := _stand()
	if stand == null:
		_arrived(CityViewModel.THEIRS, 0)
		return
	var world := round.view.world()
	round.view.hold(true)
	create_tween().tween_property(round.view, ^"modulate:a", 0.0, round.view.look.shift_seconds)  # all at once: the camera may have to wait for the street
	_approach = HqApproach.new()
	add_child(_approach)
	_approach.setup(world, facts.their_hq(op))
	_approach.rested.connect(func(_skipped: bool) -> void:
		_approach.rested.connect(func(_again: bool) -> void: _arrived(CityViewModel.THEIRS, 0), CONNECT_ONE_SHOT)
		_approach.go_in(stand), CONNECT_ONE_SHOT)
	_approach.play()


func _street_of(site: int) -> Dictionary:
	var out := {"stretch": CityCampaign.place_of(facts.runs.get(site, "")).y}
	var run := RunOnStreet.of(gs)
	if run != null:
		out["kinds"] = WorldRouteData.kinds_of(run.graph)
	return out


func _stand() -> WorldPose:
	var run := RunOnStreet.of(gs)
	return RunBridge.stand_of(RunWorld.route(run, size), run, size) if run != null else null


func _arrived(_site: int, _person: int) -> void:
	_away = false
	in_street.emit()


# --- The stickers ---------------------------------------------------------------------------------

## What can be pressed besides the city itself: HQ and MARKET over the hand, the raid at hand in the corner; at the place just won the question where its runner stays.
func _deal() -> void:
	for s: RaidSticker in _signs.values():
		s.queue_free()
	_signs.clear()
	round.view.hand.doors = false
	_says.hide()
	round.view.marks.loses = []
	round.view.marks.asked = CityViewModel.NOWHERE
	var buys := gs.c.screen == BCampaignState.SCREEN_BRIEF and not _away and not _telling
	if not buys:
		round.view.show_market(false)
	_pieces.visible = gs.c.screen == BCampaignState.SCREEN_BRIEF
	_pieces.show_pile(gs, buys)
	round.view.hand.hint = HINT if gs.streets_started == 0 and facts.model.ours.size() == 1 else ""
	_cover.visible = not _away and not _telling and not facts.asks().is_empty()
	if _away or _telling:
		return
	var look := round.view.look
	var asks := facts.asks()
	if not asks.is_empty():
		_ask(asks)
		return
	if gs.c.screen == BCampaignState.SCREEN_BRIEF and raid == null:
		raid = RaidOfCampaign.new(self)
		raid.known.connect(_raid_known)
		add_child(raid)
		if not gs.raid_left.is_empty() and raid.waits != null:  # it was left in the middle: straight back to it
			raid_requested.emit()
			return
	if _gain():
		return
	if _calls:
		round.view.call_out()
	_calls = false
	var at := look.doors_at
	round.view.hand.doors = true
	for s: RaidSticker in [_sticker(&"hq", OURS, RaidSticker.WHITE, -2.0, hq_requested.emit), _sticker(&"market", MARKET, RaidSticker.WHITE, 1.5, _to_market)]:
		s.as_drawn = true  # right under them the photos have their signs
		s.position = at - Vector2(0, s.size.y * 0.5)
		at.x += s.size.x + look.doors_gap
	round.view.marks.doors = sign_of(&"hq").get_rect().merge(sign_of(&"market").get_rect()).expand(round.view.hand.row_end())
	if gs.c.screen == BCampaignState.SCREEN_BRIEF:
		var raid := _sticker(&"raid", DEFEND, RaidSticker.PINK, 2.0, raid_requested.emit, UiTheme.DISPLAY)
		raid.position = look.raid_at - raid.size
		_pieces_sign()


## Raid upgrades come before anything else of the city. Returns whether they are being chosen.
func _gain() -> bool:
	if gains == null and RaidGainSheet.due(gs):
		gains = RaidGainSheet.new(gs)
		gains.intent.connect(intent.emit)
		gains.done.connect(func() -> void:
			gains.queue_free()
			gains = null
			round.view.signs.show()
			hears(true)
			_deal())
		add_child(gains)
		round.view.signs.hide()  # they stand over the photos, so also over a sheet
		gains.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hears(false)
	return gains != null


## The sign beside MARKET: the hand holds what can be bought for this raid, or the people again.
func _pieces_sign() -> void:
	var on := round.view.choice.market
	var s := _sticker(&"pieces", CREW if on else FOR_THIS_RAID, RaidSticker.YELLOW, 1.5, func() -> void:
		round.view.show_market(not on)
		_deal())
	s.position = round.view.hand.row_end() + Vector2(round.view.look.pieces_gap, -s.size.y * 0.5)


func _ask(asks: Dictionary) -> void:
	var from := int(asks["from"])
	var home := OURS if from == CityViewModel.HOME else String(facts.model.sites[from]["name"])
	if asks["can"]:
		_sticker(&"move_in", MOVE_IN, RaidSticker.PINK, -2.0, _answer.bind(true))
		_says.text = STARTS_HERE
		_says.reset_size()
		sign_of(&"move_in").mouse_entered.connect(_foretell.bind(true))
		sign_of(&"move_in").mouse_exited.connect(_foretell.bind(false))
	round.view.marks.asked = int(asks["place"])
	_side = -1
	_sticker(&"back", BACK_TO % home, RaidSticker.YELLOW, 1.5, _answer.bind(false))
	_put_answers()


## What MOVE IN would do, while it is pointed at: the words, and the lamps that go out.
func _foretell(on: bool) -> void:
	_says.visible = on
	round.view.marks.loses = facts.lost_by_moving() if on else ([] as Array[int])


## An answer while the city still tells ends the news first.
func _answer(moves_in: bool) -> void:
	if _telling:
		round.view.end_news()
	intent.emit(CityCampaign.answer_move(moves_in))


## The answers hang at the place just won, whose name stands there with them, while the camera comes to rest. The words of what MOVE IN does have their room over it.
func _put_answers() -> void:
	var look := round.view.look
	var marks := round.view.marks
	var place := marks.asked
	var signs: Array[Control] = []
	if sign_of(&"move_in") != null:
		signs.assign([_says, sign_of(&"move_in")])
	signs.append(sign_of(&"back"))
	var all := Vector2(0, -look.stay_gap)
	for s in signs:
		all = Vector2(maxf(all.x, s.size.x), all.y + s.size.y + look.stay_gap)
	var coins := marks.coins()
	coins.erase(marks.spot(place))
	var names := marks.names()
	names.append(marks.name_under(place))
	var found := CityAnswerSpot.find(marks.px(place), all, look.stay_at, coins, look.coin_ours, names, look.over_city(facts.model.crew.size(), false),
			Rect2(8, look.heat_bar.end.y + 30.0, size.x - 16.0, size.y - look.heat_bar.end.y - 38.0), _side)
	_side = found[1]
	var y: float = found[0].y
	for s in signs:
		s.position = Vector2(found[0].x + (all.x - s.size.x) * 0.5, y)
		y += s.size.y + look.stay_gap


func _sticker(id: StringName, word: String, fill: StringName, tilt: float, pressed: Callable, step: int = UiTheme.HEADING) -> RaidSticker:
	var s := RaidSticker.new(word, step, fill, tilt)
	s.focus_mode = Control.FOCUS_NONE
	s.pressed.connect(pressed)
	add_child(s)
	s.reset_size()
	_signs[id] = s
	return s


## It waits for the answer where the last runner stays.
func asking() -> bool:
	return _cover.visible


## The sticker `id` that can be pressed now (null: it is not there).
func sign_of(id: StringName) -> RaidSticker:
	return _signs.get(id)
