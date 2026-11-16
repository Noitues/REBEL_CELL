extends BView
## Class pick of a new campaign (S8a): one rolled operative per class; pick two, then START. Each card shows the
## callsign, class, traits, starter weapons and the starter deck. Intents: `op:CLASS` (toggle), `start`.


func _rebuild() -> void:
	clear(self)
	var c: BCampaignState = gs.c
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 40
	v.offset_top = 20
	v.offset_right = -40
	add_child(v)
	v.add_child(make_label(tr("PICK TWO OPERATIVES  (%d / %d)") % [c.pick.size(), BCampaignSession.PICK_N], 28, PUNK))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	for o in c.cand:
		var p := PanelContainer.new()
		p.name = "Op_" + o.cls
		p.custom_minimum_size = Vector2(280, 420)
		row.add_child(p)
		var col := VBoxContainer.new()
		p.add_child(col)
		var on: bool = c.pick.has(o.cls)
		col.add_child(make_label(o.cs, UiTheme.font_px(UiTheme.TITLE), PENCIL_YELLOW if on else INK))
		col.add_child(make_label(o.cls.to_upper(), UiTheme.font_px(UiTheme.BASE_SIZE), TEAL))
		col.add_child(make_label(tr("Traits: %s") % ", ".join(o.traits), UiTheme.font_px(UiTheme.CAPTION)))
		col.add_child(make_label(tr("Weapons: %s") % ", ".join(o.starters), UiTheme.font_px(UiTheme.CAPTION)))
		var deck: PackedStringArray = []
		for k in gs.starter_cards(o.cls):
			deck.append(card_name(String(k)))
		var dl := make_label(tr("Deck: %s") % ", ".join(deck), UiTheme.font_px(UiTheme.CAPTION), DIM)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD
		dl.custom_minimum_size = Vector2(260, 0)
		col.add_child(dl)
		col.add_child(make_move_button(tr("DROP") if on else tr("PICK"), "op:" + o.cls))
	var why: String = "" if c.pick.size() == BCampaignSession.PICK_N else BWords.code_word(BCampaignSession.WHY_PICK)
	v.add_child(make_move_button(tr("START"), "start", why))
