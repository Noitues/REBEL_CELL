extends GutTest
## The first hour asks for nothing a newcomer cannot know or pay (`BCampaignSession.plain_start`): the first raid upgrades, one of the stolen goods, the
## health of the guided fight. The save says it, and an older one is played on as it was. And what a new place or an elite says of itself.

const DATA := preload("res://content/config/raid_b_after.tres")
const SEEDS := 3
## Words of the raid no one has seen yet.
const UNKNOWN: Array[String] = ["SPILL", "STAMPEDE", "GRIDLOCK", "COMMANDER"]


func _campaign(seed_number: int, first: int = 0) -> BCampaignSession:
	var g := BCampaignSession.new_campaign(seed_number, null, null, BCitySource.maker())
	for i in g.pick_n():
		g.move("op:%s" % g.c.cand[(i + first) % g.c.cand.size()].cls)
	g.move("start")
	return g


func test_the_first_upgrades_need_no_raid_to_be_understood() -> void:
	for id: String in DATA.first_words:
		for word in UNKNOWN:
			assert_false(DATA.first_words[id].to_upper().contains(word), "%s says %s" % [id, word])
	for n in SEEDS:
		for who in 3:
			var g := _campaign(n + 1, who)
			var there := RaidBGains.offer(g)
			assert_eq(there.size(), DATA.offered, "seed %d" % n)
			for q in there:
				assert_true(DATA.first_words.has(q["id"]), q["id"])
				assert_eq(q["words"], DATA.first_words.get(q["id"], ""))
	var a := _campaign(3)
	assert_eq(RaidBGains.offer(a), RaidBGains.offer(_campaign(3)), "the same campaign deals the same")
	a.c.raid_wins.offer.clear()
	a.c.raid_wins.owed = 1
	RaidBGains._deal(a)
	for q in RaidBGains.offer(a):
		assert_eq(q["words"], "", "later ones say their whole rule")


func test_one_of_the_stolen_goods_can_be_paid() -> void:
	var dear := 0
	for n in SEEDS:
		var g := _campaign(n + 1)
		for purse: int in [0, 1, 7, 500]:
			g.c.credits = purse
			g.c.hq_hp -= 1
			g.roll_netrun_reward()
			var goods: Array = g.c.nr.filter(func(e: Dictionary) -> bool: return e["kind"] != "op")
			assert_false(goods.is_empty())
			assert_true(goods.any(func(e: Dictionary) -> bool: return int(e["price"]) <= purse), "%d credits: %s" % [purse, goods])
			dear += goods.filter(func(e: Dictionary) -> bool: return int(e["price"]) > purse).size()
	assert_gt(dear, 0, "only one comes down")


func test_what_came_down_is_taken_for_that() -> void:
	var taken := {}
	var g := _campaign(1)
	for n in 60:
		g.c.hq_hp = 5 if n % 2 == 0 else g.c.hq_max  # nothing to repair: the implants
		g.c.credits = 1
		g.c.nr.clear()
		g.roll_netrun_reward()
		var at := g.c.nr.find_custom(func(e: Dictionary) -> bool: return e["kind"] != "op" and int(e["price"]) == 1)
		if at < 0:
			continue
		g.c.screen = BCampaignState.SCREEN_NRWARD
		var kind := String(g.c.nr[at]["kind"])
		var done: Dictionary = g.move("nr:take:%d" % at)
		if bool(done["ok"]):
			taken[kind] = true
			assert_eq(g.c.credits, 0, kind)
	assert_true(taken.has("upg") and taken.has("imp"), str(taken))


func test_the_guided_fight_has_the_health_of_every_other() -> void:
	for plain: bool in [true, false]:
		var g := BCampaignSession.new_campaign(2, null, null, BCitySource.maker())
		g.plain_start = plain
		g.guided_first = true
		for i in g.pick_n():
			g.move("op:%s" % g.c.cand[i].cls)
		g.move("start")
		assert_true(g.move("site:%s@%d" % [g.c.sites[0]["id"], g.c.crew[0].id])["ok"])
		assert_true(g.ss != null and g.ss.guided)
		if g.ss == null or g.ss.fw == null:
			continue
		assert_eq(g.ss.fw.state.integrity, FwSeamConfigData.shipped().integrity_scale if plain else g.ss.fw.content.cfg.int_hp)
		var again: Variant = g.restart()
		if again is BCampaignSession:
			assert_eq([again.plain_start, again.ss.fw.state.integrity], [plain, g.ss.fw.state.integrity], "from the start again")


func test_the_save_says_it_and_one_without_is_played_on_as_it_was() -> void:
	var g := _campaign(4)
	g.move(RaidBGains.move_of(RaidBGains.offer(g)[0]["id"]))
	var kept: Dictionary = JSON.parse_string(JSON.stringify(BCampaignSave.save(g)))
	assert_eq(int(kept["plainStart"]), 1)
	assert_true(BCampaignSave.load_save(kept, null, null, BCitySource.maker()) is BCampaignSession)
	var old := BCampaignSession.new_campaign(4, null, null, BCitySource.maker())
	old.plain_start = false
	for i in old.pick_n():
		old.move("op:%s" % old.c.cand[i].cls)
	old.move("start")
	var d: Dictionary = JSON.parse_string(JSON.stringify(BCampaignSave.save(old)))
	d.erase("plainStart")
	var again: Variant = BCampaignSave.load_save(d, null, null, BCitySource.maker())
	assert_true(again is BCampaignSession, str(again))
	assert_false((again as BCampaignSession).plain_start)
	assert_eq(RaidBGains.offer(again), RaidBGains.offer(old))


func test_a_new_kind_of_place_says_what_it_brings_until_one_was_ours() -> void:
	var g := _campaign(2)
	var places := TitleCity.places((load(TitleCityLook.CONFIG_PATH) as TitleCityLook).places)
	var c := CityCampaign.of(g, places)
	var said := 0
	for id: int in c.runs:
		var m: Dictionary = c.model.sites[id]
		var kind := String(m["kind"])
		if m.get("note", "") == "":
			continue
		said += 1
		assert_lte(String(m["note"]).split(" ").size(), 7)
		assert_false(String(m["gives"]) in ["RELAY", "CACHE", "NODE", "SPAWNER", "TURRET"], "nothing of the old raid")
		g.c.site(c.runs[id])["claimedAt"] = 1
		assert_eq(CityCampaign.of(g, places).model.sites[id].get("note", ""), "", kind)
		g.c.site(c.runs[id])["claimedAt"] = 0
	assert_gt(said, 0)


func test_an_elite_is_new_until_one_was_fought() -> void:
	var g := _campaign(2)
	assert_true(g.move("site:%s@%d" % [g.c.sites[0]["id"], g.c.crew[0].id])["ok"])
	g.c.fights.append({"type": StreetNodeState.T_FIGHT})
	assert_true(RunOnStreet.of(g).elite_new)
	g.c.fights.append({"type": StreetNodeState.T_ELITE})
	assert_false(RunOnStreet.of(g).elite_new)
	assert_lte(BStage.ELITE_NOTE.split(" ").size(), 7)


func test_the_only_thing_in_the_stash_is_chosen_from_the_start() -> void:
	var g := _campaign(2)
	assert_true(g.move("site:%s@%d" % [g.c.sites[0]["id"], g.c.crew[0].id])["ok"])
	var o := StreetOfferState.new()
	o.kind = StreetOfferState.K_EVENT
	o.imp = g.K.implants.keys()[0]
	g.c.offer = o
	g.c.screen = BCampaignState.SCREEN_EVENT
	g.c.street.hp = g.c.street.max_hp
	var v: BRewardScreen = autofree(BRewardScreen.new())
	v.gs = g
	assert_eq(v._only_thing(), "implant")
	g.c.street.hp -= 1
	assert_eq(v._only_thing(), "", "two things: a choice")
	o.imp = ""
	assert_eq(v._only_thing(), "heal")


func test_a_room_is_new_until_one_was_gone_into() -> void:
	var g := _campaign(2)
	assert_true(g.move("site:%s@%d" % [g.c.sites[0]["id"], g.c.crew[0].id])["ok"])
	assert_true(RunOnStreet.of(g).room_new)
	g.ss.street_ord = 1
	assert_false(RunOnStreet.of(g).room_new, "only in the first street")
	g.ss.street_ord = 0
	g.c.street.path.append(g.c.street.next_nodes()[0].id)
	assert_false(RunOnStreet.of(g).room_new)
