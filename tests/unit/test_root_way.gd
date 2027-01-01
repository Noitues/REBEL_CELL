extends GutTest
## `RootWay` (G2 in the port): from the house to /root, the slap, and home; a press ends each, and the page is as the rules have it.

const FREE := 4

var gs: BCampaignSession
var view: AnswerView
var hq: HqTable
var way: RootWay
var closes := 0


func before_each() -> void:
	Motion.force_live = true
	CityMeshes.of_session().open(CityLabCampaign.CITY, RaidBoardView.LOOK)


func after_each() -> void:
	Motion.force_live = false
	BView.free_buried()


func after_all() -> void:
	World.of_session().free()  # it stands on the meshes that go
	CityMeshes.of_session().close()


func _open(waits: bool) -> void:
	gs = BCampaignSession.new_campaign(2)
	for i in 2:
		gs.move("op:" + gs.cr.op_classes[i])
	gs.move("start")
	if waits:
		gs.c.doc_runs = 5
		gs.cell_step()
	assert_eq(gs.c.doc_offer.is_empty(), not waits)
	view = add_child_autofree(AnswerView.new())
	view.size = Vector2(1280, 720)
	AnswerCases.named("none").open_in(view)
	view.end_news()
	var holder: Control = add_child_autofree(Control.new())
	holder.size = Vector2(1280, 720)
	hq = HqTable.new()
	hq.setup(gs)
	holder.add_child(hq)
	way = RootWay.over(hq, view)
	hq.intent.connect(func(m: String) -> void: hq.show_result(m, gs.move(m)))
	closes = 0
	hq.closed.connect(func() -> void:
		closes += 1
		BView.bury(hq))


func _press() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	way._input(key)


func _lay_out() -> void:
	for i in 3:
		await get_tree().process_frame


## The open /root.
func _root() -> HqRootPage:
	if hq.picked_place < 0:
		hq.pick(HqTable.ROOT)
	Motion.force_live = false  # the opening book takes a picture of its page: there is none without a screen
	hq.finish()
	await _lay_out()
	hq.finish()
	Motion.force_live = true
	assert_false(hq.moving())
	return hq.page as HqRootPage


func test_the_house_is_the_wheel_and_goes_home_when_nothing_waits() -> void:
	await _open(true)
	assert_true(view.marks.hq_away, "the map does not show it twice")
	assert_false(hq.wheel().visible)
	assert_gt(hq.z_index, view.signs.z_index, "nothing of the city lies over the page")
	await _lay_out()
	assert_eq(way.phase, &"grow")
	_press()
	assert_eq(way.phase, &"")
	assert_true((hq.books[HqTable.ROOT] as HqRootBook).wheel.visible, "the cover's own wheel")
	assert_eq(hq.picked_place, HqTable.ROOT, "/root opens: something waits there")
	var root: HqRootPage = await _root()
	assert_eq(hq.modulate.a, 1.0)
	var id := gs.c.doc_offer[1]
	root._take(1)
	root._on_wedge(FREE)
	assert_eq(way.phase, &"slam")
	assert_eq(gs.c.doc.get(FREE), id, "the rules have it at once")
	assert_false(root.wheel.visible, "also after the page's redraw")
	assert_false((way._disc as HqWheel).doc.has(FREE), "before the blow")
	assert_eq((way._next as HqWheel).doc[FREE], id, "after it")
	way._t = way.look.slam * 0.5
	way._show()
	assert_true(way._sticker.visible and not way._next.visible)
	way._t = way.look.slam + 0.01
	way._show()
	assert_true(way._next.visible and way._flash.visible and not way._sticker.visible)
	_press()
	assert_eq(closes, 1, "nothing waits any more")
	assert_eq(way.phase, &"home")
	assert_true(view.marks.hq_away)
	_press()
	assert_false(view.marks.hq_away, "the house is back")
	await get_tree().process_frame
	assert_false(is_instance_valid(way))


func test_closed_without_choosing_it_goes_home_and_the_doctrine_waits() -> void:
	await _open(true)
	await _lay_out()
	hq.closed.emit()
	assert_eq(way.phase, &"home")
	assert_eq(closes, 1)
	assert_false(gs.c.doc_offer.is_empty())


func test_the_page_stays_when_it_was_not_opened_to_choose() -> void:
	await _open(false)
	await _lay_out()
	_press()
	gs.c.doc_runs = 5
	gs.cell_step()
	hq.refresh()
	assert_eq(hq.picked_place, -1, "the books lie closed")
	var root: HqRootPage = await _root()
	root._take(0)
	root._on_wedge(FREE)
	_press()
	assert_eq(closes, 0)
	assert_eq(way.phase, &"")
	assert_true(root.wheel.visible)


func test_another_page_in_its_place_leaves_nothing_over() -> void:
	await _open(true)
	await _lay_out()
	BView.bury(hq)
	assert_false(view.marks.hq_away)
	await get_tree().process_frame
	assert_false(is_instance_valid(way))


func test_the_look_is_checked() -> void:
	assert_eq(RootWayLookData.shipped().validate().size(), 0)
