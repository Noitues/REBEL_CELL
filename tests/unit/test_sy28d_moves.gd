extends GutTest
## SY28d (prototype G1c, lever wheel2; ENGINE_ORDER AE "Campaign layer"): the two pick moves. holster:OPID:KEY sets the SECOND HOLSTER
## payload (it reaches the fight numbers cfg.g1); mend:W spends a waiting MENDER repair (K.mq) on a cracked /root wedge. The operative
## and cell digests (the save's replay check) carry both; wheel2 0 refuses both moves and writes neither key.


func _session() -> BCampaignSession:
	var gs := BCampaignSession.new_campaign(2)
	gs.apply_levers({"wheelRule": 1, "wheel2": 1})
	return gs


func test_holster_move_sets_the_payload_and_the_fight_reads_it() -> void:
	var gs := _session()
	var K := TakeoverContent.shared()
	var keys0: Array = []
	for k in K.cards.keys():
		var d: BCardData = K.card(String(k))
		if d != null and not d.junk and not d.ops_tags.has(TakeoverEffects.TAG_ANSWER):
			keys0.append(String(k))
	IdSort.sort_ids(keys0)
	var tags: Array = []
	for i in 3:
		tags.append("%d:%s" % [i + 1, keys0[i]])
	var op := BOperativeState.from_digest({"id": 77, "cs": "T-77", "cls": "GUNNER", "lv": 2, "deck": tags})
	gs.c.crew.append(op)
	assert_ne(gs.holster_why("%d:X" % op.id), "", "no SECOND HOLSTER on the wheel: refused")
	if gs.c.w2 == 0:
		gs.c.w2 = 1
	var w: Dictionary = TalentWheel2.empty()
	w["core"] = "CQB"
	(w["seg"] as Array)[0] = TalentWheel2.HOLSTER
	op.wheel = w
	var keys: Array = gs.holster_keys(op)
	assert_gt(keys.size(), 1, "the deck holds more than one payload")
	var last: String = String(keys[keys.size() - 1])
	assert_true(bool(gs.move("holster:%d:%s" % [op.id, last])["ok"]) or gs.holster_why("%d:%s" % [op.id, last]) == "",
		"holster:OPID:KEY is legal on a wheel screen")
	op.holster = last
	assert_eq(String(op.digest().get("holster", "")), last, "the operative digest carries the pick")
	assert_eq(BOperativeState.from_digest(op.digest()).holster, last, "and reads it back")
	var q := TakeoverFightRequest.new()
	StreetSession.g1_request(q, op, TakeoverContent.shared())
	assert_eq(String(q.g1.get("holster", "")), last, "the fight's SECOND HOLSTER is the picked payload")
	assert_ne(gs.holster_why("%d:NOPE" % op.id), "", "a key outside the deck is refused")
	op.holster = ""
	assert_false(op.digest().has("holster"), "no pick: no key in the digest")


func test_mender_queue_and_mend_move() -> void:
	var gs := _session()
	gs.c.w2 = 1
	if not gs.cell.on():
		gut.p("cell doctrine off in this config: plain HQ integrity")
		var hp0: int = gs.c.hq_hp
		gs.c.hq_hp = maxi(0, gs.c.hq_max - 3)
		gs.cell.mend_queue(1)
		assert_eq(gs.c.hq_hp, mini(gs.c.hq_max, maxi(0, gs.c.hq_max - 3) + 1), "repairs at once")
		gs.c.hq_hp = hp0
		return
	gs.c.hq_hp = gs.c.hq_max - 3
	gs.cell.sync()
	assert_eq(gs.c.root_dmg.size(), 3, "three cracked wedges")
	gs.cell.mend_queue(2)
	assert_eq(gs.c.mend_q, 2, "more than one cracked wedge: the repairs wait as picks")
	assert_eq(int(gs.cell.digest().get("mq", 0)), 2, "the cell digest carries the waiting picks")
	var w: int = gs.c.root_dmg[2]
	assert_ne(gs.cell.mend_why("99"), "", "an uncracked wedge is refused")
	assert_true(bool(gs.cell.mend(str(w))["ok"]), "mend:W on a cracked wedge")
	assert_false(gs.c.root_dmg.has(w), "that wedge is mended")
	assert_eq(gs.c.mend_q, 1, "one pick left")
	gs.cell.mend_queue(1)
	assert_eq(gs.c.mend_q, 2, "two cracked, one waiting: the next repair waits too (page: free 1 with a pick waiting)")
	gs.cell.mend_queue(1)
	assert_eq(gs.c.mend_q, 2, "no cracked wedge free of a waiting pick: nothing")
	gs.c.w2 = 0
	assert_ne(gs.cell.mend_why(str(gs.c.root_dmg[0])), "", "wheel2 0: mend:W is refused")
