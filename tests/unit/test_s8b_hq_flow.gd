extends GutTest
## Slice S8b flow test (CP-001.1): the HQ workshop + recruit screen drives a real seeded Campaign B session through
## its intents (the test plays the flow: it applies each move and calls show_result). A refused buy shows its reason
## in words, the screen's red-before-press matches the rules' answer (preview == result), a recruit joins the crew, a
## talent is picked at a raid aftermath, BACK closes, and the layout fits 1280 x 720 at text 1.0.

const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const SCENE := "res://scenes/b/b_hq.tscn"
const VIEW := Vector2(1280, 720)

var gs: BCampaignSession = null
var screen: BHqScreen = null
var answers: Array = []


## Frees the nodes the screens buried on refresh (BView.bury; BGame frees them before a move, these tests have no BGame).
func after_each() -> void:
	BView.free_buried()


func _map_session(seed: int) -> BCampaignSession:
	var g := BCampaignSession.new_campaign(seed)
	g.move("op:" + g.cr.op_classes[0])
	g.move("op:" + g.cr.op_classes[1])
	assert_true(bool(g.move("start")["ok"]), "the class pick starts the campaign")
	return g


func _mount(g: BCampaignSession) -> void:
	gs = g
	answers.clear()
	screen = (load(SCENE) as PackedScene).instantiate() as BHqScreen
	var holder := Control.new()
	holder.size = VIEW
	add_child_autofree(holder)
	holder.add_child(screen)
	screen.setup(gs)
	screen.intent.connect(_apply)


func _apply(m: String) -> void:
	var r: Dictionary = gs.move(m)
	answers.append([m, r])
	screen.show_result(m, r)


func _press(m: String) -> Dictionary:
	var b: Button = screen.buttons.get(m)
	assert_not_null(b, "a control for %s" % m)
	if b == null:
		return {}
	var n: int = answers.size()
	b.pressed.emit()
	assert_eq(answers.size(), n + 1, "%s emits one intent" % m)
	return answers[-1][1] if answers.size() > n else {}


func test_workshop_buys_refuse_in_words_and_match_the_preview() -> void:
	_mount(_map_session(2))
	assert_eq(gs.c.screen, BCampaignState.SCREEN_MAP)
	var r: Dictionary = _press("ws:repair")
	assert_false(bool(r["ok"]), "HQ is at full integrity: no repair")
	assert_true(screen.note_refused and screen.note.contains("full"), "the reason is in words: %s" % screen.note)
	for m in ["ws:inv", "ws:depot", "ws:vault", "ws:slot:%d" % gs.c.crew[0].id, "ws:dev:" + gs.cr.workshop_devices[0], "shop:heat", "shop:net"]:
		var p: PackedStringArray = String(m).split(":")
		var w: String = p[1]
		var x: String = ":".join(p.slice(2))
		var why: Dictionary = gs.shop_why(w, x) if p[0] == "shop" else gs.ws_why(w, x)
		var red: bool = (screen.buttons[m] as Button).has_theme_color_override("font_color")
		assert_eq(red, not why.is_empty(), "%s is red exactly when the rules refuse it" % m)
		var credits0: int = gs.c.credits
		var rr: Dictionary = _press(m)
		assert_eq(bool(rr["ok"]), why.is_empty(), "%s: preview == result (%s)" % [m, str(rr)])
		if not bool(rr["ok"]):
			assert_ne(BHqWhy.text(rr), "", "%s refused with words" % m)
			assert_true(BHqWhy.text(rr) == screen.note and screen.note_refused, "%s: the note shows the reason" % m)
			assert_eq(gs.c.credits, credits0, "a refused buy costs nothing")
	assert_true(gs.log.size() >= answers.size(), "every pressed move is in the session log")


func test_order_then_a_second_order_is_refused() -> void:
	var g := _map_session(3)
	g.c.credits = 9999
	_mount(g)
	assert_true(screen.order_pick.item_count > 0, "the workshop lists orderable weapons")
	var r: Dictionary = _press("ws:order")
	assert_true(bool(r["ok"]), "an order with credits goes through: %s" % str(r))
	assert_false((gs.c.up["order"] as Dictionary).is_empty(), "the order waits for the next raid")
	var r2: Dictionary = _press("ws:order")
	assert_false(bool(r2["ok"]), "one order at a time")
	assert_true(screen.note.contains("waiting"), "the second order says why: %s" % screen.note)


func test_recruit_joins_the_crew_or_says_why() -> void:
	var g := _map_session(4)
	_mount(g)
	assert_true(g.c.rcand_on and not g.c.rcand.is_empty(), "a fresh campaign offers recruits")
	var cls: String = g.c.rcand[0].cls
	var n0: int = g.c.crew.size()
	g.c.credits = 0
	screen.refresh()
	if g.recruit_cost() > 0:
		var r: Dictionary = _press("recruit:" + cls)
		assert_false(bool(r["ok"]), "no credits, no recruit")
		assert_true(screen.note.contains("credits"), "the refusal says credits: %s" % screen.note)
		g.c.credits = 9999
		screen.refresh()
	else:
		gut.p("the recruit is free while the crew is short (recruitFreeShort)")
	var r2: Dictionary = _press("recruit:" + cls)
	assert_true(bool(r2["ok"]), "the recruit joins: %s" % str(r2))
	assert_eq(g.c.crew.size(), n0 + 1, "one more operative")
	assert_false(screen.note_refused)


func test_a_talent_is_picked_at_the_aftermath() -> void:
	var file := "01_seed2_won.json"
	var raids: Array = Golden.raids_of(file)
	var found: bool = false
	for rec in raids:
		if not rec.has("after"):
			continue  # v47: a raid that ends without an aftermath record (the route fell, the run ended) has none
		var at: int = int(rec["after"]["at"]) + 1
		var rp: Dictionary = Golden.replay(file, [], at)
		var g: BCampaignSession = rp["session"]
		if g.c.screen != BCampaignState.SCREEN_AFTER:
			continue
		for o in g.c.crew:
			if o.offers.is_empty():
				continue
			_mount(g)
			var t0: int = o.tal.size() + o.traits.size()
			var r: Dictionary = _press("talent:%d@0" % o.id)
			assert_true(bool(r["ok"]), "the offered talent is taken: %s" % str(r))
			assert_true(o.tal.size() + o.traits.size() > t0, "the operative gains it")
			found = true
			break
		if found:
			break
	if not found:
		pending("no golden aftermath of %s leaves a talent offer" % file)


func test_back_closes_and_the_layout_fits_at_text_1() -> void:
	_mount(_map_session(2))
	watch_signals(screen)
	await get_tree().process_frame
	var view := Rect2(Vector2.ZERO, VIEW)
	for k in ["close", "ws:repair"]:
		var b: Button = screen.buttons[k]
		assert_true(view.encloses(b.get_global_rect()), "%s inside the screen: %s" % [k, str(b.get_global_rect())])
	# the columns scroll: each column sits inside the screen, its long lists scroll inside it
	var cols: int = 0
	for sc in screen._body.get_children():
		cols += 1
		assert_true(view.encloses((sc as Control).get_global_rect()), "a column inside the screen: %s" % str((sc as Control).get_global_rect()))
	assert_eq(cols, 3, "workshop, crew, recruit")
	assert_true(screen.integrity_art.hp == gs.c.hq_hp and screen.integrity_art.hp_max == gs.c.hq_max, "HQ integrity on the place")
	(screen.buttons["close"] as Button).pressed.emit()
	assert_signal_emitted(screen, "closed")
