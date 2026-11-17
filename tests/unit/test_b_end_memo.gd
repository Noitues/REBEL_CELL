extends GutTest
## Campaign B end screen as the D1 corp file-folder memo (ART_CANDIDATES 3.8, art-pass solace_endscreens v2): the
## memo shows every campaign fact (caption and value) and the headline as its status; won and lost read differently
## (stamp, slip stamp, RE line, survey pencil: looped vs crossed out); the operatives' log lists the crew and the lost;
## the folder and its verbs fit 1280 x 720; the arrival look's timings follow storyboard v4 T11 / T12.

const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const SCENE := "res://scenes/b/b_end.tscn"
const VIEW := Vector2(1280, 720)


func after_each() -> void:
	BView.free_buried()


func _mount(g: BCampaignSession) -> BEndScreen:
	var s := (load(SCENE) as PackedScene).instantiate() as BEndScreen
	var holder := Control.new()
	holder.size = VIEW
	add_child_autofree(holder)
	holder.add_child(s)
	s.setup(g)
	return s


func _lost(kind: String) -> BCampaignSession:
	var g := BCampaignSession.new_campaign(5)
	# the test stands in for the rules' end of a campaign (StreetSession / BCampaignRaid.after_done set these)
	g.c.screen = BCampaignState.SCREEN_END
	g.c.result = "lost"
	g.c.end_kind = kind
	g.c.lost_ops.append("ZED")
	g.c.sites[0]["state"] = "claimed"
	return g


func _kinds(s: BEndScreen) -> Dictionary:
	var k: Dictionary = {}
	for m in s.survey.marks():
		k[String(m["kind"])] = int(k.get(String(m["kind"]), 0)) + 1
	return k


func _check_memo(s: BEndScreen) -> void:
	assert_eq(s.memo_values.size(), s.facts.size(), "one memo row per fact")
	for row in s.facts:
		var l: Label = s.memo_values.get(String(row[0]))
		assert_not_null(l, "memo row for %s" % row[0])
		if l != null:
			assert_eq(l.text, String(row[1]), "memo shows %s" % row[0])
			assert_true(l.is_visible_in_tree(), "%s is visible" % row[0])
	assert_eq(s.status_label.text, s.headline(), "the memo's status is the headline")


func test_a_won_campaign_memo_shows_every_fact() -> void:
	var rp: Dictionary = Golden.replay("01_seed2_won.json")
	assert_eq(String(rp["diff"]), "", "the golden replays")
	var g: BCampaignSession = rp["session"]
	var s := _mount(g)
	await get_tree().process_frame
	_check_memo(s)
	assert_eq(s.stamp.text, s.stamp_word())
	assert_eq(s.slip_stamp.text, tr("ROUTED"))
	assert_eq(s.slip.ticked, 2, "won: two departments read it, the file goes on")
	var k := _kinds(s)
	assert_eq(int(k.get("hq", 0)), 1, "won: the Corp HQ is looped")
	assert_eq(int(k.get("cross", 0)), 0, "won: nothing crossed out")
	var claimed: int = 0
	for st in g.c.sites:
		if String(st["state"]) == "claimed" and String(st["id"]) != BCampaignState.HQ:
			claimed += 1
	assert_eq(int(k.get("loop", 0)), claimed, "every claimed site is looped")
	assert_eq(s.op_log.rows.size(), g.c.crew.size() + g.c.lost_ops.size(), "the log lists the crew and the lost")
	var view := Rect2(Vector2.ZERO, VIEW)
	for key in ["new", "replay", "close"]:
		assert_true(view.encloses((s.buttons[key] as Button).get_global_rect()), "%s inside the screen" % key)
	assert_true(view.encloses(s.survey.get_global_rect()), "the survey print inside the screen")
	assert_true(s.armed, "headless: the verbs are armed at once")


func test_each_lost_memo_differs_from_the_won_one() -> void:
	var words: Dictionary = {}
	for kind in ["boss", "cell"]:  # "hq" (HQ integrity 0) is the T11 dossier: test_sc3b_end_dossier
		var g := _lost(kind)
		var s := _mount(g)
		await get_tree().process_frame
		_check_memo(s)
		assert_eq(s.slip_stamp.text, tr("FILED"), "%s: FILED" % kind)
		assert_eq(s.slip.ticked, s.slip.departments.size(), "%s: every department ticked" % kind)
		assert_ne(s.stamp.text, tr("AT LARGE"), "%s: not the won stamp" % kind)
		words[s.stamp.text] = true
		var k := _kinds(s)
		assert_eq(int(k.get("cross", 0)), 1, "%s: the claimed site is crossed out" % kind)
		assert_eq(int(k.get("hq", 0)), 0, "%s: the Corp HQ is not looped" % kind)
		var lost_row: Dictionary = s.op_log.rows[s.op_log.rows.size() - 1]
		assert_true(bool(lost_row["lost"]) and String(lost_row["name"]) == "ZED", "%s: the lost operative is logged as lost" % kind)
		assert_eq((s.memo_values[tr("Operatives lost")] as Label).text, "ZED")
	assert_eq(words.size(), 2, "each way to lose has its own stamp")


func test_the_arrival_follows_the_storyboard() -> void:
	var L := BEndLook.shared()
	assert_not_null(L, "content/config/b_end_look.tres loads as BEndLook")
	assert_almost_eq(L.drop_s_lost, 0.5, 0.001, "T11: the folder slides 0.40-0.90 s")
	assert_almost_eq(L.drop_s_won, 0.9, 0.001, "T12: the folder 1.4-2.3 s")
	assert_almost_eq(L.drop_px, 140.0, 0.001, "T11: it slides down 140 px")
	assert_almost_eq(L.tilt_from, -4.0, 0.001)
	assert_almost_eq(L.tilt_to, -2.0, 0.001, "tilting -4 to -2 deg")
	assert_true(L.stamp_s_lost < L.arm_s_lost and L.stamp_s_won < L.arm_s_won, "the stamp lands before the verbs arm")
	assert_true(L.fade_s <= 0.3, "reduced motion is a cross-fade under the 0.3 s cap")
	for p in [L.manila_path, L.stock_path, L.picture_fallback]:
		assert_true(ResourceLoader.exists(p), "asset %s exists" % p)
	for k in L.picture_by_corp:
		assert_true(ResourceLoader.exists(String(L.picture_by_corp[k])), "survey picture of %s exists" % k)
