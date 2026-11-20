extends GutTest
## CO2 cohesion pass, batch 1 (art-owned): the selection mark is the wax pencil loop (no glow), the fight's result is
## said once (the stamp, no OURS NOW pencil word beside it), forecast marks step back to the hovered wedge (FOCUS), and
## the scene lint (tools/cohesion/cohesion_lint.gd: duplicate labels, non-kit lines, emissive route geometry, pencil
## cover) reads right on synthetic trees and on two capture fixtures (the reward page of golden seed 2's first card
## pick, the shop with a deck sticker selected).

const CohesionLint := preload("res://tools/cohesion/cohesion_lint.gd")
const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const Gen := preload("res://tests/unit/test_street_generator.gd")
const GOLDEN := "res://tools/proto_web/export/data/golden/campaigns"
const SCENE := "res://scenes/b/b_game.tscn"
const DECK_SIZE := 12
## A word's caps as a share of its font's ascent (the dossier faces), for the table-mark test's word bands.
const CAP_OF_ASCENT := 0.72


func after_each() -> void:
	BView.free_buried()


## A-210: the won fight says it once (WHEEL TAKEN); the pencil word is empty; a lost fight's stamp is unchanged.
func test_fight_result_is_said_once() -> void:
	var s := TakeoverState.new()
	assert_eq(DefaceMarks.outcome_stamp(s), {}, "nothing while the fight runs")
	s.outcome = "won"
	var st: Dictionary = DefaceMarks.outcome_stamp(s)
	assert_eq(String(st["stamp"]), TranslationServer.translate("WHEEL TAKEN"))
	assert_eq(String(st["pencil"]), "", "no OURS NOW beside the stamp")
	s.outcome = "lost"
	assert_eq(String(DefaceMarks.outcome_stamp(s)["stamp"]), TranslationServer.translate("FIGHT LOST"))


## Tag clutter rule: at rest every plan mark stays; on hover only the hovered wedge's marks.
func test_forecast_marks_focus() -> void:
	var marks: Array[Dictionary] = [{"seg": 0, "text": "8"}, {"seg": 3, "text": "TAKEN"}, {"seg": 5, "text": "4"}]
	assert_eq(DefaceMarks.focus_marks(marks, -1).size(), 3, "at rest: the plan's marks")
	var f: Array[Dictionary] = DefaceMarks.focus_marks(marks, 3)
	assert_eq(f.size(), 1)
	assert_eq(int(f[0]["seg"]), 3)
	assert_true(DefaceMarks.focus_marks(marks, 7).is_empty(), "a hovered wedge with no mark: none")


## The lint on synthetic trees: duplicates counted, kit strokes allowed, a bare Line2D and an emissive route flagged.
func test_lint_reads_synthetic_trees() -> void:
	var root := Control.new()
	add_child_autofree(root)
	for t in ["ELITE ROUTER", "Elite Router ", "GO", "12", "SERVER RACK"]:
		var l := Label.new()
		l.text = t
		root.add_child(l)
	var hidden := Label.new()
	hidden.text = "SERVER RACK"
	hidden.visible = false
	root.add_child(hidden)
	assert_eq(CohesionLint.duplicate_labels(root), {"ELITE ROUTER": 2}, "case and spaces folded; short words, numbers and hidden labels skipped")
	assert_true(CohesionLint.shows(root, "server rack"))
	var bare := Line2D.new()
	bare.name = "RouteLine"
	bare.points = PackedVector2Array([Vector2.ZERO, Vector2(50, 0)])
	root.add_child(bare)
	var mark := GreasePencilMark.new()
	root.add_child(mark)
	mark.add_stroke(PackedVector2Array([Vector2.ZERO, Vector2(40, 10), Vector2(80, 0)]))
	assert_eq(CohesionLint.non_kit_lines(root), PackedStringArray(["RouteLine"]), "only the bare line")
	var world := Node3D.new()
	world.name = "World"
	root.add_child(world)
	var lane := MeshInstance3D.new()
	lane.name = "LaneA"
	lane.mesh = BoxMesh.new()
	var glow := StandardMaterial3D.new()
	glow.emission_enabled = true
	lane.material_override = glow
	world.add_child(lane)
	var roof := MeshInstance3D.new()
	roof.name = "Roof"
	roof.mesh = BoxMesh.new()
	roof.material_override = glow
	world.add_child(roof)
	assert_eq(CohesionLint.emissive_routes(root), PackedStringArray(["World/LaneA"]), "an emissive lane, not a roof")


## Fixture: golden seed 2's first card pick page with a card picked: the pick is a pencil loop, no glow shader, no
## non-kit lines, no pencil cover, and no stamp word in red.
func test_reward_fixture() -> void:
	var game: BGame = add_child_autofree(load(SCENE).instantiate())
	var g: Dictionary = Gen.read_json(GOLDEN.path_join("01_seed2_won.json"))
	var at: int = -1
	for i in (g["moves"] as Array).size():
		if String(g["moves"][i]).begins_with("card:"):
			at = i
			break
	var gs: BCampaignSession = Golden.replay("01_seed2_won.json", [], at)["session"]
	game.gs = gs
	game.refresh()
	var v := game.view as BRewardScreen
	assert_not_null(v, "the reward page is shown")
	var key: String = gs.c.offer.cards[0]
	(v.items["card:" + key] as BaseButton).pressed.emit()
	v = game.view as BRewardScreen
	await wait_physics_frames(3)
	var st := v.items["card:" + key] as BRewardSticker
	assert_true(st.selected)
	assert_not_null(SelectionLoop.of(st), "the pick carries the pencil loop")
	for h in v.find_children("AcidHalo*", "AcidHalo", true, false):
		assert_null((h as CanvasItem).material, "no glow shader on the halo")
	var rep: Dictionary = CohesionLint.report(v)
	gut.p("reward fixture lint: %s" % str(rep))
	assert_eq(rep["non_kit_lines"], PackedStringArray(), "every line on the page is kit pencil")
	assert_eq(rep["emissive_routes"], PackedStringArray())
	assert_eq(rep["pencil_cover"], 0, "no UI over the pencil")


## Fixture: the MAINFRAME stall with one deck sticker selected: one pencil loop, the cell's wash is clear, no non-kit
## lines.
func test_shop_fixture() -> void:
	var gs: BCampaignSession = BCampaignSession.new_campaign(3)
	var c: BCampaignState = gs.c
	var op: BOperativeState = BOperativeState.new()
	op.id = 91
	var cls: Array = gs.K.classes.keys()
	cls.sort()
	op.cls = String(cls[0])
	c.crew.append(op)
	var ks: Array = gs.K.cards.keys()
	ks.sort()
	for i in DECK_SIZE:
		op.deck.append(TakeoverCardState.make(2000 + i, String(ks[i % ks.size()]), 0))
	c.street = StreetState.new()
	c.street.op = op.id
	c.offer = StreetOfferState.new()
	c.offer.kind = StreetOfferState.K_SHOP
	c.offer.buy = RewardRules.roll_offer(c, PackedStringArray([op.cls]), 3, true, gs.K.lv("rewardClass"), gs.K)
	c.offer.free_ok = true
	c.screen = BCampaignState.SCREEN_SAFE
	gs.ss = StreetSession.make(c, gs.K)
	var game: BGame = add_child_autofree(load(SCENE).instantiate())
	game.gs = gs
	game.refresh()
	var view := game.view as BOfferView
	assert_not_null(view)
	await get_tree().process_frame
	assert_true(view.select_move("upgrade:%d" % op.deck[0].id))
	await wait_physics_frames(3)
	var loops: int = 0
	for cell in view.find_child("DeckList", true, false).get_children():
		var st: BRewardSticker = cell.get_node(^"Sticker") as BRewardSticker
		if st.selected:
			assert_not_null(SelectionLoop.of(st), "the selected sticker carries the loop")
			loops += 1
	assert_eq(loops, 1)
	assert_eq(ShopC2Look.shared().pick_wash.a, 0.0, "no wash plate under the pick")
	var rep: Dictionary = CohesionLint.report(view)
	gut.p("shop fixture lint: %s" % str(rep))
	assert_eq(rep["non_kit_lines"], PackedStringArray())
	assert_eq(rep["pencil_cover"], 0)


## CO2 follow-up: a selection loop at a clipping roll's edge is pulled inside the clip (wax width included); one that
## fits is left as drawn.
func test_selection_loop_fits_its_clip() -> void:
	var loop: Array[PackedVector2Array] = SelectionLoop.strokes(Rect2(0, 0, 100, 60), 3)
	var w: float = 6.0
	var clip := Rect2(-100, -100, 400, 300)
	assert_eq(SelectionLoop.fit(loop, clip, w), loop, "fits: unchanged")
	assert_eq(SelectionLoop.fit(loop, Rect2(), w), loop, "no clip: unchanged")
	var tight := Rect2(5, 5, 110, 70)
	var all := PackedVector2Array()
	for st in SelectionLoop.fit(loop, tight, w):
		all.append_array(st)
	assert_true(tight.grow(0.01).encloses(PencilShapes.bounds(all, w)), "pulled inside the roll")


## CO2 (A-210): on a non-compact raid's plan step the stop banner's ribbon names TARGET / THEN / END HQ, so the map
## drops its role chips; a fallen stop's FELL stamp stays; outside the plan step every chip shows.
func test_raid_plan_map_role_chips_go_when_the_ribbon_names_them() -> void:
	var l: RaidStopMarksLayer = autofree(RaidStopMarksLayer.new())
	var states: Array = [RaidStopMarks.FELL, RaidStopMarks.CUR, RaidStopMarks.NEXT, RaidStopMarks.HQ_END]
	var roles: Array = [RaidStopMarks.TARGET, RaidStopMarks.TARGET, RaidStopMarks.THEN, RaidStopMarks.END]
	var st: Array[Dictionary] = []
	for i in states.size():
		st.append({"i": i, "id": ["A1", "A3", "C1", RaidRoute.HQ][i], "role": roles[i], "state": states[i],
			"hq": i == states.size() - 1, "on": true})
	l.compact_rings = false
	l.name_stops = true
	assert_true(RaidLook.shared().route_ribbon_on, "the ribbon is on (the shipped look)")
	assert_true(l.chip_shown(st[0]), "FELL stays on the map")
	for i in [1, 2, 3]:
		assert_false(l.chip_shown(st[i]), "%s: the banner names it" % st[i]["id"])
	l.name_stops = false
	for s in st:
		assert_true(l.chip_shown(s), "outside the plan step every chip shows")


## CO2 round 4 (A-213, no people anywhere in art): the shop facade's bake recipe renders round 33's scene without its
## foyer silhouette, so a rebake cannot bring the figure back.
func test_shop_facade_bake_has_no_people() -> void:
	var src: String = FileAccess.get_file_as_string("res://tools/art_bake/mainframe_facade_bake.py")
	assert_true(src.contains("scene_without_people(gen), '--'"), "Blender runs the scene with figure() taken out")
	assert_false(src.contains("os.path.join(gen, 'scene.py'), '--'"), "never the raw round 33 scene")


## PG6 (A-213 guard, art 2026-11-19): the open lots' placeholder props and dressing types are object forms (an obelisk on a plinth, a
## fountain, parking bays, a kiosk), never a statue, a figure or a seated shape; no type or prop names a person.
func test_open_lot_props_have_no_people() -> void:
	var banned: Array[String] = ["statue", "figure", "person", "people", "human", "bust", "seated", "sitter", "pedestrian", "crowd", "silhouette"]
	var ids: Array[String] = []
	for p: StringName in CityOpenLotKit.PROP_IDS:
		ids.append(String(p))
	for t: StringName in CityZonesConfigData.OPEN_TYPES:
		ids.append(String(t))
	for t: Variant in (load(CityZonesConfigData.CONFIG_PATH) as CityZonesConfigData).open_lot_weights:
		ids.append(String(t))
	for id in ids:
		for b in banned:
			assert_false(id.contains(b), "open-lot piece %s is no %s" % [id, b])
	assert_true(CityOpenLotKit.PROP_IDS.has(&"monument_obelisk"), "the monument is an obelisk")
	var src: String = FileAccess.get_file_as_string("res://scripts/city3d/city_open_lot_kit.gd")
	assert_false(src.contains("_figure(") or src.contains("_statue(") or src.contains("_person("), "the kit has no figure builder")


## CO2 batch 2 (the terminal page's selection oval ran over its text): a choice column's loop rings its title line (the
## number circle and the title words) plus padding, with the title's corners inside, and stays off the column's body.
func test_terminal_choice_loop_rings_its_title() -> void:
	var host := Control.new()
	host.size = Vector2(1200, 800)
	add_child_autofree(host)
	var col := Button.new()
	col.name = "Choice_upgrade2"
	col.flat = true
	col.position = Vector2(300, 180)
	col.size = Vector2(240, 400)
	var circle := Panel.new()
	circle.position = Vector2(8, 8)
	circle.size = Vector2(26, 26)
	col.add_child(circle)
	var title := Label.new()
	title.text = "UPGRADE 2"
	title.position = Vector2(38, 10)
	col.add_child(title)
	var body := Label.new()
	body.text = "both, as listed"
	body.position = Vector2(8, 200)
	col.add_child(body)
	var halo := AcidHalo.new()
	host.add_child(halo)
	host.add_child(col)
	var box: Rect2 = SelectionLoop.title_box(col)
	assert_true(box.encloses(Rect2(circle.position, circle.size)), "the number circle is in the title box")
	assert_true(box.encloses(Rect2(title.position, title.get_minimum_size())), "the title words are in the title box")
	assert_lt(box.end.y, body.position.y, "the body is not")
	var rr: Vector2 = SelectionLoop.text_radii(box.size, NotebookLook.shared().halo_pad)
	var h: Vector2 = box.size * 0.5
	assert_lte(pow(h.x / rr.x, 2.0) + pow(h.y / rr.y, 2.0), 1.0 + 1e-4, "the title's corners sit inside the loop")
	assert_almost_eq(rr.x, h.x + NotebookLook.shared().halo_pad, 0.01, "the long axis is the text plus padding")
	halo.frame_on(col)
	var m: GreasePencilMark = SelectionLoop.of(halo)
	assert_not_null(m, "the loop is on the halo")
	var pad: float = NotebookLook.shared().halo_pad
	var lowest: float = -INF
	for st in m.strokes():
		for p in st:
			lowest = maxf(lowest, p.y)
	# halo-local y: the halo sits pad above the column, so the column's y is halo y - pad
	assert_lt(lowest - pad, body.position.y, "no stroke reaches the column's body text")
	var plain := Control.new()
	plain.size = Vector2(100, 50)
	assert_eq(SelectionLoop.title_box(plain), Rect2(), "a plain target keeps the whole-target loop")
	plain.free()


## CO2-b2: FitText keeps whole sentences (never an ellipsis or a cut word), the first sentence always.
func test_fit_text_keeps_whole_sentences() -> void:
	var f: Font = Palette.body()
	var t: String = "Its hits ignore armor. Partners: BRAWLER and a long list of other things that wraps."
	assert_eq(FitText.whole_sentences(t, f, 12, 400.0, 2), t, "room for all: all of it")
	assert_eq(FitText.whole_sentences(t, f, 12, 150.0, 1), "Its hits ignore armor.", "no room for the second: the first alone")
	assert_eq(FitText.whole_sentences("One very long first sentence that wraps over several lines in a narrow box", f, 12, 80.0, 1),
		"One very long first sentence that wraps over several lines in a narrow box", "the first sentence stays whole")
	assert_false(FitText.whole_sentences(t, f, 12, 150.0, 1).contains("..."))


## CO2 batch 2 (end screen won: the TERRITORY loops stacked into white blobs): in the dossier's dense tables every mark is
## one dark pen underline or tick (Ink.PEN, never white, never a loop), no two marks in a table overlap, and no mark
## reaches another row's word.
func test_end_table_marks_never_overlap() -> void:
	var s := (load("res://scenes/b/b_end.tscn") as PackedScene).instantiate() as BEndScreen
	var holder := Control.new()
	holder.size = Vector2(1280, 720)
	add_child_autofree(holder)
	holder.add_child(s)
	s.setup(Golden.replay("01_seed2_won.json")["session"])
	await wait_process_frames(3)
	for table: String in ["cell_", "hack_"]:
		var marks: Array[Rect2] = []
		var words: Array[Rect2] = []
		for k: String in s.anchors:
			if not k.begins_with(table):
				continue
			var host: Control = s.anchors[k]
			for l in host.get_children():
				if l is Label:
					# the word's ink: its caps band (baseline up by the caps), not the Label's padded box
					var lb := l as Label
					var f: Font = lb.get_theme_font(&"font")
					var px: int = lb.get_theme_font_size(&"font_size")
					var k_s: float = lb.get_global_transform().get_scale().y
					var base_y: float = lb.global_position.y + f.get_ascent(px) * k_s
					var cap: float = f.get_ascent(px) * CAP_OF_ASCENT * k_s
					words.append(Rect2(lb.global_position.x, base_y - cap, lb.size.x * k_s, cap))
			for m in host.find_children("*", "GreasePencilMark", true, false):
				var gm := m as GreasePencilMark
				assert_eq(gm.ink, GreasePencilMark.Ink.PEN, "%s: the dossier pen" % k)
				assert_ne(GreasePencilMark.ink_color(gm.ink), Palette.STICKER_DIE_CUT, "never white")
				var pts := PackedVector2Array()
				for st in gm.strokes():
					assert_false(st.size() > 2 and st[0].distance_to(st[st.size() - 1]) < 2.0, "%s: no closed loop" % k)
					for p in st:
						pts.append(gm.get_global_transform() * p)
				var half: float = gm.width() * 0.5 * gm.get_global_transform().get_scale().y
				marks.append(PencilShapes.bounds(pts).grow(half))
		assert_gt(marks.size(), 0, "%s: the won dossier marks its table" % table)
		for i in marks.size():
			for j in range(i + 1, marks.size()):
				assert_false(marks[i].intersects(marks[j]), "%s: marks %d and %d overlap" % [table, i, j])
		if table == "cell_":
			# an underline sits under its own word, clear of the words of the row below
			for mr in marks:
				var below := 0
				for w in words:
					if w.position.y > mr.position.y and mr.intersects(w):
						below += 1
				assert_eq(below, 0, "an underline reaches the next row's word")


## CO2 batch 2 kit item 1: BREACH's focus curl (VinylSticker.peel_px on a VerbSticker's baked art) never folds over
## its lettering: the fold's c x c corner square holds no lettering pixel (opaque and not the white die-cut, after the
## row has crossed the die-cut's white from the corner side), at text 1.0 and 2.0.
func test_breach_focus_curl_clears_its_letters() -> void:
	var was := Settings.text_scale
	for scale: float in [1.0, 2.0]:
		Settings.set_text_scale(scale)
		var v := VerbSticker.new("BREACH", VerbSticker.Fill.PINK, 40.0, 0.0, "breach")
		add_child_autofree(v)
		await wait_physics_frames(2)
		assert_true(v.uses_art(), "BREACH draws its baked art")
		var vinyl: VinylSticker = v.vinyl
		vinyl.lifted_corner = VinylSticker.Lift.TOP_RIGHT
		var k := _art_k(v)
		var img: Image = v._art_img
		var body: Rect2 = VerbSticker._opaque_rect(img)
		var c := vinyl.peel_px() / k  # the fold's leg in texture px
		assert_gt(c, 0.0, "the curl still shows at text %.1f" % scale)
		assert_eq(_letters_in_corner(img, body, c), 0, "no lettering under the fold at text %.1f (leg %.1f tx)" % [scale, c])
	Settings.set_text_scale(was)


## A synthetic die-cut with a letter close to its top right corner: the glyph room is that letter's Chebyshev distance
## and the fold stops GLYPH_CLEAR_PX short of it; a drawn sticker (no art) is unclamped.
func test_glyph_room_reads_the_nearest_letter() -> void:
	var img := Image.create(60, 40, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	for y in 40:
		img.set_pixel(59, y, Color(0.1, 0.1, 0.1))  # the rim: outside the die-cut, not lettering
	img.set_pixel(50, 6, Color(0.9, 0.2, 0.5))  # a letter 9 px in from the corner column, 6 down
	var room := VinylSticker.art_glyph_room(img, Rect2(0, 0, 60, 40), VinylSticker.Lift.TOP_RIGHT)
	assert_almost_eq(room, 10.0, 0.01, "nearest letter at Chebyshev max(60-50, 6)")
	var drawn := VinylSticker.new()
	add_child_autofree(drawn)
	assert_eq(drawn._glyph_room, INF, "a drawn sticker's fold room is its die-cut tab")


func _art_k(v: VerbSticker) -> float:
	return VerbSticker.ART_TO_GAME * v.art_scale * clampf(Settings.text_scale, 1.0, VerbSticker.SCALE_MAX)


## Lettering pixels inside the c x c square at the top right corner of `body`, per VinylSticker.art_glyph_room's rule.
func _letters_in_corner(img: Image, body: Rect2, c: float) -> int:
	var n := 0
	for y in range(int(body.position.y), mini(int(body.position.y + c), int(body.end.y))):
		var seen_white := false
		for t in int(body.size.x):
			var x := int(body.end.x) - 1 - t
			if float(int(body.end.x) - x) > c:
				break
			var px: Color = img.get_pixel(x, y)
			var white := px.a > 0.5 and px.get_luminance() >= VinylSticker.LETTER_LUM and px.s <= VinylSticker.LETTER_SAT
			if white:
				seen_white = true
			elif seen_white and px.a > 0.5:
				n += 1
	return n


## CO2 batch 2 kit 2 (mouse and keyboard only): the options panel shows no pad prompt (no PadGlyph, no "[LB]" / "[RB]"
## letters); its toggle hint is the keyboard's key chip.
func test_settings_panel_shows_no_pad_prompts() -> void:
	var panel: SettingsPanel = add_child_autofree(SettingsPanel.new())
	await wait_physics_frames(2)
	assert_eq(panel.find_children("*", "PadGlyph", true, false).size(), 0, "no pad glyphs")
	for n in panel.find_children("*", "Label", true, false):
		var t := (n as Label).text
		assert_false(t.contains("[LB]") or t.contains("[RB]"), "no shoulder-button hint: %s" % t)
	var toggle := panel.find_child("ToggleHint", true, false) as Control
	assert_not_null(toggle, "the toggle hint is there")
	var chip := toggle.get_child(1) as Control
	assert_eq(InputPrompt.chip_label(chip).text, InputPrompt.chip_text(&"ui_accept"), "its key is the keyboard's")


## CO2 batch 3 kit 1: no kit dialog prints a pad-letter chip ("[A]", "[hold B]", "[X]", "[Y]"); the commit reads
## [ENTER] and the safe answer [ESC]. Every text under the dialog is read: labels, buttons and the stickers' lines.
func test_kit_dialogs_show_no_pad_letter_chips() -> void:
	var re := RegEx.create_from_string("[[](HOLD )?[ABXY][]]")  # on the upper-cased text
	var dialogs: Array[ConfirmDialog] = [ConfirmDialog.new("Go?", "GO", "CANCEL"), ExitDialogs.quit(true),
		ExitDialogs.quit(false), ExitDialogs.abandon_run({"operative": "VEX"}), ExitDialogs.abandon_campaign({}, "Solace")]
	for d in dialogs:
		add_child_autofree(d)
	await wait_physics_frames(2)
	for d in dialogs:
		var words := PackedStringArray()
		for n in d.find_children("*", "Control", true, false):
			if n is Label:
				words.append((n as Label).text)
			elif n is Button:
				words.append((n as Button).text)
			if n is SendItSticker:
				words.append((n as SendItSticker)._line_words())
		var all := " | ".join(words)
		assert_null(re.search(all.to_upper()), "%s: no pad-letter chip in %s" % [d.name, all])
		assert_true(all.to_upper().contains(ConfirmDialog.YES_HINT), "%s: the commit says [ENTER]" % d.name)
		assert_true(all.to_upper().contains(ConfirmDialog.NO_HINT), "%s: the safe answer says [ESC]" % d.name)


## CO2 batch 3 kit 1: Enter commits wherever the focus is (CANCEL has it by default); Esc and the unprinted A / B
## keys still answer.
func test_confirm_dialog_enter_commits_and_letters_still_work() -> void:
	for key: int in [KEY_ENTER, KEY_A]:
		var d := ConfirmDialog.new("Go?", "GO", "CANCEL")
		add_child_autofree(d)
		await wait_physics_frames(2)
		d.no_button.grab_focus()
		var said := [""]
		d.confirmed.connect(func() -> void: said[0] = "yes")
		d.cancelled.connect(func() -> void: said[0] = "no")
		await _press(key)
		await wait_physics_frames(1)
		assert_eq(said[0], "yes", "%s commits" % OS.get_keycode_string(key))
	for key: int in [KEY_ESCAPE, KEY_B]:
		var d := ConfirmDialog.new("Go?", "GO", "CANCEL")
		add_child_autofree(d)
		await wait_physics_frames(2)
		var said := [""]
		d.confirmed.connect(func() -> void: said[0] = "yes")
		d.cancelled.connect(func() -> void: said[0] = "no")
		await _press(key)
		await wait_physics_frames(1)
		assert_eq(said[0], "no", "%s answers no" % OS.get_keycode_string(key))


func _press(key: int) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await wait_physics_frames(1)


## CO2 batch 3 look 2: the title's city backdrop is blurred evenly, as the round 33 plate (no sharper strip at
## mid-height): its sharp share is 0 on every pixel row at 1080 and 720.
func test_title_backdrop_blur_is_uniform() -> void:
	var look := load("res://content/config/b_title_city_backdrop.tres") as CityBackdropLook
	for h: int in [1080, 720]:
		var sharp := 0
		for y in h:
			if look.focus_at(Vector2(0.5, (float(y) + 0.5) / float(h))) > 0.0:
				sharp += 1
		assert_eq(sharp, 0, "no sharper rows at %d" % h)


## A-219.1 (user: no grease pen at all): the loot pick draws no stroke between the sticker and the deck pocket (no
## wax pencil set, no drawn path); the sticker still flies into the pocket's mouth and lands.
func test_pick_draws_no_stroke_and_the_sticker_still_flies_to_the_deck() -> void:
	var host := Control.new()
	host.size = Vector2(1280, 720)
	add_child_autofree(host)
	var pocket := DeckPocket.new()
	pocket.position = Vector2(100, 200)
	host.add_child(pocket)
	var sticker := Control.new()
	sticker.position = Vector2(600, 220)
	sticker.size = Vector2(120, 120)
	host.add_child(sticker)
	var peel := StickerPeel.new()
	host.add_child(peel)
	peel.show_lifted(sticker, pocket)
	await wait_physics_frames(3)
	assert_false(peel.has_meta(PencilSet.META), "no wax pencil set on the pick")
	assert_eq(peel.get_child_count(), 0, "nothing drawn under the pick")
	var src := FileAccess.get_file_as_string("res://scripts/ui/b_reward/notebook/sticker_peel.gd")
	for word in ["func _draw", "PencilSet", "NotebookInk", "draw_line", "draw_polyline"]:
		assert_false(src.contains(word), "the peel draws no stroke (%s)" % word)
	peel.release()
	watch_signals(peel)
	peel.start(sticker, pocket)
	assert_signal_emitted(peel, "landed", "the pick lands in the deck")
	# The flight's curve ends in the pocket's mouth.
	peel.travel = 1.0
	assert_almost_eq(sticker.get_global_transform() * (sticker.size * 0.5), pocket.mouth(), Vector2(0.5, 0.5), "the sticker flies into the pocket's mouth")
	await wait_physics_frames(1)
	assert_false(peel.has_meta(PencilSet.META), "and no stroke after the flight")


## CO2 batch 3 stickers: a dialog's key hints never sit over a sticker's cut edge: a sticker answer has no KeyHint label
## child; its key is on its own line under the die-cut (key_hint), which the sticker's height makes room for.
func test_dialog_key_hints_stay_off_the_stickers() -> void:
	var plain := ConfirmDialog.new("Go?", "GO", "CANCEL")
	var quit := ConfirmDialog.new("Quit?", "QUIT", "KEEP GOING", "QUIT", "", false, "", "")
	quit.use_terminal_yes("QUIT", "")
	for d: ConfirmDialog in [plain, quit]:
		add_child_autofree(d)
	await wait_physics_frames(3)
	for d: ConfirmDialog in [plain, quit]:
		for n in d.find_children("*", "SendItSticker", true, false):
			var st := n as SendItSticker
			assert_null(st.get_node_or_null(KeyBind.HINT_NAME), "%s: no key label over the sticker" % st.name)
			assert_true(st.key_hint in [ConfirmDialog.YES_HINT, ConfirmDialog.NO_HINT], "%s: its key on its own line" % st.name)
			assert_ne(KeyBind.hint_of(st), "", "%s: still bound to its key" % st.name)
	assert_eq(quit.yes_button.text.right(7), ConfirmDialog.YES_HINT, "the terminal answer keeps [ENTER] in its text")


## CO2 batch 4 (white stickers read dark on the glass tabs and rows): a lettered kit sticker's ink keyline and extrude
## scale with its white die-cut edge (the round 44 ratio, the full KEYLINE_PX / EXTRUDE_PX at the full edge), so the
## white edge is never buried under a fixed 5 px keyline and 8 px extrude; the edge has a floor (EDGE_MIN_PX).
func test_small_stickers_keep_their_white_edge_over_the_ink() -> void:
	var was := Settings.text_scale
	for scale: float in [1.0, 2.0]:
		Settings.set_text_scale(scale)
		for px: float in [9.0, 13.0, 20.0, 28.0, 36.0, 57.0, 80.0]:
			var e := VinylSticker.edge_for(px)
			assert_gte(e, VinylSticker.EDGE_MIN_PX, "%.0f px at %.1f: the white edge has its floor" % [px, scale])
			assert_lte(VinylSticker.keyline_for(e), e, "%.0f px at %.1f: the keyline is no wider than the white edge" % [px, scale])
			assert_lte(VinylSticker.extrude_for(e), e, "%.0f px at %.1f: the extrude is no deeper than the white edge" % [px, scale])
	Settings.set_text_scale(was)
	# at the full edge the look is round 44's, unchanged
	assert_eq(VinylSticker.keyline_for(VinylSticker.EDGE_MAX_PX), VinylSticker.KEYLINE_PX, "full edge: the 5 px keyline")
	assert_eq(VinylSticker.extrude_for(VinylSticker.EDGE_MAX_PX), VinylSticker.EXTRUDE_PX, "full edge: the 8 px extrude")


## The same on a real glass row: a small BVerb sticker (the shop's ISSUE, the HQ rows) and the menu's RESUME seated on a
## GlassPanel draw their ink no wider than their white edge.
func test_kit_stickers_on_glass_read_white() -> void:
	var glass := PanelContainer.new()
	glass.add_theme_stylebox_override(&"panel", GlassPanel.make(GlassPanel.info()))
	glass.size = Vector2(400, 200)
	add_child_autofree(glass)
	var small := BVerb.sticker("ISSUE", VerbSticker.Fill.YELLOW)
	var big := BVerb.sticker("RESUME", VerbSticker.Fill.PINK, 36.0)
	glass.add_child(small)
	glass.add_child(big)
	await wait_physics_frames(2)
	for v: VerbSticker in [small, big]:
		assert_not_null(v.vinyl, "%s: a kit vinyl sticker" % v.text)
		var vin: VinylSticker = v.vinyl
		assert_lte(vin.keyline(), vin.edge(), "%s: keyline under the white edge" % v.text)
		assert_lte(vin.extrude(), vin.edge(), "%s: extrude under the white edge" % v.text)


## A-217 on the HQ-run gate: BREACH's pad / keyboard focus is the kit's peel curl on its vinyl's corner, never the
## lime frame round it; the fold stays in the corner past the lettering.
func test_gate_breach_focus_is_the_curl_not_a_frame() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/ui/hq_run/central_server_gate.gd")
	var body_at := src.find("func _draw_breach_focus")
	var fn := src.substr(body_at, src.find("\nfunc ", body_at + 1) - body_at)
	assert_false(fn.contains("draw_rect"), "no frame drawn round BREACH")
	assert_false(fn.contains("CELL_ACID") or fn.contains("Palette.FOCUS"), "no lime on BREACH's focus")
	assert_true(fn.contains("VerbSticker.draw_corner_curl"), "the kit's peel curl")
	var g := CentralServerGate.new()
	var all: Array[int] = [RC.ExploitType.INTEL, RC.ExploitType.BREACH, RC.ExploitType.VIRUS]
	g.setup(&"meridian", "Meridian Freight Systems", "THE MASTER MANIFEST", 1, all, all.size())
	add_child_autofree(g)
	await wait_physics_frames(2)
	var body := g.breach_body()
	assert_true(Rect2(Vector2.ZERO, g.breach_button.size).encloses(body.grow(-0.5)), "the vinyl as drawn sits in its button")
	assert_lte(body.size.y * CentralServerGate.FOCUS_CURL_MAX_SHARE, body.size.y * CentralServerGate.FOCUS_CORNER_SHARE,
		"the fold's leg stays inside the die-cut's corner")


## CO2-b6 item 3: a disabled VerbSticker's lock badge sits on its die-cut's top right corner (it hung off the button
## rect's corner): its centre on the vinyl, its ring over the cut's edge (the white border, clear of the letters), and
## the whole badge inside the button.
func test_disabled_sticker_lock_badge_sits_on_the_die_cut() -> void:
	var body := Rect2(Vector2(9, 9), Vector2(160, 54))
	var corner := 16.0
	var edge := func(y_rel: float) -> float: return VerbSticker.rounded_right_edge(body, corner, y_rel)
	var at := VerbSticker.lock_badge_at(body, edge)
	var ring := KitState.BADGE_R + 1.0
	var cut: float = edge.call(at.y - body.position.y)
	assert_true(body.has_point(at), "the centre %s on the body %s" % [at, body])
	assert_lt(at.x, cut, "the centre inside the cut")
	assert_gt(at.x + ring, cut, "the ring rides over the cut's edge")
	assert_almost_eq(at.y, body.position.y + ring, 0.001, "a ring down from the top")
	var straight := Rect2(Vector2.ZERO, Vector2(200, 60))
	var at2 := VerbSticker.lock_badge_at(straight, func(_y: float) -> float: return straight.end.x)
	assert_almost_eq(at2.x, straight.end.x - ring * VerbSticker.LOCK_SEAT_SHARE, 0.001, "seated by its share on a square cut")
	var v := VerbSticker.new("RESUME", VerbSticker.Fill.PINK, 34.0)
	v.disabled = true
	add_child_autofree(v)
	await wait_physics_frames(2)
	var kb := v.kit_body()
	var kat := VerbSticker.lock_badge_at(kb, func(y_rel: float) -> float: return VerbSticker.rounded_right_edge(kb, v.vinyl.corner_radius, y_rel))
	assert_true(kb.has_point(kat), "a kit sticker's badge %s on its vinyl %s" % [kat, kb])
	assert_true(Rect2(Vector2.ZERO, v.size).encloses(Rect2(kat - Vector2(ring, ring), Vector2(ring, ring) * 2.0)),
		"and the whole badge inside the button, never off its corner")


## CO2-b6 item 4: the raid report's HELD sticker sits in the paper's footer band, clear of the lines and the relic
## chips above it (it sat half under them), and on the paper.
func test_raid_report_held_stamp_clears_the_relic_chips() -> void:
	var p := PanelContainer.new()
	p.position = Vector2(200, 100)
	add_child_autofree(p)
	var look := RaidLook.shared()
	p.add_theme_stylebox_override("panel", RaidFactsLook.panel_style(look))
	var facts := RaidFactsLook.new()
	facts.held = true
	p.add_child(facts)
	var v := VBoxContainer.new()
	p.add_child(v)
	var grid := GridContainer.new()
	grid.columns = 2
	v.add_child(grid)
	for i in 6:
		var l := Label.new()
		l.text = "LINE %d" % i
		grid.add_child(l)
	var chips := HFlowContainer.new()
	v.add_child(chips)
	for w in ["SIGNAL JAMMER", "BLACK ICE", "SKIP"]:
		var b := Button.new()
		b.text = w
		chips.add_child(b)
	await wait_physics_frames(3)
	var held := facts.held_rect()
	var held_g := Rect2(facts.get_global_transform() * held.position, held.size)
	for b in chips.get_children():
		assert_false(held_g.intersects((b as Control).get_global_rect()), "HELD %s clear of the chip %s" % [held_g, (b as Control).get_global_rect()])
	assert_false(held_g.intersects(grid.get_global_rect()), "and of the report's lines")
	assert_true(facts.paper_rect().encloses(held), "on the paper")
