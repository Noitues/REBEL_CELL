extends BView
## Stand-in for a session screen without a page here: its name, or the campaign's result at the end. A raid's own is the city (`BCityPage`): this is seen for it
## only where no city stands, as in the tests.


func _rebuild() -> void:
	clear(self)
	var c: BCampaignState = gs.c
	var v := VBoxContainer.new()
	v.position = Vector2(60, 60)
	add_child(v)
	v.add_child(make_label(tr("SCREEN: %s") % c.screen.to_upper(), UiTheme.font_px(UiTheme.HEADING), PUNK))
	if c.screen == BCampaignState.SCREEN_END:
		v.add_child(make_label(tr("CAMPAIGN OVER: %s") % c.result.to_upper(), UiTheme.font_px(UiTheme.TITLE), PENCIL_YELLOW))
	else:
		v.add_child(make_label("It is played in the city.", 16, DIM))
