extends GutTest
## FWB18a flow test: hovering a hand card enlarges it (drawn over its neighbours, inside the frame), leaving restores it, and a pick
## still goes through while hovered.

const GOLDEN_01 := "res://tools/proto_web/export_fourwedge/golden/01_virus_purge_starter_cover_s1_core.json"
const SCENE := "res://scenes/fw/fw_fight.tscn"


func test_hover_enlarges_inside_the_frame_and_leaving_restores() -> void:
	var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN_01))
	var deck := PackedStringArray()
	for k in f["deck"]:
		deck.append(String(k))
	var screen: FwFightScreen = (load(SCENE) as PackedScene).instantiate()
	add_child_autofree(screen)
	await wait_physics_frames(2)
	screen.start(FwFightController.start(String(f["enemy"]), int(f["seed"]), String(f["family"]), String(f["mode"]), deck))
	await wait_physics_frames(2)
	var view: FwFightView = screen.view
	var cards: Array[FwHandCard] = view.hand_cards()
	assert_gt(cards.size(), 1)
	var c: FwHandCard = cards[0]
	var rest: Vector2 = c.size
	var at: Vector2 = c.position
	assert_false(c.is_hovered)
	c.mouse_entered.emit()
	assert_true(c.is_hovered, "hover sets the flag")
	assert_gt(c.z_index, cards[1].z_index, "drawn over its neighbours")
	var r := Rect2(Vector2(0, 0), Vector2(FwHandCard.CARD_PX, FwHandCard.CARD_PX))
	var e: Rect2 = c.hover_rect(r)
	assert_almost_eq(e.size.x, FwHandCard.CARD_PX * FwHandCard.HOVER_SCALE, 0.01, "scaled by the named constant")
	var abs_pos: Vector2 = view.hand_box.position + c.position + e.position
	assert_true(FwHandCard.FRAME_RECT.encloses(Rect2(abs_pos, e.size)), "inside the frame")
	assert_eq(c.size, rest, "the row layout does not change")
	assert_eq(c.position, at)
	c.mouse_exited.emit()
	assert_false(c.is_hovered, "leaving restores")
	assert_eq(c.z_index, 0)
	# a pick still goes through while hovered
	var got: Array[int] = []
	view.card_picked.connect(func(i: int) -> void: got.append(i))
	c.mouse_entered.emit()
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	c._gui_input(ev)
	assert_eq(got, [0] as Array[int], "click picks while enlarged")
	# the rightmost card is clamped inside the frame too
	var last: FwHandCard = view.hand_cards()[view.hand_cards().size() - 1]
	var le: Rect2 = last.hover_rect(r)
	var la: Vector2 = view.hand_box.position + last.position + le.position
	assert_true(FwHandCard.FRAME_RECT.encloses(Rect2(la, le.size)), "right edge inside the frame")
