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
	for m in ["ws:inv", "ws:depot", "ws:vault", "ws:slot:%d" % gs.c.crew[0].id, "ws:dev:" + gs.cr.workshop_devices[0], "shop:heat", "shop:net", "shop:hq"]:
		var p: PackedStringArray = String(m).split(":")
		var w: String = p[1]
		var x: String = ":".join(p.slice(2))
		var why: Dictionary = gs.shop_why(w, x) if p[0] == "shop" else gs.ws_why(w, x)
		var greyed: bool = (screen.buttons[m] as Button).has_theme_color_override("font_color")
		assert_eq(greyed, not why.is_empty(), "%s is greyed exactly when the rules refuse it" % m)
		var credits0: int = gs.c.credits
		var rr: Dictionary = _press(m)
		assert_eq(bool(rr["ok"]), why.is_empty(), "%s: preview == result (%s)" % [m, str(rr)])
		if not bool(rr["ok"]):
			assert_ne(BHqWhy.text(rr), "", "%s refused with words" % m)
			assert_true(BHqWhy.text(rr) == screen.note and screen.note_refused, "%s: the note shows the reason" % m)
			assert_eq(gs.c.credits, credits0, "a refused buy costs nothing")
	assert_true(gs.log.size() >= answers.size(), "every pressed move is in the session log")


## HQ2 (designer 2026-11-17): the map sells nothing; the HQ offers REPAIR x3 (shop:hq) and REPAIR x1 (ws:repair) as the
## same moves with the same rules; the deck REMOVE / UPGRADE are the shop's, not the HQ crew file's.
func test_hq_offers_both_repairs_and_no_deck_removal() -> void:
	var g := _map_session(2)
	g.c.credits = 9999
	g.c.hq_hp = maxi(1, g.c.hq_max - 6)
	_mount(g)
	assert_true(screen.buttons.has("shop:hq") and screen.buttons.has("ws:repair"), "both repairs are on the HQ screen")
	var hp0: int = gs.c.hq_hp
	var r3: Dictionary = _press("shop:hq")
	assert_true(bool(r3["ok"]), "REPAIR x3 goes through: %s" % str(r3))
	assert_eq(gs.c.hq_hp, mini(gs.c.hq_max, hp0 + gs.K.lv("shopHq")), "REPAIR x3 restores shopHq integrity")
	var r1: Dictionary = _press("ws:repair")
	assert_true(bool(r1["ok"]), "REPAIR x1 goes through: %s" % str(r1))
	for k in screen.buttons:
		assert_false(String(k).begins_with("shop:remove") or String(k).begins_with("shop:upgrade"), "no deck removal / upgrade on the HQ: %s" % k)


## HQ3: a buy the credits cannot cover reads "Need N Credits" with N the price (never the shortfall); the screen holds
## no stock OptionButton (the order picker is weapon chips).
func test_locked_buys_read_the_price_and_no_stock_pickers() -> void:
	var g := _map_session(4)
	g.c.credits = 0
	_mount(g)
	var b: Button = screen.buttons["ws:inv"]
	var price: Label = b.find_child("Price", true, false) as Label
	assert_not_null(price, "the partition tile has a price line")
	assert_eq(price.text, BWorkshopScreen.needs_words(g.K.lv("buyInv")), "locked: the price, not the shortfall")
	assert_true(price.text.begins_with("Need "), "reads Need N Credits: %s" % price.text)
	assert_eq(screen.find_children("*", "OptionButton", true, false).size(), 0, "no stock OptionButton")


func test_order_then_a_second_order_is_refused() -> void:
	var g := _map_session(3)
	g.c.credits = 9999
	_mount(g)
	# HQ3: the order picker is weapon chips (OrderWeapon_*) and a star stepper, not an OptionButton / SpinBox
	assert_true(screen.orderable_keys().size() > 0, "the workshop lists orderable weapons")
	assert_not_null(screen.find_child("OrderWeapon_" + String(screen.orderable_keys()[0]), true, false), "a chip per orderable weapon")
	var r: Dictionary = _press("ws:order")
	assert_true(bool(r["ok"]), "an order with credits goes through: %s" % str(r))
	assert_false((gs.c.up["order"] as Dictionary).is_empty(), "the order waits for the next raid")
	var r2: Dictionary = _press("ws:order")
	assert_false(bool(r2["ok"]), "one order at a time")
	assert_true(screen.note.contains("waiting"), "the second order says why: %s" % screen.note)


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
	assert_eq(cols, 3, "/root, workshop, crew (SC6b Disk Map; recruit has its own screen, test_sc1_hq_screens)")
	var pl := screen.platter_slot.get_child(0) as HqPlatter
	assert_true(pl.integrity == gs.c.hq_hp and pl.max_integrity == gs.c.hq_max, "HQ integrity on the platter")
	(screen.buttons["close"] as Button).pressed.emit()
	assert_signal_emitted(screen, "closed")


## Art port A8 (critic alts/hq_cyber alt_A8): REPAIR is the one filled, lit pink card; NEXT RAID lists only what the
## session holds (the waiting weapon order, else nothing ordered); each crew polaroid carries its bust with the round 39
## finish (rim light) and its real station; the NEXT sector is ringed when the HQ is damaged.
func test_a8_repair_card_next_raid_and_polaroids() -> void:
	var g := _map_session(2)
	g.c.hq_hp = maxi(1, g.c.hq_max - 4)
	g.c.credits = 9999
	_mount(g)
	await get_tree().process_frame
	var card: Button = screen.buttons["ws:repair"]
	var sb := card.get_theme_stylebox("normal") as StyleBoxFlat
	assert_not_null(sb, "REPAIR is a flat card")
	assert_eq(sb.bg_color, BHqScreen.PRIMARY, "filled in the hero pink while it can be bought")
	assert_gt(sb.shadow_size, 0, "lit (it glows)")
	assert_not_null(screen.find_child("NextRing", true, false), "the NEXT sector is ringed")
	assert_not_null(screen.find_child("PlanEmpty", true, false), "no order waiting: NEXT RAID invents nothing")
	assert_null(screen.find_child("PlanOrder", true, false))
	var r: Dictionary = _press("ws:order")
	assert_true(bool(r["ok"]), "an order goes through: %s" % str(r))
	var plan: Label = screen.find_child("PlanOrder", true, false) as Label
	assert_not_null(plan, "the waiting order is on NEXT RAID")
	if plan != null:
		assert_eq(plan.text, screen._weapon_name(String((gs.c.up["order"] as Dictionary)["k"])).to_lower())
	for o in gs.c.crew:
		var pol: Control = screen.find_child("Crew_%d" % o.id, true, false) as Control
		assert_not_null(pol, "%s has a polaroid" % o.cs)
		var feed: PortraitFeed = pol.find_child("Feed", true, false) as PortraitFeed
		if feed != null:
			assert_gt(feed.rim, 0.0, "%s: the round 39 rim" % o.cs)
		var st: Control = pol.find_child("Station", true, false) as Control
		assert_not_null(st, "%s: the station chip" % o.cs)
		if st != null:
			assert_true((st.get_child(0) as Label).text.contains(String(gs.c.station_of(o.id)).to_upper()), "the real station")
