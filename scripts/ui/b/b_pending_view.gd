extends BView
## Stand-in for the screens of slice S8b (raid briefing, raid, aftermath, recruit, HQ, end): the screen's name, the
## campaign result at the end, and a pointer to the dev move line (LOG [F4]) so a playtest can go on until S8b lands.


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
		v.add_child(make_label(tr("This screen arrives in the next build (S8b). Moves go through the log panel [F2]."),
			16, DIM))
