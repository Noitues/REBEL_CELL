extends GutTest
## FWB20: a hand shown while an earlier hand's face bake is still waiting still gets every face. Before, the older bake loop returned at
## its first await when the hand changed, and the ids behind it stayed marked "tried" with no face (the plain RANGE placeholder).

const SCENE := "res://scenes/fw/fw_fight.tscn"


func _row(id: String) -> Dictionary:
	return {"id": id, "name": id, "cost": 1, "kind": "ATTACK", "readings": [], "playable": true}


func test_a_face_baked_for_an_older_hand_lands_on_every_card_of_the_new_hand() -> void:
	var screen: FwFightScreen = (load(SCENE) as PackedScene).instantiate()
	add_child_autofree(screen)
	await wait_physics_frames(2)
	var view: FwFightView = screen.view
	view._show_hand([_row("FOCUS"), _row("RANGE")], 0)
	view._show_hand([_row("RANGE"), _row("RANGE"), _row("RANGE")], 0)
	var tex := ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	view._apply_face("RANGE", tex)
	var n: int = 0
	for c in view.hand_cards():
		if c.card_id == "RANGE":
			n += 1
			assert_eq(c.face, tex, "every duplicate in the current hand takes the face")
	assert_eq(n, 3)
