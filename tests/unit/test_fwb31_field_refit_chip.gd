extends GutTest
## FWB31: the FIELD REFIT status chip (art NF12). A wedge with `sr` > 0 (a kept mode, v24) draws exactly one chip, last in the chip row,
## count = sr (the further turns the mode stays after this one); sr = 0 draws none; the chip follows the real `advance` (sr - 1).

var _c: FwContent = null


func before_all() -> void:
	_c = FwContent.shared()


func _fight() -> FwState:
	var deck := PackedStringArray()
	for q in range(10):
		deck.append("AMP")
	var s: FwState = FwFight.new_fight(_c, "intake", 1, "virus", deck, "")
	for w in s.wedges:
		for k in _c.status_ids:
			w.st[k] = 0
		w.b = PackedStringArray()
	s.hand.clear()
	return s


func _corp(s: FwState) -> int:
	for i in s.wedges.size():
		if s.wedges[i].o == "C":
			return i
	return -1


func _refit_chips(s: FwState, i: int) -> Array:
	var out: Array = []
	for c: Array in FwWheelSvg.chips(FwWheelModel.wedge_of(s, _c, i)):
		if c[0] == FwWheelKitSticker.REFIT_KIND:
			out.append(c)
	return out


func test_sr_draws_one_chip_with_count_last() -> void:
	var s: FwState = _fight()
	var i: int = _corp(s)
	s.wedges[i].sd = 1
	s.wedges[i].sr = 2
	s.wedges[i].st["VIRUS"] = 3
	var cs: Array = FwWheelSvg.chips(FwWheelModel.wedge_of(s, _c, i))
	assert_eq(_refit_chips(s, i).size(), 1)
	assert_eq(cs[cs.size() - 1][0], FwWheelKitSticker.REFIT_KIND, "FIELD REFIT is last")
	assert_eq(int(cs[cs.size() - 1][1]), 2, "the count is sr")
	assert_eq(cs[0][0], "VIRUS", "the chips before it keep their order")


func test_sr_zero_draws_none() -> void:
	var s: FwState = _fight()
	var i: int = _corp(s)
	s.wedges[i].sd = 1
	assert_eq(_refit_chips(s, i).size(), 0)


func test_variant_per_side_and_markup() -> void:
	for style: String in ["print", "slap"]:
		var svg: String = FwWheelSvg.status_sticker(0, 0, FwWheelKitSticker.REFIT_KIND, 2, style, "t", false, 1.0)
		assert_ne(svg, "", style)
		assert_true(svg.contains(">2<"), "%s carries the count" % style)
	var a: String = FwWheelSvg.status_sticker(0, 0, FwWheelKitSticker.REFIT_KIND, 2, "print", "t", false, 1.0)
	var b: String = FwWheelSvg.status_sticker(0, 0, FwWheelKitSticker.REFIT_KIND, 2, "slap", "t", false, 1.0)
	assert_ne(a, b, "corp (print / inverted) differs from ours (slap)")


func test_preview_equals_real_across_advance() -> void:
	var s: FwState = _fight()
	var i: int = _corp(s)
	s.wedges[i].sd = 1
	s.wedges[i].sr = 2
	var f: Dictionary = FwResolver.forecast(s, _c)
	var pre: FwState = f["after"]
	var shown: int = int(FwWheelModel.wedge_of(pre, _c, i)["refit"])
	assert_eq(shown, 2, "the preview keeps sr until the wheel turns")
	FwResolver.end_turn(s, _c)
	if s.outcome != "":
		pending("fight ended")
		return
	assert_eq(int(FwWheelModel.wedge_of(s, _c, i)["refit"]), shown - 1, "the real advance lowers sr once")
	assert_eq(_refit_chips(s, i).size(), 1)
	assert_eq(int(_refit_chips(s, i)[0][1]), 1)
	FwFight.advance(s, _c)
	assert_eq(_refit_chips(s, i).size(), 0, "sr 0: no chip (the mode holds this last turn)")
	assert_eq(s.wedges[i].sd, 1)
	FwFight.advance(s, _c)
	assert_eq(s.wedges[i].sd, 0, "the next turn the mode clears")
