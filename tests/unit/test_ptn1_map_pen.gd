extends GutTest
## PTN1 (designer review 2026-11-25, NR16 / NR19 / CY8): the netrun map pen's states and inks (visited yellow, past / unreachable
## gray, next orange, ahead white), every link a pen path, the room stickers carrying the room word only, and the ROSTER notebook.


func test_ink_of_by_state() -> void:
	assert_eq(NetrunN3dMarks.ink_of(&"visited"), GreasePencilMark.Ink.PLAN, "visited yellow")
	assert_eq(NetrunN3dMarks.ink_of(&"past"), GreasePencilMark.Ink.GRAY, "past gray")
	assert_eq(NetrunN3dMarks.ink_of(&"next"), GreasePencilMark.Ink.PLAN_NETRUN, "next orange")
	assert_eq(NetrunN3dMarks.ink_of(&"ahead"), GreasePencilMark.Ink.NOTE, "ahead white")


func test_outline_state_of_a_room() -> void:
	assert_eq(NetrunLayerStack._outline_state({"state": "walked"}), "visited")
	assert_eq(NetrunLayerStack._outline_state({"state": "current"}), "visited")
	assert_eq(NetrunLayerStack._outline_state({"state": "walked", "cut": true}), "past", "cut off: gray")
	assert_eq(NetrunLayerStack._outline_state({"state": "next"}), "next")
	assert_eq(NetrunLayerStack._outline_state({"state": "ahead"}), "ahead")


func test_every_link_has_a_leg_state() -> void:
	assert_eq(NetrunDioramaBridge._leg_state("walked", "current"), "past", "behind us")
	assert_eq(NetrunDioramaBridge._leg_state("current", "next"), "next")
	assert_eq(NetrunDioramaBridge._leg_state("next", "ahead"), "ahead", "future reachable")
	assert_eq(NetrunDioramaBridge._leg_state("ahead", "ahead"), "ahead")
	assert_eq(NetrunDioramaBridge._leg_state("ahead", "ahead", true), "past", "unreachable: gray")


func test_a_pick_sticker_says_the_room_word_only() -> void:
	var marks := NetrunN3dMarks.new()
	marks.size = Vector2(1280, 720)
	add_child_autofree(marks)
	var room := Rect2(400, 300, 220, 90)
	marks.lay([], [], [{"kind": "pick", "number": 2, "text": "ROUTER", "side": "inside", "pad": 6.0, "min_k": 0.8, "tilt": -3.5,
		"room": room, "at": room.position}], Rect2(Vector2.ZERO, marks.size))
	await wait_frames(2)
	assert_eq(marks.stickers.size(), 1)
	var v := marks.stickers[0] as VinylSticker
	assert_not_null(v, "a vinyl sticker, not a numbered plate")
	assert_eq(v.text, "ROUTER", "the word, no number")
	assert_eq(v.fill, VinylSticker.Fill.YELLOW, "black on yellow")


func test_the_roster_notebook_is_a_button() -> void:
	var nb := ClosedNotebook.new("ROSTER")
	add_child_autofree(nb)
	var hit: Array[int] = [0]
	nb.pressed.connect(func() -> void: hit[0] += 1)
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	nb._gui_input(ev)
	assert_eq(hit[0], 1, "a click sends pressed")
	assert_eq(nb.title, "ROSTER")
