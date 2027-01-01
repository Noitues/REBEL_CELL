extends GutTest
## Large things a player no longer sees go over several pictures (PutAway), out of sight at once, and all of them.


func after_each() -> void:
	Motion.force_live = false


## A page with `rooms` of 40 things each.
func _page(rooms: int) -> Control:
	var page := Control.new()
	for i in rooms:
		var room := Control.new()
		page.add_child(room)
		for n in 40:
			room.add_child(Node.new())
	add_child(page)
	return page


## Whether the thing with this id goes within a few seconds.
func _goes(id: int) -> bool:
	return await BoundedWait.until(get_tree(), func() -> bool: return not is_instance_id_valid(id), 5.0)


func test_it_goes_over_several_pictures_and_all_of_it() -> void:
	Motion.force_live = true
	var page := _page(4)
	var last := page.get_child(-1)
	var words: Array = [{"a": 1}, {"b": 2}]
	PutAway.of(page, [words])
	assert_false(page.visible, "out of sight at once")
	assert_false(page.can_process(), "and deaf")
	assert_true(is_instance_valid(last), "but still there")
	var put := PutAway._now.get_instance_id()
	assert_true(PutAway._now._piece())
	assert_true(is_instance_valid(page), "one piece at a time")
	assert_true(await _goes(page.get_instance_id()))
	assert_true(await _goes(put), "itself too")
	assert_true(words.is_empty(), "and what stood in the list")


func test_what_went_with_something_else_is_passed_over() -> void:
	Motion.force_live = true
	var page := _page(3)
	PutAway.of(page.get_child(0))
	PutAway.of(page)
	page.free()
	var other := _page(1)
	PutAway.of(other)
	assert_true(await _goes(other.get_instance_id()))


func test_without_motion_it_is_gone_with_the_picture() -> void:
	var page := _page(2)
	PutAway.of(page)
	assert_true(page.is_queued_for_deletion())
