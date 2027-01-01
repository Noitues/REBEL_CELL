extends GutTest
## RU1: every raid unit kind in content has an icon type, and every type / state / hp file the view can ask for is baked.

const CORPS: Array[String] = ["meridian", "solace", "halcyon", "orbital", "rebel_cell"]
const NEW_TYPES: Array[String] = ["walker", "walker_shield", "rover", "crawler", "swarm", "swarm2", "swarm1"]
const STATUSES: Array[String] = ["", "slowed", "frozen"]


func test_every_unit_kind_has_a_unit_types_entry() -> void:
	var look: RaidLook = RaidLook.shared()
	for kind in RaidContent.shared().units:
		assert_true(look.unit_types.has(String(kind)), "unit %s has a unit_types entry" % kind)
	assert_eq(RaidLookMarks.unit_type(look, "A"), RaidVehicle.WALKER)
	assert_eq(RaidLookMarks.unit_type(look, "Z"), RaidVehicle.ROVER)
	assert_eq(RaidLookMarks.unit_type(look, "K"), RaidVehicle.CRAWLER)
	assert_eq(RaidLookMarks.unit_type(look, "N"), RaidVehicle.SWARM)


func test_every_type_state_and_hp_file_exists() -> void:
	var missing: Array[String] = []
	for corp in CORPS:
		for t in NEW_TYPES:
			for st in STATUSES:
				for step in RaidVehicle.HP_STEPS:
					var p := RaidVehicle.path_of(t, StringName(corp), float(step) / 100.0, st)
					if not ResourceLoader.exists(p):
						missing.append(p)
			var up := RaidVehicle.path_of(t, StringName(corp), 1.0, "", true)
			if not ResourceLoader.exists(up):
				missing.append(up)
		var hidden := RaidVehicle.path_of(RaidVehicle.ROVER_HIDDEN, StringName(corp), 0.3, "frozen")
		if not ResourceLoader.exists(hidden):
			missing.append(hidden)
	assert_eq(missing, [] as Array[String], "all new icon variants are baked")


func test_hidden_rover_path_ignores_hp_and_status() -> void:
	assert_eq(RaidVehicle.path_of(RaidVehicle.ROVER_HIDDEN, &"solace", 0.2, "slowed"), RaidVehicle.DIR + "solace_rover_hidden.png")
	assert_not_null(RaidVehicle.texture(RaidVehicle.ROVER_HIDDEN, &"solace"))
