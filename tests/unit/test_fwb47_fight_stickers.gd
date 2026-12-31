extends GutTest
## FWB47 (designer 2026-12-11, art-pass a5803569): SEND IT, the OPERATIVE panel and the energy pips as the combat plate's stickers. The button keeps
## its signals, states and hit area; the panel and pips read the fight state; no label is clipped; the kit file carries the plate's geometry.

const SCENE := "res://scenes/fw/fw_fight.tscn"

var _screen: FwFightScreen = null


func _open() -> FwFightView:
	_screen = (load(SCENE) as PackedScene).instantiate()
	_screen.bound = false
	add_child_autofree(_screen)
	await get_tree().process_frame
	_screen.start(FwFightController.start("intake", 3, "virus", "block", PackedStringArray(), null, {}))  ## a normal fight: in the guided "training" fight SEND IT is disabled on forced card steps (PTFIX1 B2)
	await get_tree().process_frame
	return _screen.view


func test_the_kit_file_is_the_plates_geometry() -> void:
	var d: Dictionary = FwFightUi.data()
	assert_eq(String(d["send"]["text"]["s"]), "SEND IT")
	assert_eq(int(d["send"]["dots"].size()), 40, "the spray dots")
	assert_eq(int(d["operative"]["shield"]["fist"]["paths"].size()), 6, "the fist glyph's six shapes")
	assert_eq(int(d["energy"]["gap"]), 36)
	var heart: PackedVector2Array = FwFightUi.path_points(String(d["operative"]["heart"]["path"]))
	assert_gt(heart.size(), 20, "the heart flattens to a polygon")
	var shield: PackedVector2Array = FwFightUi.path_points(String(d["operative"]["shield"]["path"]))
	assert_eq(shield[0], Vector2(-30, -32), "M")
	assert_eq(shield[1], Vector2(30, -32), "H")
	assert_eq(shield[2], Vector2(30, 0), "V")


func test_send_it_is_a_sticker_button_with_its_signal_states_and_hit_area() -> void:
	var v: FwFightView = await _open()
	var b: FwSendSticker = v.send_button
	assert_not_null(b)
	assert_true(b is Button)
	assert_eq(b.text, TextDb.mark("SEND IT"))
	assert_false(b.disabled)
	var quad: PackedVector2Array = FwFightUi.points(FwFightUi.data()["send"]["quad"])
	var rot: float = deg_to_rad(float(FwFightUi.data()["send"]["rot_deg"]))
	for q: Vector2 in quad:
		var p: Vector2 = q.rotated(rot) + b.size * 0.5
		assert_true(Rect2(Vector2.ZERO, b.size).has_point(p), "the tilted quad corner %s is inside the hit area" % q)
	var pressed: Array = [0]
	v.send_it_pressed.connect(func() -> void: pressed[0] += 1)
	b.pressed.emit()
	assert_eq(pressed[0], 1, "pressed -> send_it_pressed")
	b.disabled = true
	assert_eq(b.get_draw_mode(), BaseButton.DRAW_DISABLED, "disabled reads as its own state")
	assert_eq(b.get_theme_color("font_disabled_color").a, 0.0, "the button's own letters are hidden: the sticker draws them")
	var look: Dictionary = FwFightUi.send_look()
	assert_gt((look["body"] as Texture2D).get_width(), 300, "the sticker bakes")
	assert_eq(b.size, FwFightView.SEND_RECT.size)


func test_send_it_bake_is_yellow_with_a_cream_rim_and_a_torn_edge() -> void:
	# FWB48: the sticker is the NF45 kit's layers (body = yellow plate + cream paper rim, 2x png), not a baked quad.
	var look: Dictionary = FwFightUi.send_look()
	var img: Image = (look["body"] as Texture2D).get_image()
	var mid_y: int = img.get_height() / 2
	var mid: Color = img.get_pixel(img.get_width() / 2, mid_y)
	var yellow: Color = FwKit.col("#ffb21f")
	assert_lt(absf(mid.r - yellow.r) + absf(mid.g - yellow.g), 0.35, "the middle is the plate's yellow (spray dots aside)")
	var rim: Color = Color.TRANSPARENT
	for x in img.get_width():
		var c: Color = img.get_pixel(x, mid_y)
		if c.a > 0.9:
			rim = c   # the first opaque pixel of the middle row: the paper rim
			break
	assert_gt(rim.a, 0.9, "the paper rim is opaque")
	assert_gt(rim.b, 0.5, "and cream")
	var edge_rows: Dictionary = {}
	for y in range(mid_y - 80, mid_y + 80):
		for x in img.get_width():
			var c2: Color = img.get_pixel(x, y)
			if c2.a > 0.9 and c2.b < 0.3:   # the first yellow pixel of the row: the cream rim ends where the plate starts
				edge_rows[x] = true
				break
	assert_gt(edge_rows.size(), 3, "the torn edge wobbles")


func test_the_operative_panel_and_pips_read_the_fight_state() -> void:
	var v: FwFightView = await _open()
	v.show_hud({"integrity": 5, "shields": 2, "energy": 2, "energy_max": 3, "hand": []})
	assert_eq((v._labels["Integrity"] as Label).text, "5")
	assert_eq((v._labels["Energy"] as Label).text, TextDb.mark("ENERGY %d / %d") % [2, 3])
	assert_eq(v.overlay.shields, 2)
	assert_eq(v.overlay.energy, 2)
	assert_eq(v.overlay.energy_max, 3)
	assert_eq(v.overlay.heart_at, Vector2(102, 952), "the plate's heart anchor")
	assert_eq(v.overlay.shields_at, Vector2(236, 960))
	assert_eq(v.overlay.shield_step, 52.0)
	assert_not_null(v.frame.get_node_or_null("OperativePlate"))


func test_no_plate_label_is_clipped() -> void:
	var v: FwFightView = await _open()
	v.show_hud({"integrity": 12, "shields": 2, "energy": 3, "energy_max": 3, "hand": []})
	await get_tree().process_frame
	var frame_rect := Rect2(Vector2.ZERO, FwFightView.FRAME)
	for k: String in ["OperativeTitle", "Integrity", "FreeLosses", "HandTitle", "Energy"]:
		var l: Label = v._labels[k]
		var r := Rect2(l.position, l.get_minimum_size() * l.scale)
		assert_true(frame_rect.encloses(r), "%s is inside the frame (%s)" % [k, r])
		assert_gt(l.get_minimum_size().x, 1.0, "%s has text" % k)
	var op := Rect2(Vector2(46, 866), Vector2(312, 132))
	for k: String in ["OperativeTitle", "Integrity", "FreeLosses"]:
		var l2: Label = v._labels[k]
		var r2 := Rect2(l2.position, l2.get_minimum_size() * l2.scale)
		assert_true(op.encloses(r2), "%s stays on the OPERATIVE paper (%s)" % [k, r2])


func test_the_plate_names_who_fights_and_every_name_fits() -> void:
	var v: FwFightView = await _open()
	assert_eq(v._who.text, "OPERATIVE", "without a runner")
	var op := Rect2(Vector2(46, 866), Vector2(312, 132))
	for who in (load("res://content/b/campaign_rules/b_campaign_rules.tres") as BCampaignRulesData).callsigns:
		v.show_name(who)
		assert_eq(v._who.text, who.to_upper())
		assert_true(op.encloses(Rect2(v._who.position, v._who.get_minimum_size() * v._who.scale)), who)
