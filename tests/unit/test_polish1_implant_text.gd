extends GutTest
## POLISH1 M10: an implant's effect shows whole on its post-it (class pick, stash, notebook): no ellipsis, no trim, the paper
## grows to the text. One row per implant in content, drawn the way each page dresses it.

const CHIP := Rect2(Vector2(10.0, 10.0), Vector2(80.0, 80.0))


func _implants() -> Array[BImplantData]:
	var gs: BCampaignSession = BCampaignSession.new_campaign(2)
	var out: Array[BImplantData] = []
	var ids: Array = gs.K.implants.keys()
	ids.sort()
	for id in ids:
		out.append(gs.K.implants[id] as BImplantData)
	return out


func _check(host: Control, d: BImplantData, what: String) -> void:
	var note: Control = host.get_node(ImplantChipDress.POST_NAME)
	var l: Label = note.get_child(0) as Label
	assert_eq(l.text, ImplantChipDress.note_text(d, true), "%s %s: the whole text" % [what, d.id])
	assert_false(l.text.ends_with("..."), "%s %s: no ellipsis" % [what, d.id])
	assert_gte(note.size.y, l.position.y + l.size.y, "%s %s: the paper holds the text" % [what, d.id])
	var need: float = Palette.hand().get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, l.size.x, UiTheme.font_px(UiTheme.CAPTION), -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE).y
	assert_gte(l.size.y + 0.5, need, "%s %s: the label is as tall as its wrapped text" % [what, d.id])
	assert_false(note.clip_contents, "%s %s: nothing is clipped" % [what, d.id])


func test_every_implant_post_it_holds_its_whole_effect() -> void:
	var rows: Array[BImplantData] = _implants()
	assert_gt(rows.size(), 0)
	for d in rows:
		var under := Control.new()  # the class pick / stash: under the chip's foot
		add_child_autofree(under)
		ImplantChipDress.dress(under, CHIP, d, true, 0.0, false, 0.0, true, 0.0, true)
		_check(under, d, "under")
		var beside := Control.new()  # the notebook: beside the chip
		add_child_autofree(beside)
		ImplantChipDress.dress(beside, CHIP, d, true, 80.0 * 1.6, true, 8.0, true, 0.0, true)
		_check(beside, d, "beside")
