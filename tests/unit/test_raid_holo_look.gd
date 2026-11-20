extends GutTest
## RV5 (A-211): the raid planning board v5 numbers (RaidHoloLook) and the outline keep rule on the live city
## (RaidHoloKeep). The shipped look is valid, its fade is the recipe curve, the roles map to the stop colours, and the
## keep rule is deterministic and independent of the prisms' order. Numbers come from the .tres, never from the test.


func _look() -> RaidHoloLook:
	return load(RaidHoloLook.CONFIG_PATH) as RaidHoloLook


func test_shipped_look_is_valid() -> void:
	var l: RaidHoloLook = _look()
	assert_not_null(l, "raid_holo_look.tres loads")
	assert_eq(l.validate().size(), 0, "valid: %s" % str(l.validate()))


func test_fade_is_the_recipe_curve() -> void:
	var l: RaidHoloLook = _look()
	assert_almost_eq(l.fade_at(0.0), 1.0, 0.0001, "full at the stop")
	assert_almost_eq(l.fade_at(l.fall_lots), l.fall_floor + (1.0 - l.fall_floor) * exp(-1.0), 0.0001, "1/e at fall_lots")
	assert_almost_eq(l.fade_at(l.fall_lots * 10.0), l.fall_floor, 0.001, "the floor far away")
	var prev: float = 2.0
	for i in 20:
		var f: float = l.fade_at(float(i))
		assert_true(f <= prev, "monotone at %d lots" % i)
		prev = f


func test_roles_map_to_stop_colours() -> void:
	var l: RaidHoloLook = _look()
	assert_eq(l.role_color("target"), l.target)
	assert_eq(l.role_color("then"), l.then)
	assert_eq(l.role_color("end"), l.end)
	assert_eq(l.role_color("hq"), l.end)
	assert_eq(l.role_color("other"), l.wire)


## A small grid of 1 x 1 lot buildings (two parts each), `lot` BU per lot.
func _prisms(lot: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for gy in 6:
		for gx in 6:
			var o := Vector2(gx * 2.0, gy * 2.0) * lot
			var key: int = 1000 + gy * 6 + gx
			for part in 2:
				var po := o + Vector2(part * 0.5 * lot, 0.0)
				out.append({"key": key, "poly": PackedVector2Array([po, po + Vector2(0.5 * lot, 0.0), po + Vector2(0.5 * lot, lot), po + Vector2(0.0, lot)])})
	return out


func _flat(groups: Array[Dictionary], prisms: Array[Dictionary]) -> Dictionary:
	var out: Dictionary = {}
	for g in groups:
		for n in (g["prisms"] as PackedInt32Array):
			out[int(prisms[n]["key"])] = (g["color"] as Color).to_html()
	return out


func test_keep_rule_is_deterministic_and_order_free() -> void:
	var l: RaidHoloLook = _look()
	var lot: float = 36.0
	var pr: Array[Dictionary] = _prisms(lot)
	var stops: Array[Dictionary] = [{"at": Vector2(3.0, 3.0) * lot, "color": l.then}, {"at": Vector2(7.0, 5.0) * lot, "color": l.target}]
	var cells := PackedVector2Array([Vector2(9.0, 9.0) * lot])
	var a: Array[Dictionary] = RaidHoloKeep.groups(pr, stops, cells, l.target, lot, l)
	var b: Array[Dictionary] = RaidHoloKeep.groups(pr, stops, cells, l.target, lot, l)
	assert_eq(str(a), str(b), "same input, same groups")
	var kept: Dictionary = _flat(a, pr)
	assert_gt(kept.size(), 0, "some buildings kept")
	assert_lte(kept.size(), l.keep_max_n * stops.size() + cells.size(), "at most keep_max_n per stop plus one per cell")
	var rev: Array[Dictionary] = pr.duplicate()
	rev.reverse()
	var c: Array[Dictionary] = RaidHoloKeep.groups(rev, stops, cells, l.target, lot, l)
	assert_eq(_flat(c, rev), kept, "the same buildings and colours whatever the prism order")
	# a building's parts are never split between colours
	for g in a:
		for n in (g["prisms"] as PackedInt32Array):
			assert_eq(kept[int(pr[n]["key"])], (g["color"] as Color).to_html(), "parts of one building share a colour")


func test_marks_style_ships_pencil_and_pencil_maps_to_the_kit() -> void:
	var l: RaidHoloLook = _look()
	assert_eq(l.marks_style, "pencil", "A-218: the user ships pencil")
	assert_true(l.pencil())
	var p: RaidHoloLook = l.duplicate()
	var g: RaidHoloLook = l.duplicate()
	g.marks_style = "glow"
	assert_false(g.pencil(), "glow stays behind the switch")
	assert_eq(p.held_fill(), p.pencil_cell_held, "pencil: the held cells are not the gold of the stop loops")
	assert_eq(g.held_fill(), g.cell_held, "glow: the v5 gold")
	assert_ne(Color(p.pencil_cell_held, 1.0), Color(p.target, 1.0), "held cells differ from the TARGET loop colour")
	assert_eq(p.validate().size(), 0, "pencil is valid")
	p.marks_style = "chalk"
	assert_gt(p.validate().size(), 0, "an unknown style is not")
	assert_eq(RaidHoloPencil.ink_of(l, l.target), GreasePencilMark.Ink.THREAT, "TARGET in the threat wax")
	assert_eq(RaidHoloPencil.ink_of(l, l.then), GreasePencilMark.Ink.NOTE, "THEN in the note wax")
	assert_eq(RaidHoloPencil.ink_of(l, l.end), GreasePencilMark.Ink.HOME, "END in the home wax")
	# the wax is cut off the HUD and the stickers: a stroke across a keep-out rect comes back as two pieces
	var cut: Array[PackedVector2Array] = RaidHoloPencil.clip_strokes([PackedVector2Array([Vector2(0, 50), Vector2(100, 50)])],
		Rect2(), [Rect2(40, 40, 20, 20)] as Array[Rect2])
	assert_eq(cut.size(), 2, "cut round the sticker")


func test_poly_dist_inside_is_zero() -> void:
	var sq := PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(10, 10), Vector2(0, 10)])
	assert_eq(RaidHoloKeep.poly_dist(sq, Vector2(5, 5)), 0.0)
	assert_almost_eq(RaidHoloKeep.poly_dist(sq, Vector2(13, 5)), 3.0, 0.0001)


## The city exporter (tools/raid/export_city_geo_node.gd) reads graph metres per lot from the street graph's own `mpc`
## (PG5) when it has one, and the plan metres per lot otherwise (before PG5).
func test_exporter_graph_metres_per_lot_prefers_mpc_and_falls_back_to_plan_metres() -> void:
	var tool: GDScript = load("res://tools/raid/export_city_geo_node.gd") as GDScript
	assert_not_null(tool, "the exporter loads")
	var with_mpc := RefCounted.new()
	with_mpc.set_script(_streets_stub(true))
	var without := RefCounted.new()
	without.set_script(_streets_stub(false))
	assert_almost_eq(float(tool.call("graph_m_per_lot", with_mpc, 4.0)), 7.5, 0.0001, "PG5: the graph's mpc")
	assert_almost_eq(float(tool.call("graph_m_per_lot", without, 4.0)), 4.0, 0.0001, "no mpc: plan metres per lot")
	assert_almost_eq(float(tool.call("graph_m_per_lot", null, 4.0)), 4.0, 0.0001, "no street graph: plan metres per lot")


func _streets_stub(has_mpc: bool) -> GDScript:
	var s := GDScript.new()
	s.source_code = "extends RefCounted\nvar mpc: float = 7.5\n" if has_mpc else "extends RefCounted\nvar graph = null\n"
	s.reload()
	return s


## A-218: the wax is "a little bit brighter" on the dark holo city: every stop ink comes out lighter (higher value), same
## hue family; the brightening is colour only and comes from the look's numbers.
func test_pencil_ink_is_brighter_than_the_stop_colour() -> void:
	var l: RaidHoloLook = _look()
	assert_gt(l.pencil_value_lift + l.pencil_lighten, 0.0, "the shipped look brightens the wax")
	for c: Color in [l.target, l.then, l.end, l.pencil_core]:
		var w: Color = l.pencil_ink(c)
		assert_gt(w.get_luminance(), c.get_luminance(), "%s brighter in wax (%s)" % [c.to_html(false), w.to_html(false)])
		assert_almost_eq(w.a, c.a, 0.0001, "alpha kept")
	var flat: RaidHoloLook = l.duplicate()
	flat.pencil_value_lift = 0.0
	flat.pencil_lighten = 0.0
	assert_true(flat.pencil_ink(l.target).is_equal_approx(l.target), "no lift: the stop colour itself")


## A-218 cell treatment: faint fills, edges shared by neighbours, a held item lifting edges and never the fill.
func test_cells_are_one_faint_grid_with_shared_edges() -> void:
	var l: RaidHoloLook = _look()
	assert_lte(l.cell_fill_a, RaidHoloLook.CELL_FILL_A_MAX, "no bright squares: a very faint fill")
	assert_almost_eq(l.cell_inset, 1.0, 0.0001, "neighbours share an edge (no gaps between slabs)")
	assert_gt(l.cell_tick_a, l.cell_edge_a, "corners brighter than the edge runs")
	assert_gt(l.cell_held_edge_k, 1.0, "a held item lifts the edges")
	var bright: RaidHoloLook = l.duplicate()
	bright.cell_fill_a = RaidHoloLook.CELL_FILL_A_MAX + 0.1
	assert_gt(bright.validate().size(), 0, "a bright fill is invalid")
	# the inks: free warm white; held legal = held_fill (pencil: the Cell acid, not the TARGET gold); others dimmed
	assert_true(Color(l.cell_ink(false, true), 1.0).is_equal_approx(Color(l.cell_free, 1.0)), "free: warm white")
	assert_true(Color(l.cell_ink(true, true), 1.0).is_equal_approx(Color(l.held_fill(), 1.0)), "held legal: held_fill")
	assert_almost_eq(l.cell_ink(true, false).a, l.cell_other_k, 0.0001, "the others dimmed")
	# 2 x 2 unit cells: 12 edges and 9 corners once each, not 16 and 16
	var cells: Array[Dictionary] = []
	for j in 2:
		for i in 2:
			var o := Vector2(i * 40.0, j * 40.0)
			var poly := PackedVector2Array([o, o + Vector2(40, 0), o + Vector2(40, 40), o + Vector2(0, 40)])
			cells.append({"poly": poly, "ink": Color(1, 1, 1, 1), "rank": 2 if i == 1 and j == 0 else 1})
	var g: Dictionary = RaidHoloDraw.grid_of(cells)
	assert_eq((g["edges"] as Array).size(), 12, "shared edges drawn once")
	assert_eq((g["nodes"] as Array).size(), 9, "shared corners drawn once")
	var lifted: int = 0
	for e: Dictionary in g["edges"]:
		lifted += 1 if int(e["rank"]) == 2 else 0
	assert_eq(lifted, 4, "a held cell's 4 edges carry its rank (the shared ones too)")
	# deterministic: the same grid whatever the cells' order
	var rev: Array[Dictionary] = cells.duplicate()
	rev.reverse()
	var g2: Dictionary = RaidHoloDraw.grid_of(rev)
	for n in (g["nodes"] as Array).size():
		assert_eq(Vector2(g["nodes"][n]["at"]), Vector2(g2["nodes"][n]["at"]), "corner %d in the same place" % n)


## A-218b (the user: resting cells "Brighten a bit"): the rest edges are brighter than before, and a held item's legal
## cells still read clearly above them (their edges, ticks and nodes lifted, capped at 1).
func test_held_cells_stay_clearly_brighter_than_the_brighter_rest() -> void:
	var l: RaidHoloLook = _look()
	var rest: float = l.cell_edge_a
	var held: float = minf(1.0, l.cell_edge_a * l.cell_held_edge_k)
	assert_gte(rest, 0.5, "rest edges brightened (A-218b)")
	assert_gte(held - rest, 0.25, "held edges clearly over the rest (%s vs %s)" % [held, rest])
	assert_gt(minf(1.0, l.cell_node_a * l.cell_held_edge_k), l.cell_node_a, "held lifts the corner nodes too")


## B5 (sweep 5, 3 of 3 STYLE judges: the resting cells read as dark near-opaque slabs, not the A-218 faint XCOM grid;
## the user: "brighten a bit"): over the holo plate (the bare street the cells sit on) a resting cell's fill lifts the
## ground a little, in the plate's own cool hue (never a grey film), stays faint, and its edge reads brighter than its fill.
func test_resting_cells_are_a_faint_lit_fill_under_brighter_edges() -> void:
	var l: RaidHoloLook = _look()
	var ink: Color = l.cell_ink(false, true)
	var f: Color = l.cell_fill(ink)
	assert_lte(f.a, RaidHoloLook.CELL_FILL_A_MAX, "faint: the fill alpha stays at or under the cap")
	var ground: Color = Color(l.plate, 1.0)
	var filled: Color = ground.blend(f)
	assert_gt(filled.get_luminance(), ground.get_luminance(), "the fill lifts the street (brighter, not a dark slab)")
	assert_lt(filled.get_luminance() - ground.get_luminance(), 0.1, "and only a little (a faint fill, no bright square)")
	assert_gt(filled.b, filled.r + 0.05, "in the plate's cool hue, not a warm grey film (%s)" % filled)
	var edge: Color = filled.blend(Color(ink, minf(1.0, l.cell_edge_a * ink.a)))
	assert_gt(edge.get_luminance(), filled.get_luminance() + 0.25, "the edge reads clearly brighter than the fill")
	# a held item never lifts the fill (only the edges), and the dimmed others are fainter still
	assert_almost_eq(l.cell_fill(l.cell_ink(true, true)).a, f.a, 0.0001, "held legal: the same fill")
	assert_lt(l.cell_fill(l.cell_ink(true, false)).a, f.a, "the dimmed others: a fainter fill")


## B5 (sweep 5: the END . HQ heart pin sat on the supply tray's MINE price): a stop pin is laid only on the open board,
## wholly inside the clip and clear of every HUD rect; the stop strip names the stops it drops.
func test_a_pin_under_the_hud_is_not_laid() -> void:
	var clip := Rect2(0.0, 80.0, 1920.0, 790.0)  # under the top bar, above the tray
	var hud: Array[Rect2] = [Rect2(600.0, 95.0, 550.0, 80.0)]  # the stop strip
	assert_true(RaidHoloPencil.pin_shown(Vector2(900.0, 500.0), 30.0, clip, hud), "on the open board: laid")
	assert_false(RaidHoloPencil.pin_shown(Vector2(1345.0, 1030.0), 30.0, clip, hud), "on the supply tray: not laid")
	assert_false(RaidHoloPencil.pin_shown(Vector2(1345.0, 862.0), 30.0, clip, hud), "half over the tray's top edge: not laid")
	assert_false(RaidHoloPencil.pin_shown(Vector2(877.0, 185.0), 30.0, clip, hud), "touching the stop strip: not laid")
	assert_true(RaidHoloPencil.pin_shown(Vector2(5000.0, 5000.0), 30.0, Rect2(), []), "no clip, no HUD: laid")


## B5 (house rule 7, as the stop tags): a corp lane's count chip shows only while the pointer is on that lane (its wax
## path or its mouth); at rest none. The nearest lane in reach wins, ties by letter.
func test_lane_chip_shows_only_for_the_hovered_lane() -> void:
	var badges: Array[Dictionary] = [{"at": Vector2(100.0, 100.0), "letter": "A"}, {"at": Vector2(400.0, 100.0), "letter": "B"}]
	var lanes: Array = [PackedVector2Array([Vector2(100.0, 100.0), Vector2(100.0, 400.0)]),
		PackedVector2Array([Vector2(400.0, 100.0), Vector2(400.0, 400.0)])]
	var off := Vector2(10.0, 20.0)
	assert_eq(BRaidView.lane_under(Vector2(800.0, 800.0), badges, lanes, off, 34.0), "", "at rest: no lane chip")
	assert_eq(BRaidView.lane_under(Vector2(112.0, 320.0), badges, lanes, off, 34.0), "A", "on lane A's path")
	assert_eq(BRaidView.lane_under(Vector2(405.0, 118.0), badges, lanes, off, 34.0), "B", "on lane B's mouth")
	assert_eq(BRaidView.lane_under(Vector2(260.0, 300.0), badges, lanes, off, 34.0), "", "between the lanes, out of reach")
	assert_eq(BRaidView.lane_under(Vector2(112.0, 320.0), badges, [], off, 34.0), "", "no wax paths: only the mouths count")


## B5 (HOUSE 3.8: the playback's plates read as plain boxes): the plates are vinyl word stickers, sized as the sticker
## lays its word (so the layouts reserve the real body) at the UiTheme step under the plate's px.
func test_playback_plates_are_word_stickers_sized_as_laid() -> void:
	var a: Vector2 = RaidWordStickers.body_size("T", UiTheme.TITLE)
	var b: Vector2 = RaidWordStickers.body_size("T x7  R", UiTheme.TITLE)
	assert_gt(a.x, 0.0, "a word has a body")
	assert_gt(b.x, a.x, "longer words, wider stickers")
	assert_almost_eq(a.y, b.y, 0.001, "one line: one height")
	assert_gt(RaidWordStickers.body_size("T", UiTheme.HEADING).y, a.y, "a bigger step, a taller sticker")
	assert_eq(RaidFeedLayer.step_for(24.0), UiTheme.TITLE, "24 px plates letter at TITLE")
	assert_eq(RaidFeedLayer.step_for(17.0 * 1.3), UiTheme.TITLE, "the lane letter at TITLE")
	assert_eq(RaidFeedLayer.step_for(5.0), UiTheme.STEPS[0], "never under the smallest step")


## A-220: RaidHoloLook names the type steps itself (so validate_content's -s scan loads it without compiling the UI
## kit); they are UiTheme's.
func test_type_steps_are_ui_themes() -> void:
	assert_eq(RaidHoloLook.TYPE_STEPS, UiTheme.STEPS, "RaidHoloLook.TYPE_STEPS == UiTheme.STEPS")


## PG5c: the lit body's windows ride the city's own render (bf_tex lit_seed / night_k) by default, the luminance ramp
## reaches the shader as holo_win_src, and an empty ramp is refused.
func test_lit_windows_come_from_the_city() -> void:
	var l: RaidHoloLook = _look()
	assert_true(l.win_from_city, "windows from the city's own lit windows")
	var p: Dictionary = BRaidView.rv5_params(l, 5.0, 6.0, Vector3.ZERO, 1.0, 0.0, false)
	assert_eq(p["win_src"], Vector3(1.0, l.win_city_lo, l.win_city_hi), "holo_win_src carries the switch and the ramp")
	var bad: RaidHoloLook = l.duplicate()
	bad.win_city_hi = bad.win_city_lo
	assert_false(bad.validate().is_empty(), "an empty luminance ramp is refused")


## B5 follow-up (the crew post was named twice in playback: "URSA" under the shield and "URSA POST"): each crew post
## carries exactly one name sticker, its callsign. While planning the board's kraft sticker is that name; in playback
## the feed's shield sticker is, and the board lays none.
func test_each_crew_post_renders_one_name_sticker() -> void:
	var posts: Array = [{"oid": 1, "cell": 0, "cs": "ursa"}, {"oid": 2, "cell": 2, "cs": "Ivo"}, {"oid": 3, "cell": 9, "cs": "off"}]
	var centers: Array = [Vector2(10, 10), Vector2(40, 10), Vector2(70, 10)]
	for playback: bool in [false, true]:
		var chips: Array[Dictionary] = BRaidView.post_name_chips(posts, centers, Vector2(5, 5), playback)
		for po: Dictionary in posts:
			if int(po["cell"]) >= centers.size():
				continue
			var names: Array[String] = []
			for ch: Dictionary in chips:
				if String(ch["key"]) == "post_%d" % int(po["oid"]):
					names.append(String(ch["text"]))
			if playback:
				names.append(BRaidView.post_name(po))  # RaidFeedLayer._crew: the shield's callsign sticker
			assert_eq(names.size(), 1, "post %d has one name sticker (playback %s)" % [int(po["oid"]), playback])
			assert_eq(names[0], String(po["cs"]).to_upper(), "the name is the callsign")
			assert_false(names[0].contains("POST"), "no '<CS> POST' word")
		if not playback:
			assert_eq(chips.size(), 2, "a post off the board's cells gets no sticker")
			assert_eq(chips[0]["at"], Vector2(15, 15), "the sticker sits on the post's cell, in view px")
