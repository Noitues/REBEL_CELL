extends GutTest
## The wheel's paint from the pool is the paint of `FwWedgePaint.bake`, whether it was asked for ahead or not; what is ahead is not painted twice.

const CENTRE := Vector2(960, 468)


func after_each() -> void:
	FwWedgeStore.clear()


func _wedge(index: int, type: String) -> Dictionary:
	return {"index": index, "angle_deg": -90.0 + 30.0 * index, "type": type, "side": "ours"}


func _model(wedges: Array) -> Dictionary:
	return {"wedges": wedges, "geometry": {"cx": CENTRE.x, "cy": CENTRE.y}}


func test_the_pool_paints_the_same_pixels() -> void:
	var got := FwWedgeStore.take(CENTRE, _wedge(5, "HEAL"))
	var want := FwWedgePaint.bake(CENTRE, 60.0, "HEAL", FwWheelView.SEED_BASE + 5 * 31, 1)
	for part: String in ["rgba", "paper", "paint"]:
		assert_eq(hash(got["bake"][part]), hash(want[part]), part)
	assert_eq(got["key"], FwWedgeStore.key_of(CENTRE, _wedge(5, "HEAL")))


func test_what_is_ahead_is_painted_once_for_every_wheel() -> void:
	var a := _wedge(0, "ATTACK")
	var theirs := _wedge(1, "DEFEND")
	theirs["side"] = "corp"
	var before := FwWedgePaint.bake_count
	FwWedgeStore.ahead([_model([a, theirs])])
	FwWedgeStore.ahead([_model([a])])
	assert_eq(FwWedgePaint.bake_count, before + 1, "ours only, and only once")
	var one := FwWedgeStore.take(CENTRE, a)
	assert_eq(FwWedgeStore.take(CENTRE, a)["bake"]["tex"], one["bake"]["tex"])
	assert_eq(FwWedgePaint.bake_count, before + 1)
	FwWedgeStore.ahead([])
	FwWedgeStore.take(CENTRE, a)
	assert_eq(FwWedgePaint.bake_count, before + 2, "what no wheel ahead wants is let go")


func test_a_wheel_does_not_ask_ahead_for_what_it_has() -> void:
	var v := FwWheelView.new()
	add_child_autofree(v)
	assert_true(v.build("idle"))
	var before := FwWedgePaint.bake_count
	v.paint_ahead([v.state])
	assert_eq(FwWedgePaint.bake_count, before)
