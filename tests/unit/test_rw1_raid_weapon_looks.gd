extends GutTest
## RW1: every raid weapon key (content and the eight C6 keys) has a glyph that exists, and every unit status the ring can carry
## has a baked file for every unit type, corp and hp step.

const C6_KEYS: Array[String] = ["EMP", "WORMP", "GAUSS", "SONIC", "CRYO", "THERM", "TESLA", "PRISM"]
const CORPS: Array[String] = ["meridian", "solace", "halcyon", "orbital", "rebel_cell"]
const TYPES: Array[String] = ["fast", "heavy", "special", "flying", "walker", "walker_shield", "rover", "crawler", "swarm", "swarm2", "swarm1"]


func _glyph_exists(look: RaidLook, id: String) -> bool:
	return ResourceLoader.exists(look.glyph_dir + id + ".png")


func test_every_weapon_key_has_a_glyph_file() -> void:
	var look: RaidLook = RaidLook.shared()
	var keys: Array[String] = C6_KEYS.duplicate()
	for k in RaidContent.shared().weapons:
		if not keys.has(String(k)):
			keys.append(String(k))
	var missing: Array[String] = []
	for key in keys:
		var id: String = RaidLookMarks.weapon_glyph(look, RaidContent.shared(), key)
		if not look.weapon_glyphs.has(key) or not _glyph_exists(look, id):
			missing.append("%s -> %s" % [key, id])
	assert_eq(missing, [] as Array[String], "every weapon key has a configured glyph that exists")


func test_c6_glyphs_are_distinct_files() -> void:
	var look: RaidLook = RaidLook.shared()
	var seen: Dictionary = {}
	for key in C6_KEYS:
		var id: String = String(look.weapon_glyphs.get(key, ""))
		assert_eq(id, "raid_" + key.to_lower(), "%s glyph id" % key)
		assert_false(seen.has(id), "%s unique" % id)
		seen[id] = true


func test_every_status_file_exists_for_every_type() -> void:
	var missing: Array[String] = []
	for corp in CORPS:
		for t in TYPES:
			for st in RaidVehicle.STATUSES:
				for step in RaidVehicle.HP_STEPS:
					var p := RaidVehicle.path_of(t, StringName(corp), float(step) / 100.0, st)
					if not ResourceLoader.exists(p):
						missing.append(p)
	assert_eq(missing, [] as Array[String], "all status variants are baked")


func test_status_constants_match_file_names() -> void:
	assert_eq(RaidVehicle.path_of(RaidVehicle.FAST, &"solace", 1.0, RaidVehicle.STATUS_STUNNED), RaidVehicle.DIR + "solace_fast_stunned_hp100.png")
	assert_eq(RaidVehicle.path_of(RaidVehicle.SWARM, &"halcyon", 0.5, RaidVehicle.STATUS_DISRUPTED), RaidVehicle.DIR + "halcyon_swarm_disrupted_hp050.png")


## RW2: the two C6b glyph files exist and are in the manifest (the POD / ORBIT content rows come with the port sync).
func test_c6b_glyph_files_exist_and_are_in_manifest() -> void:
	var look: RaidLook = RaidLook.shared()
	var mf: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(look.glyph_dir + "manifest.json"))
	for id in ["raid_pod", "raid_orbit"]:
		assert_true(ResourceLoader.exists(look.glyph_dir + id + ".png"), "%s file" % id)
		assert_true((mf["files"] as Dictionary).has(id + ".png"), "%s in manifest" % id)
