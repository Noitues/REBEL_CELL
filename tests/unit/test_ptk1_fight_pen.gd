extends GutTest
## PTK1 (designer review 2026-11-25): CB29 the NUDGE arrows are plain arcs and a played NUDGE turns the wheel at once, CB30 the hover
## forecast (damage written beside the value with an arrow icon -> number, block in blue, no shield overlay, SEND IT's red X and
## green circle instead of hatches), CB31 the hub's integrity / RAM text and the turn number, GL1 Integrity, PN2 black x2 counts.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const VIEW := preload("res://scripts/ui/b/b_fight_view.gd")
const SEED := 7
const MAX_MOVES := 400


func after_each() -> void:
	BView.free_buried()


func _view() -> Control:
	var gs := TakeoverCampaign.new_campaign(SEED)
	for n in MAX_MOVES:
		if gs.c.screen == BCampaignState.SCREEN_FIGHT and gs.c.fight.outcome == "":
			break
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m)["ok"]):
			break
	assert_eq(gs.c.screen, BCampaignState.SCREEN_FIGHT)
	var v: Control = add_child_autofree(VIEW.new())
	v.size = Vector2(1280, 686)
	v.call("refresh", gs)
	return v


func _keys(v: Control, prefix: String) -> Array[String]:
	v.call("flush_pencil")
	var out: Array[String] = []
	for k in (v.get("_pen") as PencilSet).get("_used").keys():
		if String(k).begins_with(prefix):
			out.append(String(k))
	return out


# ---- CB29

func test_a_nudge_arrow_is_a_plain_arc_with_its_head_along_the_arc() -> void:
	for dir in [-1, 1]:
		var a := NudgeArrow.new(dir, Palette.NO_TINT)
		var pts: PackedVector2Array = a.shaft()
		# every point is NudgeArrow.ARC_R from one centre: a circular arc, not a bowed curve
		var out: float = float(dir)
		var sweep: float = deg_to_rad(NudgeArrow.ARC_SWEEP_DEG)
		var c := Vector2(NudgeArrow.BOX.x * 0.5 - out * NudgeArrow.ARC_R * (1.0 + cos(sweep)) * 0.5, NudgeArrow.BOX.y * 0.5)
		for p in pts:
			assert_almost_eq(p.distance_to(c), NudgeArrow.ARC_R, 0.01)
		var head: PackedVector2Array = a.head()
		assert_eq(head[1], pts[pts.size() - 1], "the head sits on the arc's foot")
		var along: Vector2 = (pts[pts.size() - 1] - pts[pts.size() - 2]).normalized()
		var mid: Vector2 = ((head[0] - head[1]).normalized() + (head[2] - head[1]).normalized()).normalized()
		assert_almost_eq(mid.dot(-along), 1.0, 0.001, "the barbs open back along the arc's own direction")
		assert_gt(pts[pts.size() / 2].x * out, NudgeArrow.BOX.x * 0.5 * out, "it bulges away from the wheel")
		a.free()


func test_a_played_nudge_turns_the_wheel_at_once_and_the_end_turn_spin_is_unchanged() -> void:
	var v: Control = _view()
	var fs: TakeoverSession = v.get("fs")
	var k: String = ""
	var keys: Array = fs.C.cards.keys()
	keys.sort()
	for key in keys:
		var d: BCardData = fs.C.card(String(key))
		if d != null and d.target == TakeoverSession.T_DIR and d.kind != "JUNK":
			k = String(key)
			break
	if k == "":
		pending("no direction card in the content")
		return
	var before_final: int = int((v.get("fc")["state"] as TakeoverState).rot)
	var rot0: int = int(v.call("shown_rot"))
	fs.s.deck.hand[0] = TakeoverCardState.make(900, k, 0)
	fs.s.en = 9
	v.call("_rebuild")
	assert_true(fs.play(0, -1, 1))
	v.call("_rebuild")
	var turned: int = TakeoverState.wrap(rot0 + fs.s.nudge)
	if fs.s.jam or fs.s.stall or TakeoverRules.lock_on(fs.s):
		pending("this turn's spin is jammed: the nudge shows nothing")
		return
	assert_ne(fs.s.nudge, 0)
	assert_eq(int(v.call("shown_rot")), turned, "the wheel shows the nudge before END TURN")
	var seg: int = TakeoverState.wrap(0 - int(v.call("shown_rot")))
	assert_eq(v.call("slot_of", seg), 0, "a wedge's slot follows the turned wheel")
	var after_final: int = int((TakeoverForecast.of(fs.s.copy(), fs.C)["state"] as TakeoverState).rot)
	assert_eq(after_final, TakeoverState.wrap(before_final + fs.s.nudge), "the END TURN spin still ends where it did: forecast = rot + spin + nudge")


# ---- CB30

func test_the_hover_marks_carry_their_kind_and_block_is_blue() -> void:
	var v: Control = _view()
	var fs: TakeoverSession = v.get("fs")
	var fc: Dictionary = v.get("fc")
	assert_eq(DefaceMarks.cat_ink(DefaceMarks.CAT_DEF), GreasePencilMark.Ink.BLOCK)
	assert_ne(GreasePencilMark.ink_color(GreasePencilMark.Ink.BLOCK), GreasePencilMark.ink_color(GreasePencilMark.Ink.PLAN), "block is not yellow")
	var t: TakeoverState = fc["state"].copy()
	t.guard[3] = int(t.guard.get(3, 0)) + 3
	var marks: Array[Dictionary] = DefaceMarks.hover_forecast(fc["trace"], fs.s, t, 3, fs.C)
	var blocks: Array = marks.filter(func(m: Dictionary) -> bool: return String(m["kind"]) == DefaceMarks.FK_BLOCK)
	assert_eq(blocks.size(), 1)
	assert_eq(String(blocks[0]["word"]), "BLOCK x%d" % int(blocks[0]["amt"]), "BLOCK x3 style words")
	for m in marks:
		assert_true([DefaceMarks.FK_VALUE, DefaceMarks.FK_HEALTH, DefaceMarks.FK_BLOCK, DefaceMarks.FK_STATUS].has(String(m["kind"])))


func test_a_damage_arrow_runs_from_the_source_icon_toward_the_target_number() -> void:
	var v: Control = _view()
	var fc: Dictionary = v.get("fc")
	var seg: int = -1
	var src: int = -1
	for e in fc["trace"]:
		if String(e["kind"]) == TakeoverForecast.KIND_DAMAGE and int(e["target"]) >= 0 and int(e["src_seg"]) >= 0 and int(e["src_seg"]) != int(e["target"]):
			seg = int(e["target"])
			src = int(e["src_seg"])
			break
	if seg < 0:
		pending("no wedge-to-wedge damage in this seed's first turn")
		return
	v.call("set_hover", seg)
	var arrows: Array[String] = _keys(v, "fh_")
	assert_true(arrows.any(func(k: String) -> bool: return k.ends_with("_a")), "an arrow for the damage")
	var look: DefaceLook = DefaceLook.shared()
	assert_eq(look.fc_value_step, UiTheme.HEADING, "the written number is as large as the wedge value")


func test_no_shield_overlay_is_drawn() -> void:
	var look: DefaceLook = DefaceLook.shared()
	for p in look.get_property_list():
		assert_false(String(p["name"]).begins_with("shield_"), "PTK1: the shimmer overlay's knobs are gone")


func test_send_it_marks_a_lost_wedge_with_an_x_and_a_gained_one_with_a_circle_no_hatch() -> void:
	var v: Control = _view()
	var fs: TakeoverSession = v.get("fs")
	var fc: Dictionary = v.get("fc")
	var f: Dictionary = DefaceMarks.send_forecast(fc["trace"], fs.s, fc["state"])
	v.call("set_hover", -1)
	v.call("_set_send_hot", true)
	var keys: Array[String] = _keys(v, "fs_")
	assert_eq(keys.filter(func(k: String) -> bool: return k.begins_with("fs_l")).size(), (f["lose"] as Array).size())
	assert_eq(keys.filter(func(k: String) -> bool: return k.begins_with("fs_g")).size(), (f["gain"] as Array).size())
	var pen: PencilSet = v.get("_pen")
	for i in f["gain"]:
		assert_eq(pen.mark("fs_g%d" % int(i)).ink, GreasePencilMark.Ink.GAIN)
	for i in f["lose"]:
		assert_eq(pen.mark("fs_l%d" % int(i)).ink, GreasePencilMark.Ink.THREAT)
		assert_eq(pen.mark("fs_l%d" % int(i)).strokes().size(), 2, "an X: two strokes, no hatch lines")


# ---- CB31

func test_the_hub_has_no_corp_spin_and_no_turn_pen_word() -> void:
	var v: Control = _view()
	v.call("flush_pencil")
	assert_null((v.get("_pen") as PencilSet).word_of("turn"), "no pen TURN above SEND IT")
	var look: DefaceLook = DefaceLook.shared()
	assert_gt(look.hub_health_px, 7.0, "the integrity ring is wider than PTS1's 7 px")
	assert_gt(look.hub_ram_gap_deg, look.hub_ring_gap_deg, "the RAM ring's gaps are clearer")
	assert_eq(look.hub_text_ticks, 3, "the integrity ring gives its right-most 3 ticks to the now/max text")
	assert_gt(look.hub_ram_reserve_deg, 0.0, "the RAM ring keeps its right-middle for now/max")
	assert_lt(look.hub_turn_step, UiTheme.DISPLAY, "the turn number is a bit smaller than the old DISPLAY step")


# ---- GL1

func test_the_operatives_health_is_called_integrity_in_player_text() -> void:
	assert_eq(TextDb.integrity_word("RUN HP"), "INTEGRITY")
	assert_eq(TextDb.integrity_word("%s: run health %d / %d"), "%s: Integrity %d / %d")
	assert_eq(TextDb.integrity_word("+%d HP barricade at a claimed site"), "+%d HP barricade at a claimed site", "barricade hit points keep HP")
	var f := FileAccess.open("res://assets/text/strings.csv", FileAccess.READ)
	assert_not_null(f)
	if f == null:
		return
	f.get_csv_line()
	var hits: Array[String] = []
	while not f.eof_reached():
		var line := f.get_csv_line()
		if line.size() > 1 and (line[1].to_lower().contains("run health") or line[1].to_lower().contains("run hp")):
			hits.append(line[0])
	assert_eq(hits, [] as Array[String], "the English column says Integrity, never run health")


# ---- PN2

func test_the_slap_stack_x2_counts_stay_black() -> void:
	var v: Control = _view()
	var fs: TakeoverSession = v.get("fs")
	var k: String = fs.s.deck.hand[0].k
	fs.s.deck.exh.append(TakeoverCardState.make(801, k, 0))
	fs.s.deck.exh.append(TakeoverCardState.make(802, k, 0))
	v.call("_rebuild")
	var tab: DogEarTab = v.find_child("DeletedTab", true, false)
	assert_not_null(tab)
	tab.pressed.emit()
	var counts: Array[Node] = v.find_children("Count_*", "Label", true, false)
	assert_gt(counts.size(), 0, "a sticker kept twice is marked x2")
	for c in counts:
		var col: Color = (c as Label).get_theme_color("font_color")
		assert_lt(col.get_luminance(), 0.2, "the count is black pen, whatever the grease pen colors do")
		assert_eq(col, NotebookLook.shared().pen, "it is the notebook's own pen")
