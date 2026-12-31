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


## A-220: RaidHoloLook names the type steps itself (so validate_content's -s scan loads it without compiling the UI
## kit); they are UiTheme's.
func test_type_steps_are_ui_themes() -> void:
	assert_eq(RaidHoloLook.TYPE_STEPS, UiTheme.STEPS, "RaidHoloLook.TYPE_STEPS == UiTheme.STEPS")
