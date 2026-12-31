extends GutTest
## SV1 (SY29 view NEEDS): what the screens show is what the move charges. The implant chips carry "active when <operative> runs the street"; the raid place model reads the reach lever of a device kind from content.

func test_place_model_reads_reach_levers_from_content() -> void:
	var lv: BRaidConfigData = load("res://content/config/b_raid_config.tres") as BRaidConfigData
	for kind in ["sentry", "beacon", "lure", "mast", "drone"]:
		assert_true((kind + "_reach") in lv, "%s has a reach lever" % kind)
		assert_gt(int(lv.get(kind + "_reach")), 0)
	for kind in ["barricade", "gate", "mine", "tar", "shock", "decoy"]:
		assert_false((kind + "_reach") in lv, "%s has no reach lever" % kind)
