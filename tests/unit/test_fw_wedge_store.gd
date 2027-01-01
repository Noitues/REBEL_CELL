extends GutTest
## The wheel's paint from the pool is the paint of `FwWedgePaint.bake`; it is made once for every wheel that shows a wedge of that type in that place.

const CENTRE := Vector2(960, 468)


func before_each() -> void:
	FwWedgeStore.clear()


func _wedge(index: int, place: int, type: String) -> Dictionary:
	return {"index": index, "angle_deg": -90.0 + 30.0 * place, "type": type, "side": "ours"}


func _model(wedges: Array) -> Dictionary:
	return {"wedges": wedges, "geometry": {"cx": CENTRE.x, "cy": CENTRE.y}}


func test_the_pool_paints_the_same_pixels() -> void:
	var got: Texture2D = FwWedgeStore.take(CENTRE, _wedge(2, 5, "HEAL"))["bake"]["tex"]
	var want := FwWedgePaint.bake(CENTRE, 60.0, "HEAL", FwWheelView.SEED_BASE + 5 * 31, 1, false)
	assert_eq(hash(got.get_image().get_data()), hash(want["rgba"]))


func test_what_is_ahead_is_painted_once_for_every_wheel() -> void:
	var a := _wedge(0, 0, "ATTACK")
	var theirs := _wedge(1, 1, "DEFEND")
	theirs["side"] = "corp"
	var before := FwWedgePaint.bake_count
	assert_false(FwWedgeStore.is_ready(_model([a])))
	FwWedgeStore.ahead([_model([a, theirs])])
	FwWedgeStore.ahead([_model([a])])
	assert_eq(FwWedgePaint.bake_count, before + 1, "ours only, and only once")
	var one := FwWedgeStore.take(CENTRE, a)
	assert_true(FwWedgeStore.is_ready(_model([a, theirs])))
	assert_eq(FwWedgeStore.take(CENTRE, _wedge(7, 0, "ATTACK"))["bake"]["tex"], one["bake"]["tex"], "another wedge in the same place")
	assert_eq(FwWedgePaint.bake_count, before + 1)


func test_it_does_not_grow_for_ever() -> void:
	for i in FwWedgeStore.MOST + 2:
		FwWedgeStore._made["%d" % i] = {"bake": {}}
	FwWedgeStore.start(CENTRE, _wedge(0, 0, "ATTACK"))
	assert_lte(FwWedgeStore._made.size(), FwWedgeStore.MOST + 2)
	assert_false(FwWedgeStore._made.has("0"), "the oldest went")


func test_a_wheel_hands_its_paint_on() -> void:
	var first := FwWheelView.new()
	add_child_autofree(first)
	assert_true(first.build("idle"))
	for w in FwWedgeStore.ours(first.state):
		w["angle_deg"] = float(w["angle_deg"]) + 30.0
	first._assemble_wedges()
	var before := FwWedgePaint.bake_count
	var second := FwWheelView.new()
	add_child_autofree(second)
	second.build_model(first.painted_model(), "test")
	assert_eq(FwWedgePaint.bake_count, before)
	for index: int in first._bakes:
		assert_eq(second._bakes[index]["tex"], first._bakes[index]["tex"])


func test_a_wheel_leaves_the_kits_own_picture_as_it_was() -> void:
	var before := var_to_str(FwKit.still_state("idle"))
	var wheel := FwWheelView.new()
	add_child_autofree(wheel)
	wheel.build("idle")
	for w in FwWedgeStore.ours(wheel.state):
		w["angle_deg"] = float(w["angle_deg"]) + 30.0
	assert_eq(var_to_str(FwKit.still_state("idle")), before)


func test_the_blurred_icon_is_the_sheet_times_its_strength() -> void:
	FwWedgePaint._mists.erase("HEAL")
	FwWedgePaint.mist_ahead("HEAL")
	var got := FwWedgePaint._mist("HEAL").get_image()
	assert_true(FwWedgePaint.is_mist_ready("HEAL"))
	var px := FwKit.pixels("textures/mist_HEAL.png")
	var k := float((FwKit.json("textures/mist.json")["sprites"]["HEAL"] as Dictionary)["alpha_scale"])
	assert_eq(Vector2i(got.get_width(), got.get_height()), Vector2i(px["w"], px["h"]))
	var data := got.get_data()
	var off := 0
	for i in int(px["w"]) * int(px["h"]):
		off += int(data[i * 4 + 3] != roundi(float((px["d"] as PackedByteArray)[i * 4]) * k) or data[i * 4] != 255)
	assert_eq(off, 0)
	assert_null(FwWedgePaint._mist("NO_SUCH_TYPE"))


func test_one_ring_under_two_names_is_drawn_once() -> void:
	var svg := "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"8\" height=\"8\"><rect width=\"8\" height=\"8\" fill=\"#fff\"/></svg>"
	for named: String in ["test_a", "test_b"]:
		FwKit.generated["vector/wheel/%s/hub.svg" % named] = svg
	FwKit.generated["vector/wheel/test_c/hub.svg"] = svg.replace("#fff", "#f00")
	var one := FwKit.layer("test_a", "hub")
	assert_not_null(one)
	assert_eq(FwKit.layer("test_b", "hub"), one)
	assert_ne(FwKit.layer("test_c", "hub"), one, "another ring is another picture")
	for named: String in ["test_a", "test_b", "test_c"]:
		FwKit.generated.erase("vector/wheel/%s/hub.svg" % named)
		FwKit.prune_generated("vector/wheel/%s/" % named)
