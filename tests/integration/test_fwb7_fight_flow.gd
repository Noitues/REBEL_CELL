extends GutTest
## FWB7 (B3b) flow test of the four-wedge fight screen (scenes/fw/fw_fight.tscn). Golden fight 01 is played through the controller's
## function calls (FwFightController.play / send_it) and reaches test_fwb1_golden's end state, every step's digest equal on the way;
## then the scene itself is driven through the view's signals (a card picked, a wedge clicked, a refused play, SEND IT) to its end panel,
## and the wheel's paint re-bakes only when the board changed.

const GOLDEN_01 := "res://tools/proto_web/export_fourwedge/golden/01_virus_purge_starter_cover_s1_core.json"
const SCENE := "res://scenes/fw/fw_fight.tscn"

var _f: Dictionary = {}


func before_all() -> void:
	_f = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN_01))


func _ctl() -> FwFightController:
	var deck := PackedStringArray()
	for k in _f["deck"]:
		deck.append(String(k))
	return FwFightController.start(String(_f["enemy"]), int(_f["seed"]), String(_f["family"]), String(_f["mode"]), deck)


func test_golden_01_through_the_controller_reaches_the_golden_end_state() -> void:
	var ctl: FwFightController = _ctl()
	assert_true(_same(FwFight.digest(ctl.state), _f["start"]), "start digest")
	var n: int = 0
	for step: Dictionary in _f["steps"]:
		n += 1
		if step.has("play"):
			assert_true(ctl.play(int(step["play"][0]), int(step["play"][1])), "step %d plays %s" % [n, step["card"]])
			assert_eq(ctl.reason, "", "no refusal at step %d" % n)
		else:
			var r: Dictionary = ctl.send_it()
			assert_true(_same(r["board"], step["board"]), "SEND IT board at step %d" % n)
		assert_true(_same(FwFight.digest(ctl.state), step["digest"]), "digest after step %d" % n)
	var end: Dictionary = _f["end"]
	assert_eq(ctl.outcome(), String(end["outcome"]))
	assert_eq(ctl.state.turn, int(end["turn"]))
	assert_true(ctl.is_over())
	assert_eq(ctl.send_it(), {}, "SEND IT after the end does nothing")


func test_a_refused_play_changes_nothing_and_says_why() -> void:
	var ctl: FwFightController = _ctl()
	var before: String = JSON.stringify(FwFight.digest(ctl.state))
	var h: int = 0
	var bad: int = -1
	for i in ctl.state.wedges.size():
		if not FwPlay.can_play(ctl.state, ctl.content, h, i):
			bad = i
			break
	assert_gt(bad, -1, "some wedge refuses the first card")
	assert_false(ctl.play(h, bad))
	assert_ne(ctl.reason, "", "the reason is shown")
	assert_eq(JSON.stringify(FwFight.digest(ctl.state)), before, "nothing changed")
	ctl.state.energy = 0
	assert_false(ctl.play(h, ctl.legal_slots(h)[0] if not ctl.legal_slots(h).is_empty() else 0))
	assert_eq(ctl.reason, TextDb.mark("Not enough energy."))


func test_the_scene_plays_through_its_signals_to_the_end_panel() -> void:
	var screen: FwFightScreen = (load(SCENE) as PackedScene).instantiate()
	add_child_autofree(screen)
	await wait_physics_frames(2)
	screen.start(_ctl())
	var view: FwFightView = screen.view
	var ctl: FwFightController = screen.controller
	assert_eq(view.hand_cards().size(), ctl.state.hand.size(), "one card per hand card")
	# picking a card: legal wedges outlined, the wheel not rebuilt (no bake)
	var bakes: int = FwWedgePaint.bake_count
	var first: Dictionary = _f["steps"][0]
	var h: int = int(first["play"][0])
	view.card_picked.emit(h)
	assert_eq(ctl.picked, h)
	assert_eq(view.overlay.legal_pos.size(), ctl.legal_slots(h).size(), "legal wedges outlined")
	assert_eq(FwWedgePaint.bake_count, bakes, "a pick bakes nothing")
	# a wedge the card refuses: nothing changes, the reason shows
	var energy: int = ctl.state.energy
	var refused: int = -1
	for i in ctl.state.wedges.size():
		if not ctl.legal_slots(h).has(i):
			refused = i
			break
	view.wedge_clicked.emit(ctl.state.pos(refused, ctl.content.cfg))
	assert_eq(ctl.state.energy, energy, "a refused play spends nothing")
	assert_ne(view.reason_label.text, "", "the refusal reads on screen")
	# the golden first play, by clicking its wedge: energy spent, the forecast pen redrawn, no owner changed so no re-bake
	view.wedge_clicked.emit(ctl.state.pos(int(first["play"][1]), ctl.content.cfg))
	assert_true(_same(FwFight.digest(ctl.state), first["digest"]), "the click played the golden move")
	assert_lt(ctl.state.energy, energy, "energy spent")
	assert_gt(view.wheel.pen_mark_count(), 0, "the forecast pen draws")
	assert_eq(FwWedgePaint.bake_count, bakes, "a play that moves no wedge bakes nothing")
	# the rest of golden 01: plays by number key at the wedge, SEND IT by the view's signal
	for i in range(1, (_f["steps"] as Array).size()):
		var step: Dictionary = _f["steps"][i]
		if step.has("play"):
			view.number_key.emit(int(step["play"][0]), ctl.state.pos(int(step["play"][1]), ctl.content.cfg))
		else:
			view.send_it_pressed.emit()
		assert_true(_same(FwFight.digest(ctl.state), step["digest"]), "step %d through the view" % (i + 1))
	assert_eq(ctl.outcome(), String(_f["end"]["outcome"]))
	assert_true(view.end_panel.visible, "the end panel shows")
	assert_true(view.send_button.disabled, "SEND IT is off once the fight is over")
	var ph: PackedStringArray = view.placeholder_ids()
	assert_true(ph.has("AMP") and ph.has("SPIKE"), "cards without kit art show the placeholder face")
	gut.p("FWB7 placeholder faces: %s" % [ph])


## Digest equality as test_fwb1_golden reads it: the golden's numbers come through JSON (floats), so both sides go through JSON.
func _same(a: Variant, b: Variant) -> bool:
	return JSON.parse_string(JSON.stringify(a)) == JSON.parse_string(JSON.stringify(b))
