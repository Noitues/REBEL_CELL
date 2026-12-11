extends GutTest
## PTC1 (designer playtest 2026-11-24, build step 6a): CY2 the runner's deck on the crew choice (Slap Stack dog-ear, back dog-ear),
## CY4 no JACK IN sticker and the hover pen on a site (loop, "Jack in", arrow; unhover wipes only that pen), NR2 / NR3 the room
## hover pen on the street (the room's type written; every other mark stays), NR9 no CITY key and the wheel's zoom to the city and
## back (abbreviated 2-3x, only between combats), RW13 prices circled in pen (kraft tags, HQ pills), PTR1 fixes (post-it names the
## implant once and measures its text).

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const MapView := preload("res://scripts/ui/b/b_map_view.gd")
const StreetView := preload("res://scripts/ui/b/b_street_view.gd")
const SCENE := "res://scenes/b/b_game.tscn"
const SEED := 7
const MAX_MOVES := 600

var game: BGame = null


func before_each() -> void:
	game = add_child_autofree(load(SCENE).instantiate())


func after_each() -> void:
	BView.free_buried()


func _gs_at(screen: String) -> BCampaignSession:
	game.new_campaign(SEED)  # the real mode: the city map, the netrun streets on real buildings
	var gs: BCampaignSession = game.gs
	for n in MAX_MOVES:
		if gs.c.screen == screen:
			break
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m)["ok"]):
			break
	assert_eq(gs.c.screen, screen)
	return gs


func _show(screen: String) -> BCampaignSession:
	var gs: BCampaignSession = _gs_at(screen)
	game.refresh()
	return gs


func _launchable(gs: BCampaignSession) -> String:
	for s in gs.c.sites:
		for o in gs.c.crew:
			if gs.site_why(String(s["id"]), o.id).is_empty():
				return String(s["id"])
	return ""


## Marks and words of grease pen under `n` (not counting those of a set named `skip`).
func _pen_count(n: Node, skip: String = "") -> int:
	var k: int = 0
	for ch in n.find_children("*", "GreasePencilMark", true, false):
		if skip == "" or not _under(ch, skip):
			k += 1
	for ch in n.find_children("*", "GreasePencilWord", true, false):
		if skip == "" or not _under(ch, skip):
			k += 1
	return k


func _under(n: Node, name: String) -> bool:
	var p: Node = n
	while p != null:
		if p.name == name:
			return true
		p = p.get_parent()
	return false


# ---------------------------------------------------------------- CY4, CY2

func test_map_has_no_jack_in_sticker_and_the_hover_wears_a_pen() -> void:
	var gs: BCampaignSession = _show(BCampaignState.SCREEN_MAP)
	var v := game.view as MapView
	assert_not_null(v)
	assert_null(v.find_child("JackIn", true, false), "no JACK IN sticker")
	assert_null(v.find_child("JackHint", true, false), "no launch hint under it")
	var id: String = _launchable(gs)
	assert_ne(id, "", "a site can be launched at")
	assert_true(v.can_launch(id))
	var other: int = _pen_count(v, "HoverPen")
	v._hover_to(id)
	var pen: PencilSet = v.find_child("HoverPen", true, false) as PencilSet
	assert_not_null(pen, "the hover pen is its own set")
	assert_not_null(pen.mark("hover_loop"), "a loop round the site")
	assert_not_null(pen.word_of("hover_word"), "'Jack in' written")
	assert_eq(pen.word_of("hover_word").text, tr("Jack in"))
	assert_not_null(pen.mark("hover_arrow"), "an arrow from the words to the loop")
	v._hover_to("")
	assert_null(pen.mark("hover_loop"), "unhover wipes the pen")
	assert_null(pen.word_of("hover_word"))
	assert_null(pen.mark("hover_arrow"))
	assert_eq(_pen_count(v, "HoverPen"), other, "every other mark stays")


func test_a_click_on_a_site_launches_the_netrun() -> void:
	var gs: BCampaignSession = _show(BCampaignState.SCREEN_MAP)
	var v := game.view as MapView
	var id: String = _launchable(gs)
	v.click_site(id)
	# FWB36: the first street of a four-wedge campaign opens with the guided fight; SKIP goes on to the street.
	assert_eq(gs.c.screen, BCampaignState.SCREEN_FIGHT, "the click starts the netrun: the guided first fight comes first")
	assert_true(bool(gs.move(StreetSession.MOVE_SKIP)["ok"]))
	assert_eq(gs.c.screen, BCampaignState.SCREEN_NETRUN, "the click selects the site and starts the netrun")


func test_the_runners_deck_opens_from_the_crew_choice_and_back_returns() -> void:
	var gs: BCampaignSession = _show(BCampaignState.SCREEN_MAP)
	var v := game.view as MapView
	var tab: ClosedNotebook = v.find_child("RosterNotebook", true, false) as ClosedNotebook  # PTN1 CY8
	assert_not_null(tab, "the ROSTER notebook on the crew choice")
	assert_eq(tab.title, tr("ROSTER"))
	tab.pressed.emit()  # PNA1 NB5: the notebook opens the roster; its SLAP STACK sticker opens the runner's deck
	assert_true(v.roster_open)
	var rb: BRosterBook = v.find_child("RosterBook", true, false) as BRosterBook
	assert_not_null(rb, "the roster book")
	rb.open_op(v.sel_op)
	rb.deck_requested.emit(v.sel_op)
	assert_false(v.roster_open)
	assert_true(v.stack_open)
	var sh: StickerSheet = v.find_child("StackSheet", true, false) as StickerSheet
	assert_not_null(sh, "the runner's deck sheet")
	var op: BOperativeState = gs.c.op(v.sel_op)
	var n: int = 0
	for e in sh.entries:
		n += int(e["count"])
	assert_eq(n, op.deck.size(), "every sticker of the picked operative's deck")
	sh.back_pressed.emit()
	assert_false(v.stack_open)
	assert_null(v.find_child("StackSheet", true, false), "back returns to the choice")


# ---------------------------------------------------------------- NR2, NR3, NR9

func test_a_room_hover_writes_its_type_and_unhover_wipes_only_that_pen() -> void:
	var gs: BCampaignSession = _show(BCampaignState.SCREEN_NETRUN)
	var v := game.view as StreetView
	assert_not_null(v)
	await get_tree().process_frame
	var ids: Array = v._rects.keys()
	assert_gt(ids.size(), 0, "the street has rooms laid out")
	ids.sort()
	var id: int = -1
	var stickered: int = -1
	for i in ids:
		if v.has_room_sticker(int(i)):
			stickered = int(i)
		elif id < 0:
			id = int(i)
	assert_gt(id, -1, "a room without a sticker")
	var other: int = _pen_count(v, "HoverPen")
	v.set_pen_room(id)
	var pen: PencilSet = v.find_child("HoverPen", true, false) as PencilSet
	assert_null(pen.mark("hover_loop"), "PTN1 NR19: a room is outlined already, the hover does not circle it")
	assert_not_null(pen.mark("hover_arrow"))
	assert_not_null(pen.word_of("hover_word"), "the room type written")
	if stickered >= 0:
		v.set_pen_room(stickered)
		assert_null(pen.word_of("hover_word"), "PTN1 NR17: no hover words on a room that carries a sticker")
		v.set_pen_room(id)
	v.set_pen_room(-1)
	assert_null(pen.mark("hover_loop"))
	assert_null(pen.word_of("hover_word"))
	assert_eq(_pen_count(v, "HoverPen"), other, "every other mark stays")
	assert_eq(gs.c.screen, BCampaignState.SCREEN_NETRUN)


func test_no_city_key_and_the_wheel_zooms_out_to_the_city_and_back() -> void:
	_show(BCampaignState.SCREEN_NETRUN)
	var v := game.view as StreetView
	await get_tree().process_frame
	assert_null(v.find_child("GridView", true, false), "no CITY key")
	if v.motion == null:
		pending("no street motion without the 3D city here")
		return
	v.wheel_zoom(false)
	await BoundedWait.until(get_tree(), func() -> bool: return not v.motion.playing(), 4.0)
	assert_true(v.in_city_view(), "wheel out: the city")
	v.wheel_zoom(true)
	await BoundedWait.until(get_tree(), func() -> bool: return not v.motion.playing(), 4.0)
	assert_false(v.in_city_view(), "wheel in: back to the netrun")
	assert_eq(game.gs.c.screen, BCampaignState.SCREEN_NETRUN, "the run stays active")


func test_the_city_zoom_is_the_jack_outs_abbreviated_and_only_from_the_street() -> void:
	var cfg: CityConfig = CityView3D.CONFIG
	var x: PackedFloat32Array = CityZoomMotion.exit_beats(cfg)
	var full: float = x[0] + x[3]
	var d: float = CityZoomMotion.duration(cfg, CityZoomMotion.K_CITY_OUT)
	var live0: bool = Motion.force_live
	Motion.force_live = true  # the jack beats read the motion table (zero when motion is off)
	x = CityZoomMotion.exit_beats(cfg)
	full = x[0] + x[3]
	d = CityZoomMotion.duration(cfg, CityZoomMotion.K_CITY_OUT)
	Motion.force_live = live0
	assert_gt(full, 0.0)
	assert_almost_eq(full / d, cfg.zr_mo_city_speed_k, 0.01, "2-3x faster than the jack-out's zoom and dive")
	assert_between(cfg.zr_mo_city_speed_k, 2.0, 3.0)
	assert_eq(CityZoomMotion.duration(cfg, CityZoomMotion.K_CITY_IN), CityZoomMotion.duration(cfg, CityZoomMotion.K_CITY_OUT), "back in as fast")
	assert_eq(CityZoomMotion.from_modes(CityZoomMotion.K_CITY_OUT), [CityZoomMotion.Mode.WIDE, CityZoomMotion.Mode.NODE])
	for m in [CityZoomMotion.Mode.COMBAT, CityZoomMotion.Mode.COMBAT_WON, CityZoomMotion.Mode.COMBAT_LOST, CityZoomMotion.Mode.LOST]:
		assert_false(CityZoomMotion.from_modes(CityZoomMotion.K_CITY_OUT).has(m), "not in a fight")
	assert_eq(CityZoomMotion.to_mode(CityZoomMotion.K_CITY_OUT), CityZoomMotion.Mode.CITY)
	assert_eq(CityZoomMotion.from_modes(CityZoomMotion.K_CITY_IN), [CityZoomMotion.Mode.CITY])
	assert_eq(CityZoomMotion.static_chrome(CityZoomMotion.Mode.CITY), 0.0, "the street's chrome is out in the city")


# ---------------------------------------------------------------- RW13, PTR1

func test_a_kraft_tag_prices_in_circled_pen_not_stamped_words() -> void:
	var t := KraftTag.new("30 CR", 3)
	add_child_autofree(t)
	assert_eq(t.price_words(), "$30", "the number alone with its $ (CR1)")
	assert_not_null(t.get_node_or_null(BCostPen.NODE_NAME), "circled in grease pen")
	var f := KraftTag.new("FREE", 4)
	add_child_autofree(f)
	assert_eq(f.price_words(), "$0", "no FREE: $0 (CR2)")
	var sold := KraftTag.new("30 CR", 5, KraftTag.State.SOLD)
	add_child_autofree(sold)
	assert_null(sold.get_node_or_null(BCostPen.NODE_NAME), "a SOLD tag keeps its stamp")


func test_the_implant_post_it_names_the_implant_once_and_holds_its_text() -> void:
	var d: BImplantData = load("res://content/b/implant/b_implant_gyrostab.tres") as BImplantData
	assert_not_null(d)
	var txt: String = ImplantChipDress.note_text(d)
	assert_eq(txt.to_lower().count(TextDb.t(d, "display_name").to_lower()), 1, "the name once: %s" % txt)
	var host := Control.new()
	host.size = Vector2(120, 120)
	add_child_autofree(host)
	ImplantChipDress.dress(host, Rect2(Vector2(10, 10), Vector2(100, 100)), d)
	var p: Panel = host.get_node(ImplantChipDress.POST_NAME) as Panel
	var l: Label = p.get_child(0) as Label
	assert_true(l.position.y + l.size.y <= p.size.y, "the text stays inside the note")
