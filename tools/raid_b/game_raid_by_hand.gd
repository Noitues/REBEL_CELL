extends "res://tools/raid_b/city_raid_by_hand.gd"
## A raid of the game itself with the mouse (`BGame`): a campaign holds a few places, its Heat has just called a raid, the city says so; DEFEND, their
## order, TO THE POSTS, the raid, the report, and the city as the rules of the campaign have it afterwards.
##   godot --path . res://tools/raid_b/game_raid_by_hand.tscn [-- --quick] [--seed=2] [--sites=3] [--raid=1] [--evidence=8] [--win=300] [--hurry=57]
##   --evidence: so much is there to burn, whatever the raid's own numbers say: few is a raid that is surely won, many one that is surely lost.
##   --win: it plays the best of so many raids tried in the rules first; with --look it only says how they went.
##   --away=1: it first sends everybody to sites they do not come for, and has to find a way on from there.
##   --tied=1: everybody lives at a site they do not come for, and may not leave it.
##   --quick: the raid is played by itself. --sites: how many places are ours. --raid: which of the raids Heat calls, 1 to 4.

## It is over, for a test, which says in `asked` what the command line says otherwise ({"seed": 8}).
signal through

var asked: Dictionary[String, int] = {}
var _game := BGame.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for unused: Node in [_view, _live, _pointer, round_]:  # the game has its own
		unused.free()
	BCityPage.forced = true
	await get_tree().process_frame
	_game.autosave = false
	_hurry = _number("--hurry=", 0)
	_game.session_log_on = false
	_game.save_path = "user://game_raid_by_hand.json"
	add_child(_game)
	_game.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_pointer = Control.new()
	_pointer.mouse_filter = MOUSE_FILTER_IGNORE
	_pointer.z_index = 100
	_pointer.draw.connect(_draw_pointer)
	add_child(_pointer)
	_campaign(_number("--seed=", 2), _number("--sites=", 3), _number("--raid=", 1))
	_say("open: %s, %s" % [_game.gs.c.screen, _game.view])
	await _until(func() -> bool: return _game.view is BCityPage)
	var page := _game.view as BCityPage
	await _until(func() -> bool: return page.sign_of(&"raid") != null)
	page.raid_done.connect(func() -> void: _home = true)
	await _wait(2.0)
	_say("a raid waits: Heat %d, ours %s" % [_game.gs.c.heat, page.facts.model.ours])
	await _hit("DEFEND", _middle.bind(func() -> Control: return page.sign_of(&"raid")), page.holds)
	await _until(func() -> bool: return page.raid.trip != null)
	trip = page.raid.trip
	_live = trip.live
	_live.refused.connect(_on_refused)
	if _number("--win=", 0) > 0:
		var best := RaidWinner.new()
		var order := page.raid._scout.order()
		best.search(order, page.raid._scout.next.ground, RULES, _number("--win=", 0))
		_script = best.moves
		_say("the best raid: %d of %d left, %d moves" % [best.left, _live.raid.state.start, _script.size()])
		if OS.get_cmdline_user_args().has("--look"):
			get_tree().quit()
			return
	var arrived := [false, false]
	trip.ready_to_go.connect(func() -> void: arrived[0] = true)
	trip.at_the_posts.connect(func() -> void: arrived[1] = true)
	trip.over.connect(func(a: RaidBAftermath) -> void: _say("OVER: hq %d, lost %s, gone %s" % [a.stand.hq, a.lost, a.people]))
	await _until(func() -> bool: return arrived[0] or trip.coming.hand.verb.is_visible_in_tree())
	_say("their order is here")
	await _hit("TO THE POSTS", _middle.bind(func() -> Control: return trip.coming.hand.verb), func() -> bool: return trip.board != null)
	_view = trip.board
	await _until(func() -> bool: return arrived[1])
	_say("at the posts")
	if _number("--tied=", 0) > 0 and _live.raid.state.who == "" and _live.raid.state.phase == RaidBState.Phase.PLAN:
		_say("NOBODY HOLDS IT")
	if OS.get_cmdline_user_args().has("--quick"):
		await _by_itself()
	else:
		await _play()
	await _home_again()
	await _wait(3.0)
	var c := _game.gs.c
	_say("screen %s, HQ %d of %d, raids %d, crew %s" % [c.screen, c.hq_hp, c.hq_max, c.raid_b.raids if c.raid_b != null else -1, c.crew.map(func(o: BOperativeState) -> String: return o.cs)])
	_say("raids have shown %s" % [_game.gs.raid_seen])
	print("BY HAND DONE %.1f" % _t)
	through.emit()
	if asked.is_empty():
		get_tree().quit()


## With --away whoever is free goes to a site they do not come for, as long as there is one; then as always.
func _wish(refused: Array[Dictionary]) -> Dictionary:
	var s := _live.raid.state
	if _number("--away=", 0) > 0 and s.phase == RaidBState.Phase.CREW and refused.is_empty():
		var free := s.crew.filter(func(q: RaidBPerson) -> bool: return not s.at.has(q.sign))
		for i in s.order.held.size():
			var d := s.order.held[i]
			if not free.is_empty() and d != s.posts[0].district and s.posted(d).is_empty():
				return {"do": "post", "sign": (free[0] as RaidBPerson).sign, "site": i + 1}
		if free.is_empty() and s.who == "":
			_say("EVERYBODY IS AWAY")
			for q in s.crew:
				if not s.locks.has(q.sign):
					return {"do": "post", "sign": q.sign, "site": s.order.held.find(s.posts[0].district) + 1}
	return super(refused)


var _mast := false
var _over_at := -1


func _number(name_: String, otherwise: int) -> int:
	if not asked.is_empty():
		return asked.get(name_.trim_prefix("--").trim_suffix("="), otherwise)
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name_):
			return a.trim_prefix(name_).to_int()
	return otherwise


## Tells when the cards of a RADIO MAST are there, and when they lie over our HQ.
func _process(delta: float) -> void:
	super(delta)
	if _view == null or not is_instance_valid(_view) or _view.model == null or _view._extra == null:
		return
	var cards: Control = _view._extra.get_node_or_null(^"MastCards")
	if cards == null or not cards.is_visible_in_tree():
		return
	if not _mast:
		_say("the mast's cards are here")
	_mast = true
	for s: Dictionary in _view.model.data["sites"]:
		if s["kind"] == RaidBoardHouse.HQ and cards.get_global_rect().grow(_view.look.site_px * 0.5).has_point(_view.stage.pixel(Vector2(s["x"], s["y"]))) and _over_at != _view._index:
			_over_at = _view._index
			_say("THE MAST'S CARDS LIE OVER OUR HQ, %s" % _view.phase)


## A campaign with `sites` places won by its own rules, and raid `raid` called by its Heat.
func _campaign(seed_: int, sites: int, raid: int) -> void:
	_game.gs = BCampaignSession.new_campaign(seed_)
	var g := _game.gs
	g.guided_first = false
	for i in g.pick_n():
		g.move("op:%s" % g.c.cand[0].cls)
	g.move("start")
	for i in sites:
		var facts := BCityPage.facts_of(g)
		_game.gs.move(facts.run_move(facts.model.places()[0], facts.model.at_hand()[0]))
		g.claim_site(g.c.site(String(g.c.district["site"])), g.c.street)
		g.to_city(true)
	while g.c.crew.size() < 4 and not g.c.ops.is_empty():
		var rest := Array(g.cr.op_classes).filter(func(k: String) -> bool: return not g.c.ops.has(k))
		if rest.is_empty():
			break
		g.add_op(rest[0], g.roll_set(PackedStringArray([rest[0]]))[0])
	for o: BOperativeState in g.c.crew.slice(0, _number("--hurt=", 0)):
		g.c.bench.append(o.id)
	for i in raid:
		g.c.raid_q.clear()
		g.heat_add(g.K.lv(g.cr.heat_mark_levers[i]) - g.c.heat)
	g.maybe_raid()
	if _number("--tied=", 0) > 0:
		_tie(g)
	var evidence := _number("--evidence=", 0)
	if evidence > 0:
		_set_evidence(g, evidence)
	_game.refresh()


## Everybody lives at a site of ours that the raid that waits does not want.
func _tie(g: BCampaignSession) -> void:
	var from := RaidBCampaign.in_the_city()
	var next := RaidBNext.new(RaidBFought.ground())
	var now := from.waiting(g, next.rules.last_kind)
	var target := next.aim(RaidBFought.city(), now.stand)
	var sites := g.c.sites.filter(func(q: Dictionary) -> bool: return q["id"] != BCampaignState.HQ and q["state"] == RaidBCampaign.CLAIMED and from.district_of.call(String(q["id"])) != target)
	for i in g.c.crew.size():
		g.c.stn_at[g.c.crew[i].id] = String(sites[i % sites.size()]["id"])


## The raid that waits has `evidence` to burn. The ground of the game gets a copy of its rules for it: the content stays, and picture and campaign
## read the same number. A test gives the rules back (`RaidBFought.ground().rules`).
func _set_evidence(g: BCampaignSession, evidence: int) -> void:
	var ground := RaidBFought.ground()
	var now := RaidBCampaign.in_the_city().waiting(g, ground.rules.last_kind)
	var order := RaidBNext.new(ground).order(RaidBFought.city(), now.stand, now.kind, now.hard)
	RaidBShop.hand_over(now.stand, order)
	var rules := ground.rules.duplicate() as RaidBGroundData
	var more := rules.wave_evidence.duplicate()
	more[now.kind] += evidence - RaidB.open(order, ground, RULES).state.start
	rules.wave_evidence = more
	ground.rules = rules
