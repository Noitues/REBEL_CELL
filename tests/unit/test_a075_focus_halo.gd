extends GutTest
## A-217 (user ruling, replaces A-075 / A-077's lime halo) and A-219.2 (no UI focus at all): a hovered kit sticker shows
## by its peel-back curl only. No halo is drawn anywhere in the kit: the vinyl shader has no halo, a hovered sticker's art
## goes to its HOVER state (the curl: peel_px > 0) and the other stays at REST; the curl follows the mouse between a
## ConfirmDialog's two answers, and neither starts curled (nothing holds focus); the theme's sticker button (HotButton)
## draws nothing on focus; the end screens' VinylButton draws no lime plate. The curled stickers still sit inside a
## dialog's inner frame.


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


## Mouse onto `c` (the kit's hover meta, as the real mouse_entered sets it).
func _hover(c: Control) -> void:
	c.mouse_entered.emit()
	c.queue_redraw()


## Mouse off `c`.
func _leave(c: Control) -> void:
	c.mouse_exited.emit()
	c.queue_redraw()


func _holder() -> Control:
	var h := Control.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child_autofree(h)
	return h


func test_the_kit_draws_no_focus_halo() -> void:
	var shader: String = FileAccess.get_file_as_string("res://shaders/kit/vinyl_sticker.gdshader")
	assert_false(shader.contains("halo_px"), "the vinyl shader has no halo")
	var th := UiTheme.build(1.0)
	assert_true(th.get_stylebox(&"focus", &"HotButton") is StyleBoxEmpty, "the theme sticker draws nothing on focus")
	var vb: String = FileAccess.get_file_as_string("res://scripts/ui/campaign_end/vinyl_button.gd")
	assert_false(vb.contains("Palette.FOCUS"), "VinylButton draws no lime plate")
	var h := _holder()
	var a := SendItSticker.new("KEEP", "", HudSkin.VINYL_YELLOW, 40)
	h.add_child(a)
	await _frames()
	_hover(a)
	await _frames()
	assert_null((a.art.material as ShaderMaterial).get_shader_parameter(&"halo_px"), "no halo parameter is set")


func test_a_hovered_sticker_curls_and_the_other_rests() -> void:
	var h := _holder()
	var a := SendItSticker.new("KEEP", "", HudSkin.VINYL_YELLOW, 40)
	var b := SendItSticker.new("GO", "", HudSkin.VINYL_PINK, 40)
	h.add_child(a)
	h.add_child(b)
	await _frames()
	assert_eq(a.art.state, VinylSticker.State.REST, "rest")
	_hover(a)
	await _frames()
	assert_eq(a.art.state, VinylSticker.State.HOVER, "hover peels the corner back")
	assert_gt(a.art.peel_px(), 0.0, "the curl has room to show")
	assert_eq(b.art.state, VinylSticker.State.REST, "the other stays flat")
	_leave(a)
	_hover(b)
	await _frames()
	assert_eq(a.art.state, VinylSticker.State.REST, "the curl goes when the mouse leaves")
	assert_eq(b.art.state, VinylSticker.State.HOVER)


func test_the_curl_follows_the_mouse_between_the_two_buttons_of_a_confirm_dialog() -> void:
	var h := _holder()
	var d := ConfirmDialog.new("Respin?", "RESPIN", "KEEP PLANNING")
	h.add_child(d)
	await _frames(4)
	var no := d.no_button as SendItSticker
	var yes := d.yes_button as SendItSticker
	assert_null(get_viewport().gui_get_focus_owner(), "nothing holds focus (A-219.2)")
	assert_eq(no.art.state, VinylSticker.State.REST, "neither answer starts curled")
	assert_eq(yes.art.state, VinylSticker.State.REST)
	_hover(no)
	await _frames()
	assert_eq(no.art.state, VinylSticker.State.HOVER)
	_leave(no)
	_hover(yes)
	await _frames()
	assert_eq(no.art.state, VinylSticker.State.REST)
	assert_eq(yes.art.state, VinylSticker.State.HOVER)


## The rect a curled sticker's drawn die-cut covers (its body through the art's grown, tilted transform), with the
## dialog's reach room.
func _curled_rect(b: SendItSticker) -> Rect2:
	var t := b.art.get_global_transform()
	var r := b.art.body_rect
	var pts := [t * r.position, t * Vector2(r.end.x, r.position.y), t * r.end, t * Vector2(r.position.x, r.end.y)]
	var box := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		box = box.expand(p)
	return box.grow(ConfirmDialog.STICKER_REACH_PX)


func test_both_curled_stickers_and_the_words_sit_inside_the_dialogs_inner_frame() -> void:
	var h := _holder()
	var d := ConfirmDialog.new("Respin?", "RESPIN", "KEEP PLANNING", "RESPIN", "A body line that is long enough to show where the words start.", false, "go on [A]", "keep going [B]")
	h.add_child(d)
	await _frames(6)
	var frame := d.panel.body.get_global_rect()
	for b in [d.no_button, d.yes_button]:
		_hover(b)
		await _frames(3)
		var r := _curled_rect(b as SendItSticker)
		assert_true(frame.encloses(r), "%s curled %s inside the frame %s" % [b.name, r, frame])
		var sb := b as SendItSticker
		var hp := float(sb._hint_px())
		var cap := Rect2(sb.get_global_position() + Vector2(SendItSticker.LINE_INSET_X, sb.size.y - SendItSticker.LINE_INSET_BOTTOM - hp), Vector2(sb._line_w(), hp))
		assert_false(cap.intersects(r), "%s caption %s clear of the curled sticker %s" % [b.name, cap, r])
		_leave(b)
	var q := d.find_child("Question", true, false) as Label
	assert_gte(q.get_global_rect().position.x - frame.position.x, HudDialogPanel.PAD * 0.5 - 1.0, "the words sit in from the frame by the title's inset")
