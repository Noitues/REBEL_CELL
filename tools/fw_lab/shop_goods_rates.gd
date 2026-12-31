extends SceneTree
## What the street's shop is worth: how often the bot takes a site when shops sell for the four-wedge deck (`BCampaignSession.fw_goods_from` 0) and when
## they sell for the old one (NEVER), by class and level. Somebody of level N has N - 1 netruns behind them (their fights won by the dev move); in each the
## bot goes through every shop it can, takes the first sticker and implant after a fight and buys stickers as `--buys` says: "dear" (all it can pay,
## the dearest first), "cheap" (the cheapest first), "one" (the cheapest one in each shop),
## "fit" (only stickers of a family the deck has already, the dearest first), "fits" (the same, and such a sticker is taken after a fight too, if there is
## one) or "none". The street
## that counts is played by the scripted player of `test_fwb9_street_run.gd`, with the same campaign seed in both.
##   godot --headless --path . -s tools/fw_lab/shop_goods_rates.gd -- --from=1 --to=40 --buys=dear --out=<file>
## One line of JSON for each street: {seed, cls, lv, new, won, left, tier, bought, spent}.

const PILOT := "res://tests/integration/test_fwb9_street_run.gd"
const LEVELS := 4
const MOST_MOVES := 4000
const PICKS := 3
const PLACES: Array[String] = ["", "@034", "@156", "@278"]

var _pilot: GDScript
var _bought := 0
var _spent := 0
var _buys := "dear"
var _here: StreetOfferState = null  ## the shop it bought in last


func _initialize() -> void:
	await process_frame  # the autoloads
	_pilot = load(PILOT)
	BJumpDriver.enable()
	var told := {}
	for a in OS.get_cmdline_user_args():
		told[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_buys = told.get("--buys", _buys)
	var out := FileAccess.open(told["--out"], FileAccess.WRITE)
	for n in range(int(told["--from"]), int(told["--to"]) + 1):
		for o: BOperativeState in BCampaignSession.new_campaign(n).c.cand:
			for new: bool in ([false, true] if _buys == "dear" else [true]):
				_career(n, o.cls, new, out)
	quit()


func _begun(n: int, new: bool) -> BCampaignSession:
	var gs := BCampaignSession.new_campaign(n, null, null, Callable(), true, "", new)
	gs.guided_first = false
	return gs


func _career(n: int, cls: String, new: bool, out: FileAccess) -> void:
	var gs := _begun(n, new)
	_bought = 0
	_spent = 0
	gs.move("op:" + cls)
	gs.move("start")
	for level in range(1, LEVELS + 1):
		var row := {"seed": n, "cls": cls, "lv": gs.c.crew[0].lv, "new": new}
		var before := [_bought, _spent]
		_play(gs, n, new, row)
		row["bought"] = _bought
		row["spent"] = _spent
		_bought = before[0]
		_spent = before[1]
		out.store_line(JSON.stringify(row))
		out.flush()
		if level == LEVELS or not _past(gs):
			return


## The next street of `gs`, played in a copy of it.
func _play(gs: BCampaignSession, n: int, new: bool, row: Dictionary) -> void:
	var copy := _begun(n, new)
	for m: Variant in gs.inputs:
		copy.apply_input(m)
	var d := BJumpDriver.new()
	d.gs = copy
	var street: StreetState = null
	for i in MOST_MOVES:
		if copy.c.street != null:
			street = copy.c.street
		elif street != null:
			break
		if copy.c.screen == BCampaignState.SCREEN_END:
			break
		var m := _own(copy)
		if m == "":
			m = _pilot.call("next_move", d)
		if m == "":
			break
		copy.move(m)
	row["won"] = 1 if street != null and street.done and not street.dead else 0
	row["left"] = street.hp if street != null else 0
	row["tier"] = street.d_st if street != null else 0


## One more netrun behind them, and the level it gives. False when the campaign has come to an end.
func _past(gs: BCampaignSession) -> bool:
	var d := BJumpDriver.new()
	d.gs = gs
	var been := false
	for i in MOST_MOVES:
		if gs.c.street != null:
			been = true
		elif been and gs.c.screen == BCampaignState.SCREEN_MAP:
			break
		var m := _own(gs)
		if m == "":
			m = d.next_move(BJumpDriver.HQ_READY)
		if m == "" or gs.c.screen == BCampaignState.SCREEN_END:
			return false
		gs.move(m)
	var o: BOperativeState = gs.c.crew[0]
	var had := o.lv
	for pick in PICKS:
		for place: String in PLACES:
			if o.lv == had:
				gs.move("talent:%d@%d%s" % [o.id, pick, place])
	return o.lv > had


## What the bot does of its own: takes the first of a reward, goes to a shop where one is next, and buys; "": as the driver does.
func _own(gs: BCampaignSession) -> String:
	var o: StreetOfferState = gs.c.offer
	match gs.c.screen:
		BCampaignState.SCREEN_REWARD:
			if not o.card_taken and not o.cards.is_empty():
				return "card:" + _pick(gs, o.cards)
			if not o.imp_taken and not o.imps.is_empty():
				return "imp:" + o.imps[0]
		BCampaignState.SCREEN_NETRUN:
			for n in gs.c.street.next_nodes():
				if n.type == StreetNodeState.T_SHOP:
					return "go:%d" % n.id
		BCampaignState.SCREEN_SAFE:
			var best := ""
			var way := -1 if _buys in ["cheap", "one"] else 1
			for k in o.buy:
				if _buys.begins_with("fit") and not _fits(gs, k):
					continue
				if gs.ss.shop_why("buy", k).is_empty() and (best == "" or way * (gs.ss.sticker_price(k) - gs.ss.sticker_price(best)) > 0):
					best = k
			if _buys == "none" or (_buys == "one" and o == _here):
				best = ""
			if best == "":
				return "leave"
			_here = o
			_bought += 1
			_spent += gs.ss.sticker_price(best)
			return "buy:" + best
	return ""


## The first of `cards`; with "fits" the first that fits, if one does.
func _pick(gs: BCampaignSession, cards: Array) -> String:
	if _buys == "fits":
		for k: String in cards:
			if _fits(gs, k):
				return k
	return String(cards[0])


## Has the deck of who is on the street a sticker of `k`'s family? The basic ones are of none.
func _fits(gs: BCampaignSession, k: String) -> bool:
	var all := gs.ss.four_wedge().cards
	var family: String = (all[k] as FwCardData).family if all.has(k) else ""
	if family == "" or family == "BASIC":
		return false
	for card: Dictionary in FwStreetAdapter.shown_deck(gs.c, gs.ss.runner()):
		var id := String(card["k"])
		if all.has(id) and (all[id] as FwCardData).family == family:
			return true
	return false
