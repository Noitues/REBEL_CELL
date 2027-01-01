extends GutTest
## FWB26: six rim chips against every wedge type's own glyph boxes (icon per type, value, HP), ours and corp style.
## Report-only layout: the cases that currently fail the "value clear" rule are asserted to still fail (known, FWB26), so a layout
## change that fixes them shows up here (update the list then). HP must always be clear; only DEFEND reaches past the icon tip.

const TYPES: Array[String] = ["ATTACK", "DEFEND", "HEAL", "STATUS"]
const KNOWN_DEEP_ICON: Array[String] = ["DEFEND"]
const ANGLES: Array[float] = [-90.0, 0.0, 90.0, 180.0]


func test_hp_clear_on_every_type_and_angle() -> void:
	for t in TYPES:
		for ours in [true, false]:
			for a in ANGLES:
				var r: Dictionary = FwChipClearance.measure(t, ours, true, 6, a)
				assert_false(r["hp"], "%s ours=%s a=%d: a chip touches the HP" % [t, ours, a])


func test_icon_reach_is_tip_only_except_known() -> void:
	for t in TYPES:
		var r: Dictionary = FwChipClearance.measure(t, true, true, 6, -90.0)
		assert_eq(bool(r["icon_deep"]), t in KNOWN_DEEP_ICON, "%s icon reach" % t)


func test_value_touch_known_and_absent_when_no_value() -> void:
	for t in TYPES:
		for ours in [true, false]:
			assert_true(FwChipClearance.measure(t, ours, true, 6, -90.0)["value"], "%s ours=%s value box touched (known, FWB26)" % [t, ours])
			assert_false(FwChipClearance.measure(t, ours, false, 6, -90.0)["value"], "%s no value glyph drawn" % t)


func test_three_chips_clear_everything() -> void:
	for t in TYPES:
		var r: Dictionary = FwChipClearance.measure(t, true, true, 3, -90.0)
		assert_false(r["value"] or r["hp"] or r["icon_deep"], "%s with 3 chips" % t)
