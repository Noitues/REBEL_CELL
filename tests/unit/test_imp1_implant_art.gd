extends GutTest
## IMP1 (art NF42): every b_implant_* content id resolves to a sticker (PerkArt via perks_nf42.json game_id, the 14 older by prefix),
## so the letter-chip fallback is unreachable; the map's own rows all resolve.

const IMPLANT_DIR := "res://content/b/implant/"


func _ids() -> Array[String]:
	var out: Array[String] = []
	var d: DirAccess = DirAccess.open(IMPLANT_DIR)
	if d == null:
		return out
	for f in d.get_files():
		var n: String = f.trim_suffix(".remap").trim_suffix(".tres")
		if n.begins_with("b_implant_"):
			out.append(n)
	out.sort()
	return out


func test_all_63_implants_have_a_sticker() -> void:
	var ids: Array[String] = _ids()
	assert_eq(ids.size(), 63, "63 implant content files")
	var missing: Array[String] = []
	for id in ids:
		if not PerkArt.has(id):
			missing.append(id)
	assert_eq(missing, [] as Array[String], "implants without a sticker")


func test_map_rows_resolve_to_their_files() -> void:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PerkArt.MAP_PATH))
	assert_eq((j["perks"] as Array).size(), 49, "49 NF42 rows")
	for row in j["perks"]:
		assert_eq(PerkArt.key_of(String(row["game_id"])), String(row["id"]), String(row["game_id"]))
		assert_true(PerkArt.has(String(row["game_id"])), String(row["game_id"]))
