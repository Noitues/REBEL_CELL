extends GutTest
## Raid board, package 2 Hand (crew_post, plan_place, plan_extras 1-3, burn_card, crew_powers).
## Its cue lists and numbers are in content/config/raid_shots/hand.tres.

const SHOTS := preload("res://content/config/raid_shots/hand.tres")
const DIR := "res://tools/raid_board_lab/fixtures/"

static var _city: RaidBoardCity


func test_its_lists_are_whole_and_on_the_board() -> void:
	assert_true(RaidBoardView.LOOK.shot_files.has(SHOTS), "the look knows the file")
	assert_eq(RaidBoardCues.faults(SHOTS.lists), [] as Array[String])
	for key: StringName in SHOTS.lists:
		assert_eq(RaidBoardView.LOOK.list(key), SHOTS.lists[key], "%s stands in no other file" % key)

func before_all() -> void:
	_city = RaidBoardCity.read(DIR + "city.json")


func after_all() -> void:
	_city = null


func after_each() -> void:
	Settings.reduce_motion = false


func _view(raid: String, at: int) -> RaidBoardView:
	var view := RaidBoardView.new()
	add_child_autofree(view)
	view.size = Vector2(1280, 720)
	view.open(RaidBoardModel.read(DIR + "raid_%s.json" % raid, _city, RaidBoardBook.read(DIR + "book.json")), at)
	return view


func _part(view: RaidBoardView, kind: String) -> RaidBoardPart:
	return view.get_node(kind)


func _n(key: StringName) -> float:
	return SHOTS.numbers[key]


func test_a_piece_in_hand_lights_where_it_may_go_and_goes_down_with_a_corner_up() -> void:
	var view := _view("hand", 4)
	var placing: RaidBoardPlacing = _part(view, "RaidBoardPlacing")
	assert_true(view._taken(RaidBoardPart.SLOTS), "no rings")
	view._hold(RaidBoardHands.WALL)
	view._process(_n(&"LIT"))
	view._process(_n(&"PICK"))
	assert_eq(placing._streets, view.marks.hands.streets(view.model.frames[4]))
	assert_eq(view.stage._ways_share, 1.0)
	assert_eq(view.hushed, _n(&"HUSHED"))
	var place := view.stage.pixel(view.model.middle(13)[0])
	view.carry(place + Vector2(12, 0))
	view._process(_n(&"MAGNET_SECONDS"))
	assert_true(view.marks.pointed["ok"])
	assert_almost_eq(placing._at.distance_to(place), 12.0 * (1.0 - _n(&"MAGNET")), 0.1, "its place draws it")
	view.show_frame(5)
	assert_eq(placing.curl_of("s13"), 0.0, "flat while it slaps down")
	view._process(view.look.slap_seconds + _n(&"CURL_UP"))
	assert_almost_eq(placing.curl_of("s13"), _n(&"CURL"), 0.001)
	assert_eq(view.marks.hands.held, RaidBoardHands.WALL, "there is another one: it is in hand")
	assert_eq(view.stage._ways_share, 1.0)
	assert_eq(view.marks.hands.move(view.marks.hands.aim(place)), {"do": "take_back", "street": 13}, "a click on the one that lies there takes it off")
	assert_eq(placing._flights, [] as Array[Dictionary], "it went on the map, not back")
	view._hold("")
	view._process(_n(&"LIT"))
	assert_eq(view.stage._ways_share, 0.0, "put away: the streets rest again")
	assert_true(RaidBoardPlacing.placed(view.model.frames[10]).is_empty(), "after START nothing can be taken off")


func test_the_last_one_leaves_the_hand_empty_and_so_does_start() -> void:
	var view := _view("first", 0)
	view._hold(RaidBoardHands.WALL)
	for i in range(1, 4):
		view.show_frame(i)
		view.land()
		assert_eq(view.marks.hands.held, RaidBoardHands.WALL)
	view.show_frame(4)
	view.land()
	assert_eq(view.marks.hands.held, "", "the fourth was the last")
	view._hold("DARK")
	view.show_frame(8)
	assert_eq(view.marks.hands.held, "", "START")


func test_the_line_answers_after_the_slap_and_a_piece_taken_off_flies_to_its_card() -> void:
	var view := _view("hand", 4)
	var placing: RaidBoardPlacing = _part(view, "RaidBoardPlacing")
	var way: Array = view.marks.route._lines[0]["way"]
	view.show_frame(5)
	var lands := view.look.slap_seconds
	view._process(lands - 0.05)
	view.marks._process(lands - 0.05)
	assert_eq(view.marks.route._lines[0]["way"], way)
	view.marks._process(0.06)
	assert_ne(view.marks.route._lines[0]["way"], way, "it breaks as the bar lands")
	var wrong := view.marks.route._pixels(way)
	var ends := view.marks.route._torn(wrong)
	assert_eq(ends.size(), 2, "at the bar")
	for end in ends:
		assert_gt(end[0].distance_to(view.marks.route.cut["at"]), view.look.barrier_px * 0.3 * view.marks.k(), "nothing red runs through it")
	view.marks._process(view.look.route_write)
	assert_true(view.marks.route.moving(), "the broken ends still lie there")
	view.marks._process(_n(&"SLAM_ENDS") + view.look.route_wipe)
	assert_false(view.marks.route.moving())
	view.show_frame(6)
	assert_eq(placing._flights.size(), 1)
	var card: RaidBoardCard = view.cards["WALL"]
	assert_lt(card.landed(card._count - 1), 0.0, "its pip is not back yet")
	card._process(_n(&"OFF") + _n(&"FLY") + RaidBoardCard.PIP_SECONDS)
	assert_eq(card.landed(card._count - 1), 1.0)
	view._process(_n(&"OFF") + _n(&"FLY"))
	assert_eq(placing._flights.size(), 0)
	view._hold("FOAM")
	view._process(0.2)
	view.carry(Vector2(500, 300))
	view._process(0.2)
	view._hold("")
	view._process(0.01)
	assert_eq(placing._flights.size(), 1, "put away: back to the card")
	assert_eq(view.marks.line_waits, 0.0)


func test_a_refused_click_strikes_again_and_the_piece_stays_in_hand() -> void:
	var view := _view("turn", 2)
	var placing: RaidBoardPlacing = _part(view, "RaidBoardPlacing")
	view._hold("FOAM")
	var at := view.stage.pixel(view.model.corners[102])
	view.carry(at)
	assert_false(view.press(at))
	view._process(_n(&"HIT_SECONDS"))
	assert_not_null(placing._pencil.mark("hit"))
	assert_eq(view.marks.hands.held, "FOAM")
	view.carry(Vector2(5, 5))
	view._process(0.01)
	assert_true(placing._no.is_empty(), "gone with the pointer")


func test_with_reduced_motion_a_piece_is_simply_there() -> void:
	Settings.reduce_motion = true
	var view := _view("hand", 4)
	var placing: RaidBoardPlacing = _part(view, "RaidBoardPlacing")
	view._hold(RaidBoardHands.WALL)
	view._process(0.01)
	assert_eq(view.stage._ways_share, 1.0)
	view.show_frame(5)
	assert_false(view.marks.route.moving())
	assert_eq(placing.curl_of("s13"), _n(&"CURL"))
	view.show_frame(6)
	assert_eq(placing._flights.size(), 0)
	var card: RaidBoardCard = view.cards["WALL"]
	assert_eq(card.landed(card._count - 1), 1.0)


func test_somebody_goes_to_a_post_and_what_they_bring_comes_to_the_hand() -> void:
	var view := _view("hand", 0)
	var posting: RaidBoardPosting = _part(view, "RaidBoardPosting")
	assert_true(view._taken(RaidBoardPart.POSTS))
	view._hold(RaidBoardHands.POST, -1, "ONYX")
	view.carry(view.marks.site_pixel(3))
	view._process(_n(&"PICK"))
	assert_eq(posting._at, view.marks.site_pixel(3))
	view.show_frame(1)
	assert_true(posting._going.has(3), "the sign falls on the post")
	assert_eq(posting._gifts.size(), 1)
	var card: RaidBoardCard = view.cards["ORDERS"]
	assert_lt(card.landed(3), 0.0, "the fourth is on its way")
	card._process(_n(&"GIFT") + RaidBoardCard.PIP_SECONDS)
	assert_eq(card.landed(3), 1.0)
	assert_gt(card._gift, 0.0, "in colour, though the hand rests")
	view._process(_n(&"GIFT"))
	assert_eq(posting._gifts.size(), 0)
	view._hold(RaidBoardHands.POST, -1, "ONYX")
	view._process(_n(&"POST_SINK"))
	assert_eq(posting._sunk.get(3), 1.0, "taken in hand again: their light is down")
	view._hold("")
	view._process(_n(&"POST_SINK"))
	assert_true(posting._sunk.is_empty(), "and up again")


## The cards that say what they would be, with that number.
func _changed(view: RaidBoardView) -> Dictionary:
	var out := {}
	for kind: String in view.cards:
		if view.cards[kind].would != RaidBoardCard.NO_CHANGE:
			out[kind] = view.cards[kind].would
	return out


## The same with the photo of `who` held over site `site`.
func _over(view: RaidBoardView, who: String, site: int) -> Dictionary:
	view._hold(RaidBoardHands.POST, -1, who)
	view.carry(view.marks.site_pixel(site))
	view._process(0.1)
	return _changed(view)


func test_the_cards_tell_what_a_post_changes_while_the_photo_is_held_over_it() -> void:
	var view := _view("close2", 3)
	var f := view.marks.frame()
	assert_eq(_changed(view), {}, "nobody is in hand")
	assert_eq(_over(view, "TALLOW", 4), {"JAM": 3}, "far away their traps are lost: 5 become 3")
	assert_eq(int(f["stock"]["traps"]["JAM"]), 5)
	var was: int = view.cards["JAM"]._count
	assert_eq(was, 5, "the card itself still has what there is")
	assert_eq(_over(view, "TALLOW", 0), {}, "at a place they come for everything stays")
	view.carry(Vector2(640, 700))
	view._process(0.1)
	assert_eq(_changed(view), {}, "over no place")
	_over(view, "TALLOW", 4)
	view._hold("")
	view._process(0.1)
	assert_eq(_changed(view), {}, "put back")
	view = _view("close2", 1)
	assert_eq(_over(view, "URSA", 2), {"WALL": 4}, "one roadblock more: 3 become 4")
	view.show_frame(2)
	view._process(0.1)
	assert_eq(_changed(view), {}, "they are there: the card has the new number")
	assert_eq(RaidBoardHands.count(view.marks.frame(), RaidBoardHands.WALL), 4, "as it said")


## The note on a site keeps off the places they come for, their names and their hearts, wherever there is another side.
func test_the_note_on_a_site_lies_on_no_place_they_come_for() -> void:
	for raid: String in ["close2", "close3"]:
		var view := _view(raid, 3)
		for site in (view.model.data["sites"] as Array).size():
			view._hold(RaidBoardHands.POST, -1, "TALLOW")
			view.carry(view.marks.site_pixel(site))
			view.tip._process(RaidBoardTip.REST)
			if view.model.data["sites"][site]["kind"] == "HQ":  # of our own there is nothing to tell
				continue
			assert_true(view.tip.visible, "%s %d: it is told" % [raid, site])
			var note := Rect2(view.tip.position, view.tip.size)
			assert_true(Rect2(Vector2.ZERO, view.size).encloses(note))
			for r in view._places():
				assert_false(note.intersects(r), "%s, at %s: %s on %s" % [raid, view.model.data["sites"][site]["name"], note, r])


func test_every_name_of_the_roster_is_whole_on_its_photo() -> void:
	var rules: BCampaignRulesData = load("res://content/b/campaign_rules/b_campaign_rules.tres")
	assert_gt(rules.callsigns.size(), 20)
	for called in rules.callsigns:
		var px := RaidBoardCrew.name_px(called.to_upper())
		assert_lte(Palette.hand().get_string_size(called.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x, RaidBoardCrew.PHOTO.x - RaidBoardCrew.FRAME * 2.0, called)
		assert_gte(px, UiTheme.CAPTION, "%s: it can still be read" % called)


func test_the_places_are_numbered_as_the_order_lists_them() -> void:
	for raid: String in ["close2", "close3"]:
		var view := _view(raid, 0)
		var at := 0
		for t: Dictionary in view.model.data["targets"]:
			at += 1
			assert_eq(view.marks.heaps.number_of(t["name"]), at, "%s: %s" % [raid, t["name"]])
			assert_gt(view.marks.heaps.number_px(t["name"]), 0.0)
		for s: Dictionary in view.model.data["sites"]:
			if not (view.model.data["targets"] as Array).any(func(t: Dictionary) -> bool: return t["name"] == s["name"]):
				assert_eq(view.marks.heaps.number_of(s["name"]), 0, "%s: nobody comes for %s" % [raid, s["name"]])
	assert_eq([1, 2, 3, 4].map(RaidBoardHeaps.number_word), ["1ST", "2ND", "3RD", "4TH"])
	var one := _view("hand", 0)
	assert_eq(one.marks.heaps.number_of(one.model.data["targets"][0]["name"]), 0, "a single place needs none")


func test_after_the_last_one_the_hand_wakes_and_a_press_wakes_it_at_once() -> void:
	var view := _view("hand", 3)
	var posting: RaidBoardPosting = _part(view, "RaidBoardPosting")
	view.show_frame(4)
	var card: RaidBoardCard = view.cards["WALL"]
	assert_true(card.asleep and not card.disabled, "grey, but it can be pressed")
	assert_false(view.go.visible)
	assert_gt(posting._ghosts.size(), 2, "what waited at the edge is still there")
	for i in 30:
		view._process(0.05)
	assert_false(card.asleep)
	assert_true(view.go.visible)
	assert_eq(posting._ghosts.size(), 0)
	view.show_frame(3, true)
	view.show_frame(4)
	card.pressed.emit()
	assert_false(card.asleep, "a card that is taken shows all of it")
	assert_true(view.go.visible)
	Settings.reduce_motion = true
	view.show_frame(3, true)
	view.show_frame(4)
	assert_true(view.go.visible and not card.asleep and posting._going.is_empty())


func test_a_trap_is_doubled_and_wired_step_by_step() -> void:
	var view := _view("extras", 3)
	var rigs: RaidBoardRigs = _part(view, "RaidBoardRigs")
	view.show_frame(4)
	assert_eq(rigs._new.keys(), [102], "the one that was doubled, no other")
	assert_eq(rigs.since(102, RaidBoardRigs.WIRED), INF)
	view._process(_n(&"TWIN_SLAP") + _n(&"TWIN_SLIDE"))
	assert_true(rigs._new.is_empty(), "both lie there")
	view.show_frame(5)
	assert_eq(rigs._new.keys(), [69])
	rigs.finishes()
	assert_true(rigs._new.is_empty(), "a press ends it")
	view.show_frame(4, true)
	Settings.reduce_motion = true
	view.show_frame(5)
	assert_true(rigs._new.is_empty())


func test_a_burned_card_acts_where_its_ash_lands() -> void:
	for q: Array in [["spike", "SPIKE"], ["ghost", "GHOST"], ["overclock", "OVERCLOCK"], ["rewire", "REWIRE"], ["kill", "KILL"]]:
		var view := _view("card_" + String(q[0]), 2)
		var ash: RaidBoardAsh = _part(view, "RaidBoardAsh")
		var before: Dictionary = view.model.frames[2]
		var now: Dictionary = view.model.frames[3]
		view.event._told[RaidBoardAlarm.WORD] = true  # the first one of a raid is seen from close
		assert_eq(RaidBoardAsh.card_of(before, now), q[1])
		view.show_frame(3)
		assert_eq(view.marks.frame(), before, "%s: the board waits for the ash" % q[0])
		assert_false(view.go.visible)
		assert_gt(ash._targets.size(), 0)
		for i in ceili((ash.contact() + (_n(&"KILL_DARK") if q[1] == "KILL" else 0.0)) / 0.15) + 1:
			view._process(0.15)
		assert_eq(view.marks.frame(), now, "%s: it has landed" % q[0])
		for i in ceili((ash._ends() + RaidBoardAsh.HIT_SECONDS) / 0.1) + 1:
			view._process(0.1)
		assert_eq(ash._id, "", "%s is over" % q[0])
		assert_true(view.go.visible)
		assert_true(view.marks.sizes.is_empty())
		view.show_frame(2, true)
		view.show_frame(3)
		ash.pressed()
		assert_eq(view.marks.frame(), now, "%s: a press shows all of it" % q[0])
		assert_true(view.go.visible)
		Settings.reduce_motion = true
		view.show_frame(2, true)
		view.show_frame(3)
		assert_eq(view.marks.frame(), now)
		assert_eq(ash._id, "")
		Settings.reduce_motion = false
		view.free()


func test_spikes_reach_the_nearest_first_and_lie_until_the_hold_is_over() -> void:
	var view := _view("card_spike", 2)
	var ash: RaidBoardAsh = _part(view, "RaidBoardAsh")
	view.show_frame(3)
	var after: Array = ash._targets.map(func(q: Dictionary) -> float: return q["after"])
	var sorted := after.duplicate()
	sorted.sort()
	assert_eq(after, sorted)
	var goal := view.model.corners[int(view.model.data["targets"][0]["corner"])]
	assert_lt(view.model.corners[ash._targets[0]["corner"]].distance_to(goal), view.model.corners[ash._targets[-1]["corner"]].distance_to(goal))
	view.show_frame(5, true)
	assert_eq(ash._held_by_spikes.size(), 12, "found again when the board opens in between")
	view.show_frame(8, true)
	assert_eq(ash._held_by_spikes.size(), 0)


func test_whoever_did_it_answers_before_the_piece_moves() -> void:
	var view := _view("extras", 9)
	var powers: RaidBoardPowers = _part(view, "RaidBoardPowers")
	var posting: RaidBoardPosting = _part(view, "RaidBoardPosting")
	var n := int(view.model.frames[9]["extras"]["again"][0][0])
	view.show_frame(10)
	assert_eq(powers._who, "FLINT")
	assert_eq(powers._corner, n)
	assert_eq(powers._others.size(), 1, "the other badge goes")
	assert_true(posting._flashes.has("FLINT"))
	assert_ne(posting.light_of("FLINT"), Vector2.INF)
	assert_eq(view.marks.frame(), view.model.frames[9], "the spanner turns first")
	for i in 7:
		view._process(0.05)
	assert_eq(view.marks.frame(), view.model.frames[10])
	assert_true(view.marks._slaps.has(n), "a fresh sticker slaps over the print")
	for i in 12:
		view._process(0.05)
	assert_eq(powers._t, INF)
	view.show_frame(9, true)
	view.show_frame(10)
	powers.pressed()
	assert_eq(view.marks.frame(), view.model.frames[10], "a press ends it")
	view = _view("moved", 2)
	posting = _part(view, "RaidBoardPosting")
	view.show_frame(3)
	assert_true(posting._flashes.has("DRIFT"), "the GUNNER's light, as the roadblock drives")
	Settings.reduce_motion = true
	view = _view("extras", 9)
	view.show_frame(10)
	assert_eq(view.marks.frame(), view.model.frames[10])
	assert_true(_part(view, "RaidBoardPosting")._flashes.has("FLINT"), "lit, though nothing moves")


## Whom KILL SWITCH ends stands large over the map before the ash strikes it, whole on the board, and is gone afterwards; the camera does not move.
func test_kill_switch_shows_whom_it_ends_large_over_the_map() -> void:
	for how: String in ["plays", "press", "reduce"]:
		Settings.reduce_motion = how == "reduce"
		var view := _view("card_kill", 2)
		var ash: RaidBoardAsh = _part(view, "RaidBoardAsh")
		view.show_frame(3)
		if how == "reduce":
			assert_null(ash._looms)
			Settings.reduce_motion = false
			continue
		assert_not_null(ash._looms)
		var takes := RaidBoardLooming.room_of(ash._looms._foot, ash._looms._tall, ash._looms._falls)
		assert_true(Rect2(Vector2.ZERO, view.size).encloses(takes), "all of it is on the board")
		for at in ash._signs(int(ash._dies["id"])):
			assert_false(at.intersects(takes), "it hides no other sign, standing or as it lies")
		while ash._hit < -0.05:
			view._process(0.05)
		assert_almost_eq(ash._looms.scale.x, 1.0, 0.1, "it stands there before it is struck")
		assert_false(ash._looms._broken)
		assert_eq(view.stage.near(), 0.0)
		assert_eq(ash._looms._struck(0.0, 1.0).get("hip", Vector3.ZERO), Vector3.ZERO)
		assert_lt((ash._looms._struck(0.6, 1.0)["hip"] as Vector3).y, -0.3, "its knees give")
		assert_gt(absf((ash._looms._struck(1.0, 1.0)["whole"] as Vector3).z), 1.3, "it lies")
		assert_lt(ash._n(&"KILL_FALLS"), ash._n(&"KILL_DARK"), "and only then it breaks")
		if how == "press":
			ash.pressed()
			assert_null(ash._looms)
			continue
		while ash._hit < ash._n(&"KILL_DARK") + 0.1:
			view._process(0.05)
		assert_true(ash._looms._broken)
		assert_eq(view.stage.near(), 0.0)
		for i in 30:
			view._process(0.1)
		assert_null(ash._looms)


## FALSE ALARM: the camera goes down for it once a raid, not for the other cards; the rear turn first, the one in front last, and all of it leaves the raid as it was.
func test_false_alarm_is_seen_from_close_once_and_the_front_one_turns_last() -> void:
	var view := _view("card_ghost", 2)
	var frames := view.model.frames
	var q := view.event.of(frames[2], frames[3])
	assert_eq(q.get("what"), RaidBoardEvent.CARD)
	assert_true(q["dives"])
	var us := RaidBoardAlarm.group(frames[2], frames[3])
	assert_gt(us.size(), 1, "one alone has nobody to run into")
	view.show_frame(3)
	assert_true(view.at_event())
	var part: RaidBoardAlarm = _part(view, "RaidBoardAlarm")
	var at := {}  # who -> the second it faces the other way
	var ahead := Vector2.ZERO
	for i in 280:
		view._process(0.03)
		view.marks._process(0.03)
		if part._run.is_empty() or part._over:
			continue
		ahead = part._ahead()
		var units := {}
		for id: int in us:
			units[id] = {"at": Vector2.ZERO, "look": ahead}
		part.stands(units, 0.0)
		for id: int in us:
			if not at.has(id) and (units[id]["look"] as Vector2).dot(ahead) < 0.0:
				at[id] = part._t
	assert_eq(at.size(), us.size(), "all of them turn")
	assert_eq(at.values().max(), at.get(us[0]), "the one in front is the last to notice")
	assert_eq(RaidBoardAlarm.fooled(view.model, frames[2], frames[3]).filter(func(id: int) -> bool: return us.has(id)).size(), us.size(), "on the map each of them flips, and all the others it reaches")
	assert_true(part._fooled.is_empty() and view.marks.sizes.is_empty(), "and that is over")
	assert_false(view.at_event(), "and the map is back")
	assert_false(part.siren.visible)
	assert_true(view.event.of(frames[2], frames[3]).is_empty(), "the second time the map tells it")
	for raid: String in ["card_kill", "card_overclock", "card_rewire", "card_spike"]:
		var other := _view(raid, 2)
		assert_true(other.event.of(other.model.frames[2], other.model.frames[3]).is_empty(), raid)


## The beam goes from the rear to the front whatever side it stands on, each when it points at it, the one in front last.
func test_the_beam_touches_them_from_the_rear_to_the_front() -> void:
	var line: Array[Vector2] = [Vector2(0, 0), Vector2(-20, 4), Vector2(-32, -5), Vector2(-42, 3)]
	for side: float in [-14.0, 14.0]:
		for n: int in [2, 3, 4]:
			var q := RaidBoardAlarm.sweep(n, Vector2.RIGHT, Vector2(-50, side), func(i: int) -> Vector2: return line[i], 2.6, 0.14)
			for i in range(1, n):
				assert_gte(float(q["touched"][i - 1]), float(q["touched"][i]) + 0.139)
			var points := float(q["from"]) + float(q["turns"]) * 2.6 * float(q["touched"][n - 1])
			var is_at := (line[n - 1] - Vector2(-50, side)).angle()
			assert_almost_eq(absf(cos(points - is_at)), 1.0, 0.03, "it points at the last one as that turns")


## A roadblock that comes down is nudged by the car behind it and stands where it belongs in the end; the line breaks and the way round is there. A press ends it.
func test_a_roadblock_comes_down_with_weight_and_leaves_nothing() -> void:
	var view := _view("hand", 4)
	var slam: RaidBoardSlam = _part(view, "RaidBoardSlam")
	view.show_frame(5)
	assert_gte(slam._e, 0)
	assert_eq(slam._e, RaidBoardSlam.came(view.model.frames[4], view.model.frames[5]))
	assert_gte(slam._from, 0, "their line ran through there")
	var most := 0.0
	for i in 120:
		view._process(0.03)
		view.marks._process(0.03)
		most = maxf(most, (slam._rams().nudges.get(slam._e, Vector2.ZERO) as Vector2).length())
	assert_gt(most, 0.0, "it gives")
	assert_true(view.marks.bar_at(RaidBoardSlam.came(view.model.frames[4], view.model.frames[5])).is_read_only(), "where it lies is kept: no picture may push it on")
	assert_eq(slam._e, -1)
	assert_true(slam._rams().nudges.is_empty())
	assert_false(view.marks.route.moving(), "the new line is there")
	view.show_frame(4, true)
	view.show_frame(5)
	view._process(0.7)
	view.show_frame(6)
	assert_true(slam._rams().nudges.is_empty(), "the next thing is done: this one is over")


## A line that runs through the block falls in two, one beside it stays whole.
func test_a_line_breaks_only_where_the_block_came_down() -> void:
	var route := _view("hand", 4).marks.route
	route.cut = {"at": Vector2(100, 0), "gap": 10.0, "kick": 4.0, "stays": 0.3}
	assert_eq(route._torn(PackedVector2Array([Vector2(0, 0), Vector2(200, 0)])).size(), 2)
	assert_eq(route._torn(PackedVector2Array([Vector2(0, 300), Vector2(200, 300)])).size(), 1)
