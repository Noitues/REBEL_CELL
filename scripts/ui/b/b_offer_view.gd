extends BView
## Street offers (S8a placeholder): the MAINFRAME shop (buy, upgrade, remove, transform, implant upgrade, patch, leave).
## The room rewards, the TERMINAL and the lost room are BRewardScreen (SC3). Anything the session would refuse is shown
## red with its reason (playtest 11-09: unusable cards red + why). Intents: the street session's move ids (`buy:K`,
## `upgrade:ID`, `leave`, ...).

## The deck list's box: it scrolls inside this height (the screen is 720 tall under the 34 px top bar).
const DECK_W := 1160
const DECK_H := 330

var _v: VBoxContainer = null


func _rebuild() -> void:
	clear(self)
	_v = VBoxContainer.new()
	_v.name = "Offer"
	_v.position = Vector2(40, 10)
	_v.custom_minimum_size = Vector2(1180, 0)
	_v.add_theme_constant_override("separation", 8)
	add_child(_v)
	var c: BCampaignState = gs.c
	var s: StreetState = c.street
	var op: BOperativeState = gs.ss.runner()
	_v.add_child(make_label(tr("%s   RUN HEALTH %d / %d   CREDITS %d") % [op.cs if op != null else "?", s.hp, s.max_hp,
		c.purse()], UiTheme.font_px(UiTheme.BASE_SIZE), INK))
	if c.screen == BCampaignState.SCREEN_SAFE:
		_shop(c.offer, op)


func _row() -> HFlowContainer:
	var r := HFlowContainer.new()
	r.add_theme_constant_override("h_separation", 10)
	_v.add_child(r)
	return r


func _shop(o: StreetOfferState, op: BOperativeState) -> void:
	_v.add_child(make_label(BWords.node_word(StreetNodeState.T_SHOP), UiTheme.font_px(UiTheme.HEADING), PUNK))
	_v.add_child(make_label(tr("Programs for sale"), UiTheme.font_px(UiTheme.BASE_SIZE), TEAL))
	var r := _row()
	for k in o.buy:
		r.add_child(_shop_button("%s  %d cr" % [_card_line(k), PriceRules.card_price(k, gs.K)], "buy", k))
	if o.imp_sale != "":
		r.add_child(_shop_button("%s  %d cr" % [implant_name(o.imp_sale), PriceRules.implant_price(o.imp_sale, gs.K)],
			"buyimp", o.imp_sale))
	r.add_child(_shop_button(tr("PATCH (heal)"), "patch", ""))
	if op != null:
		_v.add_child(make_label(tr("The deck"), UiTheme.font_px(UiTheme.BASE_SIZE), TEAL))
		# SH1: a late deck (100+ cards) is a bounded scrolling list of fixed rows; wrapping rows (height-for-width) in an
		# unbounded column sent Control._update_minimum_size into native recursion.
		var sc := ScrollContainer.new()
		sc.name = "DeckScroll"
		sc.custom_minimum_size = Vector2(DECK_W, DECK_H)
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_v.add_child(sc)
		var dl := VBoxContainer.new()
		dl.name = "DeckList"
		dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dl.add_theme_constant_override("separation", 4)
		sc.add_child(dl)
		for card in op.deck:
			var dr := HBoxContainer.new()
			dr.add_theme_constant_override("separation", 10)
			dl.add_child(dr)
			dr.add_child(make_label("%s%s" % [card_name(card.k), "+".repeat(card.up)], UiTheme.font_px(UiTheme.BASE_SIZE), INK))
			var id: String = str(card.id)
			dr.add_child(_shop_button(tr("UPGRADE"), "upgrade", id))
			dr.add_child(_shop_button(tr("REMOVE"), "remove", id))
			dr.add_child(_shop_button(tr("TRANSFORM"), "transform", id))
	if not gs.c.imps.is_empty():
		var ir := _row()
		for k in gs.c.imps:
			ir.add_child(_shop_button(tr("UPGRADE %s") % implant_name(k), "impup", k))
	_v.add_child(make_move_button(tr("LEAVE"), "leave"))


func _shop_button(text: String, w: String, x: String) -> Control:
	var why: Dictionary = gs.ss.shop_why(w, x)
	return make_move_button(text, w if x == "" else "%s:%s" % [w, x], "" if why.is_empty() else BWords.why(why))


func _card_line(k: String) -> String:
	var d: BCardData = gs.K.card(k)
	if d == null:
		return k
	var plate: String = d.archetype_name if d.archetype_name != "" else d.kind
	return "%s  %s  RAM %s" % [card_name(k), plate.to_upper(), "X" if d.cost_x else str(d.cost)]
