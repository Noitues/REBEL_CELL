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


## HQ3: a buy the credits cannot cover says "Need N Credits" with N the price (never the shortfall; B9a2: the pill reads
## BUY N cr under its lock, the words are its tooltip); the screen holds no stock OptionButton (the order picker is
## weapon chips).
func test_locked_buys_read_the_price_and_no_stock_pickers() -> void:
	var g := _map_session(4)
	g.c.credits = 0
	_mount(g)
	var b: Button = screen.buttons["ws:inv"]
	var price: Label = b.find_child("Price", true, false) as Label
	assert_not_null(price, "the partition tile has a price line")
	assert_eq(price.text, BHqWhy.tr_fmt(TextDb.mark("BUY %d cr"), [g.K.lv("buyInv")]), "locked: the price, not the shortfall")
	assert_eq(price.tooltip_text, BWorkshopScreen.needs_words(g.K.lv("buyInv")), "the words: Need N Credits")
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
	for k in ["ws:repair", "shop:hq", "ws:slot:%d" % gs.c.crew[0].id]:
		var b: Button = screen.buttons[k]
		assert_true(view.encloses(b.get_global_rect()), "%s inside the screen: %s" % [k, str(b.get_global_rect())])
	# B5: every part of the stage sits inside the screen (recruit has its own screen, test_sc1_hq_screens)
	for nm in BHqScreen.STAGE_RECTS:
		var sl: Control = screen._slots[nm]
		assert_true(view.encloses(sl.get_global_rect()), "%s inside the screen: %s" % [nm, str(sl.get_global_rect())])
	var pl := screen.platter_slot.get_child(0) as HqPlatter
	assert_true(pl.integrity == gs.c.hq_hp and pl.max_integrity == gs.c.hq_max, "HQ integrity on the platter")
	assert_false(screen.buttons.has("close"), "no second ESC: the HUD bar's MENU [ESC] is the one")
	assert_null(screen.find_child("Esc", true, false))
	screen.back()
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
	# B9a2 (A-198): REPAIR is a small panel in the hero pink's frame holding one service row, its buy outlined lime
	var card: Button = screen.buttons["ws:repair"]
	var rp: HqTiltFrame = screen.find_child("Panel_REPAIR", true, false) as HqTiltFrame
	assert_true(rp != null and rp.is_ancestor_of(card), "REPAIR's row sits in its own panel")
	assert_eq(rp.edge, BHqScreen.PRIMARY, "framed in the hero pink")
	assert_gt(rp.glow_k, 1.0, "a subtle pink glow (it reads first)")
	var psb := (card.find_child("Pill", true, false) as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat
	assert_eq(psb.border_color, BHqScreen.PICKED, "the buy is outlined lime")
	assert_eq(psb.border_width_top, BHqScreen.BUY_RIM_HOT, "a touch bolder than the others")
	assert_ne(psb.bg_color, BHqScreen.PICKED, "never filled")
	assert_not_null(screen.find_child("NextMark", true, false), "the NEXT wedge is bracketed")
	assert_not_null(screen.find_child("NextTag", true, false), "with its NEXT tag")
	assert_not_null(screen.find_child("PlanEmpty", true, false), "no order waiting: NEXT RAID invents nothing")
	assert_null(screen.find_child("PlanOrder", true, false))
	var r: Dictionary = _press("ws:order")
	assert_true(bool(r["ok"]), "an order goes through: %s" % str(r))
	var plan: Label = screen.find_child("PlanOrder", true, false) as Label
	assert_not_null(plan, "the waiting order is on NEXT RAID")
	if plan != null:
		assert_eq(plan.text, screen._weapon_name(String((gs.c.up["order"] as Dictionary)["k"])).to_upper())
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


## Critic hq_ig3 round 2: WEAPON ORDER is a page of ORDER_COLS x ORDER_ROWS stickers paged by the head's arrows (the
## picked operative's class first), names never trimmed, the PICKED chip inside its tile; the damaged arc carries the
## CORRUPTED tapes; REPAIR HQ sits under the REPAIR card; the slot buy is one row; each polaroid's tooltip is its file.
func test_round2_order_pages_tapes_and_crew_row() -> void:
	var g := _map_session(2)
	g.c.hq_hp = maxi(1, g.c.hq_max - 6)
	g.c.credits = 9999
	_mount(g)
	await get_tree().process_frame
	var keys: Array = screen.orderable_keys()
	var per: int = BHqScreen.ORDER_COLS * BHqScreen.ORDER_ROWS
	var chips: GridContainer = screen.find_child("OrderChips", true, false) as GridContainer
	assert_not_null(chips, "the order page")
	assert_eq(chips.get_child_count(), mini(per, keys.size()), "one page of stickers")
	assert_eq(screen.find_children("*", "ScrollContainer", true, false).filter(func(n: Node) -> bool: return chips.is_ancestor_of(n) or n.is_ancestor_of(chips)).size(), 0,
		"the order pages, it does not scroll")
	for lb in chips.find_children("Title2", "Label", true, false):
		assert_eq((lb as Label).text_overrun_behavior, TextServer.OVERRUN_NO_TRIMMING, "a name is never trimmed: %s" % (lb as Label).text)
		assert_false((lb as Label).clip_text, "a name is never clipped: %s" % (lb as Label).text)
	var sel: BOperativeState = g.c.crew[0]
	var lean: Array = g.cr.starter_weapon_bias.get(sel.cls, [])
	var seen_rest: bool = false
	for k in keys:
		var carries: bool = lean.has(k) or (g.RK.weapons[k] as BWeaponData).starter_bias_classes.has(sel.cls)
		if not carries:
			seen_rest = true
		assert_false(carries and seen_rest, "the picked operative's class weapons come first (%s)" % k)
	var page: Label = screen.find_child("OrderPage", true, false) as Label
	assert_not_null(page, "the page count in the head")
	if keys.size() > per:
		(screen.find_child("OrderNext", true, false) as Button).pressed.emit()
		var chips2: GridContainer = screen.find_child("OrderChips", true, false) as GridContainer
		assert_not_null(chips2.find_child("OrderWeapon_" + String(keys[per]), false, false), "> shows the next page")
		assert_true((screen.find_child("OrderPage", true, false) as Label).text.begins_with("2"), "page 2")
		(screen.find_child("OrderPrev", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	var pick: Control = screen.find_child("PickedChip", true, false) as Control
	if pick != null:
		var tile: Control = screen.find_child("OrderWeapon_" + screen.order_key, true, false) as Control
		assert_true(tile.get_global_rect().grow(1.0).encloses(pick.get_global_rect()), "PICKED stands inside its tile")
	assert_null(screen.find_child("CorruptTape_0", true, false), "A-198: no CORRUPTED tapes (the glitch says it)")
	# B3 / B5: REPAIR HQ heads CITY SERVICES (the card does one thing)
	var svc: Control = screen.find_child("Panel_SERVICES", true, false) as Control
	assert_true(svc.is_ancestor_of(screen.buttons["shop:hq"]), "REPAIR HQ is a city service")
	var slot: Button = screen.buttons["ws:slot:%d" % sel.id]
	assert_eq(slot.name, "SlotBuy")
	var pol: Button = screen.find_child("Crew_%d" % sel.id, true, false) as Button
	assert_true(pol.tooltip_text.contains("Weapons:") and pol.tooltip_text.contains("Traits:"), "the crew file is the polaroid's tooltip")
	# critic hq_ig4: no title row (the title is a tab on /ROOT), the server room behind, the REPAIR card lit
	var tab: Control = screen.find_child("TitleTab", true, false) as Control
	assert_not_null(tab, "the title tab")
	assert_true((screen._slots["TITLE"] as Control).is_ancestor_of(tab), "over the wheel's corner (B5)")
	assert_not_null(screen.find_child("CoreStage", false, false), "the data volume behind the stage (B5)")
	assert_not_null(screen.find_child("Panel_REPAIR", true, false), "REPAIR is its own panel")
	assert_null(screen.find_child("Toast", false, false), "no answer yet: no toast")
	_press("ws:repair")
	assert_not_null(screen.find_child("Toast", false, false), "the answer shows as a toast")


## Critic hq_ig5 round 4 / HQ round 5: the workshop is one grid of devices and NEXT RAID its own card in the right
## column (the target and the Heat it starts at: real state, no forecast); every tile name sits on one line (shrunk, never
## under NAME_MIN_SCALE); the panels are slate (never GlassPanel: that is the corp's) and only /ROOT is lit; a waiting
## order shows the ORDERED chip; the disk scales into its stage; every panel stays on screen.
func test_round4_grid_names_ordered_chip() -> void:
	var g := _map_session(2)
	g.c.hq_hp = maxi(1, g.c.hq_max - 6)
	g.c.credits = 9999
	_mount(g)
	await get_tree().process_frame
	await get_tree().process_frame
	var grid: GridContainer = screen.find_child("DeviceGrid", true, false) as GridContainer
	assert_not_null(grid, "the workshop grid")
	assert_null(grid.find_child("NextRaid", true, false), "NEXT RAID is not in the workshop grid")
	var plan: Control = screen.find_child("NextRaid", true, false) as Control
	assert_not_null(plan, "the NEXT RAID card")
	var card: Control = screen.find_child("Panel_NEXTRAID", true, false) as Control
	assert_true(card != null and card.is_ancestor_of(plan), "NEXT RAID is its own framed card")
	var crew: Control = screen.find_child("Panel_CREW", true, false) as Control
	assert_almost_eq(card.get_global_rect().position.x, crew.get_global_rect().position.x, 1.0, "under the crew (the same column)")
	var heat_row: Control = plan.find_child("PlanHeat", false, false) as Control
	assert_not_null(heat_row, "the Heat it starts at")
	if heat_row != null:
		assert_string_contains((heat_row.find_child("Value", false, false) as Label).text, str(g.c.heat), "against the Heat now")
	for pn in screen.find_children("Panel_*", "PanelContainer", true, false):
		var psb: StyleBox = (pn as PanelContainer).get_theme_stylebox("panel")
		assert_false(psb is GlassPanel, "%s is slate, not glass" % pn.name)
		if pn is HqTiltFrame:
			assert_true(BHqScreen.TILTS.has(String(pn.name).trim_prefix("Panel_")), "%s: a B5 holo-terminal" % pn.name)
		elif pn.name != &"Panel_ROOT":
			assert_eq((psb as StyleBoxFlat).border_color, BHqScreen.SLATE_EDGE, "%s: a neutral edge (one hero)" % pn.name)
	var top: int = UiTheme.font_px(UiTheme.CAPTION)
	for lb in screen.find_children("Title", "Label", true, false):
		var l := lb as Label
		assert_eq(l.get_line_count(), 1, "one line, never wrapped: %s" % l.text)
		assert_gte(l.get_theme_font_size(&"font_size"), int(top * BHqScreen.NAME_MIN_SCALE), "not under the floor: %s" % l.text)
	var disk: Control = screen.find_child("Disk", true, false) as Control
	assert_not_null(disk, "the disk")
	assert_gte(disk.scale.x, 1.0, "the disk never shrinks under its stage size")
	var view: Rect2 = screen.get_viewport_rect()
	for p in screen.find_children("Panel_*", "PanelContainer", true, false):
		assert_true(view.grow(1.0).encloses((p as Control).get_global_rect()), "%s stays on screen" % p.name)
	assert_null(screen.find_child("OrderedChip", true, false), "nothing ordered: no ORDERED chip")
	var r: Dictionary = _press("ws:order")
	assert_true(bool(r["ok"]), "an order goes through: %s" % str(r))
	var chip: Control = screen.find_child("OrderedChip", true, false) as Control
	assert_not_null(chip, "the waiting order shows the ORDERED chip")
	if chip != null:
		var t: Label = chip.find_child("Price", true, false) as Label
		assert_true(t.text.begins_with("ORDERED"), t.text)
		assert_eq(t.get_theme_font_size(&"font_size"), UiTheme.font_px(UiTheme.BODY), "at body size")


## HQ round 6: the crew prints never overlap and carry their class . trait line inside their own edge, the crew scroll
## has nothing to scroll (no rail), a row's BUY pills share one baseline, the workshop has no empty slot, the header
## stickers are cream (only REPAIR is saturated), and the order footer is one bar.
func test_round6_crew_fit_pill_baseline_cream_plates_order_bar() -> void:
	var g := _map_session(2)
	g.c.credits = 9999
	_mount(g)
	await get_tree().process_frame
	await get_tree().process_frame
	var crew: Control = screen.find_child("Panel_CREW", true, false) as Control
	for sc in crew.find_children("*", "ScrollContainer", true, false):
		var s := sc as ScrollContainer
		assert_lte((s.get_child(0) as Control).get_combined_minimum_size().y, s.size.y, "the crew fits: no scroll rail")
	var cards: Array = screen.find_children("Crew_*", "Button", true, false)
	assert_gte(cards.size(), 2, "two prints")
	for i in cards.size():
		var b := cards[i] as Control
		var role: Label = b.find_child("Role", false, false) as Label
		assert_not_null(role, "%s: the role line is on the card" % b.name)
		if role != null:
			assert_eq(role.get_line_count(), 1, "one line: %s" % role.text)
			assert_lte(role.size.x, BHqScreen.POLAROID_PHOTO.x + 0.5, "the line is no wider than the print's photo: %s" % role.text)
			assert_lte(role.position.y + role.size.y, BHqScreen.POLAROID.y - BHqScreen.POLAROID_PAD * 0.5, "inside the card's edge")
			var font: Font = role.get_theme_font(&"font")
			assert_lte(font.get_string_size(role.text, HORIZONTAL_ALIGNMENT_LEFT, -1, role.get_theme_font_size(&"font_size")).x,
				role.size.x + 0.5, "never cut: %s" % role.text)
		for j in range(i + 1, cards.size()):
			assert_false(b.get_global_rect().intersects((cards[j] as Control).get_global_rect()), "%s and %s never overlap" % [b.name, (cards[j] as Control).name])
	var feet: Dictionary = {}
	for t in screen.find_children("Device_*", "Button", true, false):
		var pr: Control = (t as Control).find_child("Price", true, false) as Control
		if pr == null:
			continue
		var row_y: int = roundi((t as Control).global_position.y)
		var foot: float = pr.get_global_rect().end.y
		if feet.has(row_y):
			assert_almost_eq(foot, float(feet[row_y]), 0.5, "the row's BUY pills on one baseline")
		feet[row_y] = foot
	var grid: GridContainer = screen.find_child("DeviceGrid", true, false) as GridContainer
	assert_eq(grid.get_child_count() % grid.columns, 0, "the grid has no empty slot (a short row stands centred under it)")
	for pl in screen.find_children("Plate", "PanelContainer", true, false):
		var tag: PanelContainer = (pl as PanelContainer).get_child(0) as PanelContainer
		if tag != null:
			var c: Color = (tag.get_theme_stylebox("panel") as StyleBoxFlat).bg_color
			assert_lt(c.s, 0.25, "a header sticker is cream, not saturated: %s" % pl.get_parent().get_parent().name)
	var bar: Control = screen.find_child("OrderBar", true, false) as Control
	assert_not_null(bar, "the order footer is one bar")
	if bar != null:
		for nm in ["OrderStarStepper", "OrderTile"]:
			var n: Control = bar.find_child(nm, true, false) as Control
			assert_not_null(n, "%s in the bar" % nm)
		# B5: the picked weapon's name stands on its own plate right over the bar (the terminal is narrow)
		var pick: Control = screen.find_child("OrderPick", true, false) as Control
		assert_true(pick != null and pick.get_parent() == bar.get_parent() and pick.get_index() == bar.get_index() - 1, "the pick over the bar")


## HQ B5 "Core Stage" (alt_B5, PORT NOTES B5 / B6): the side terminals are tilted frames with flat content (every control
## inside the flat rect the quad contains), graded down so the wheel and REPAIR lead (REPAIR outside the grade); the
## NEXT -> REPAIR connector and the traces are drawn; BUILD never overlaps the wheel; the pager's keycaps are the keys
## that page and [ ] turn it; ROUTE stays hidden while no raid plan exists (the route is drawn at the briefing).
func test_b5_core_stage_terminals_grade_pager_and_no_guessed_route() -> void:
	var g := _map_session(2)
	g.c.credits = 9999
	g.c.hq_hp = maxi(1, g.c.hq_max - 6)
	_mount(g)
	await get_tree().process_frame
	await get_tree().process_frame
	for nm in BHqScreen.TILTS:
		var f: HqTiltFrame = screen.find_child("Panel_" + String(nm), true, false) as HqTiltFrame
		assert_not_null(f, "%s is a holo-terminal" % nm)
		if f == null:
			continue
		var inner: Rect2 = Rect2(f.global_position + f.content_rect().position, f.content_rect().size).grow(1.0)
		var quad := PackedVector2Array()
		for v in f.quad():
			quad.append(f.global_position + v)
		for corner in [inner.position + Vector2(1, 1), inner.end - Vector2(1, 1)]:
			assert_true(Geometry2D.is_point_in_polygon(corner, quad), "%s: the flat rect lies inside the tilted quad" % nm)
		for b in f.find_children("*", "BaseButton", true, false):
			if (b as Control).is_visible_in_tree():
				assert_true(inner.encloses((b as Control).get_global_rect()), "%s: %s is flat inside the frame" % [nm, b.name])
	assert_null(screen._body.find_child("SideGrade", false, false), "A-198: nothing is disabled (no grade)")
	assert_not_null(screen._body.find_child("NextLink", false, false), "NEXT -> REPAIR")
	assert_true(screen._disk.has_meta(&"next_at"), "the connector leaves from the NEXT sector")
	assert_gt(screen._wires.traces().size(), 0, "the core's traces")
	var stage: Control = screen.find_child("PlatterStage", true, false) as Control
	var disk_r: Rect2 = Rect2(screen._disk.global_position, BHqScreen.STAGE_SIZE * screen._disk.scale.x)
	for nm in ["Panel_BUILD", "Panel_BUILD_R"]:
		var pl: Control = screen.find_child(nm, true, false) as Control
		assert_false(pl.get_global_rect().intersects(disk_r.grow(-4.0)), "%s clear of the wheel" % nm)
	assert_not_null(stage)
	var caps: Array = screen.find_child("OrderPager", true, false).find_children("*", "PanelContainer", true, false).filter(func(n: Node) -> bool: return n.find_child("Key", false, false) != null)
	assert_eq(caps.size(), 2, "two keycaps on the pager")
	if caps.size() == 2:
		assert_eq(((caps[0] as Control).find_child("Key", true, false) as Label).text, String.chr(BHqScreen.PAGE_PREV_KEY), "the key that pages back")
		assert_eq(((caps[1] as Control).find_child("Key", true, false) as Label).text, String.chr(BHqScreen.PAGE_NEXT_KEY), "the key that pages on")
	var keys: Array = screen.orderable_keys()
	if keys.size() > BHqScreen.ORDER_COLS * BHqScreen.ORDER_ROWS:
		var p0: int = screen.order_page
		var e := InputEventKey.new()
		e.pressed = true
		e.keycode = BHqScreen.PAGE_NEXT_KEY if p0 == 0 else BHqScreen.PAGE_PREV_KEY
		screen._unhandled_key_input(e)
		assert_ne(screen.order_page, p0, "the key turns the page")
	assert_null(screen.find_child("PlanRoute", true, false), "no raid plan yet: no ROUTE row, never a guess")
	for lb in screen.find_children("Title2", "Label", true, false):
		assert_lte((lb as Label).get_line_count(), 2, "a weapon's name takes at most two lines: %s" % (lb as Label).text)


## HQ B9a2 port (A-198 / A-200): every panel is one frame (the right-hand ones mirrored) in its own colour with its
## wire's entry on the board; the board is cut out from under every label; the damaged arc faces REPAIR with the NEXT
## wedge in its middle; one buy rule (affordable: lime outline and price; short: desaturated with a lock); the hologram
## only on the panel under the pointer or holding the focus.
func test_b9a2_frames_board_facing_buy_rule_and_hover() -> void:
	var g := _map_session(2)
	g.c.hq_hp = maxi(1, g.c.hq_max - 6)
	g.c.credits = 18
	_mount(g)
	await get_tree().process_frame
	await get_tree().process_frame
	for nm in BHqScreen.PANEL_COLOURS:
		var f: HqTiltFrame = screen.find_child("Panel_" + String(nm), true, false) as HqTiltFrame
		assert_not_null(f, "%s is one of the frames" % nm)
		if f == null:
			continue
		assert_eq(f.edge, BHqScreen.panel_colour(String(nm)), "%s in its colour" % nm)
		assert_eq(f.mirrored(), String(nm) in ["ORDER", "SERVICES", "BUILD_R", "REPAIR"], "%s: a right-hand panel is mirrored" % nm)
		assert_gt(f.entries().size(), 0, "%s: a wire enters its board" % nm)
		assert_gt(f.bands().size(), 0, "%s: its content cuts the board" % nm)
		for lb in f.find_children("*", "Label", true, false):
			var l := lb as Label
			if not l.is_visible_in_tree() or l.text.strip_edges() == "":
				continue
			var c: Vector2 = f.get_global_transform().affine_inverse() * l.get_global_rect().get_center()
			var inside: bool = false
			for b in f.bands():
				inside = inside or (c.x >= b.x and c.x <= b.z and c.y >= b.y and c.y <= b.w)
			assert_true(inside, "%s: no board under '%s'" % [nm, l.text])
		assert_lte(f.edge_alpha(), HqTiltFrame.EDGE_A, "one intensity")
	var ws: HqTiltFrame = screen.find_child("Panel_WORKSHOP", true, false) as HqTiltFrame
	assert_lt(ws.edge_alpha(), HqTiltFrame.EDGE_A, "the workshop's yellow steps down to the others' intensity")
	var pl: HqPlatter = screen.platter_slot.get_child(0) as HqPlatter
	var nx: int = pl.next_index()
	assert_gte(nx, g.c.hq_hp, "the NEXT wedge is a damaged one")
	assert_almost_eq(fposmod(pl.wedge_deg(nx), 360.0), BHqScreen.NEXT_FACE_DEG, 0.01, "NEXT points at REPAIR")
	assert_eq(pl.intact_count(), g.c.hq_hp, "the counts are the state's (a view rotation only)")
	for k in screen.buttons:
		var pill: PanelContainer = (screen.buttons[k] as Control).find_child("Pill", true, false) as PanelContainer
		if pill == null:
			continue
		var sb := pill.get_theme_stylebox("panel") as StyleBoxFlat
		var why: Dictionary = {}
		var mv: String = String(k)
		if mv.begins_with("shop:"):
			why = g.shop_why(mv.trim_prefix("shop:"), "")
		elif mv.begins_with("ws:dev:"):
			why = g.ws_why("dev", mv.trim_prefix("ws:dev:"))
		elif mv in ["ws:inv", "ws:depot", "ws:vault", "ws:repair"]:
			why = g.ws_why(mv.trim_prefix("ws:"), "")
		else:
			continue
		if why.is_empty():
			assert_eq(sb.border_color, BHqScreen.PICKED, "%s: affordable reads lime" % k)
		elif why.has("need"):
			assert_ne(sb.border_color, BHqScreen.PICKED, "%s: short reads desaturated" % k)
	var order: HqTiltFrame = screen.find_child("Panel_ORDER", true, false) as HqTiltFrame
	assert_eq(order.hot, 0.0, "no hologram at rest")
	var mv := InputEventMouseMotion.new()
	mv.position = order.get_global_transform_with_canvas() * (order.size * 0.5)
	order._input(mv)
	assert_true(order.hovered, "the pointer over WEAPON ORDER (over a child, too)")
	var crew: HqTiltFrame = screen.find_child("Panel_CREW", true, false) as HqTiltFrame
	crew._input(mv)
	assert_false(crew.hovered, "only the panel under the pointer")
	mv.position = Vector2(-10.0, -10.0)
	order._input(mv)
	assert_false(order.hovered, "and it lets go when the pointer leaves")
	var svc_row: Control = screen.buttons["shop:heat"]
	svc_row.grab_focus()
	var svc: HqTiltFrame = screen.find_child("Panel_SERVICES", true, false) as HqTiltFrame
	assert_true(svc.focused, "the keyboard's focus selects CITY SERVICES")
	svc_row.release_focus()
	await get_tree().process_frame
	assert_false(svc.focused, "and lets it go")
