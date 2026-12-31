extends GutTest
## FWB45 (art NF37): one name everywhere. Every displayed talent name (the baked wheel tag, the tray sticker, the pick panel / icon row
## through TalentW2Text, the archive and the kit's own row) equals the content name (content_names.json, the archive's display_name) for
## all 73, and the 12 cross-trained copies carry their badge AFTER the name (anchors in the look json for the thin rings, in ui.json for
## the tray; both baked into the pngs, nothing to draw).

const NAMES_PATH := "res://assets/fw/kit/talent_wheel/content_names.json"
var _names: Dictionary = {}
var _talent_ids: Dictionary = {}


func before_all() -> void:
	_names = (JSON.parse_string(FileAccess.get_file_as_string(NAMES_PATH)) as Dictionary)["names"]
	for id in TalentWheel2.cfg().w2_talents:
		if TalentWheelUi.has(String(id)):
			_talent_ids[TalentWheelUi.key_of(String(id))] = String(id)


func test_the_kit_is_nf37_and_names_73() -> void:
	assert_eq(String(TalentWheelLook.data()["version"]), "nf37")
	assert_eq(String(TalentWheelUi.data()["version"]), "nf37")
	assert_eq(_names.size(), 73)
	assert_eq(_talent_ids.size(), 73, "every kit key is a wheel talent")


func test_every_displayed_name_equals_the_content_name() -> void:
	var bad: PackedStringArray = PackedStringArray()
	for key in _names:
		var want: String = String(_names[key])
		var id: String = String(_talent_ids.get(key, ""))
		if id == "":
			bad.append("%s: no wheel talent" % key)
			continue
		var look_name: String = String(((TalentWheelLook.data()["talents"] as Dictionary)[key] as Dictionary)["name"])
		var tray_name: String = TalentWheelUi.name_text(key)
		var words: String = TalentW2Text.name_of(id)
		if look_name != want:
			bad.append("%s look %s != %s" % [key, look_name, want])
		if tray_name != want:
			bad.append("%s tray %s != %s" % [key, tray_name, want])
		if words != want:
			bad.append("%s words %s != %s" % [key, words, want])
		for slot in ((TalentWheelLook.data()["names"] as Dictionary)[key] as Dictionary):
			var lines: Array = (((TalentWheelLook.data()["names"] as Dictionary)[key] as Dictionary)[slot] as Dictionary)["lines"]
			if " ".join(PackedStringArray(lines)) != want:
				bad.append("%s %s baked %s != %s" % [key, slot, lines, want])
	assert_eq(bad.size(), 0, "\n".join(bad))


func test_the_nine_that_differed_read_the_content_name_now() -> void:
	var want: Dictionary = {"W_ACID": "ACID TIPS", "W_EDGE": "SHARP EDGE", "W_FUSE": "SHORT FUSE", "W_GHOST": "GHOST HAND", "W_PATCH": "PATCH KIT",
		"W_SANDBAG": "SANDBAGS", "W_SPIKE": "JAM SPIKE", "W_TRIGGER": "HAIR TRIGGER", "W_WRECK": "WRECKING CREW"}
	for key in want:
		assert_eq(TalentW2Text.name_of(String(_talent_ids[key])), want[key], key)


func test_a_copy_wears_its_signatures_name() -> void:
	for key in _names:
		if String(key).begins_with("CT_"):
			assert_eq(String(_names[key]), String(_names[String(key).substr(3)]), "%s = its signature" % key)


func test_the_copy_badge_sits_after_the_name_on_the_thin_rings() -> void:
	var copies: int = 0
	for key in _names:
		if not String(key).begins_with("CT_"):
			continue
		copies += 1
		var slots: Dictionary = (TalentWheelLook.data()["names"] as Dictionary)[key]
		assert_eq(slots.size(), 6, key)
		for slot in slots:
			var s: Dictionary = slots[slot]
			assert_true(s.has("badge"), "%s %s has a badge anchor" % [key, slot])
			var b: Dictionary = s["badge"]
			assert_gt(float(b["d_game"]), 0.0)
			assert_true(b.has("rot_deg"))
			# the anchor lies inside the slot's name box (game px, wheel centre origin)
			assert_between(float(b["x"]), float(s["x"]) - 40.0, float(s["x"]) + float(s["w"]) + 40.0, "%s %s badge x in the name box" % [key, slot])
			assert_between(float(b["y"]), float(s["y"]) - 40.0, float(s["y"]) + float(s["h"]) + 40.0, "%s %s badge y in the name box" % [key, slot])
	assert_eq(copies, 12)
	# a plain talent has no badge anchor
	for slot in ((TalentWheelLook.data()["names"] as Dictionary)["AP"] as Dictionary):
		assert_false((((TalentWheelLook.data()["names"] as Dictionary)["AP"] as Dictionary)[slot] as Dictionary).has("badge"))


func test_the_copy_badge_sits_after_the_name_in_the_tray() -> void:
	var copies: int = 0
	for key in _names:
		var row: Dictionary = TalentWheelUi.name_row(String(key))
		if not String(key).begins_with("CT_"):
			assert_false(row.has("badge_sticker"), "%s has no badge" % key)
			continue
		copies += 1
		var b: Dictionary = row["badge_sticker"]
		var c: Array = b["centre"]
		var tw: float = float((row["text_wh"] as Array)[0])
		assert_gt(float(c[0]), tw * 0.2, "%s: the badge is right of the name's middle (after it)" % key)
		assert_lte(float(c[0]) + float(b["d"]) * 0.5, float(row["w"]) - float((row["anchor"] as Array)[0]) + 2.0, "%s: inside the png" % key)
		# the lines hold the name only: no badge letter before it
		assert_eq(" ".join(PackedStringArray(row["lines"])), String(_names[key]))
	assert_eq(copies, 12)


## FWB44's name numbers against the corrected NF32 README: cap 30..38, a sticker's height = max(74, text height + 36).
func test_the_tray_numbers_follow_the_corrected_readme() -> void:
	for key in _names:
		var row: Dictionary = TalentWheelUi.name_row(String(key))
		var cap: int = int(row["cap_px"])
		assert_between(cap, 30, 38, "%s cap" % key)
		var th: float = float((row["text_wh"] as Array)[1])
		var want_h: int = maxi(74, int(round(th + 36.0)))
		assert_almost_eq(float((row["major_sticker"] as Array)[1]), float(want_h), 1.5, "%s MAJOR height max(74, text + 36)" % key)
