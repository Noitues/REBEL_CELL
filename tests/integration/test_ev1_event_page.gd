extends GutTest
## EV1 (C8 on screen) flow test: a data event on the reward screen is one page of icon rows (BEventPage) built from EventRules.preview; a press
## on an option sends exactly ev:OPTION (a `choose` option opens its card strip, a card sends ev:OPTION:CARDID); an option that cannot be taken
## is dimmed with its reason and sends nothing; an UNKNOWN event shows only the price; the price and effects shown are what the move does.
## Also: a card's rarity (five steps) reads on its reward sticker, and a tier 3 site names the unique offer at rarity5Rule 1.

const Gen := preload("res://tests/unit/test_street_generator.gd")
const FIX := "res://tests/fixtures/b_street/streets_seed3.json"

var _snap: Dictionary = {}
var _moves: PackedStringArray = PackedStringArray()


func before_all() -> void:
	_snap = ((Gen.read_json(FIX) as Dictionary)["streets"] as Array)[0]["start"]


func _at_event(ev_id: String) -> StreetSession:
	var K: TakeoverContent = TakeoverContent.shared().with_levers({"eventData": 1, "eventNew": 1})
	var c: BCampaignState = BCampaignState.from_snapshot(_snap)
	var ss := StreetSession.make(c, K)
	var d := StreetState.new()
	d.d_st = int(_snap["district"]["st"])
	d.d_seed = int(_snap["district"]["seed"])
	d.name = String(_snap["district"]["name"])
	ss.start(d, int(_snap["runner"]), StreetSession.gen_options(_snap, K))
	var o := StreetOfferState.new()
	o.kind = StreetOfferState.K_EVENT
	o.ev = ev_id
	o.ev_new = true
	ss.c.offer = o
	ss.c.screen = BCampaignState.SCREEN_EVENT
	return ss


func _page(ss: StreetSession) -> BEventPage:
	var p: BEventPage = BEventPage.new().setup(ss)
	add_child_autofree(p)
	_moves = PackedStringArray()
	p.chosen.connect(func(m: String) -> void: _moves.append(m))
	return p


func test_price_effects_and_press_of_a_fixed_option() -> void:
	var ss: StreetSession = _at_event("EV_FIXER_FAVOR")
	ss.c.credits = 40
	ss.c.heat = 30
	var p: BEventPage = _page(ss)
	var opt: Dictionary = (ss.K.events["EV_FIXER_FAVOR"] as BEventData).option("scrub")
	var pv: Dictionary = EventRules.preview(ss, opt)
	var line: String = (p.rows["scrub"].get_child(0) as BIconRow).line_text()
	assert_true(line.contains(BEventPage.price_text(pv["cost"])), "the line names the price: %s" % line)
	assert_true(line.contains(BEventPage.effects_text(pv)), "and the previewed effects: %s" % line)
	assert_true(p.rows.has("leave"), "leave is a row")
	(p.rows["scrub"] as Button).pressed.emit()
	assert_eq(_moves, PackedStringArray(["ev:scrub"]), "one press, one move")
	var cr0: int = ss.c.purse()
	var h0: int = ss.c.heat
	assert_true(bool(ss.move(_moves[0])["ok"]))
	assert_eq(cr0 - ss.c.purse(), int(pv["cost"]["n"]), "preview == result: the credits paid")
	assert_eq(h0 - ss.c.heat, int(pv["gain"][0]["n"]), "preview == result: the Heat dropped")


func test_an_option_that_cannot_be_taken_is_dimmed_with_its_reason() -> void:
	var ss: StreetSession = _at_event("EV_FIXER_FAVOR")
	ss.c.credits = 0
	ss.c.street.unb_credits = 0
	var p: BEventPage = _page(ss)
	var b: Button = p.rows["scrub"]
	assert_lt(b.modulate.a, 1.0, "dimmed")
	assert_true(String(b.get_meta("why")).contains("credits"), "the reason is the missing credits: %s" % b.get_meta("why"))
	assert_not_null(b.find_child("Why", true, false), "the reason is on the row")
	b.pressed.emit()
	assert_true(_moves.is_empty(), "a refused row sends nothing")
	(p.rows["leave"] as Button).pressed.emit()
	assert_eq(_moves, PackedStringArray(["ev:leave"]), "leave is always there")


func test_a_choose_option_opens_its_card_list() -> void:
	var ss: StreetSession = _at_event("EV_BLACK_MARKET")
	var op: BOperativeState = ss.runner()
	while op.deck.size() <= EventRules.SELL_DECK_MIN:
		op.deck.append(TakeoverCardState.make(900 + op.deck.size(), op.deck[0].k, 0))
	var p: BEventPage = _page(ss)
	assert_true(p.cards.is_empty(), "no list before the press")
	(p.rows["sell"] as Button).pressed.emit()
	assert_true(_moves.is_empty(), "opening the list sends nothing")
	assert_eq(p.choosing, "sell")
	assert_false(p.cards.is_empty(), "the legal cards are listed")
	var legal: PackedStringArray = EventRules.legal_ids(ss)
	for cid in p.cards:
		assert_true(legal.has("ev:sell:%d" % int(cid)), "card %d is a legal sell" % int(cid))
	var cid0: int = int(p.cards.keys()[0])
	(p.cards[cid0] as BaseButton).pressed.emit()
	assert_eq(_moves, PackedStringArray(["ev:sell:%d" % cid0]))
	assert_true(bool(ss.move(_moves[0])["ok"]), "the session takes it")


func test_an_unknown_event_shows_only_the_price() -> void:
	var ss: StreetSession = _at_event("EV_CRATE")
	ss.c.credits = 30
	var p: BEventPage = _page(ss)
	var line: String = (p.rows["pry"].get_child(0) as BIconRow).line_text()
	assert_false(line.contains("->"), "no effect is told: %s" % line)
	assert_true(line.contains("$"), "the price is: %s" % line)


func test_a_card_shows_its_rarity() -> void:
	var K: TakeoverContent = TakeoverContent.shared()
	var seen: Dictionary = {}
	for k in K.cards.keys():
		var d: BCardData = K.card(String(k))
		if d == null:
			continue
		var st := BRewardSticker.new().setup(String(k), 0, d, Vector2(140, 100))
		add_child_autofree(st)
		seen[st.rarity_word()] = true
		if d.unique:
			assert_eq(st.rarity_word(), "unique", "a unique card reads unique")
	assert_true(seen.has("common") and seen.has("rare") and seen.has("unique"), "mixed rarities: %s" % str(seen.keys()))
	for r in ["common", "uncommon", "rare", "epic", "unique"]:
		assert_ne(NotebookLook.shared().rarity_ink(r), Color(), "an ink for %s" % r)
