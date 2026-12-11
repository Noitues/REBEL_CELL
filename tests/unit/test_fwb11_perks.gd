extends GutTest
## FWB11: talents and implants as fight rules (ENGINE_ORDER G). The 26 perk golden fights replay under their own perks / holster / en_bonus
## (test_fwb1_golden counts them); here: every perk the export lists as proven changes its fight's end digest when removed, the forecast of
## every SEND IT equals the real one with perks held, only FIGHT-state ids are held, and a seeded replay under perks is the same twice.

const GOLDEN := "res://tools/proto_web/export_fourwedge/golden/"
const CFG_NAMES: Dictionary = {"sideEffect": "side_effect", "bootJam": "boot_jam", "bootJamNeedle": "boot_jam_needle", "haywireNeedle": "haywire_needle", "shortCircuit": "short_circuit"}

var _content: FwContent = null


func before_all() -> void:
	_content = FwContent.shared()


func _fights() -> Array:
	var out: Array = []
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN + "index.json"))
	for row in index["fights"]:
		if (row.get("perks", []) as Array).is_empty() or (row.get("unique_proven") != null and String(row["unique_proven"]) != ""):
			continue  # the unique fights have their own test (test_fwb13_uniques)
		var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN + String(row["file"])))
		f["proven"] = row.get("perks_proven", [])
		f["file"] = row["file"]
		out.append(f)
	return out


func _content_with(cfg: Dictionary) -> FwContent:
	if cfg.is_empty():
		return _content
	var c := FwContent.new()
	c.cfg = _content.cfg.duplicate(true)
	c.enemies = _content.enemies
	c.cards = _content.cards
	c.perks = _content.perks
	c.families = _content.families
	c.status_ids = _content.status_ids
	c.statuses = _content.statuses
	for k in cfg.keys():
		c.cfg.set(String(CFG_NAMES.get(k, String(k))), int(cfg[k]))
	return c


## Plays the golden's moves on a fight started with `perks` (a refused play is skipped). Returns {digest, forecast_ok}.
func _run(f: Dictionary, perks: Array) -> Dictionary:
	var content: FwContent = _content_with(f["cfg"])
	var deck := PackedStringArray()
	for k in f["deck"]:
		deck.append(String(k))
	var s: FwState = FwFight.new_fight(content, String(f["enemy"]), int(f["seed"]), String(f["family"]), deck, String(f["mode"]), -1,
		{"perks": perks, "holster": String(f.get("holster", "")), "en_bonus": int(f.get("en_bonus", 0))})
	var forecast_ok: bool = true
	for step in f["steps"]:
		if s.outcome != "":
			break
		if step.has("play"):
			FwPlay.play(s, content, int(step["play"][0]), int(step["play"][1]))
		else:
			var fc: Dictionary = FwResolver.forecast(s, content)
			var r: Dictionary = FwResolver.end_turn(s, content)
			if JSON.stringify(fc["board"]) != JSON.stringify(r["board"]) or JSON.stringify(fc["events"]) != JSON.stringify(r["events"]):
				forecast_ok = false
	return {"digest": JSON.stringify(FwFight.digest(s)), "forecast_ok": forecast_ok}


func test_every_proven_perk_changes_its_fights_end_digest_when_removed() -> void:
	var proven: int = 0
	var fights: Array = _fights()
	assert_eq(fights.size(), 37, "37 perk fights (v24)")
	for f in fights:
		var full: Dictionary = _run(f, f["perks"])
		for id in f["proven"]:
			var rest: Array = (f["perks"] as Array).duplicate()
			rest.erase(id)
			var without: Dictionary = _run(f, rest)
			if String(without["digest"]) == String(full["digest"]):
				fail_test("%s: removing %s does not change the end digest" % [f["file"], id])
			else:
				proven += 1
	assert_gt(proven, 70, "the export proves the FIGHT perks across the fights")


func test_the_forecast_equals_the_real_send_it_with_perks_held() -> void:
	for f in _fights():
		assert_true(bool(_run(f, f["perks"])["forecast_ok"]), "%s: forecast board and events" % f["file"])


func test_a_seeded_replay_under_perks_is_the_same_twice() -> void:
	var f: Dictionary = _fights()[0]
	assert_eq(_run(f, f["perks"])["digest"], _run(f, f["perks"])["digest"])


func test_only_fight_state_perks_are_held() -> void:
	var deck := PackedStringArray(["AMP", "AMP", "AMP", "RANGE", "RANGE", "RANGE", "OVERCLOCK", "SPIKE", "SPIKE", "VIRUS"])
	var s: FwState = FwFight.new_fight(_content, "intake", 1, "virus", deck, "", -1, {"perks": ["EXEC", "PACK", "CROSS", "I_DEADMAN", "I_PLATED", "I_REGULATOR", "NOPE"]})
	assert_eq(s.pk.keys(), ["EXEC", "I_DEADMAN", "I_PLATED"], "SEAM, INPUT and unknown ids are not rules; v24 builds DEADMAN and PLATED")
	var counts: Dictionary = {}
	for p in _content.perks.values():
		counts[(p as FwPerkData).state] = int(counts.get((p as FwPerkData).state, 0)) + 1
	assert_eq(int(counts["FIGHT"]), 105, "v24: every perk the export marks FIGHT (only REGULATOR stays dropped)")


func test_without_perks_the_counters_still_count_plays_and_takes() -> void:
	var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN + "01_virus_purge_grown_cover_s1_core.json"))
	var deck := PackedStringArray()
	for k in f["deck"]:
		deck.append(String(k))
	var s: FwState = FwFight.new_fight(_content, String(f["enemy"]), int(f["seed"]), String(f["family"]), deck, String(f["mode"]))
	for step in f["steps"]:
		if step.has("play"):
			FwPlay.play(s, _content, int(step["play"][0]), int(step["play"][1]))
			break
	assert_eq(int(s.tk.get("plays", 0)), 1)
	assert_true(s.pk.is_empty())
