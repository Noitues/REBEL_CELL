extends GutTest
## No card lies on a place they come for: not on its sign, its name or its hearts.

const DIR := "res://tools/raid_board_lab/fixtures/"

static var _city: RaidBoardCity


func before_all() -> void:
	_city = RaidBoardCity.read(DIR + "city.json")


func after_all() -> void:
	_city = null


## Every card on the right that can be seen, by its name.
func _cards(view: RaidBoardView) -> Dictionary[String, Rect2]:
	var out: Dictionary[String, Rect2] = {}
	var to := view.get_global_transform().affine_inverse()
	for c: Control in view.cards.values() + view.extra_cards.values() + [view.page_tab]:
		if c.is_visible_in_tree() and c.size.y > 0.0:
			out["%s" % c.get("kind") if c is RaidBoardCard else "PAGE"] = to * c.get_global_rect()
	return out


func test_no_card_lies_on_a_place_they_come_for() -> void:
	var extras := 0
	for file: String in ["raid_crush.json", "raid_good.json", "raid_close2.json", "raid_close3.json", "raid_last.json"]:  # in the first two the place lies far to the right
		var view := RaidBoardView.new()
		add_child(view)
		view.size = Vector2(1280, 720)
		var model := RaidBoardModel.read(DIR + file, _city, RaidBoardBook.read(DIR + "book.json"))
		var at := -1
		for f in model.frames.size():
			if model.frames[f]["phase"] == "run":
				at = f
				break
		var some: Array = (model.frames[at]["roadblocks"] as Array) + [0.0]  # the container is in hand, whatever this raid had
		model.frames[at]["extras"] = {"yard": {"left": 1, "streets": some, "off": []}}
		view.open(model, at)
		view.event.off = true
		for n in 3:
			view._process(0.5)
			await get_tree().process_frame
		var marks := view.marks
		var cards := _cards(view)
		extras += int(cards.has("YARD"))
		for i in (model.data["sites"] as Array).size():
			if marks.aimed_at(i) < 0 or marks._over_now:
				continue
			var on := marks.site_pixel(i)
			var boxes := {"sign": Rect2(on, Vector2.ZERO).grow(marks.site_r(i)), "plate": marks.heaps.name_box(on, model.data["sites"][i]["name"])}
			for what: String in boxes:
				for card in cards:
					assert_false(cards[card].intersects(boxes[what]), "%s: %s on the %s of %s" % [file, card, what, model.data["sites"][i]["name"]])
		view.free()
	assert_gt(extras, 4, "the container is there")
