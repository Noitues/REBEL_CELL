extends BView
## Street offers (S8a placeholders): REWARD after a fight (a program, an implant, a unique, reroll; a lost fight's
## CONTINUE), the MAINFRAME shop (buy, upgrade, remove, transform, implant upgrade, patch, leave) and the TERMINAL
## event (heal, implant, upgrade two). Anything the session would refuse is shown red with its reason (playtest
## 11-09: unusable cards red + why). Intents: the street session's move ids (`card:K`, `imp:ID`, `uniq:K`, `reroll`,
## `continue`, `buy:K`, `upgrade:ID`, `leave`, `heal`, ...).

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
	match c.screen:
		BCampaignState.SCREEN_REWARD:
			_reward(c.offer)
		BCampaignState.SCREEN_SAFE:
			_shop(c.offer, op)
		BCampaignState.SCREEN_EVENT:
			_event(c.offer)


func _row() -> HFlowContainer:
	var r := HFlowContainer.new()
	r.add_theme_constant_override("h_separation", 10)
	_v.add_child(r)
	return r


func _reward(o: StreetOfferState) -> void:
	if o.kind == StreetOfferState.K_LOST:
		_v.add_child(make_label(tr("FIGHT LOST"), UiTheme.font_px(UiTheme.HEADING), PENCIL_RED))
		_v.add_child(make_move_button(tr("CONTINUE"), "continue"))
		return
	_v.add_child(make_label(tr("REWARD"), UiTheme.font_px(UiTheme.HEADING), PUNK))
	if not o.card_taken:
		_v.add_child(make_label(tr("Take one program"), UiTheme.font_px(UiTheme.BASE_SIZE), TEAL))
		var r := _row()
		for k in o.cards:
			r.add_child(make_move_button(_card_line(k), "card:" + k))
		r.add_child(make_move_button(tr("SKIP"), "card:skip"))
		if not o.power_pick:
			r.add_child(make_move_button(tr("REROLL"), "reroll"))
	if not o.imp_taken and not o.imps.is_empty():
		_v.add_child(make_label(tr("Take one implant"), UiTheme.font_px(UiTheme.BASE_SIZE), TEAL))
		var r2 := _row()
		for k in o.imps:
			r2.add_child(make_move_button(implant_name(k), "imp:" + k))
		r2.add_child(make_move_button(tr("SKIP"), "imp:skip"))
	if not o.uq.is_empty() and not bool(o.uq["done"]):
		_v.add_child(make_label(tr("A unique program"), UiTheme.font_px(UiTheme.BASE_SIZE), TEAL))
		var r3 := _row()
		for k in o.uq["opts"]:
			r3.add_child(make_move_button(_card_line(String(k)), "uniq:" + String(k)))
		r3.add_child(make_move_button(tr("SKIP"), "uniq:skip"))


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
		for card in op.deck:
			var dr := _row()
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


func _event(o: StreetOfferState) -> void:
	_v.add_child(make_label(BWords.node_word(StreetNodeState.T_EVENT), UiTheme.font_px(UiTheme.HEADING), PUNK))
	var s: StreetState = gs.c.street
	var r := _row()
	r.add_child(make_move_button(tr("RESTORE %d HEALTH") % gs.K.lv("termHeal"), "heal",
		BWords.code_word(StreetSession.WHY_FULL) if s.hp >= s.max_hp else ""))
	r.add_child(make_move_button(tr("IMPLANT %s") % implant_name(o.imp) if o.imp != "" else tr("IMPLANT"), "implant",
		BWords.code_word(StreetSession.WHY_NO_IMPLANT) if o.imp == "" else ""))
	var ups: PackedStringArray = []
	for id in o.ups:
		var f: Dictionary = gs.c.find_card(id)
		if not f.is_empty():
			ups.append(card_name((f["c"] as TakeoverCardState).k))
	r.add_child(make_move_button(tr("UPGRADE %s") % ", ".join(ups), "upgrade2"))


func _card_line(k: String) -> String:
	var d: BCardData = gs.K.card(k)
	if d == null:
		return k
	var plate: String = d.archetype_name if d.archetype_name != "" else d.kind
	return "%s  %s  RAM %s" % [card_name(k), plate.to_upper(), "X" if d.cost_x else str(d.cost)]
