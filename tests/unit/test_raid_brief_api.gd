extends GutTest
## Slice SY4b (asked by the raid screen, S8c): two pure briefing questions on BCampaignRaid. `slot_why(id, kind)` = the
## refusal the `slot:ID@KIND` move would give, before the press (credits included); `brief_preview()` = the raid the
## briefing would deploy, without changing the campaign. Proved on the first briefing of the seed 2 golden campaign.

const STOP_AT_BRIEF := 963  # the v45 seed-2 golden: its first bot:brief_slots (v44: 1012)


func before_all() -> void:
	TakeoverFightConfig.proto_replay = true  # PV2: the legacy golden replays like test_campaign_golden (the page's start, no pairs)


func after_all() -> void:
	TakeoverFightConfig.proto_replay = false


func _brief() -> BCampaignSession:
	var r: Dictionary = preload("res://tests/unit/test_campaign_golden.gd").replay("01_seed2_won.json", [], STOP_AT_BRIEF)
	return r["session"]


func _canon(s: BRaidState) -> String:
	var d: Dictionary = BRaidState.normalize(s.to_page())
	d.erase("lv")
	return RaidDigest.canon(d)


func test_slot_why_equals_the_move() -> void:
	var gs: BCampaignSession = _brief()
	assert_eq(gs.c.screen, BCampaignState.SCREEN_BRIEF, "at the briefing")
	var slots: Array = gs.c.rctx.get("slots", [])
	assert_gt(slots.size(), 0, "the briefing has claimed-site slots")
	var kinds: Array = Array(gs.cr.slot_kinds)
	kinds.append("NO_SUCH_KIND")
	var seen: Dictionary = {}
	for sl in slots.duplicate(true):
		for kind in kinds:
			var id: String = String(sl["id"])
			var before: String = JSON.stringify(gs.digest())
			var w: Dictionary = gs.raid.slot_why(id, String(kind))
			assert_eq(JSON.stringify(gs.digest()), before, "slot_why is pure")
			var old: String = String(gs.raid._slot_of(id)["kind"])
			var r: Dictionary = gs.raid.brief_move("slot", "%s@%s" % [id, kind])
			assert_eq(bool(r["ok"]), w.is_empty(), "%s@%s: slot_why says what the move does" % [id, kind])
			if not bool(r["ok"]):
				assert_eq(String(r.get("why", "")), String(w.get("why", "")), "%s@%s: the same refusal code" % [id, kind])
				seen[String(r.get("why", "")) + ":" + String(r.get("rule", ""))] = true
			else:
				seen["ok"] = true
				gs.raid.brief_move("slot", "%s@%s" % [id, old])
	assert_true(seen.has("ok"), "a legal slot change was probed")
	assert_true(seen.has(BCampaignRaid.WHY_SLOT + ":already"), "the slot's own kind is refused")
	assert_true(seen.has(BCampaignRaid.WHY_SLOT + ":no_kind"), "an unknown kind is refused")
	assert_true(String(gs.raid.slot_why("NO_SUCH_SLOT", String(kinds[0])).get("rule", "")) == "no_slot", "an unknown slot is refused")


func test_brief_preview_is_pure() -> void:
	var gs: BCampaignSession = _brief()
	var before: String = JSON.stringify(gs.digest())
	var a: BRaidState = gs.raid.brief_preview()
	var b: BRaidState = gs.raid.brief_preview()
	assert_eq(JSON.stringify(gs.digest()), before, "the preview leaves the campaign as it was")
	assert_eq(_canon(a), _canon(b), "the same campaign gives the same raid")
	assert_eq(_canon(a), _canon(gs.raid.make_raid()["s"]), "the preview is the raid make_raid builds")
